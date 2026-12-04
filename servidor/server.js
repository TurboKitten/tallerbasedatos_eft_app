/* =====================================================
   EFT - SERVIDOR DE LA APP DEL REFUGIO
   - Entrega la interfaz (carpeta Interfaz) en http://localhost:3000
   - Expone una API que ejecuta los bloques PL/SQL en Oracle

   Endpoints:
   GET /api/animales/:id/record
       Ejecuta el bloque RECORD de "SQL_Oracle/RECORD EFT.sql"
       con el id que escribe el usuario.
   GET /api/cuidados/varray
       Ejecuta el bloque VARRAY de "SQL_Oracle/VARRAY EFT.sql".
   GET /api/animales/:id/disponible
       Ejecuta el bloque de excepcion de usuario de
       "SQL_Oracle/Excepciones EFT.sql" con el id que escribe el usuario.
   GET /api/empleados/cursor
       Ejecuta el bloque de "SQL_Oracle/Cursor Complejo + Loop Anidado EFT.sql".

   Ambos devuelven las líneas que el bloque imprime con DBMS_OUTPUT.
   ===================================================== */

require('dotenv').config();

const path = require('path');
const express = require('express');
const oracledb = require('oracledb');

const app = express();
const PUERTO = process.env.PORT || 3000;

const configOracle = {
  user: process.env.ORACLE_USER,
  password: process.env.ORACLE_PASSWORD,
  connectString: process.env.ORACLE_CONNECT
};

// Bloque RECORD: el mismo de "SQL_Oracle/RECORD EFT.sql",
// pero el id del animal llega como variable (:id_animal)
const BLOQUE_RECORD = `
DECLARE
    TYPE animal_record IS RECORD (
        id_animal     animales.id_animal%TYPE,
        nombre        animales.nombre%TYPE,
        animal        animales.animal%TYPE,
        edad          animales.edad%TYPE,
        estado        animales.estado%TYPE
    );

    v_animal  animal_record;

BEGIN
    SELECT
        id_animal,
        nombre,
        animal,
        edad,
        estado
    INTO v_animal
    FROM animales
    WHERE id_animal = :id_animal;
    DBMS_OUTPUT.PUT_LINE('Informacion del animal:');
    DBMS_OUTPUT.PUT_LINE('ID: ' || v_animal.id_animal);
    DBMS_OUTPUT.PUT_LINE('Nombre: ' || v_animal.nombre);
    DBMS_OUTPUT.PUT_LINE('Tipo: ' || v_animal.animal);
    DBMS_OUTPUT.PUT_LINE('Edad: ' || v_animal.edad || ' años');
    DBMS_OUTPUT.PUT_LINE('Estado: ' || v_animal.estado);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20010, 'No existe un animal con ese ID');
END;`;

// Bloque VARRAY: el mismo de "SQL_Oracle/VARRAY EFT.sql"
const BLOQUE_VARRAY = `
DECLARE
    TYPE tipos_cuidado IS VARRAY(10) OF VARCHAR2(50);
    v_cuidados tipos_cuidado := tipos_cuidado(
        'Alimentacion',
        'Limpieza',
        'Control veterinario',
        'Tratamiento',
        'Vacunacion',
        'Desparasitacion',
        'Esterilizacion',
        'Bano medicado',
        'Corte de unas',
        'Dieta especial'
    );
BEGIN
    DBMS_OUTPUT.PUT_LINE('TIPOS DE CUIDADO');
    FOR i IN 1..v_cuidados.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(
            i || '. ' || v_cuidados(i)
        );
    END LOOP;
END;`;

// Cursor complejo + loop anidado: el mismo de
// "SQL_Oracle/Cursor Complejo + Loop Anidado EFT.sql"
const BLOQUE_CURSOR = `
DECLARE
    --cursor principal
    CURSOR c_empleados IS
        SELECT
            rut_empleado,
            nombre,
            apellido
        FROM empleado
        ORDER BY rut_empleado;


    --cursor parametrizado: animales atendidos por empleado
    CURSOR c_animales_empleado (p_rut_empleado NUMBER) IS
        SELECT DISTINCT
            a.id_animal,
            a.nombre,
            a.animal
        FROM animales a
        INNER JOIN atencion at
            ON a.id_animal = at.id_animal
        WHERE at.rut_empleado = p_rut_empleado
        ORDER BY a.id_animal;


    -- cursor parametrizado: cuidados de un animal realizados por un empleado específico
    CURSOR c_cuidados (p_rut_empleado NUMBER, p_id_animal NUMBER) IS
        SELECT
            t.nombre AS tipo_cuidado,
            at.fecha AS fecha_cuidado,
            at.observaciones
        FROM atencion at
        INNER JOIN tipo_cuidado t
            ON at.id_cuidado = t.id_cuidado
        WHERE at.rut_empleado = p_rut_empleado
        AND at.id_animal = p_id_animal
        ORDER BY at.fecha;

BEGIN
    -- LOOP 1: empleados
    FOR empleado_reg IN c_empleados LOOP
        DBMS_OUTPUT.PUT_LINE('EMPLEADO: ' || empleado_reg.nombre || ' ' || empleado_reg.apellido);
        DBMS_OUTPUT.PUT_LINE('--------------------------');
        -- LOOP 2: animales atendidos por el empleado
        FOR animal_reg IN c_animales_empleado(empleado_reg.rut_empleado) LOOP
            DBMS_OUTPUT.PUT_LINE('  ANIMAL: ' || animal_reg.nombre || ' (' || animal_reg.animal || ')');
            -- LOOP 3: cuidados del animal
            FOR cuidado_reg IN c_cuidados(
                empleado_reg.rut_empleado,
                animal_reg.id_animal
            ) LOOP
                DBMS_OUTPUT.PUT_LINE('      - ' || cuidado_reg.tipo_cuidado || ' | ' || TO_CHAR(cuidado_reg.fecha_cuidado, 'DD-MM-YYYY'));
            END LOOP;
        END LOOP;
    END LOOP;
END;`;

