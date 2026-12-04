/* =====================================================
   EFT - SERVIDOR DE LA APP DEL REFUGIO
   - Entrega la interfaz (carpeta Interfaz) en http://localhost:3000
   - Expone una API que ejecuta los bloques PL/SQL en Oracle

   Endpoint actual:
   GET /api/animales/:id/record
       Ejecuta el bloque RECORD de "SQL_Oracle/RECORD EFT.sql"
       con el id que escribe el usuario, y devuelve las líneas
       que el bloque imprime con DBMS_OUTPUT.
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

app.get('/api/animales/:id/record', async function (req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ ok: false, error: 'El ID debe ser un número entero mayor que 0' });
  }

  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    await conn.execute(`BEGIN DBMS_OUTPUT.ENABLE(NULL); END;`);
    await conn.execute(BLOQUE_RECORD, { id_animal: id });
    const lineas = await leerDbmsOutput(conn);
    res.json({ ok: true, lineas: lineas });
  } catch (err) {
    console.error(err);
    // Errores definidos por nosotros (-20000 a -20999): se muestra el mensaje
    if (err.errorNum >= 20000 && err.errorNum <= 20999) {
      const mensaje = err.message.replace(/^ORA-\d+:\s*/, '').split('\n')[0];
      return res.status(400).json({ ok: false, error: mensaje });
    }
    res.status(500).json({ ok: false, error: 'No se pudo consultar Oracle' });
  } finally {
    if (conn) await conn.close();
  }
});

// Interfaz web
app.use(express.static(path.join(__dirname, '..', 'Interfaz')));

app.listen(PUERTO, function () {
  console.log('Refugio de Animales en http://localhost:' + PUERTO);
});
