// =====================================================
// EP3 - DEMOSTRACION DE CONVIVENCIA Oracle <-> MongoDB
// Ejecutar: mongosh --file MONGO_03_demo_conviviencia.js
//
// La demo es manual a proposito: primero se consulta
// Oracle, se COPIA el ID devuelto y se pega abajo.
// Ese mismo numero es el _id del documento en MongoDB.
// =====================================================

const dbRef = db.getSiblingDB('refugio_nosql');

// -----------------------------------------------------
// PASO 1 (en Oracle / SQL Developer):
//   SELECT id_usuario, email, tipo_usuario
//   FROM usuario
//   WHERE email = 'juan.perez@correo.cl';
//   Resultado esperado: id_usuario = 4
// -----------------------------------------------------

// PASO 2: pegar aqui el ID que devolvio Oracle
const idUsuarioDesdeSQL = 4;

print('======================================================');
print('ID recibido desde ORACLE: ' + idUsuarioDesdeSQL);
print('Ese numero es directamente el _id en MongoDB.');
print('======================================================');

// -----------------------------------------------------
// PASO 3: con ese ID se recupera el perfil en MongoDB
// -----------------------------------------------------
print('\n[3] Perfil en MongoDB: db.info_usuario.findOne({_id: ' + idUsuarioDesdeSQL + '})');
const perfil = dbRef.info_usuario.findOne({ _id: idUsuarioDesdeSQL });
printjson(perfil);

if (perfil === null) {
  print('!! No hay perfil en Mongo para ese ID (ID huerfano).');
} else {
  print('\n[3b] Direccion EMBEBIDA dentro del documento:');
  printjson(perfil.direccion);
  print('\n[3c] Ojo: el estado NO esta aqui. Esta en Oracle (USUARIO.estado).');

  // ---------------------------------------------------
  // PASO 4: resolver la referencia al tema visual
  // ---------------------------------------------------
  print('\n[4] Tema referenciado por tema_id = ' + perfil.tema_id + ':');
  printjson(dbRef.temas.findOne({ _id: perfil.tema_id }));
}

// -----------------------------------------------------
// PASO 5: fotos del usuario, usando la FK de Oracle
// -----------------------------------------------------
print('\n[5] Fotos del usuario: db.fotos_usuario.find({id_usuario: ' + idUsuarioDesdeSQL + '})');
dbRef.fotos_usuario.find({ id_usuario: idUsuarioDesdeSQL }).forEach(function (f) {
  printjson(f);
});

// -----------------------------------------------------
// PASO 6 (en Oracle / SQL Developer):
//   SELECT id_animal, nombre FROM animales WHERE id_animal = 2;
//   Resultado esperado: Catrina
// -----------------------------------------------------
const idAnimalDesdeSQL = 2;
print('\n[6] ID de animal recibido desde ORACLE: ' + idAnimalDesdeSQL);

print('\n[7] Fotos del animal en MongoDB:');
dbRef.fotos_animal.find({ id_animal: idAnimalDesdeSQL }).forEach(function (f) {
  printjson(f);
});

// -----------------------------------------------------
// EXTRA OPCIONAL: mismo resultado con una sola consulta
// ($lookup = equiparable a un JOIN, pero dentro de Mongo)
// -----------------------------------------------------
print('\n[EXTRA] Perfil + tema en una sola consulta con $lookup:');
printjson(dbRef.info_usuario.aggregate([
  { $match: { _id: idUsuarioDesdeSQL } },
  {
    $lookup: {
      from: 'temas',
      localField: 'tema_id',
      foreignField: '_id',
      as: 'tema'
    }
  },
  { $project: { nombre: 1, telefono: 1, direccion: 1, tema: 1, _id: 0 } }
]).toArray());

// -----------------------------------------------------
// CIERRE PARA LA PRESENTACION
// -----------------------------------------------------
print('\n======================================================');
print('CONCLUSION DE LA DEMO');
print('Oracle entrego el ID y valido el login y el estado;');
print('MongoDB devolvio el perfil, la direccion, el tema');
print('visual y las fotos usando ese mismo numero como _id.');
print('Ni el email, ni el password, ni el estado estan en Mongo.');
print('');
print('Desafio a mencionar: si se borra el usuario en Oracle,');
print('Mongo no se entera (no hay FK entre motores). Quedaria');
print('un documento huerfano. Mejora futura: sincronizacion');
print('por eventos / change streams.');
print('======================================================');