// Excepcion definida por usuario: el mismo bloque de
// "SQL_Oracle/Excepciones EFT.sql", pero el id llega como variable
const BLOQUE_DISPONIBLE = `
DECLARE

    v_estado animales.estado%TYPE;
    e_animal_no_disponible EXCEPTION;

BEGIN
    SELECT estado
    INTO v_estado
    FROM animales
    WHERE id_animal = :id_animal;

    IF v_estado != 'DISPONIBLE' THEN
        RAISE e_animal_no_disponible;
    END IF;

    DBMS_OUTPUT.PUT_LINE('El animal puede ser adoptado.');

EXCEPTION
    WHEN e_animal_no_disponible THEN
        RAISE_APPLICATION_ERROR(-20015,
            'El animal no esta disponible para adopcion (estado: ' || v_estado || ')');
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20010, 'No existe un animal con ese ID');
END;`;

// Lee todas las líneas que el bloque dejó en DBMS_OUTPUT
async function leerDbmsOutput(conn) {
  const lineas = [];
  let resultado;
  do {
    resultado = await conn.execute(
      `BEGIN DBMS_OUTPUT.GET_LINE(:linea, :estado); END;`,
      {
        linea: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 32767 },
        estado: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER }
      }
    );
    if (resultado.outBinds.estado === 0) {
      lineas.push(resultado.outBinds.linea || '');
    }
  } while (resultado.outBinds.estado === 0);
  return lineas;
}

// Ejecuta un bloque PL/SQL y devuelve sus líneas de DBMS_OUTPUT
async function ejecutarBloque(bloque, binds) {
  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    await conn.execute(`BEGIN DBMS_OUTPUT.ENABLE(NULL); END;`);
    await conn.execute(bloque, binds || {});
    return await leerDbmsOutput(conn);
  } finally {
    if (conn) await conn.close();
  }
}

// Responde el error a la página
function responderError(res, err) {
  console.error(err);
  // Errores definidos por nosotros (-20000 a -20999): se muestra el mensaje
  if (err.errorNum >= 20000 && err.errorNum <= 20999) {
    const mensaje = err.message.replace(/^ORA-\d+:\s*/, '').split('\n')[0];
    return res.status(400).json({ ok: false, error: mensaje });
  }
  res.status(500).json({ ok: false, error: 'No se pudo consultar Oracle' });
}

// RECORD: información de un animal por su ID
app.get('/api/animales/:id/record', async function (req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ ok: false, error: 'El ID debe ser un número entero mayor que 0' });
  }

  try {
    const lineas = await ejecutarBloque(BLOQUE_RECORD, { id_animal: id });
    res.json({ ok: true, lineas: lineas });
  } catch (err) {
    responderError(res, err);
  }
});

// VARRAY: tipos de cuidado
app.get('/api/cuidados/varray', async function (req, res) {
  try {
    const lineas = await ejecutarBloque(BLOQUE_VARRAY);
    res.json({ ok: true, lineas: lineas });
  } catch (err) {
    responderError(res, err);
  }
});

// EXCEPCION DE USUARIO: ¿el animal puede ser adoptado?
app.get('/api/animales/:id/disponible', async function (req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ ok: false, error: 'El ID debe ser un número entero mayor que 0' });
  }

  try {
    const lineas = await ejecutarBloque(BLOQUE_DISPONIBLE, { id_animal: id });
    res.json({ ok: true, lineas: lineas });
  } catch (err) {
    responderError(res, err);
  }
});

// CURSOR COMPLEJO + LOOP ANIDADO: cuidados realizados por cada empleado
app.get('/api/empleados/cursor', async function (req, res) {
  try {
    const lineas = await ejecutarBloque(BLOQUE_CURSOR);
    res.json({ ok: true, lineas: lineas });
  } catch (err) {
    responderError(res, err);
  }
});

// Interfaz web
app.use(express.static(path.join(__dirname, '..', 'Interfaz')));

app.listen(PUERTO, function () {
  console.log('Refugio de Animales en http://localhost:' + PUERTO);
});
