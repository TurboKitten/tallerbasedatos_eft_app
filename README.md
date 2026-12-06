# EFT - Refugio de Animales (BDY1103)

Entrega Final Transversal: aplicaci?n integral con **Oracle/PLSQL** + **MongoDB** + interfaz web.

## Estructura

- `SQL_Oracle/` - scripts Oracle (esquema, funciones, procedimientos, packages, triggers, pruebas).
- `MongoDB/` - modelo/carga y CRUD NoSQL (`MONGO_01/02/03`, `import/*.json`).
- `Interfaz/` - frontend web (Bootstrap local, flujo Oracle -> MongoDB).
- `servidor/` - API Node.js/Express que conecta la interfaz con Oracle y MongoDB.
- `Documentos/` - informe, presentaci?n y manual.
- `Capturas/` - gu?a de capturas para el informe/PPT.

## Ejecuci?n recomendada (demo integrada)

1. **Oracle**: ejecutar `SQL_Oracle/ejecutar_todo_EFT.sql` en SQL Developer (y los scripts extra que correspondan).
2. **MongoDB**: importar los JSON de `MongoDB/import/` en Compass (BD `refugio_nosql`) o ejecutar `MONGO_01_modelo_y_carga.js`.
3. **Servidor/app**:
   ```bash
   cd servidor
   npm install
   copy .env.example .env   # completar credenciales
   npm start
   ```
4. Abrir `http://localhost:3000`.

## Flujo integrado
- Login por correo: valida en **Oracle** (`usuario`, estado/tipo).
- Si el usuario est? ACTIVO, la app carga autom?ticamente el perfil desde **MongoDB** (`info_usuario._id = id_usuario`) y aplica tema/fotos.
- La traza muestra los comandos SQL/Mongo ejecutados como evidencia.
