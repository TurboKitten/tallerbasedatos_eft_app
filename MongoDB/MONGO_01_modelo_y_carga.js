// =====================================================
// EP3 - MONGODB: MODELO DE DATOS Y CARGA INICIAL
// Ejecutar: mongosh --file MONGO_01_modelo_y_carga.js
//
// Base de datos: refugio_nosql
// Colecciones:  temas, info_usuario, fotos_animal, fotos_usuario
//
// CAMBIOS DE ESTA VERSION:
//   - No hay ObjectId. Todos los _id son numeros simples.
//   - info_usuario._id ES el id_usuario de Oracle (un solo ID).
//     Ya no existe el campo id_usuario duplicado.
//   - info_usuario NO guarda estado: activo/estado vive solo
//     en Oracle (USUARIO.estado).
//   - temas._id = 1,2,3 y info_usuario.tema_id los referencia.
//
// Regla de convivencia:
//   Oracle = login y estado (email, password_hash, estado)
//   Mongo  = perfil (nombre, direccion, telefono, edad, tema, fotos)
// =====================================================

const dbRef = db.getSiblingDB('refugio_nosql');

// -----------------------------------------------------
// 0. Limpieza (solamente esta base de datos de demostracion)
// -----------------------------------------------------
dbRef.dropDatabase();

// -----------------------------------------------------
// 1. Creacion de colecciones
// -----------------------------------------------------
dbRef.createCollection('temas');
dbRef.createCollection('info_usuario');
dbRef.createCollection('fotos_animal');
dbRef.createCollection('fotos_usuario');

// -----------------------------------------------------
// 2. TEMAS
// Configuracion visual de una aplicacion futura.
// _id numerico, referenciado desde info_usuario.tema_id.
// -----------------------------------------------------
dbRef.temas.insertMany([
  {
    _id: 1,
    nombre: 'Claro',
    descripcion: 'Tema por defecto: fondo blanco y texto oscuro',
    tipografia: 'Arial',
    colores: {
      primario:   '#2E7D32',
      secundario: '#66BB6A',
      fondo:      '#FFFFFF',
      texto:      '#212121'
    },
    modo: 'CLARO',
    activo: true
  },
  {
    _id: 2,
    nombre: 'Oscuro',
    descripcion: 'Tema nocturno: fondo oscuro y texto claro',
    tipografia: 'Roboto',
    colores: {
      primario:   '#81C784',
      secundario: '#388E3C',
      fondo:      '#121212',
      texto:      '#E0E0E0'
    },
    modo: 'OSCURO',
    activo: true
  },
  {
    _id: 3,
    nombre: 'Alto contraste',
    descripcion: 'Tema accesible para baja vision',
    tipografia: 'Verdana',
    colores: {
      primario:   '#FFEB3B',
      secundario: '#000000',
      fondo:      '#000000',
      texto:      '#FFFFFF'
    },
    modo: 'OSCURO',
    activo: false
  }
]);

// -----------------------------------------------------
// 3. INFO_USUARIO
// Un documento por usuario de Oracle.
// _id = id_usuario de Oracle  --> un solo identificador.
// No se guarda email, password ni estado: eso sigue en Oracle.
// direccion esta EMBEBIDA; tema_id es una REFERENCIA numerica.
// -----------------------------------------------------
dbRef.info_usuario.insertMany([
  {
    _id: 1,
    nombre: 'Camila Soto',
    telefono: '912345678',
    edad: 31,
    direccion: {
      calle: 'Av. Libertador',
      numero: '123',
      comuna: 'Providencia',
      ciudad: 'Santiago',
      codigo_postal: '7500000'
    },
    tema_id: 1,
    fecha_creacion: ISODate('2026-11-01T10:00:00Z')
  },
  {
    _id: 2,
    nombre: 'Diego Morales',
    telefono: '923456789',
    edad: 28,
    direccion: {
      calle: 'Calle Central',
      numero: '45',
      comuna: 'Nunoa',
      ciudad: 'Santiago',
      codigo_postal: '7600000'
    },
    tema_id: 2,
    fecha_creacion: ISODate('2026-11-01T10:05:00Z')
  },
  {
    _id: 3,
    nombre: 'Valentina Rojas',
    telefono: '934567890',
    edad: 35,
    direccion: {
      calle: 'Av. Providencia',
      numero: '890',
      comuna: 'Providencia',
      ciudad: 'Santiago',
      codigo_postal: '7500000'
    },
    tema_id: 1,
    fecha_creacion: ISODate('2026-11-01T10:10:00Z')
  },
  {
    _id: 4,
    nombre: 'Juan Perez',
    telefono: '945678901',
    edad: 42,
    direccion: {
      calle: 'Calle Sur',
      numero: '12',
      comuna: 'San Miguel',
      ciudad: 'Santiago',
      codigo_postal: '7800000'
    },
    tema_id: 3,
    fecha_creacion: ISODate('2026-11-02T09:00:00Z')
  },
  {
    _id: 5,
    nombre: 'Maria Gonzalez',
    telefono: '956789012',
    edad: 26,
    direccion: {
      calle: 'Av. Ossa',
      numero: '77',
      comuna: 'La Florida',
      ciudad: 'Santiago',
      codigo_postal: '8200000'
    },
    tema_id: 1,
    fecha_creacion: ISODate('2026-11-02T09:30:00Z')
  },
  {
    _id: 6,
    nombre: 'Sebastian Perez',
    telefono: '967890123',
    edad: 39,
    direccion: {
      calle: 'Calle Norte',
      numero: '301',
      comuna: 'Recoleta',
      ciudad: 'Santiago',
      codigo_postal: '8400000'
    },
    tema_id: 2,
    fecha_creacion: ISODate('2026-11-03T11:00:00Z')
  }
]);

