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
   GET /api/animales/:id/tarifa
       Llama a la funcion almacenada fn_tarifa_adopcion
       (01_funciones_EFT.sql) y devuelve el valor que retorna.
   GET /api/refugio/resumen
       Llama a la funcion almacenada sin parametros fn_resumen_refugio
       (01_funciones_EFT.sql) y devuelve el texto que retorna.
   GET /api/alimentos
       Lista de alimentos (para elegir en la compra).
   POST /api/compras
       Usa el package pkg_compras: sp_crear_compra y luego
       sp_agregar_alimento por cada linea. El total lo calcula
       el trigger trg_total_compra.
   POST /api/adopciones
       Llama al procedimiento almacenado sp_registrar_adopcion
       (02_procedimientos_EFT.sql) y confirma la adopcion con COMMIT.
   POST /api/estados/actualizar
       Llama al procedimiento almacenado sp_actualizar_estados_sistema
       (02_procedimientos_EFT.sql) y confirma los cambios con COMMIT.

   Ambos devuelven las líneas que el bloque imprime con DBMS_OUTPUT.
   ===================================================== */

require('dotenv').config();

const path = require('path');
const express = require('express');
const oracledb = require('oracledb');
const { MongoClient } = require('mongodb');

const app = express();
const PUERTO = process.env.PORT || 3000;

// Permite leer los datos que la pagina envia en formato JSON
app.use(express.json());

const configOracle = {
  user: process.env.ORACLE_USER,
  password: process.env.ORACLE_PASSWORD,
  connectString: process.env.ORACLE_CONNECT
};

const configMongo = {
  uri: process.env.MONGO_URI || 'mongodb://localhost:27017',
  db: process.env.MONGO_DB || 'refugio_nosql'
};

let mongoClient;
let mongoDb;

async function obtenerMongoDb() {
  if (mongoDb) return mongoDb;
  const client = new MongoClient(configMongo.uri);
  await client.connect();
  mongoClient = client;
  mongoDb = mongoClient.db(configMongo.db);
  return mongoDb;
}

async function cerrarMongo() {
  if (mongoClient) {
    await mongoClient.close();
    mongoClient = undefined;
    mongoDb = undefined;
  }
}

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

