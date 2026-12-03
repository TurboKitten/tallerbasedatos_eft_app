/* =====================================================
   EFT - DATOS DE LA DEMOSTRACION
   Copia de los archivos EFT/MongoDB/import/*.json y de
   SQL_USUARIO.sql. Se deja en JavaScript para que la
   interfaz funcione abriendo index.html, sin servidor.

   Regla importante:
   - USUARIOS = Oracle (email, tipo, estado).
   - PERFILES = MongoDB (nombre, direccion, telefono, tema_id).
   - El id_usuario de Oracle ES el _id del perfil en MongoDB.
   - El estado NO existe en los perfiles de MongoDB.
   ===================================================== */

const USUARIOS = [
  { id_usuario: 1, email: 'camila.soto@refugio.cl',     tipo_usuario: 'EMPLEADO', rut_empleado: 12345678, estado: 'ACTIVO' },
  { id_usuario: 2, email: 'diego.morales@refugio.cl',   tipo_usuario: 'EMPLEADO', rut_empleado: 23456789, estado: 'ACTIVO' },
  { id_usuario: 3, email: 'valentina.rojas@refugio.cl', tipo_usuario: 'EMPLEADO', rut_empleado: 34567890, estado: 'ACTIVO' },
  { id_usuario: 4, email: 'juan.perez@correo.cl',       tipo_usuario: 'CLIENTE',  rut_empleado: null,      estado: 'ACTIVO' },
  { id_usuario: 5, email: 'maria.gonzalez@correo.cl',   tipo_usuario: 'CLIENTE',  rut_empleado: null,      estado: 'INACTIVO' },
  { id_usuario: 6, email: 'sebastian.perez@refugio.cl', tipo_usuario: 'EMPLEADO', rut_empleado: 45678901, estado: 'ACTIVO' }
];

const PERFILES_INICIALES = [
  { _id: 1, nombre: 'Camila Soto',     telefono: '912345678', edad: 31,
    direccion: { calle: 'Av. Libertador', numero: '123', comuna: 'Providencia', ciudad: 'Santiago', codigo_postal: '7500000' },
    tema_id: 1, fecha_creacion: '2026-11-01T10:00:00Z' },
  { _id: 2, nombre: 'Diego Morales',   telefono: '923456789', edad: 28,
    direccion: { calle: 'Calle Central', numero: '45', comuna: 'Nunoa', ciudad: 'Santiago', codigo_postal: '7600000' },
    tema_id: 2, fecha_creacion: '2026-11-01T10:05:00Z' },
  { _id: 3, nombre: 'Valentina Rojas', telefono: '934567890', edad: 35,
    direccion: { calle: 'Av. Providencia', numero: '890', comuna: 'Providencia', ciudad: 'Santiago', codigo_postal: '7500000' },
    tema_id: 1, fecha_creacion: '2026-11-01T10:10:00Z' },
  { _id: 4, nombre: 'Juan Perez',      telefono: '945678901', edad: 42,
    direccion: { calle: 'Calle Sur', numero: '12', comuna: 'San Miguel', ciudad: 'Santiago', codigo_postal: '7800000' },
    tema_id: 3, fecha_creacion: '2026-11-02T09:00:00Z' },
  { _id: 5, nombre: 'Maria Gonzalez',  telefono: '956789012', edad: 26,
    direccion: { calle: 'Av. Ossa', numero: '77', comuna: 'La Florida', ciudad: 'Santiago', codigo_postal: '8200000' },
    tema_id: 1, fecha_creacion: '2026-11-02T09:30:00Z' },
  { _id: 6, nombre: 'Sebastian Perez', telefono: '967890123', edad: 39,
    direccion: { calle: 'Calle Norte', numero: '301', comuna: 'Recoleta', ciudad: 'Santiago', codigo_postal: '8400000' },
    tema_id: 2, fecha_creacion: '2026-11-03T11:00:00Z' }
];

const TEMAS = [
  { _id: 1, nombre: 'Claro', tipografia: 'Arial',
    colores: { primario: '#2E7D32', secundario: '#66BB6A', fondo: '#FFFFFF', texto: '#212121' }, modo: 'CLARO', activo: true },
  { _id: 2, nombre: 'Oscuro', tipografia: 'Roboto',
    colores: { primario: '#81C784', secundario: '#388E3C', fondo: '#121212', texto: '#E0E0E0' }, modo: 'OSCURO', activo: true },
  { _id: 3, nombre: 'Alto contraste', tipografia: 'Verdana',
    colores: { primario: '#FFEB3B', secundario: '#000000', fondo: '#000000', texto: '#FFFFFF' }, modo: 'OSCURO', activo: false }
];

