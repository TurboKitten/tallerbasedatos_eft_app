# Servidor de la app del refugio

Servidor en Node.js (Express) que entrega la interfaz y ejecuta los bloques PL/SQL en Oracle.

## Requisitos

- Node.js 18 o superior
- Oracle con los scripts de `SQL_Oracle` ya ejecutados (`ejecutar_todo_EFT.sql`)

## Cómo iniciarlo

1. Entrar a esta carpeta e instalar las dependencias:

   ```
   cd servidor
   npm install
   ```

2. Copiar `.env.example` como `.env` y completar el usuario, la contraseña y la conexión de Oracle (los mismos de SQL Developer).

3. Iniciar el servidor:

   ```
   npm start
   ```

4. Abrir **http://localhost:3000** en el navegador. La interfaz debe abrirse desde esta dirección, no con doble clic en `index.html`, para que pueda llamar a la API.

## API

| Método | Ruta | Qué hace |
|---|---|---|
| GET | `/api/animales/:id/record` | Ejecuta el bloque de `RECORD EFT.sql` con el ID indicado y devuelve las líneas de `DBMS_OUTPUT` |
| GET | `/api/cuidados/varray` | Ejecuta el bloque de `VARRAY EFT.sql` y devuelve las líneas de `DBMS_OUTPUT` |
