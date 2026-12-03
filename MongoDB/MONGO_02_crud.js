// =====================================================
// EFT - MONGODB: OPERACIONES CRUD
// Ejecutar: mongosh --file MONGO_02_crud.js
// (despues de MONGO_01_modelo_y_carga.js)
//
// Todos los _id son numeros simples.
// info_usuario no tiene campo activo: el estado esta en Oracle.
// Los documentos de prueba usan _id = 99 y se borran al final
// para poder re-ejecutar el script las veces que se quiera.
// =====================================================

const dbRef = db.getSiblingDB('refugio_nosql');

// =====================================================
// 1. INFO_USUARIO
// =====================================================
print('\n========== INFO_USUARIO ==========');

// CREATE -- perfil de prueba (_id 999 no existe en Oracle)
print('\n[C] insertOne: perfil de prueba _id = 999');
printjson(dbRef.info_usuario.insertOne({
  _id: 999,
  nombre: 'Perfil de prueba',
  telefono: '000000000',
  edad: 20,
  direccion: {
    calle: 'Calle Test', numero: '1',
    comuna: 'Prueba', ciudad: 'Santiago', codigo_postal: '0000000'
  },
  tema_id: 1,
  fecha_creacion: new Date()
}));

// READ -- el _id es el mismo numero que devuelve Oracle
print('\n[R] findOne({ _id: 2 })');
printjson(dbRef.info_usuario.findOne({ _id: 2 }));

// UPDATE -- el telefono NO existe en Oracle: se cambia solo en Mongo
print('\n[U] updateOne: cambiar telefono del usuario 2');
printjson(dbRef.info_usuario.updateOne(
  { _id: 2 },
  { $set: { telefono: '999999999' } }
));
printjson(dbRef.info_usuario.findOne({ _id: 2 }));

// Restauro el valor para que la demo sea repetible
dbRef.info_usuario.updateOne(
  { _id: 2 },
  { $set: { telefono: '923456789' } }
);

// DELETE -- borro el perfil de prueba
print('\n[D] deleteOne: borrar perfil de prueba _id = 999');
printjson(dbRef.info_usuario.deleteOne({ _id: 999 }));
print('Quedan ' + dbRef.info_usuario.countDocuments({}) + ' perfiles');

// =====================================================
// 2. TEMAS
// =====================================================
print('\n========== TEMAS ==========');

// CREATE
print('\n[C] insertOne: tema de prueba _id = 99');
printjson(dbRef.temas.insertOne({
  _id: 99,
  nombre: 'Prueba',
  descripcion: 'Tema creado solo para la demo',
  tipografia: 'Courier New',
  colores: { primario: '#000000', secundario: '#FFFFFF', fondo: '#EEEEEE', texto: '#000000' },
  modo: 'CLARO',
  activo: false
}));

// READ
print('\n[R] find({ modo: "OSCURO" })');
dbRef.temas.find({ modo: 'OSCURO' }).forEach(function (t) { printjson(t); });

// UPDATE
print('\n[U] updateOne: descripcion del tema de prueba');
printjson(dbRef.temas.updateOne(
  { _id: 99 },
  { $set: { descripcion: 'Tema modificado en la demo CRUD' } }
));
printjson(dbRef.temas.findOne({ _id: 99 }));

// DELETE
print('\n[D] deleteOne: borrar tema de prueba');
printjson(dbRef.temas.deleteOne({ _id: 99 }));
print('Quedan ' + dbRef.temas.countDocuments({}) + ' temas');

// =====================================================
// 3. FOTOS_ANIMAL
// =====================================================
print('\n========== FOTOS_ANIMAL ==========');

// CREATE
print('\n[C] insertOne: foto de prueba _id = 99 del animal 2');
printjson(dbRef.fotos_animal.insertOne({
  _id: 99,
  id_animal: 2,
  url: '/fotos/animales/catrina_prueba.jpg',
  descripcion: 'Foto de prueba',
  tipo: 'CONTROL',
  fecha: new Date(),
  subido_por_id_usuario: 2
}));

// READ -- id_animal viene de: SELECT id_animal FROM animales ...
print('\n[R] find({ id_animal: 2 })');
dbRef.fotos_animal.find({ id_animal: 2 }).forEach(function (f) { printjson(f); });

// UPDATE
print('\n[U] updateOne: descripcion de la foto de prueba');
printjson(dbRef.fotos_animal.updateOne(
  { _id: 99 },
  { $set: { descripcion: 'Foto modificada en la demo CRUD' } }
));
printjson(dbRef.fotos_animal.findOne({ _id: 99 }));

// DELETE
print('\n[D] deleteOne: borrar foto de prueba');
printjson(dbRef.fotos_animal.deleteOne({ _id: 99 }));
print('Quedan ' + dbRef.fotos_animal.countDocuments({}) + ' fotos de animales');

// =====================================================
// 4. FOTOS_USUARIO
// =====================================================
print('\n========== FOTOS_USUARIO ==========');

// CREATE
print('\n[C] insertOne: foto de prueba _id = 99');
printjson(dbRef.fotos_usuario.insertOne({
  _id: 99,
  id_usuario: 999,
  url: '/fotos/usuarios/prueba.jpg',
  descripcion: 'Foto de prueba',
  fecha: new Date()
}));

// READ -- se busca por la FK que vino de Oracle
print('\n[R] find({ id_usuario: 2 })');
dbRef.fotos_usuario.find({ id_usuario: 2 }).forEach(function (f) { printjson(f); });

// UPDATE
print('\n[U] updateOne: descripcion de la foto de prueba');
printjson(dbRef.fotos_usuario.updateOne(
  { _id: 99 },
  { $set: { descripcion: 'Foto modificada en la demo CRUD' } }
));
printjson(dbRef.fotos_usuario.findOne({ _id: 99 }));

// DELETE
print('\n[D] deleteOne: borrar foto de prueba');
printjson(dbRef.fotos_usuario.deleteOne({ _id: 99 }));
print('Quedan ' + dbRef.fotos_usuario.countDocuments({}) + ' fotos de usuarios');

// =====================================================
// RESUMEN
// =====================================================
print('\n=== CRUD COMPLETADO ===');
print('Colecciones: temas, info_usuario, fotos_animal, fotos_usuario');
print('Cada una tuvo insertOne / find / updateOne / deleteOne.');
print('info_usuario no guarda estado: ese dato vive en Oracle.');