// -----------------------------------------------------
// 4. FOTOS_ANIMAL
// _id numerico identifica la FOTO (1..4).
// id_animal es la FK hacia Oracle (tabla animales), no un
// segundo ID del documento.
// -----------------------------------------------------
dbRef.fotos_animal.insertMany([
  {
    _id: 1,
    id_animal: 1,
    url: '/fotos/animales/firulais_ingreso.jpg',
    descripcion: 'Foto de ingreso de Firulais',
    tipo: 'INGRESO',
    fecha: ISODate('2026-08-15T12:00:00Z'),
    subido_por_id_usuario: 2
  },
  {
    _id: 2,
    id_animal: 1,
    url: '/fotos/animales/firulais_control.jpg',
    descripcion: 'Control veterinario general',
    tipo: 'CONTROL',
    fecha: ISODate('2026-10-08T12:00:00Z'),
    subido_por_id_usuario: 1
  },
  {
    _id: 3,
    id_animal: 2,
    url: '/fotos/animales/catrina_ingreso.jpg',
    descripcion: 'Foto de ingreso de Catrina',
    tipo: 'INGRESO',
    fecha: ISODate('2026-10-19T12:00:00Z'),
    subido_por_id_usuario: 1
  },
  {
    _id: 4,
    id_animal: 8,
    url: '/fotos/animales/rocky_adopcion.jpg',
    descripcion: 'Foto del dia de la adopcion',
    tipo: 'ADOPCION',
    fecha: ISODate('2026-11-05T12:00:00Z'),
    subido_por_id_usuario: 3
  }
]);

// -----------------------------------------------------
// 5. FOTOS_USUARIO
// _id numerico identifica la FOTO (1..4).
// id_usuario es la FK hacia Oracle, no un segundo ID.
// -----------------------------------------------------
dbRef.fotos_usuario.insertMany([
  {
    _id: 1,
    id_usuario: 1,
    url: '/fotos/usuarios/camila_perfil.jpg',
    descripcion: 'Foto de perfil',
    fecha: ISODate('2026-11-01T10:00:00Z')
  },
  {
    _id: 2,
    id_usuario: 2,
    url: '/fotos/usuarios/diego_perfil.jpg',
    descripcion: 'Foto de perfil',
    fecha: ISODate('2026-11-01T10:05:00Z')
  },
  {
    _id: 3,
    id_usuario: 4,
    url: '/fotos/usuarios/juan_perfil.jpg',
    descripcion: 'Foto de perfil de cliente',
    fecha: ISODate('2026-11-02T09:00:00Z')
  },
  {
    _id: 4,
    id_usuario: 6,
    url: '/fotos/usuarios/sebastian_perfil.jpg',
    descripcion: 'Foto de perfil',
    fecha: ISODate('2026-11-03T11:00:00Z')
  }
]);

// -----------------------------------------------------
// 6. INDICES
// _id ya tiene indice unico automatico: no hace falta
// crear uno sobre info_usuario._id.
// Solo indexamos las FK que vienen de Oracle.
// -----------------------------------------------------
dbRef.fotos_usuario.createIndex(
  { id_usuario: 1 }, { name: 'idx_fotos_usuario_id_usuario' }
);
dbRef.fotos_animal.createIndex(
  { id_animal: 1 }, { name: 'idx_fotos_animal_id_animal' }
);

// -----------------------------------------------------
// 7. Verificacion de la carga
// -----------------------------------------------------
print('=== CARGA COMPLETADA: refugio_nosql ===');
['temas', 'info_usuario', 'fotos_animal', 'fotos_usuario'].forEach(function (c) {
  print(c + ': ' + dbRef.getCollection(c).countDocuments({}) + ' documentos');
});
print('IDs usados: temas 1-3 | info_usuario 1-6 (mismo id_usuario de Oracle)');
print('fotos_animal 1-4 | fotos_usuario 1-4');