const FOTOS_USUARIO = [
  { _id: 1, id_usuario: 1, url: '/fotos/usuarios/camila_perfil.jpg', descripcion: 'Foto de perfil',            fecha: '2026-11-01T10:00:00Z' },
  { _id: 2, id_usuario: 2, url: '/fotos/usuarios/diego_perfil.jpg',  descripcion: 'Foto de perfil',            fecha: '2026-11-01T10:05:00Z' },
  { _id: 3, id_usuario: 4, url: '/fotos/usuarios/juan_perfil.jpg',   descripcion: 'Foto de perfil de cliente', fecha: '2026-11-02T09:00:00Z' },
  { _id: 4, id_usuario: 6, url: '/fotos/usuarios/sebastian_perfil.jpg', descripcion: 'Foto de perfil',         fecha: '2026-11-03T11:00:00Z' }
];

const FOTOS_ANIMAL = [
  { _id: 1, id_animal: 1, url: '/fotos/animales/firulais_ingreso.jpg',  descripcion: 'Foto de ingreso de Firulais', tipo: 'INGRESO',  fecha: '2026-08-15T12:00:00Z', subido_por_id_usuario: 2 },
  { _id: 2, id_animal: 1, url: '/fotos/animales/firulais_control.jpg',  descripcion: 'Control veterinario general', tipo: 'CONTROL',  fecha: '2026-10-08T12:00:00Z', subido_por_id_usuario: 1 },
  { _id: 3, id_animal: 2, url: '/fotos/animales/catrina_ingreso.jpg',   descripcion: 'Foto de ingreso de Catrina',  tipo: 'INGRESO',  fecha: '2026-10-19T12:00:00Z', subido_por_id_usuario: 1 },
  { _id: 4, id_animal: 8, url: '/fotos/animales/rocky_adopcion.jpg',    descripcion: 'Foto del dia de la adopcion', tipo: 'ADOPCION', fecha: '2026-11-05T12:00:00Z', subido_por_id_usuario: 3 }
];

const ANIMALES_INICIALES = [
  { id_animal: 1, nombre: 'Firulais', especie: 'PERRO', raza: 'Mestizo', sexo: 'M', edad: 4, tamano: 'Mediano', estado: 'DISPONIBLE',
    descripcion: 'Cariñoso y activo. Le encanta salir a caminar y convivir con personas. Está vacunado y desparasitado.', foto: null },
  { id_animal: 2, nombre: 'Catrina', especie: 'GATO', raza: 'Mestiza', sexo: 'F', edad: 2, tamano: 'Pequeño', estado: 'DISPONIBLE',
    descripcion: 'Tranquila, curiosa y muy sociable. Ideal para departamento y familias que buscan una compañera calma.', foto: null },
  { id_animal: 3, nombre: 'Luna', especie: 'PERRO', raza: 'Labrador mestiza', sexo: 'F', edad: 1, tamano: 'Grande', estado: 'DISPONIBLE',
    descripcion: 'Cachorra juguetona con mucha energía. Necesita una familia activa y espacio para correr.', foto: null },
  { id_animal: 4, nombre: 'Milo', especie: 'GATO', raza: 'Atigrado', sexo: 'M', edad: 3, tamano: 'Pequeño', estado: 'EN_TRATAMIENTO',
    descripcion: 'Dulce y observador. Actualmente termina un tratamiento veterinario y pronto estará disponible para adopción.', foto: null },
  { id_animal: 5, nombre: 'Nala', especie: 'PERRO', raza: 'Beagle mestiza', sexo: 'F', edad: 5, tamano: 'Mediano', estado: 'DISPONIBLE',
    descripcion: 'Muy obediente y buena con niños. Busca un hogar tranquilo donde recibir cariño y paseos diarios.', foto: null },
  { id_animal: 8, nombre: 'Rocky', especie: 'PERRO', raza: 'Mestizo', sexo: 'M', edad: 6, tamano: 'Grande', estado: 'ADOPTADO',
    descripcion: 'Rocky encontró familia. Su proceso de adopción fue registrado y hoy vive en un hogar definitivo.', foto: null }
];

const ADOPCIONES_INICIALES = [
  { id_adopcion: 100, id_animal: 8, nombre_animal: 'Rocky', id_usuario: 3, nombre_adoptante: 'Valentina Rojas', fecha: '2026-11-05T12:00:00Z', estado: 'REGISTRADA' }
];
