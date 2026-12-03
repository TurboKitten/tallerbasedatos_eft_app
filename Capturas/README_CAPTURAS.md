# Capturas pendientes para la EFT

Tomarlas con el informe y la presentación abiertos, para pegarlas directamente en los espacios indicados. En cada imagen debe verse **el comando o filtro arriba y el resultado abajo**.

## Informe (ya hay espacios marcados)

| N° | Dónde pegarla | Comando / acción | Resultado esperado |
|---|---|---|---|
| 1 | Introducción → Tecnologías | Compass conectado a `mongodb://localhost:27017` | Base `refugio_nosql` con 4 colecciones en el panel izquierdo |
| 2 | Donde dice **PENDIENTE IMAGENES** | `SELECT id_usuario, email, tipo_usuario, estado FROM usuario WHERE email = 'juan.perez@correo.cl';` | `id_usuario = 4`, `estado = ACTIVO` |
| 3 | Misma sección | Filtro de Compass `{ _id: 4 }` en `info_usuario` | Documento de Juan Perez con dirección y `tema_id: 3`, sin campo estado |
| 4 | Donde dice **PONER IMAGENES Y EJEMPLOS DE CODIGO** | Documento expandido / pestaña Schema de `info_usuario` | `direccion` incrustada y `tema_id` numérico |
| 5 | CRUD → Create | `insertOne` de `info_usuario` con `_id: 999` | `insertedId: 999` |
| 6 | CRUD → Read | `db.info_usuario.findOne({ _id: 4 })` | Documento completo |
| 7 | CRUD → Update | `updateOne({ _id: 2 }, { $set: { telefono: "999999999" } })` | `matchedCount: 1`, `modifiedCount: 1` |
| 8 | CRUD → Delete | `deleteOne({ _id: 999 })` | `deletedCount: 1` y 6 perfiles restantes |

## Presentación (capítulo de integración del informe / slides 3 a 8)

| N° | Slide | Qué capturar |
|---|---|---|
| 9 | RECORD y VARRAY | Salida de `DBMS_OUTPUT` con la ficha del gato y los cuidados numerados |
| 10 | Cursores | Reporte jerárquico empleado → gato → cuidado |
| 11 | Excepciones | Mensaje de `TOO_MANY_ROWS` y del gato no disponible |
| 12 | Programas reutilizables | `SELECT animal, fn_tarifa_adopcion(id_animal) ...` y `SELECT fn_resumen_refugio() FROM dual` |
| 13 | Trigger de sentencia | `SELECT * FROM bitacora_usuario` con 3 filas INSERT/UPDATE/DELETE |
| 14 | Integración | Interfaz EFT en el paso 2: ID de Oracle arriba y perfil de MongoDB abajo |

## Recomendación de nombre de archivo

`01_compass_conexion.png`, `02_sql_id_usuario.png`, `03_mongo_id4.png`, …, `14_interfaz_integrada.png`. Así el orden coincide con la numeración del informe y del guion.
