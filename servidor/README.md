# Servidor de la app del refugio

Servidor en Node.js (Express) que entrega la interfaz y conecta la app con **Oracle** (PL/SQL) y **MongoDB** (perfil/tema/fotos).

## Requisitos

- Node.js 18 o superior
- Oracle con los scripts de `SQL_Oracle` ya ejecutados (`ejecutar_todo_EFT.sql`)
- MongoDB local (o URI accesible) con la base `refugio_nosql` cargada (importar `MongoDB/import/*.json` o ejecutar `MONGO_01_modelo_y_carga.js`)

## C?mo iniciarlo

1. Entrar a esta carpeta e instalar las dependencias:

   ```bash
   cd servidor
   npm install
   ```

2. Copiar `.env.example` como `.env` y completar credenciales:

   ```env
   ORACLE_USER=...
   ORACLE_PASSWORD=...
   ORACLE_CONNECT=localhost:1521/XEPDB1
   MONGO_URI=mongodb://localhost:27017
   MONGO_DB=refugio_nosql
   PORT=3000
   ```

3. Iniciar el servidor:

   ```bash
   npm start
   ```

4. Abrir **http://localhost:3000** en el navegador. La interfaz debe abrirse desde esta direcci?n (no con doble clic en `index.html`) para que pueda llamar a la API.

## Qu? hace el login integrado

Al iniciar sesi?n por correo:
- el servidor consulta **Oracle** (`usuario`) para validar identidad/estado;
- si el usuario est? ACTIVO, consulta **MongoDB** (`info_usuario`, `temas`, `fotos_usuario`, `fotos_animal`) con el mismo `_id = id_usuario`;
- la interfaz recibe ambos resultados y carga autom?ticamente perfil, tema y fotos.
- la traza muestra los comandos SQL y MongoDB ejecutados (evidencia de convivencia).

## API

| M?todo | Ruta | Qu? hace |
|---|---|---|
| GET | `/api/login?email=...` | Login integrado: Oracle + MongoDB (auto-carga perfil) |
| GET | `/api/perfil/:id` | Perfil MongoDB por `_id` (= `id_usuario` Oracle) |
| GET | `/api/animales/:id/record` | Ejecuta bloque RECORD (DBMS_OUTPUT) |
| GET | `/api/cuidados/varray` | Ejecuta bloque VARRAY (DBMS_OUTPUT) |
| GET | `/api/empleados/cursor` | Ejecuta cursor complejo (DBMS_OUTPUT) |
| GET | `/api/animales/:id/disponible` | Verifica disponibilidad (excepci?n de usuario) |
| GET | `/api/animales/:id/tarifa` | Llama `fn_tarifa_adopcion` |
| GET | `/api/refugio/resumen` | Llama `fn_resumen_refugio` |
| GET | `/api/alimentos` | Lista alimentos |
| POST | `/api/compras` | Registra compra con `pkg_compras` |
| POST | `/api/adopciones` | Registra adopci?n con `sp_registrar_adopcion` |
| POST | `/api/estados/actualizar` | Ejecuta `sp_actualizar_estados_sistema` |