// FUNCION CON PARAMETROS: tarifa de adopcion de un animal
// Una funcion devuelve un valor, por eso se llama dentro de un SELECT
// (FROM dual) y no se lee DBMS_OUTPUT.
app.get('/api/animales/:id/tarifa', async function (req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ ok: false, error: 'El ID debe ser un número entero mayor que 0' });
  }

  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    const resultado = await conn.execute(
      `SELECT fn_tarifa_adopcion(:id_animal) AS tarifa FROM dual`,
      { id_animal: id },
      { outFormat: oracledb.OUT_FORMAT_OBJECT }
    );
    res.json({ ok: true, id_animal: id, tarifa: resultado.rows[0].TARIFA });
  } catch (err) {
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

// FUNCION SIN PARAMETROS: resumen general del refugio
// Igual que la tarifa, se llama dentro de un SELECT (FROM dual).
app.get('/api/refugio/resumen', async function (req, res) {
  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    const resultado = await conn.execute(
      `SELECT fn_resumen_refugio AS resumen FROM dual`,
      {},
      { outFormat: oracledb.OUT_FORMAT_OBJECT }
    );
    res.json({ ok: true, resumen: resultado.rows[0].RESUMEN });
  } catch (err) {
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

// ALIMENTOS: lista para elegir en la compra
app.get('/api/alimentos', async function (req, res) {
  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    const resultado = await conn.execute(
      `SELECT id_alimento, nombre, precio FROM alimentos ORDER BY nombre`,
      {},
      { outFormat: oracledb.OUT_FORMAT_OBJECT }
    );
    res.json({ ok: true, alimentos: resultado.rows });
  } catch (err) {
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

// PACKAGE pkg_compras: registrar una compra de alimentos
// 1. pkg_compras.sp_crear_compra crea el encabezado (total = 0)
// 2. pkg_compras.sp_agregar_alimento se llama una vez por cada linea
// 3. El trigger trg_total_compra suma cada linea al total de la compra
// Si cualquier paso falla, ROLLBACK: no queda una compra a medias.
app.post('/api/compras', async function (req, res) {
  const lineas = req.body.lineas;
  if (!Array.isArray(lineas) || lineas.length === 0) {
    return res.status(400).json({ ok: false, error: 'La compra debe tener al menos un alimento' });
  }
  for (const l of lineas) {
    if (!Number.isInteger(Number(l.id_alimento)) || !Number.isInteger(Number(l.cantidad))) {
      return res.status(400).json({ ok: false, error: 'Cada línea debe tener un alimento y una cantidad entera' });
    }
  }

  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    await conn.execute(`BEGIN DBMS_OUTPUT.ENABLE(NULL); END;`);

    // 1. Crear la compra
    const compra = await conn.execute(
      `BEGIN pkg_compras.sp_crear_compra(:id_compra); END;`,
      { id_compra: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } }
    );
    const idCompra = compra.outBinds.id_compra;

    // 2. Agregar cada alimento
    for (const l of lineas) {
      await conn.execute(
        `BEGIN pkg_compras.sp_agregar_alimento(:id_compra, :id_alimento, :cantidad); END;`,
        { id_compra: idCompra, id_alimento: Number(l.id_alimento), cantidad: Number(l.cantidad) }
      );
    }

    // 3. Total calculado por el trigger trg_total_compra
    const total = await conn.execute(
      `SELECT total FROM compras WHERE id_compra = :id_compra`,
      { id_compra: idCompra },
      { outFormat: oracledb.OUT_FORMAT_OBJECT }
    );

    const salida = await leerDbmsOutput(conn);
    await conn.commit();
    res.json({ ok: true, id_compra: idCompra, total: total.rows[0].TOTAL, lineas: salida });
  } catch (err) {
    if (conn) {
      try { await conn.rollback(); } catch (e) { /* la conexion ya no esta disponible */ }
    }
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

// PROCEDIMIENTO CON PARAMETROS: registrar una adopcion
// Llama a sp_registrar_adopcion. Si todo sale bien hace COMMIT;
// si Oracle lanza un error, hace ROLLBACK y no queda nada guardado.
app.post('/api/adopciones', async function (req, res) {
  const id = Number(req.body.id_animal);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ ok: false, error: 'El ID debe ser un número entero mayor que 0' });
  }

  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    await conn.execute(`BEGIN DBMS_OUTPUT.ENABLE(NULL); END;`);
    const resultado = await conn.execute(
      `BEGIN
         sp_registrar_adopcion(:id_animal, :nombre_adoptante,
                               :telefono_adoptante, :id_adopcion);
       END;`,
      {
        id_animal: id,
        nombre_adoptante: req.body.nombre_adoptante || null,
        telefono_adoptante: req.body.telefono_adoptante || null,
        id_adopcion: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER }
      }
    );
    const lineas = await leerDbmsOutput(conn);
    await conn.commit();
    res.json({ ok: true, id_adopcion: resultado.outBinds.id_adopcion, lineas: lineas });
  } catch (err) {
    if (conn) {
      try { await conn.rollback(); } catch (e) { /* la conexion ya no esta disponible */ }
    }
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

// PROCEDIMIENTO SIN PARAMETROS: actualizacion masiva de estados
// Llama a sp_actualizar_estados_sistema. Si todo sale bien hace COMMIT;
// si Oracle lanza un error, hace ROLLBACK y no cambia ningun estado.
app.post('/api/estados/actualizar', async function (req, res) {
  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    await conn.execute(`BEGIN DBMS_OUTPUT.ENABLE(NULL); END;`);
    await conn.execute(`BEGIN sp_actualizar_estados_sistema; END;`);
    const lineas = await leerDbmsOutput(conn);
    await conn.commit();
    res.json({ ok: true, lineas: lineas });
  } catch (err) {
    if (conn) {
      try { await conn.rollback(); } catch (e) { /* la conexion ya no esta disponible */ }
    }
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

function responderErrorMongo(res, err) {
  console.error(err);
  res.status(500).json({ ok: false, error: 'No se pudo consultar MongoDB. Verifica que MongoDB esté iniciado y que exista la base refugio_nosql.' });
}

// LOGIN INTEGRADO (Oracle + MongoDB)
// 1) Consulta Oracle por email (fuente de identidad/estado)
// 2) Si el usuario existe y está ACTIVO, consulta MongoDB por el mismo id (_id)
//    y devuelve perfil + tema + fotos para cargar la interfaz automáticamente.
app.get('/api/login', async function (req, res) {
  const email = String(req.query.email || '').trim().toLowerCase();
  if (!email) {
    return res.status(400).json({ ok: false, error: 'El correo es obligatorio' });
  }

  const sql = "SELECT id_usuario, email, tipo_usuario, estado, rut_empleado\nFROM usuario\nWHERE LOWER(email) = LOWER(:email)";

  let conn;
  try {
    conn = await oracledb.getConnection(configOracle);
    const resultado = await conn.execute(
      sql,
      { email },
      { outFormat: oracledb.OUT_FORMAT_OBJECT }
    );

    if (resultado.rows.length === 0) {
      return res.status(404).json({
        ok: false,
        error: 'No existe ese correo en Oracle.',
        trace: {
          oracle: { cmd: sql.replace(':email', "'" + email.replace(/'/g, "''") + "'") + ';', result: 'NO_DATA_FOUND' }
        }
      });
    }

    const row = resultado.rows[0];
    const usuario = {
      id_usuario: row.ID_USUARIO,
      email: row.EMAIL,
      tipo_usuario: row.TIPO_USUARIO,
      estado: row.ESTADO,
      rut_empleado: row.RUT_EMPLEADO === null ? null : row.RUT_EMPLEADO
    };

    const respuesta = {
      ok: true,
      oracle: usuario,
      trace: {
        oracle: {
          cmd: "SELECT id_usuario, email, tipo_usuario, estado, rut_empleado\nFROM usuario\nWHERE email = '" + email.replace(/'/g, "''") + "';",
          result: 'ID_USUARIO: ' + usuario.id_usuario + ' | TIPO: ' + usuario.tipo_usuario + ' | ESTADO: ' + usuario.estado
        }
      }
    };

    if (usuario.estado !== 'ACTIVO') {
      return res.json(respuesta);
    }

    // MongoDB: perfil por el mismo ID
    try {
      const db = await obtenerMongoDb();
      const perfil = await db.collection('info_usuario').findOne({ _id: usuario.id_usuario });
      const cmdPerfil = 'db.info_usuario.findOne({ _id: ' + usuario.id_usuario + ' })';
      respuesta.trace.mongoPerfil = { cmd: cmdPerfil, result: perfil ? perfil : null };

      if (perfil) {
        const tema = await db.collection('temas').findOne({ _id: perfil.tema_id });
        const fotosUsuario = await db.collection('fotos_usuario').find({ id_usuario: usuario.id_usuario }).sort({ _id: 1 }).toArray();
        const fotosAnimal = await db.collection('fotos_animal').find({ subido_por_id_usuario: usuario.id_usuario }).sort({ _id: 1 }).toArray();

        respuesta.mongo = {
          perfil,
          tema,
          fotosUsuario,
          fotosAnimal
        };
        respuesta.trace.mongoTema = {
          cmd: 'db.temas.findOne({ _id: ' + perfil.tema_id + ' })',
          result: tema
        };
        respuesta.trace.mongoFotos = {
          cmd: 'db.fotos_usuario.find({ id_usuario: ' + usuario.id_usuario + ' })\ndb.fotos_animal.find({ subido_por_id_usuario: ' + usuario.id_usuario + ' })',
          result: 'Documentos devueltos: ' + (fotosUsuario.length + fotosAnimal.length)
        };
      } else {
        respuesta.mongo = { perfil: null, tema: null, fotosUsuario: [], fotosAnimal: [] };
      }
    } catch (mongoErr) {
      console.error(mongoErr);
      respuesta.mongoError = 'No se pudo consultar MongoDB. Verifica que MongoDB esté iniciado y que exista la base refugio_nosql.';
      respuesta.trace.mongoPerfil = {
        cmd: 'db.info_usuario.findOne({ _id: ' + usuario.id_usuario + ' })',
        result: 'ERROR: no se pudo conectar a MongoDB'
      };
    }

    res.json(respuesta);
  } catch (err) {
    responderError(res, err);
  } finally {
    if (conn) await conn.close();
  }
});

// PERFIL MongoDB por ID (mismo id_usuario de Oracle)
app.get('/api/perfil/:id', async function (req, res) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    return res.status(400).json({ ok: false, error: 'El ID debe ser un número entero mayor que 0' });
  }

  try {
    const db = await obtenerMongoDb();
    const perfil = await db.collection('info_usuario').findOne({ _id: id });
    if (!perfil) {
      return res.status(404).json({
        ok: false,
        error: 'No hay perfil en MongoDB para ese ID.',
        trace: { cmd: 'db.info_usuario.findOne({ _id: ' + id + ' })', result: 'null' }
      });
    }

    const tema = await db.collection('temas').findOne({ _id: perfil.tema_id });
    const fotosUsuario = await db.collection('fotos_usuario').find({ id_usuario: id }).sort({ _id: 1 }).toArray();
    const fotosAnimal = await db.collection('fotos_animal').find({ subido_por_id_usuario: id }).sort({ _id: 1 }).toArray();

    res.json({
      ok: true,
      perfil,
      tema,
      fotosUsuario,
      fotosAnimal,
      trace: {
        perfil: { cmd: 'db.info_usuario.findOne({ _id: ' + id + ' })', result: perfil },
        tema: { cmd: 'db.temas.findOne({ _id: ' + perfil.tema_id + ' })', result: tema },
        fotos: {
          cmd: 'db.fotos_usuario.find({ id_usuario: ' + id + ' })\ndb.fotos_animal.find({ subido_por_id_usuario: ' + id + ' })',
          result: 'Documentos devueltos: ' + (fotosUsuario.length + fotosAnimal.length)
        }
      }
    });
  } catch (err) {
    responderErrorMongo(res, err);
  }
});

// Interfaz web
// no-store: el navegador siempre pide la version nueva de index.html y app.js
// (asi no queda usando un app.js antiguo guardado en cache)
app.use(express.static(path.join(__dirname, '..', 'Interfaz'), {
  etag: false,
  lastModified: false,
  setHeaders: function (res) {
    res.setHeader('Cache-Control', 'no-store');
  }
}));

app.listen(PUERTO, async function () {
  console.log('Refugio de Animales en http://localhost:' + PUERTO);
  try {
    const conn = await oracledb.getConnection(configOracle);
    await conn.close();
    console.log('Conexión a Oracle OK');
  } catch (err) {
    console.warn('Aviso: no se pudo conectar a Oracle al iniciar:', err.message);
  }
  try {
    const db = await obtenerMongoDb();
    await db.command({ ping: 1 });
    console.log('Conexión a MongoDB OK (' + configMongo.db + ')');
  } catch (err) {
    console.warn('Aviso: no se pudo conectar a MongoDB al iniciar:', err.message);
  }
});
