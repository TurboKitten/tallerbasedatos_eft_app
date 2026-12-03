# Guía EP3 usando MongoDB Compass

Sí, **Compass sirve perfectamente**. Incluye un *mongosh* embebido (panel `>_` abajo) y permite hacer todo por interfaz gráfica. Conviene mezclar ambas cosas: la GUI para que se vea en pantalla y el panel de comandos para dejar evidencia de código.

**Versión actual:** todos los `_id` son **números simples** (no `ObjectId`). `info_usuario` usa el mismo número que `id_usuario` de Oracle como `_id`, y **no guarda estado**: `activo`/`estado` vive solo en `Oracle.USUARIO`.

## 1. Conexión

1. Abrir Compass → **New Connection**.
2. URI: `mongodb://localhost:27017` → **Connect**.
3. Crear la base `refugio_nosql` (botón **+ / Create Database** a la izquierda). Si no aparece ese botón, crea primero una colección y Compass crea la base automáticamente.
4. Crear las 4 colecciones: `temas`, `info_usuario`, `fotos_animal`, `fotos_usuario`.

## 2. Cargar los datos (lo más fácil)

Para cada colección:

1. Entrar a la colección → botón **Import Data**.
2. Elegir el archivo correspondiente de `EP3/import/`:

| Colección | Archivo | `_id` |
|---|---|---|
| `temas` | `import/temas.json` | 1, 2, 3 |
| `info_usuario` | `import/info_usuario.json` | 1 a 6 = `id_usuario` de Oracle |
| `fotos_animal` | `import/fotos_animal.json` | 1 a 4 |
| `fotos_usuario` | `import/fotos_usuario.json` | 1 a 4 |

3. Formato: **JSON array** → **Import**.

Los archivos usan *Extended JSON* solo para las fechas (`{"$date": ...}`). Los IDs ya son números, así que no hay `$oid` que convertir. `info_usuario.tema_id` es el número del `_id` de `temas`.

## 3. Alternativa: usar los scripts `.js`

Compass **no ejecuta** `mongosh --file archivo.js`, pero sí:

- **Opción A (recomendada):** abrir el panel `>_` y pegar el contenido del archivo completo.
- **Opción B:** probar `load('C:/Users/diego/.../EP3/MONGO_01_modelo_y_carga.js')` en ese mismo panel (ruta absoluta, con `/`). Si no funciona, volver a la Opción A.

Dentro de los scripts se usa `db.getSiblingDB('refugio_nosql')`, así que funcionan aunque Compass esté conectado a otra base. La salida de `print()` / `printjson()` aparece en ese panel.

**Orden:** `MONGO_01_modelo_y_carga.js` → `MONGO_02_crud.js` → `MONGO_03_demo_conviviencia.js`.
Si ya importaste los JSON, **no ejecutes el 01** (ese script borra la base con `dropDatabase()`).

## 4. CRUD desde la interfaz (ideal para la demo)

### Create
Botón **Add Data → Insert Document**. Ejemplos listos para pegar:

```js
// info_usuario: _id = id_usuario de Oracle, SIN campo activo
{ _id: 999, nombre: "Perfil de prueba", telefono: "000000000", edad: 20,
  direccion: { calle: "Calle Test", numero: "1", comuna: "Prueba", ciudad: "Santiago", codigo_postal: "0000000" },
  tema_id: 1, fecha_creacion: new Date() }
```

```js
// temas
{ _id: 99, nombre: "Prueba", descripcion: "Tema creado solo para la demo",
  tipografia: "Courier New",
  colores: { primario: "#000000", secundario: "#FFFFFF", fondo: "#EEEEEE", texto: "#000000" },
  modo: "CLARO", activo: false }
```

```js
// fotos_animal
{ _id: 99, id_animal: 2, url: "/fotos/animales/catrina_prueba.jpg",
  descripcion: "Foto de prueba", tipo: "CONTROL", fecha: new Date(), subido_por_id_usuario: 2 }
```

```js
// fotos_usuario
{ _id: 99, id_usuario: 999, url: "/fotos/usuarios/prueba.jpg",
  descripcion: "Foto de prueba", fecha: new Date() }
```

### Read
Barra de filtros de la colección:

```
{ _id: 4 }
{ id_animal: 2 }
{ modo: "OSCURO" }
```

### Update
Al pasar el mouse sobre un documento aparecen los iconos de lápiz/papelera. O en el panel `>_`:

```js
db.info_usuario.updateOne({ _id: 2 }, { $set: { telefono: "999999999" } })
db.temas.updateOne({ _id: 99 }, { $set: { descripcion: "Modificado en la demo" } })
db.fotos_animal.updateOne({ _id: 99 }, { $set: { descripcion: "Modificada en la demo" } })
```

Recordar restaurar el teléfono de Diego a `"923456789"` al terminar.

### Delete
Icono de papelera sobre el documento, o:

```js
db.info_usuario.deleteOne({ _id: 999 })
db.temas.deleteOne({ _id: 99 })
db.fotos_animal.deleteOne({ _id: 99 })
db.fotos_usuario.deleteOne({ _id: 99 })
```

## 5. Índices (una línea, opcional)

`_id` **ya tiene índice único automático**, así que no hay que crear nada en `info_usuario`.

Solo en las colecciones de fotos, pestaña **Indexes** → **Create Index**:

| Colección | Field | Type | Name |
|---|---|---|---|
| `fotos_usuario` | `id_usuario` | `1` | `idx_fotos_usuario_id_usuario` |
| `fotos_animal` | `id_animal` | `1` | `idx_fotos_animal_id_animal` |

## 6. Cómo hacer la demostración de convivencia

1. En **SQL Developer**: `SELECT id_usuario, email FROM usuario WHERE email = 'juan.perez@correo.cl';` → da **4**.
2. En **Compass**, filtro de `info_usuario`: `{ _id: 4 }` → aparece Juan Perez con su dirección y su `tema_id`.
3. En `fotos_usuario`, filtro `{ id_usuario: 4 }` → sus fotos.
4. En `temas`, filtro `{ _id: 3 }` → el tema "Alto contraste".
5. En SQL: `SELECT id_animal, nombre FROM animales WHERE id_animal = 2;` → Catrina.
6. En `fotos_animal`, filtro `{ id_animal: 2 }` → sus fotos.

El estado del usuario se consulta en Oracle (`SELECT estado FROM usuario WHERE id_usuario = 4`), no en Compass: eso es justo lo que se quiere demostrar.

Captura recomendada para la rúbrica: **barra de filtro + documento a la izquierda y panel `>_` con el comando y su resultado abajo**. Así se ve código y resultado en la misma imagen.

## 7. Diferencias respecto a los scripts

| Acción | mongosh | Compass |
|---|---|---|
| Ejecutar archivo | `mongosh --file archivo.js` | Pegar contenido en `>_` o `load(ruta absoluta)` |
| Ver resultados | `printjson()` en terminal | Documentos en la grilla + salida en `>_` |
| Insertar | `insertOne()` | Add Data → Insert Document |
| Editar/borrar | `updateOne()` / `deleteOne()` | Iconos lápiz/papelera |
| Ver el modelo | — | pestaña **Schema** |
