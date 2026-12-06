# Capturas pendientes para la EFT

Tomarlas con el informe y la presentaci?n abiertos. En cada imagen debe verse **el comando/filtro arriba y el resultado abajo**. Guardar los archivos en esta carpeta con los nombres sugeridos.

> El informe actual ya trae espacios/marcadores para las capturas **1?8** (tabla de anexos). Las 5?8 ya tienen espacio reservado dentro de CRUD; 2?4 van en los avisos `PENDIENTE IMAGENES` y `PONER IMAGENES Y EJEMPLOS DE CODIGO`.

## A. Capturas para el informe (obligatorias / esperadas por el informe)

| # | Archivo sugerido | Qu? capturar (exacto) | D?nde pegar en el informe | Qu? demuestra |
|---|---|---|---|---|
| 1 | `01_compass_base_colecciones.png` | Compass conectado a `mongodb://localhost:27017`, panel izquierdo mostrando BD `refugio_nosql` con colecciones `info_usuario`, `temas`, `fotos_usuario`, `fotos_animal`. | **Introducci?n ? Tecnolog?as Utilizadas** (Anexo fila 1). | MongoDB conectado y base cargada. |
| 2 | `02_oracle_select_usuario.png` | SQL Developer ejecutando `SELECT id_usuario, email, tipo_usuario, estado FROM usuario WHERE email = 'juan.perez@correo.cl';` con resultado `ID_USUARIO=4, ESTADO=ACTIVO`. | **Diferencias/convivencia** ? bloque **`PENDIENTE IMAGENES`** (primera imagen). Anexo fila 2. | Oracle es fuente de identidad/estado. |
| 3 | `03_compass_find_id4.png` | Compass en `info_usuario` con filtro `{ _id: 4 }` mostrando documento de Juan Perez. Debe verse `_id:4`, `direccion` incrustada, `tema_id:3` y **sin** campo `estado`/`id_usuario` duplicado. | Misma secci?n ? bloque **`PENDIENTE IMAGENES`** (segunda imagen). Anexo fila 3. | Mismo ID une Oracle y Mongo. |
| 4 | `04_modelo_documental_info_usuario.png` | Documento expandido (o Schema) de `info_usuario` mostrando `direccion` como objeto incrustado y `tema_id` num?rico. | **Elaboraci?n del modelo** ? bloque **`PONER IMAGENES Y EJEMPLOS DE CODIGO`**. Anexo fila 4. | Modelo documental (incrustado + referencia). |
| 5 | `05_crud_create_insertOne.png` | mongosh/Compass: `db.info_usuario.insertOne({_id:999, nombre:"Usuario Prueba", telefono:"900000999", edad:99, direccion:{calle:"Calle Falsa",numero:"1",comuna:"Santiago",ciudad:"Santiago",codigo_postal:"0000000"}, tema_id:1, fecha_creacion:new Date()})` con resultado `acknowledged:true, insertedId:999`. | **CRUD ? Create** (espacio de captura 5). Anexo fila 5. | CREATE. |
| 6 | `06_crud_read_findOne.png` | `db.info_usuario.findOne({ _id: 4 })` con documento completo de Juan Perez. | **CRUD ? Read** (captura 6). Anexo fila 6. | READ por ID compartido. |
| 7 | `07_crud_update_updateOne.png` | `db.info_usuario.updateOne({ _id: 999 }, { $set: { telefono: "911111111" } })` (o el `_id` que haya quedado en el texto del informe) mostrando `matchedCount:1, modifiedCount:1`. | **CRUD ? Update** (captura 7). Anexo fila 7. | UPDATE. |
| 8 | `08_crud_delete_deleteOne.png` | `db.info_usuario.deleteOne({ _id: 999 })` mostrando `deletedCount:1`; idealmente tambi?n `db.info_usuario.countDocuments()` = 6. | **CRUD ? Delete** (captura 8). Anexo fila 8. | DELETE + estado limpio. |

## B. Capturas opcionales (PPT / defensa / integraci?n real)

No est?n numeradas en el informe actual, pero sirven mucho para la demo:

| Archivo sugerido | Qu? capturar | Uso recomendado |
|---|---|---|
| `E1_servidor_oracle_mongo_ok.png` | Terminal en `EFT/servidor` con `npm start` mostrando servidor en `http://localhost:3000` y conexi?n OK a Oracle/MongoDB. | PPT arquitectura/integraci?n. |
| `E2_login_auto_integrado.png` | Interfaz en `http://localhost:3000` tras iniciar sesi?n: panel Oracle con usuario + panel Mongo cargado autom?ticamente + tema aplicado + traza con SELECT Oracle y `findOne` Mongo. | PPT/demo convivencia real. |
| `E3_tarifa_funcion.png` | Secci?n ?Tarifa de adopci?n? consultando un ID y mostrando valor retornado por `fn_tarifa_adopcion`. | PPT PL/SQL funci?n. |
| `E4_record_varray_cursor.png` | RECORD/VARRAY/Cursor complejo con salida DBMS_OUTPUT real. | PPT PL/SQL. |
| `E5_trigger_bitacora.png` | SQL Developer: ejecuci?n de `SQL_TRIGGER_SENTENCIA.sql` y `SELECT * FROM bitacora_usuario ORDER BY fecha DESC;`. | PPT trigger sentencia. |
| `E6_adopcion_registrada.png` | Flujo adopci?n (cliente activo) + resultado/traza de registro. | PPT flujo funcional. |

## Orden recomendado para tomarlas
1. Oracle listo (`ejecutar_todo_EFT.sql` y scripts necesarios) y servidor corriendo (`npm install`, `.env`, `npm start`).
2. Mongo cargado (`import/*.json` en Compass o `MONGO_01_modelo_y_carga.js`).
3. Captura 1 (Compass colecciones).
4. Capturas 2 y 3 juntas (mismo ID 4: Oracle -> Mongo).
5. Captura 4 (modelo/documento).
6. Capturas 5-8 en orden (crear 999, leer 4, update, delete 999, conteo final 6).
7. Capturas E1-E6 para PPT/defensa.

## Notas
- Si usas el login integrado real (`/api/login`), la traza de la interfaz ya muestra la evidencia Oracle+Mongo autom?ticamente (?til para demo en vivo y para captura E2).
- Los comandos CRUD del informe deben coincidir con lo capturado (especialmente el `_id` usado en update/delete).
- Antes de capturar, limpia resultados previos para que se vea solo la evidencia relevante.
