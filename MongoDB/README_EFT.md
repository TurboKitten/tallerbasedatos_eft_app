# EP3 — Convivencia Oracle + MongoDB

## Idea central

Los dos motores conviven con responsabilidades separadas:

| Motor | Guarda | Ejemplo |
|---|---|---|
| **Oracle** (relacional) | Login, estado y lógica de negocio | `email`, `password_hash`, `tipo_usuario`, `estado`, `rut_empleado` |
| **MongoDB** (documental) | Perfil y datos flexibles que no intervienen en la lógica | `nombre`, `direccion`, `telefono`, `edad`, tema visual, fotos |

**Puente:** Oracle devuelve `id_usuario` y ese mismo número es el `_id` del documento en MongoDB. No hay dos IDs para el usuario. La demostración es manual: se copia el ID de una consola y se pega en la otra.

> Frase para la presentación: *"SQL decide quién eres; Mongo describe quién eres"*.

## Decisiones de diseño actuales

- **Un solo ID:** MongoDB exige un `_id`, pero no exige que sea `ObjectId`; puede ser un número. En `info_usuario`, `_id` = `id_usuario` de Oracle (1..6). Se eliminó el campo duplicado `id_usuario`.
- **Sin estado en Mongo:** `activo`/`estado` del usuario existe solo en `Oracle.USUARIO.estado`. En `info_usuario` no hay campo de estado. (`temas.activo` sí queda: es una propiedad del tema visual, no del usuario, y no existe en Oracle).
- **IDs simples en todas las colecciones:** `temas._id` = 1..3, `fotos_animal._id` = 1..4, `fotos_usuario._id` = 1..4. En las colecciones de fotos, `id_animal`/`id_usuario` son **claves foráneas** hacia Oracle, no un segundo ID del documento.

## Modelo implementado

Colecciones en `refugio_nosql`:

- **`temas`** — configuración visual para una aplicación futura: `tipografia`, `colores` (subdocumento), `modo` (CLARO/OSCURO). Referenciada desde `info_usuario.tema_id` por número.
- **`info_usuario`** — un documento por usuario de Oracle. `direccion` está **embebida**; `tema_id` es una **referencia** a `temas`. No contiene email, contraseña ni estado.
- **`fotos_animal`** — metadatos de fotos referenciados por `id_animal` (tabla `animales` de la EP2).
- **`fotos_usuario`** — metadatos de fotos referenciados por `id_usuario`.

En Oracle se creó la tabla **`USUARIO`**, con `tipo_usuario IN ('EMPLEADO','CLIENTE')`. Solo los EMPLEADO llevan `rut_empleado` (FK a `EMPLEADO`); los CLIENTE no.

## Archivos

| Archivo | Contenido |
|---|---|
| `SQL_USUARIO.sql` | DDL de `USUARIO`, secuencia, datos de prueba y consultas de la demo |
| `MONGO_01_modelo_y_carga.js` | Creación de colecciones, carga con `_id` numérico e índices por FK |
| `MONGO_02_crud.js` | Create / Read / Update / Delete en las 4 colecciones |
| `MONGO_03_demo_conviviencia.js` | Guion paso a paso de la demostración cruzada |
| `GUIA_COMPASS.md` | Guía para hacer todo desde MongoDB Compass (GUI + mongosh embebido) |
| `import/*.json` | Datos para importar desde Compass (Extended JSON solo para fechas) |

## Orden de ejecución

1. En SQL Developer: ejecutar `SQL_USUARIO.sql` (requiere `EMPLEADO` y `animales` de la EP2).
2. En terminal: `mongosh --file MONGO_01_modelo_y_carga.js`
3. En terminal: `mongosh --file MONGO_02_crud.js`
4. En terminal: `mongosh --file MONGO_03_demo_conviviencia.js`

Si usas **MongoDB Compass**, seguir `GUIA_COMPASS.md`: importar los JSON desde la GUI y usar el mongosh embebido (`>_`). No ejecutar el script 01 si ya importaste los JSON, porque borra la base.

## Cobertura de la rúbrica

| Indicador | Peso | Dónde se evidencia |
|---|---|---|
| IE3.1.1 / IE3.1.2 Diferencias R vs NoSQL | 10% / 20% | Informe sección 2 y slide 3 |
| IE3.2.1 / IE3.2.2 Modelo NoSQL y su justificación | 15% / 20% | Informe sección 3 y slides 4-6 |
| IE3.3.1 / IE3.3.2 CRUD y explicación en contexto | 15% / 20% | `MONGO_02_crud.js`, capturas, slides 7-8 |

Peso total: informe 40%, presentación 60%. La evaluación es **individual** aunque el trabajo sea en equipo.

## Pendiente para completar la entrega

- [ ] Informe con los 6 apartados exigidos.
- [ ] Capturas de pantalla de cada operación CRUD con comando + resultado.
- [ ] Diagrama del modelo (4 colecciones) y diagrama del flujo Oracle → ID → MongoDB.
- [ ] Presentación (~10 diapositivas) y hoja de guion individual por indicador.

## Notas para el informe

**Por qué documental:** el perfil tiene campos heterogéneos y anidados (dirección, colores), se lee casi siempre por un ID y cambia de forma con frecuencia. Un documento por usuario permite leer el perfil completo en una sola consulta y agregar campos sin migrar el esquema.

**Por qué `_id` numérico y no `ObjectId`:** MongoDB permite cualquier tipo como `_id`. Reutilizar el PK de Oracle simplifica el puente entre motores y evita almacenar dos identificadores para el mismo usuario. MongoDB crea automáticamente un índice único sobre `_id`.

**Desafíos que conviene mencionar:**
1. No existe FOREIGN KEY entre Oracle y MongoDB: borrar un usuario en Oracle deja un documento huérfano en Mongo.
2. El estado y el email no se duplican: viven solo en Oracle; el teléfono vive solo en Mongo.
3. No hay integridad referencial automática entre motores: las FK se respetan por convención en la aplicación.

**Mejoras futuras:** sincronización por eventos / *change streams*, validación de esquema con `$jsonSchema`, un proceso de limpieza de huérfanos y, para las fotos, `GridFS` si se llegaran a guardar archivos binarios.
