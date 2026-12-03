# Interfaz de demostración EFT

Aplicación **sencilla pero con flujo**, hecha con HTML/CSS/JavaScript puro y Bootstrap 5.3.8 instalado localmente. No necesita instalación, servidor ni internet: se abre `index.html` en el navegador.

El diseño está inspirado en `FerreteriaLosMaestros` (topbar oscura, navbar con logo y menú de sesión, hero con imagen, catálogo de tarjetas, alertas Bootstrap, tablas y footer corporativo), pero con **identidad propia**: verde bosque + ámbar, iconos de huella/pata y temática de refugio de animales. **No incluye carrito, pedidos ni lógica de ferretería.**

## Flujo que se demuestra

1. **Catálogo de perfiles**: seis tarjetas generadas desde `USUARIOS`/`PERFILES_INICIALES`, con filtro por `Todos`, `EMPLEADO` o `CLIENTE`. Al hacer clic en una tarjeta se carga su correo en el formulario y se inicia la consulta. El campo de correo manual sigue disponible.
2. **Oracle**: se consulta `USUARIO`. Oracle devuelve `id_usuario`, `tipo_usuario`, `rut_empleado` y **`estado`**. Si el usuario está INACTIVO, la interfaz bloquea el ingreso (el estado nunca se decide en MongoDB).
3. **MongoDB**: con ese número se hace `db.info_usuario.findOne({ _id: 4 })`. El `id_usuario` de Oracle **es** el `_id` del documento. Se muestran nombre, teléfono, dirección incrustada, `tema_id` y la aclaración de que aquí **no hay estado**.
4. **Tema y fotos**: `tema_id` se resuelve contra `temas._id` y las fotos se recuperan por `id_usuario` / `subido_por_id_usuario`. Al aplicar el tema cambian la paleta, la tipografía y los botones Bootstrap de toda la página.
5. **CRUD**: se puede actualizar el teléfono (`updateOne`), cambiar el tema (`updateOne`), crear una foto de prueba (`insertOne` con `_id: 99`) y eliminarla (`deleteOne`).

La sección **Traza de consultas** muestra, paso a paso, el SQL y los comandos mongosh equivalentes. La sección **Modelo documental** deja explícita la separación de responsabilidades entre ambos motores.

El menú **Acceso Usuarios** se implementa en JavaScript sin Bootstrap JS: muestra el usuario/rol, permite ver el perfil, cambiar al siguiente tema, reiniciar la demo y cerrar sesión.

## Pruebas rápidas

- `juan.perez@correo.cl` → ID **4**, tema "Alto contraste", 1 foto de perfil.
- `camila.soto@refugio.cl` → ID **1**, tema "Claro", 1 foto de perfil + 2 fotos de animales que subió.
- `diego.morales@refugio.cl` → ID **2**, tema "Oscuro".
- `maria.gonzalez@correo.cl` → ID **5**, estado **INACTIVO**: Oracle bloquea el flujo antes de tocar MongoDB.
- Correo inexistente → `NO_DATA_FOUND` desde Oracle.

## Archivos

| Archivo | Rol |
|---|---|
| `index.html` | Estructura: topbar, navbar, hero con `portada.webp` de fondo, tarjetas de responsabilidades, catálogo de perfiles, pasos 1–4, modelo, traza y footer. |
| `portada.webp` | Fondo del hero. Una copia en PNG (`Documentos/portada.png`) se usa en el informe y en la presentación. |
| `vendor/` | Bootstrap 5.3.8, Bootstrap Icons y sus fuentes, copiados localmente para funcionar sin internet. |
| `styles.css` | Tokens de color, clases tipo Ferretería y overrides para que `.btn-primary`, `.bg-primary` y `.text-primary` respondan al tema dinámico. |
| `datos.js` | Copia de `EFT/MongoDB/import/*.json` y de los datos de `SQL_USUARIO.sql`. |
| `app.js` | Simulación de consultas, CRUD, filtro, tarjetas clickeables, dropdown, alertas y traza. |

La interfaz es una **demostración local**: no se conecta directamente a los motores porque el objetivo es evidenciar el flujo y el código. En una versión real, `app.js` se reemplazaría por llamadas a una API que consultara Oracle y MongoDB; los comandos de la traza serían exactamente los mismos.
