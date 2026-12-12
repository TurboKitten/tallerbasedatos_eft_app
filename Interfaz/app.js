/* =====================================================
   EFT - LOGICA DE LA INTERFAZ
   Flujo: Oracle (login + estado) -> id_usuario -> MongoDB
          (_id, tema, fotos) -> CRUD en MongoDB.
   Adopciones: solo CLIENTE ACTIVO puede adoptar un animal
   DISPONIBLE; la adopción se registra en la traza como
   procedimiento Oracle y documento MongoDB simulado.

   La interfaz simula las consultas con los mismos datos
   de import/. La traza muestra el comando equivalente.
   ===================================================== */

let perfiles = clonar(PERFILES_INICIALES);
let fotosUsuarios = clonar(FOTOS_USUARIO);
let animales = clonar(ANIMALES_INICIALES);
let adopciones = clonar(ADOPCIONES_INICIALES);
let sesion = null;
let perfilActual = null;
let temaActual = null;
let fotosUsuarioActual = [];
let fotosAnimalActual = [];
let traza = [];
let modoIntegrado = false; // true cuando se usó API real /api/login

function clonar(x) { return JSON.parse(JSON.stringify(x)); }

function esc(s) {
  return String(s).replace(/[&<>"']/g, function (c) {
    return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
  });
}

function $(id) { return document.getElementById(id); }

function rgbDeHex(hex) {
  let h = String(hex).replace('#', '');
  if (h.length === 3) h = h.split('').map(function (c) { return c + c; }).join('');
  const n = parseInt(h, 16);
  return [(n >> 16) & 255, (n >> 8) & 255, n & 255].join(',');
}

function scrollA(id) {
  const el = $(id);
  if (el && typeof el.scrollIntoView === 'function') {
    el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }
}

function log(cmd, resultado) {
  traza.push('> ' + cmd + '\n' + resultado);
  $('consola').textContent = traza.join('\n\n');
}

function panel(contenido) {
  return '<div class="resultado">' + contenido + '</div>';
}

function tabla(cabeceras, filas) {
  return '<div class="table-responsive"><table class="table table-sm table-custom mb-0">' +
    '<thead><tr>' + cabeceras.map(function (h) { return '<th scope="col">' + esc(h) + '</th>'; }).join('') + '</tr></thead>' +
    '<tbody>' + filas.map(function (f) {
      return '<tr>' + f.map(function (c) { return '<td>' + c + '</td>'; }).join('') + '</tr>';
    }).join('') + '</tbody></table></div>';
}

function mostrarAlerta(tipo, texto) {
  const cont = $('alerta');
  cont.innerHTML = '<div class="alert alert-' + tipo + ' alert-dismissible fade show shadow-sm" role="alert">' +
    esc(texto) + '<button type="button" class="btn-close" aria-label="Cerrar"></button></div>';
}

/* ---------- Tema dinamico ---------- */
function aplicarTemaObj(t) {
  if (!t) return;

  const oscuro = t.modo === 'OSCURO';
  const contraste = t._id === 3;
  const acento = contraste ? '#FFEB3B' : '#FFB300';
  const primarioOscuro = contraste ? '#F1C40F' : '#1B5E20';
  const r = document.documentElement.style;

  r.setProperty('--primario', t.colores.primario);
  r.setProperty('--secundario', acento);
  r.setProperty('--fondo', t.colores.fondo);
  r.setProperty('--texto', t.colores.texto);
  r.setProperty('--font', t.tipografia + ', sans-serif');

  r.setProperty('--color-primario', t.colores.primario);
  r.setProperty('--color-primario-oscuro', primarioOscuro);
  r.setProperty('--color-secundario', acento);
  r.setProperty('--color-oscuro', contraste ? '#000000' : oscuro ? '#0F1712' : '#1B2620');
  r.setProperty('--color-fondo', t.colores.fondo);
  r.setProperty('--color-texto', t.colores.texto);
  r.setProperty('--color-sobre-primario', contraste ? '#000000' : '#FFFFFF');
  r.setProperty('--bs-primary', t.colores.primario);
  r.setProperty('--bs-primary-rgb', rgbDeHex(t.colores.primario));
  r.setProperty('--bs-secondary', acento);
  r.setProperty('--bs-secondary-rgb', rgbDeHex(acento));

  document.body.classList.remove('tema-claro', 'tema-oscuro', 'tema-alto-contraste');
  document.body.classList.add(contraste ? 'tema-alto-contraste' : oscuro ? 'tema-oscuro' : 'tema-claro');
}

function aplicarTema(idTema) {
  const t = (temaActual && Number(temaActual._id) === Number(idTema))
    ? temaActual
    : TEMAS.find(function (x) { return x._id === Number(idTema); });
  aplicarTemaObj(t);
}

/* ---------- Sesion UI ---------- */
function actualizarSesionUI() {
  $('top-oracle').textContent = sesion
    ? 'id_usuario ' + sesion.id_usuario + ' · ' + sesion.estado
    : 'sin sesión';

  $('btnSesion').innerHTML = sesion
    ? '<i class="bi bi-person-badge me-1"></i> ' + esc(sesion.tipo_usuario) + ' · ' + sesion.id_usuario
    : '<i class="bi bi-person-lock me-1"></i> Acceso Usuarios';

  $('menuNombre').textContent = sesion
    ? (perfilActual ? perfilActual.nombre : sesion.email)
    : 'Sin sesión';
  $('menuRol').textContent = sesion
    ? sesion.tipo_usuario + ' · id_usuario ' + sesion.id_usuario
    : 'Inicia sesión para ver tus datos';

  $('menuPerfil').disabled = !sesion;
  $('menuTema').disabled = !perfilActual;
  $('menuCerrar').disabled = !sesion;
}

function desbloquear(paso) {
  if (paso >= 2) $('btn-perfil').disabled = false;
  if (paso >= 3) $('btn-extras').disabled = false;
  if (paso >= 4) {
    ['btn-telefono', 'btn-tema', 'btn-agregar-foto'].forEach(function (id) { $(id).disabled = false; });
  }
}

/* ---------- Animales / adopciones ---------- */
function estadoAnimalBadge(estado) {
  if (estado === 'DISPONIBLE') return 'bg-success';
  if (estado === 'ADOPTADO') return 'bg-secondary';
  if (estado === 'EN_TRATAMIENTO') return 'bg-warning text-dark';
  return 'bg-light text-dark';
}

function iconoAnimal(especie) {
  return especie === 'GATO' ? 'bi-github' : 'bi-hearts'; // fallback visual; replaced below by better icons
}

function iconoEspecie(especie) {
  if (especie === 'GATO') return 'bi-emoji-heart-eyes';
  return 'bi-heart-fill';
}

function puedeAdoptar() {
  return sesion && sesion.estado === 'ACTIVO' && sesion.tipo_usuario === 'CLIENTE';
}

function renderAnimales() {
  const filtro = $('filtroEstadoAnimal') ? $('filtroEstadoAnimal').value : 'todos';
  const visibles = animales.filter(function (a) {
    return filtro === 'todos' || a.estado === filtro;
  });
  const lista = $('listaAnimales');

  if (!visibles.length) {
    lista.innerHTML = '<div class="col-12"><div class="alert alert-light border mb-0">No hay animales para este filtro.</div></div>';
    return;
  }

  lista.innerHTML = visibles.map(function (a) {
    const disponible = a.estado === 'DISPONIBLE';
    const clienteActivo = puedeAdoptar();
    const puede = disponible && clienteActivo;
    let motivo = '';
    if (!disponible) motivo = a.estado === 'ADOPTADO' ? 'Ya adoptado' : 'No disponible por ahora';
    else if (!sesion) motivo = 'Inicia sesión para adoptar';
    else if (sesion.estado !== 'ACTIVO') motivo = 'Usuario inactivo';
    else if (sesion.tipo_usuario !== 'CLIENTE') motivo = 'Solo clientes pueden adoptar';

    const adoptante = adopciones.find(function (ad) { return ad.id_animal === a.id_animal; });
    const icono = a.especie === 'GATO' ? 'bi-heart-pulse' : 'bi-house-heart';

    return '<div class="col-12 col-sm-6 col-lg-4">' +
      '<article class="card animal-card h-100">' +
        '<div class="card-img-top animal-cover d-flex align-items-center justify-content-center">' +
          '<i class="bi ' + icono + '" aria-hidden="true"></i>' +
          '<span class="animal-especie">' + esc(a.especie) + '</span>' +
        '</div>' +
        '<div class="card-body d-flex flex-column">' +
          '<div class="d-flex justify-content-between align-items-start gap-2 mb-1">' +
            '<div><span class="perfil-id">#' + a.id_animal + '</span><h5 class="card-title h6 mb-0">' + esc(a.nombre) + '</h5></div>' +
            '<span class="badge ' + estadoAnimalBadge(a.estado) + '">' + esc(a.estado) + '</span>' +
          '</div>' +
          '<p class="small text-muted mb-2">' + esc(a.raza) + ' · ' + esc(a.sexo === 'M' ? 'Macho' : 'Hembra') + ' · ' + a.edad + ' año(s) · ' + esc(a.tamano) + '</p>' +
          '<p class="small mb-3">' + esc(a.descripcion) + '</p>' +
          (adoptante ? '<p class="small text-muted mb-3"><i class="bi bi-check2-circle me-1"></i>Adoptado por ' + esc(adoptante.nombre_adoptante) + '</p>' : '') +
          '<div class="mt-auto d-grid gap-2">' +
            '<button type="button" class="btn ' + (puede ? 'btn-acento' : 'btn-outline-secondary') + ' fw-bold btn-adoptar" data-animal="' + a.id_animal + '" ' + (puede ? '' : 'disabled') + '>' +
              '<i class="bi ' + (disponible ? 'bi-heart-fill' : 'bi-lock-fill') + ' me-1"></i>' +
              (disponible ? 'Adoptar' : 'No disponible') +
            '</button>' +
            (!puede ? '<small class="text-muted text-center">' + esc(motivo) + '</small>' : '<small class="text-muted text-center">Disponible para adopción responsable</small>') +
          '</div>' +
        '</div>' +
      '</article></div>';
  }).join('');
}

function adoptarAnimal(idAnimal) {
  const animal = animales.find(function (a) { return a.id_animal === Number(idAnimal); });
  if (!animal) return;

  if (!sesion) {
    mostrarAlerta('warning', 'Debes iniciar sesión en Oracle antes de adoptar.');
    scrollA('paso1');
    return;
  }
  if (sesion.estado !== 'ACTIVO') {
    mostrarAlerta('danger', 'Un usuario INACTIVO no puede adoptar. El acceso lo controla Oracle.');
    return;
  }
  if (sesion.tipo_usuario !== 'CLIENTE') {
    mostrarAlerta('warning', 'Solo los usuarios con rol CLIENTE pueden adoptar animales.');
    return;
  }
  if (animal.estado !== 'DISPONIBLE') {
    mostrarAlerta('warning', animal.nombre + ' no está disponible para adopción.');
    return;
  }

  const perfil = perfiles.find(function (p) { return p._id === sesion.id_usuario; });
  const nombreAdoptante = perfil ? perfil.nombre : sesion.email;
  const telefono = perfil ? perfil.telefono : '000000000';
  const idAdopcion = adopciones.reduce(function (max, a) { return Math.max(max, a.id_adopcion); }, 100) + 1;
  const fecha = new Date().toISOString();

  const cmdOracle = "BEGIN\n  sp_registrar_adopcion(\n    p_id_animal          => " + animal.id_animal + ",\n    p_nombre_adoptante   => '" + nombreAdoptante.replace(/'/g, "''") + "',\n    p_telefono_adoptante => '" + telefono + "',\n    p_id_adopcion        => :id_out\n  );\nEND;\n/";
  log(cmdOracle, 'ID_ADOPCION_OUT: ' + idAdopcion + ' | ANIMAL: ' + animal.nombre + ' | ESTADO -> ADOPTADO');

  const doc = {
    _id: idAdopcion,
    id_adopcion: idAdopcion,
    id_animal: animal.id_animal,
    nombre_animal: animal.nombre,
    id_usuario: sesion.id_usuario,
    nombre_adoptante: nombreAdoptante,
    fecha: fecha,
    estado: 'REGISTRADA'
  };
  log('db.adopciones.insertOne(' + JSON.stringify(doc, null, 2) + ')', '{ acknowledged: true, insertedId: ' + idAdopcion + ' }');

  animal.estado = 'ADOPTADO';
  adopciones.push(doc);

  $('resultado4').innerHTML = panel(
    '<span class="ok">Adopción registrada.</span> ' + esc(animal.nombre) + ' fue adoptado por ' + esc(nombreAdoptante) + '.' +
    tabla(['id_adopcion', 'id_animal', 'animal', 'id_usuario', 'adoptante', 'fecha', 'estado'], [[
      idAdopcion, animal.id_animal, esc(animal.nombre), sesion.id_usuario, esc(nombreAdoptante), esc(fecha), 'REGISTRADA'
    ]])
  );

  renderAnimales();
  mostrarAlerta('success', '¡Adopción registrada! ' + animal.nombre + ' ahora tiene un hogar. Revisa la traza para ver el registro en Oracle/MongoDB.');
}

/* ---------- PASO 1: Oracle + carga autom?tica MongoDB ---------- */
async function iniciarSesion(email, desdeTarjeta) {
  email = String(email || '').trim().toLowerCase();

  if (!email) {
    $('resultado1').innerHTML = panel('<span class="error">Ingresa un correo.</span>');
    mostrarAlerta('warning', 'Ingresa un correo para consultar Oracle.');
    return;
  }

  $('btn-login').disabled = true;
  $('resultado1').innerHTML = panel('<span class="muted">Consultando Oracle y MongoDB...</span>');

  // Intento real (servidor -> Oracle + MongoDB). Si falla, fallback local.
  try {
    const res = await fetch('/api/login?email=' + encodeURIComponent(email));
    const data = await res.json();

    if (!data.ok) {
      const cmd = (data.trace && data.trace.oracle && data.trace.oracle.cmd) || ("SELECT id_usuario, email, tipo_usuario, estado\nFROM usuario\nWHERE email = '" + email + "';");
      log(cmd, (data.trace && data.trace.oracle && data.trace.oracle.result) || ('ERROR: ' + data.error));
      sesion = null;
      perfilActual = null;
      temaActual = null;
      fotosUsuarioActual = [];
      fotosAnimalActual = [];
      modoIntegrado = true;
      $('resultado1').innerHTML = panel('<span class="error">' + esc(data.error || 'No se pudo iniciar sesi?n.') + '</span>');
      actualizarSesionUI();
      renderAnimales();
      mostrarAlerta('warning', data.error || 'No se pudo iniciar sesi?n.');
      return;
    }

    modoIntegrado = true;
    if (data.trace && data.trace.oracle) log(data.trace.oracle.cmd, data.trace.oracle.result);

    const u = data.oracle;
    if (u.estado !== 'ACTIVO') {
      sesion = null;
      perfilActual = null;
      temaActual = null;
      fotosUsuarioActual = [];
      fotosAnimalActual = [];
      $('resultado1').innerHTML = panel(
        '<span class="error">Usuario INACTIVO.</span> Oracle bloquea el ingreso. ' +
        'MongoDB nunca decide esto: no guarda el campo estado.' +
        tabla(['id_usuario', 'email', 'tipo', 'estado'], [[
          u.id_usuario, esc(u.email), u.tipo_usuario, '<strong>' + esc(u.estado) + '</strong>'
        ]])
      );
      actualizarSesionUI();
      renderAnimales();
      mostrarAlerta('danger', 'Oracle bloque? el acceso: usuario INACTIVO.');
      return;
    }

    sesion = u;
    perfilActual = null;
    temaActual = null;
    fotosUsuarioActual = [];
    fotosAnimalActual = [];

    $('resultado1').innerHTML = panel(
      '<span class="ok">Oracle valid? el acceso.</span>' +
      tabla(['id_usuario', 'email', 'tipo_usuario', 'rut_empleado', 'estado'], [[
        u.id_usuario, esc(u.email), u.tipo_usuario,
        u.rut_empleado === null ? 'NULL (cliente)' : u.rut_empleado,
        '<strong>' + esc(u.estado) + '</strong>'
      ]]) +
      '<p class="small text-muted mt-2 mb-0">' + (u.tipo_usuario === 'CLIENTE'
        ? 'Puedes adoptar animales disponibles en la grilla.'
        : 'Tu rol es EMPLEADO: puedes revisar la integraci?n, pero la adopci?n est? reservada para clientes.') + '</p>'
    );
    desbloquear(2);
    actualizarSesionUI();
    renderAnimales();

    // Carga autom?tica de MongoDB (perfil + tema + fotos) usando el mismo id_usuario
    if (data.mongoError) {
      if (data.trace && data.trace.mongoPerfil) log(data.trace.mongoPerfil.cmd, data.trace.mongoPerfil.result);
      $('resultado2').innerHTML = panel('<span class="error">' + esc(data.mongoError) + '</span><p class="small text-muted mb-0 mt-2">Oracle ya valid? el usuario. Revisa que MongoDB est? iniciado y que exista <code>refugio_nosql</code> (importa los JSON o ejecuta MONGO_01).</p>');
      mostrarAlerta('warning', 'Sesi?n Oracle OK, pero no se pudo cargar MongoDB autom?ticamente.');
      return;
    }

    if (data.mongo && data.mongo.perfil) {
      aplicarPerfilDesdeMongo(data.mongo, data.trace, false);
      mostrarAlerta('success', 'Sesi?n iniciada (Oracle) y perfil cargado autom?ticamente (MongoDB) para id_usuario ' + u.id_usuario + '.');
    } else {
      if (data.trace && data.trace.mongoPerfil) log(data.trace.mongoPerfil.cmd, JSON.stringify(data.trace.mongoPerfil.result, null, 2));
      $('resultado2').innerHTML = panel('<span class="error">No hay perfil en MongoDB para ese ID.</span>');
      mostrarAlerta('warning', 'Sesi?n Oracle OK, pero no existe perfil MongoDB para id_usuario ' + u.id_usuario + '.');
    }
    return;
  } catch (err) {
    // Fallback local (demo offline)
    console.warn('Login real no disponible, usando modo local:', err);
    iniciarSesionLocal(email);
  } finally {
    $('btn-login').disabled = false;
  }
}

function iniciarSesionLocal(email) {
  modoIntegrado = false;
  const cmd = "SELECT id_usuario, email, tipo_usuario, estado\nFROM usuario\nWHERE email = '" + email + "';";
  const u = USUARIOS.find(function (x) { return x.email === email; });

  if (!u) {
    log(cmd, 'NO_DATA_FOUND -> el correo no existe en Oracle.');
    sesion = null;
    perfilActual = null;
    temaActual = null;
    fotosUsuarioActual = [];
    fotosAnimalActual = [];
    $('resultado1').innerHTML = panel('<span class="error">No existe ese correo en Oracle.</span>');
    actualizarSesionUI();
    renderAnimales();
    mostrarAlerta('warning', 'El correo no existe en Oracle.');
    return;
  }

  log(cmd, 'ID_USUARIO: ' + u.id_usuario + ' | TIPO: ' + u.tipo_usuario + ' | ESTADO: ' + u.estado);

  if (u.estado !== 'ACTIVO') {
    sesion = null;
    perfilActual = null;
    temaActual = null;
    fotosUsuarioActual = [];
    fotosAnimalActual = [];
    $('resultado1').innerHTML = panel(
      '<span class="error">Usuario INACTIVO.</span> Oracle bloquea el ingreso. ' +
      'MongoDB nunca decide esto: no guarda el campo estado.' +
      tabla(['id_usuario', 'email', 'tipo', 'estado'], [[
        u.id_usuario, esc(u.email), u.tipo_usuario, '<strong>' + u.estado + '</strong>'
      ]])
    );
    actualizarSesionUI();
    renderAnimales();
    mostrarAlerta('danger', 'Oracle bloque? el acceso: usuario INACTIVO.');
    return;
  }

  sesion = u;
  perfilActual = null;
  temaActual = null;
  fotosUsuarioActual = [];
  fotosAnimalActual = [];
  $('resultado1').innerHTML = panel(
    '<span class="ok">Oracle valid? el acceso (modo local).</span>' +
    tabla(['id_usuario', 'email', 'tipo_usuario', 'rut_empleado', 'estado'], [[
      u.id_usuario, esc(u.email), u.tipo_usuario,
      u.rut_empleado === null ? 'NULL (cliente)' : u.rut_empleado,
      '<strong>' + u.estado + '</strong>'
    ]])
  );
  desbloquear(2);
  actualizarSesionUI();
  renderAnimales();
  // Auto-carga local tambi?n
  cargarPerfilLocal(false);
  mostrarAlerta('success', 'Sesi?n iniciada y perfil cargado autom?ticamente (modo local/demo) para id_usuario ' + u.id_usuario + '.');
}

/* ---------- PASO 2: MongoDB ---------- */
function aplicarPerfilDesdeMongo(mongo, trace, avisar) {
  const p = mongo.perfil;
  if (!p) return;

  perfilActual = p;
  temaActual = mongo.tema || null;
  fotosUsuarioActual = Array.isArray(mongo.fotosUsuario) ? mongo.fotosUsuario : [];
  fotosAnimalActual = Array.isArray(mongo.fotosAnimal) ? mongo.fotosAnimal : [];

  if (trace && trace.mongoPerfil) log(trace.mongoPerfil.cmd, JSON.stringify(trace.mongoPerfil.result, null, 2));
  if (trace && trace.mongoTema) log(trace.mongoTema.cmd, JSON.stringify(trace.mongoTema.result, null, 2));
  if (trace && trace.mongoFotos) log(trace.mongoFotos.cmd, trace.mongoFotos.result);

  if (temaActual) aplicarTemaObj(temaActual);
  else aplicarTema(p.tema_id);

  const d = p.direccion || {};
  $('resultado2').innerHTML = panel(
    '<span class="ok">Perfil encontrado en MongoDB usando el mismo id_usuario de Oracle.</span>' +
    tabla(['campo', 'valor'], [
      ['_id', p._id + ' (id_usuario de Oracle)'],
      ['nombre', esc(p.nombre || '')],
      ['telefono', esc(p.telefono || '')],
      ['edad', p.edad],
      ['direccion', esc((d.calle||'') + ' ' + (d.numero||'') + ', ' + (d.comuna||'') + ', ' + (d.ciudad||'') + ' (' + (d.codigo_postal||'') + ')') + ' <i>(incrustada)</i>'],
      ['tema_id', p.tema_id + ' (referencia a temas._id)'],
      ['fecha_creacion', esc(String(p.fecha_creacion || ''))],
      ['estado', '<i>No existe aqu?: vive en Oracle</i>']
    ])
  );

  $('telefono').value = p.telefono || '';
  $('tema').value = String(p.tema_id);
  $('tema').disabled = false;
  desbloquear(3);
  desbloquear(4);
  const tieneFotoPrueba = (fotosUsuarioActual || []).some(function (f) { return f._id === 99; });
  $('btn-agregar-foto').disabled = tieneFotoPrueba;
  $('btn-borrar-foto').disabled = !tieneFotoPrueba;
  actualizarSesionUI();
  renderExtras();
  if (avisar) mostrarAlerta('success', 'Perfil MongoDB cargado con _id ' + p._id + '.');
}

async function cargarPerfil(avisar) {
  if (!sesion) {
    mostrarAlerta('warning', 'Primero consulta un correo en Oracle.');
    return;
  }

  // Si hay servidor, usar endpoint real
  if (modoIntegrado) {
    try {
      const res = await fetch('/api/perfil/' + sesion.id_usuario);
      const data = await res.json();
      if (!data.ok) {
        if (data.trace) log(data.trace.cmd, data.trace.result);
        $('resultado2').innerHTML = panel('<span class="error">' + esc(data.error || 'No se pudo cargar el perfil.') + '</span>');
        return;
      }
      aplicarPerfilDesdeMongo(data, data.trace, avisar);
      return;
    } catch (err) {
      console.warn('Perfil real no disponible, usando local:', err);
      // cae a local
    }
  }

  cargarPerfilLocal(avisar);
}

function cargarPerfilLocal(avisar) {
  if (!sesion) {
    mostrarAlerta('warning', 'Primero consulta un correo en Oracle.');
    return;
  }

  const id = sesion.id_usuario;
  const cmd = 'db.info_usuario.findOne({ _id: ' + id + ' })';
  const p = perfiles.find(function (x) { return x._id === id; });

  if (!p) {
    log(cmd, 'null -> perfil hu?rfano: Oracle tiene el usuario pero MongoDB no.');
    $('resultado2').innerHTML = panel('<span class="error">No hay perfil en MongoDB para ese ID.</span>');
    return;
  }

  perfilActual = p;
  temaActual = TEMAS.find(function (t) { return t._id === p.tema_id; }) || null;
  fotosUsuarioActual = fotosUsuarios.filter(function (f) { return f.id_usuario === id; });
  fotosAnimalActual = FOTOS_ANIMAL.filter(function (f) { return f.subido_por_id_usuario === id; });
  log(cmd, JSON.stringify(p, null, 2));
  aplicarTema(p.tema_id);

  const d = p.direccion;
  $('resultado2').innerHTML = panel(
    '<span class="ok">Perfil encontrado usando el mismo n?mero.</span>' +
    tabla(['campo', 'valor'], [
      ['_id', p._id + ' (id_usuario de Oracle)'],
      ['nombre', esc(p.nombre)],
      ['telefono', esc(p.telefono)],
      ['edad', p.edad],
      ['direccion', esc(d.calle + ' ' + d.numero + ', ' + d.comuna + ', ' + d.ciudad + ' (' + d.codigo_postal + ')') + ' <i>(incrustada)</i>'],
      ['tema_id', p.tema_id + ' (referencia a temas._id)'],
      ['fecha_creacion', esc(p.fecha_creacion)],
      ['estado', '<i>No existe aqu?: vive en Oracle</i>']
    ])
  );

  $('telefono').value = p.telefono;
  $('tema').value = String(p.tema_id);
  $('tema').disabled = false;
  desbloquear(3);
  desbloquear(4);
  const tieneFotoPrueba = (fotosUsuarioActual || []).some(function (f) { return f._id === 99; });
  $('btn-agregar-foto').disabled = tieneFotoPrueba;
  $('btn-borrar-foto').disabled = !tieneFotoPrueba;
  actualizarSesionUI();
  renderExtras();
  if (avisar) mostrarAlerta('success', 'Perfil MongoDB cargado con _id ' + p._id + '.');
}

/* ---------- PASO 3: tema y fotos ---------- */
function renderExtras() {
  if (!perfilActual || !sesion) return;
  const id = sesion.id_usuario;
  const tema = temaActual || TEMAS.find(function (t) { return t._id === perfilActual.tema_id; });
  const fotos = Array.isArray(fotosUsuarioActual) ? fotosUsuarioActual : fotosUsuarios.filter(function (f) { return f.id_usuario === id; });
  const subidas = Array.isArray(fotosAnimalActual) ? fotosAnimalActual : FOTOS_ANIMAL.filter(function (f) { return f.subido_por_id_usuario === id; });

  const filas = [];
  fotos.forEach(function (f) {
    filas.push(['fotos_usuario', f._id, esc(f.descripcion || ''), esc(f.url || '')]);
  });
  subidas.forEach(function (f) {
    filas.push(['fotos_animal', f._id, esc(f.descripcion || ''), esc(f.url || '')]);
  });
  if (!filas.length) filas.push(['?', '?', 'Sin fotos asociadas a este usuario.', '?']);

  $('resultado3').innerHTML = panel(
    '<p class="mb-2"><span class="ok">Tema aplicado: ' +
    (tema ? esc(tema.nombre) + ' (' + esc(tema.modo) + ')' : 'desconocido') + '</span></p>' +
    tabla(['Colecci?n', '_id', 'Descripci?n', 'URL'], filas)
  );
}

/* ---------- PASO 4: CRUD ---------- */
function renderPerfilActual() {
  if (!perfilActual) return;
  const p = perfilActual;
  const d = p.direccion || {};
  $('resultado2').innerHTML = panel(
    '<span class="ok">Perfil MongoDB cargado (id_usuario = _id).</span>' +
    tabla(['campo', 'valor'], [
      ['_id', p._id + ' (id_usuario de Oracle)'],
      ['nombre', esc(p.nombre || '')],
      ['telefono', esc(p.telefono || '')],
      ['edad', p.edad],
      ['direccion', esc((d.calle||'') + ' ' + (d.numero||'') + ', ' + (d.comuna||'') + ', ' + (d.ciudad||'') + ' (' + (d.codigo_postal||'') + ')') + ' <i>(incrustada)</i>'],
      ['tema_id', p.tema_id + ' (referencia a temas._id)'],
      ['fecha_creacion', esc(String(p.fecha_creacion || ''))],
      ['estado', '<i>No existe aquí: vive en Oracle</i>']
    ])
  );
  $('telefono').value = p.telefono || '';
  $('tema').value = String(p.tema_id);
  $('tema').disabled = false;
  const tieneFotoPrueba = (fotosUsuarioActual || []).some(function (f) { return f._id === 99; });
  $('btn-agregar-foto').disabled = tieneFotoPrueba;
  $('btn-borrar-foto').disabled = !tieneFotoPrueba;
  actualizarSesionUI();
}

function actualizarTelefono() {
  if (!perfilActual) {
    mostrarAlerta('warning', 'Carga primero el perfil desde MongoDB.');
    return;
  }

  const nuevo = $('telefono').value.trim();
  if (!nuevo) {
    $('resultado4').innerHTML = panel('<span class="error">Ingresa un teléfono.</span>');
    mostrarAlerta('danger', 'Ingresa un teléfono para aplicar el update.');
    return;
  }

  const cmd = 'db.info_usuario.updateOne({ _id: ' + perfilActual._id + ' },\n  { $set: { telefono: "' + nuevo + '" } })';
  perfilActual.telefono = nuevo;
  log(cmd, '{ acknowledged: true, matchedCount: 1, modifiedCount: 1 } (demo local)');
  $('resultado4').innerHTML = panel('<span class="ok">Update aplicado (demo local).</span> Teléfono actual: ' + esc(nuevo) + '<br><span class="muted">Nota: este cambio se refleja en la interfaz/traza; no se persiste en MongoDB por API.</span>');
  renderPerfilActual();
  mostrarAlerta('success', 'Update aplicado: teléfono ' + nuevo + '.');
}

function actualizarTema() {
  if (!perfilActual) {
    mostrarAlerta('warning', 'Carga primero el perfil desde MongoDB.');
    return;
  }

  const idTema = Number($('tema').value);
  const cmd = 'db.info_usuario.updateOne({ _id: ' + perfilActual._id + ' },\n  { $set: { tema_id: ' + idTema + ' } })';
  perfilActual.tema_id = idTema;
  temaActual = TEMAS.find(function (t) { return t._id === idTema; }) || null;
  aplicarTema(idTema);
  log(cmd, '{ acknowledged: true, matchedCount: 1, modifiedCount: 1 } (demo local)');
  $('resultado4').innerHTML = panel('<span class="ok">Update aplicado (demo local).</span> tema_id = ' + idTema +
    ' — la interfaz tomó los colores de temas._id ' + idTema + '.<br><span class="muted">Nota: cambio local en la demo/traza; no se persiste en MongoDB por API.</span>');
  renderPerfilActual();
  renderExtras();
  mostrarAlerta('success', 'Tema ' + idTema + ' aplicado a toda la interfaz.');
}

function agregarFoto() {
  if (!sesion) return;
  if ((fotosUsuarioActual || []).some(function (f) { return f._id === 99; })) {
    mostrarAlerta('warning', 'La foto de prueba (_id 99) ya existe. Elimínala primero.');
    return;
  }
  const doc = {
    _id: 99,
    id_usuario: sesion.id_usuario,
    url: '/fotos/usuarios/prueba.jpg',
    descripcion: 'Foto de prueba creada en la demo',
    fecha: new Date().toISOString()
  };
  fotosUsuarios.push(doc);
  fotosUsuarioActual = (fotosUsuarioActual || []).concat([doc]);
  log('db.fotos_usuario.insertOne(' + JSON.stringify(doc, null, 2) + ')', '{ acknowledged: true, insertedId: 99 } (demo local)');
  $('resultado4').innerHTML = panel('<span class="ok">Create aplicado (demo local).</span> Insertada la foto con _id 99.<br><span class="muted">Nota: cambio local en la demo/traza; no se persiste en MongoDB por API.</span>');
  $('btn-agregar-foto').disabled = true;
  $('btn-borrar-foto').disabled = false;
  renderExtras();
  mostrarAlerta('success', 'Create aplicado: foto con _id 99.');
}

function borrarFoto() {
  if (!sesion) return;
  const existe = (fotosUsuarioActual || []).some(function (f) { return f._id === 99; });
  const cmd = 'db.fotos_usuario.deleteOne({ _id: 99 })';
  fotosUsuarios = fotosUsuarios.filter(function (f) { return f._id !== 99; });
  fotosUsuarioActual = (fotosUsuarioActual || []).filter(function (f) { return f._id !== 99; });
  log(cmd, '{ acknowledged: true, deletedCount: ' + (existe ? 1 : 0) + ' } (demo local)');
  $('resultado4').innerHTML = panel('<span class="ok">Delete aplicado (demo local).</span> Foto de prueba eliminada (deletedCount: ' + (existe ? 1 : 0) + ').<br><span class="muted">Nota: cambio local en la demo/traza; no se persiste en MongoDB por API.</span>');
  $('btn-borrar-foto').disabled = true;
  $('btn-agregar-foto').disabled = false;
  renderExtras();
  mostrarAlerta('success', 'Delete aplicado: foto con _id 99 eliminada.');
}

/* ---------- Dropdown de sesion ---------- */
function abrirMenu() {
  $('menuSesion').classList.add('show');
  $('btnSesion').setAttribute('aria-expanded', 'true');
}

function cerrarMenu() {
  $('menuSesion').classList.remove('show');
  $('btnSesion').setAttribute('aria-expanded', 'false');
}

/* ---------- Reinicio ---------- */
function reiniciarDemo() {
  perfiles = clonar(PERFILES_INICIALES);
  fotosUsuarios = clonar(FOTOS_USUARIO);
  animales = clonar(ANIMALES_INICIALES);
  adopciones = clonar(ADOPCIONES_INICIALES);
  sesion = null;
  perfilActual = null;
  temaActual = null;
  fotosUsuarioActual = [];
  fotosAnimalActual = [];
  modoIntegrado = false;
  traza = [];

  aplicarTema(1);
  $('consola').textContent = '// Sin consultas todavía';
  $('email').value = 'juan.perez@correo.cl';
  $('telefono').value = '';
  $('tema').value = '1';

  ['btn-perfil', 'btn-extras', 'btn-telefono', 'btn-tema', 'tema', 'btn-agregar-foto', 'btn-borrar-foto']
    .forEach(function (id) { $(id).disabled = true; });

  $('resultado1').innerHTML = panel('<span class="muted">Esperando consulta…</span>');
  $('resultado2').innerHTML = panel('<span class="muted">Primero consulta Oracle.</span>');
  $('resultado3').innerHTML = panel('<span class="muted">Primero carga el perfil.</span>');
  $('resultado4').innerHTML = panel('<span class="muted">Aquí aparecerán las adopciones y operaciones CRUD.</span>');

  $('alerta').innerHTML = '';
  if ($('filtroEstadoAnimal')) $('filtroEstadoAnimal').value = 'todos';
  cerrarMenu();
  renderAnimales();
  actualizarSesionUI();
}

/* ---------- Buscar animal por ID (RECORD en Oracle) ---------- */
// Esta consulta es real: la ejecuta el servidor (carpeta servidor)
async function consultarRecord(idAnimal) {
  const salida = $('resultadoRecord');
  const id = Number(idAnimal);

  salida.classList.remove('consola-error');

  if (!Number.isInteger(id) || id <= 0) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: el ID debe ser un número entero mayor que 0';
    return;
  }

  salida.textContent = 'Consultando Oracle...';
  $('btn-record').disabled = true;

  try {
    const res = await fetch('/api/animales/' + id + '/record');
    const data = await res.json();
    if (data.ok) {
      salida.textContent = data.lineas.join('\n');
      log('Bloque RECORD EFT.sql con id_animal = ' + id + '  -- Oracle', data.lineas.join('\n'));
    } else {
      // Error lanzado por Oracle con RAISE_APPLICATION_ERROR
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('Bloque RECORD EFT.sql con id_animal = ' + id + '  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-record').disabled = false;
  }
}

/* ---------- Tipos de cuidado (VARRAY en Oracle) ---------- */
// Esta consulta es real: la ejecuta el servidor (carpeta servidor)
async function consultarVarray() {
  const salida = $('resultadoVarray');
  salida.classList.remove('consola-error');
  salida.textContent = 'Consultando Oracle...';
  $('btn-varray').disabled = true;

  try {
    const res = await fetch('/api/cuidados/varray');
    const data = await res.json();
    if (data.ok) {
      salida.textContent = data.lineas.join('\n');
      log('Bloque VARRAY EFT.sql  -- Oracle', data.lineas.join('\n'));
    } else {
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('Bloque VARRAY EFT.sql  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-varray').disabled = false;
  }
}

/* ---------- Cuidados por empleado (cursor complejo en Oracle) ---------- */
// Esta consulta es real: la ejecuta el servidor (carpeta servidor)
async function consultarCursor() {
  const salida = $('resultadoCursor');
  salida.classList.remove('consola-error');
  salida.textContent = 'Consultando Oracle...';
  $('btn-cursor').disabled = true;

  try {
    const res = await fetch('/api/empleados/cursor');
    const data = await res.json();
    if (data.ok) {
      salida.textContent = data.lineas.length
        ? data.lineas.join('\n')
        : 'No hay cuidados registrados por empleados';
      log('Bloque Cursor Complejo + Loop Anidado EFT.sql  -- Oracle', salida.textContent);
    } else {
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('Bloque Cursor Complejo + Loop Anidado EFT.sql  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-cursor').disabled = false;
  }
}

/* ---------- Disponibilidad para adopcion (excepcion de usuario en Oracle) ---------- */
// Esta consulta es real: la ejecuta el servidor (carpeta servidor)
async function consultarDisponible(idAnimal) {
  const salida = $('resultadoDisponible');
  const id = Number(idAnimal);

  salida.classList.remove('consola-error');

  if (!Number.isInteger(id) || id <= 0) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: el ID debe ser un número entero mayor que 0';
    return;
  }

  salida.textContent = 'Consultando Oracle...';
  $('btn-disponible').disabled = true;

  try {
    const res = await fetch('/api/animales/' + id + '/disponible');
    const data = await res.json();
    if (data.ok) {
      salida.textContent = data.lineas.join('\n');
      log('Bloque Excepciones EFT.sql con id_animal = ' + id + '  -- Oracle', data.lineas.join('\n'));
    } else {
      // Excepcion lanzada por Oracle con RAISE_APPLICATION_ERROR
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('Bloque Excepciones EFT.sql con id_animal = ' + id + '  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-disponible').disabled = false;
  }
}

/* ---------- Tarifa de adopcion (funcion con parametros en Oracle) ---------- */
// Formato de pesos chilenos: 30240 -> $30.240
const CLP = new Intl.NumberFormat('es-CL', { style: 'currency', currency: 'CLP' });

// Esta consulta es real: la ejecuta el servidor (carpeta servidor)
async function consultarTarifa(idAnimal) {
  const salida = $('resultadoTarifa');
  const id = Number(idAnimal);

  salida.classList.remove('consola-error');

  if (!Number.isInteger(id) || id <= 0) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: el ID debe ser un número entero mayor que 0';
    return;
  }

  salida.textContent = 'Consultando Oracle...';
  $('btn-tarifa').disabled = true;

  try {
    const res = await fetch('/api/animales/' + id + '/tarifa');
    const data = await res.json();
    if (data.ok) {
      salida.textContent = 'Tarifa de adopcion del animal ' + data.id_animal + ': ' +
        CLP.format(data.tarifa);
      log('SELECT fn_tarifa_adopcion(' + id + ') FROM dual;  -- Oracle', salida.textContent);
    } else {
      // Error lanzado por la funcion con RAISE_APPLICATION_ERROR
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('SELECT fn_tarifa_adopcion(' + id + ') FROM dual;  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-tarifa').disabled = false;
  }
}

/* ---------- Resumen del refugio (funcion sin parametros en Oracle) ---------- */
// Esta consulta es real: la ejecuta el servidor (carpeta servidor)
async function consultarResumen() {
  const salida = $('resultadoResumen');
  salida.classList.remove('consola-error');
  salida.textContent = 'Consultando Oracle...';
  $('btn-resumen').disabled = true;

  try {
    const res = await fetch('/api/refugio/resumen');
    const data = await res.json();
    if (data.ok) {
      salida.textContent = data.resumen;
      log('SELECT fn_resumen_refugio FROM dual;  -- Oracle', data.resumen);
    } else {
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('SELECT fn_resumen_refugio FROM dual;  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-resumen').disabled = false;
  }
}

/* ---------- PACKAGE pkg_compras: registrar compra de alimentos ---------- */
let ALIMENTOS = [];          // catalogo que viene de Oracle
let lineasCompra = [];       // lineas que el usuario va agregando

// Carga la lista de alimentos desde Oracle para el selector
async function cargarAlimentos() {
  const sel = $('compraAlimento');
  try {
    const res = await fetch('/api/alimentos');
    const data = await res.json();
    if (!data.ok) throw new Error(data.error);
    ALIMENTOS = data.alimentos;
    sel.innerHTML = '<option value="">Elige un alimento</option>' +
      ALIMENTOS.map(function (a) {
        return '<option value="' + a.ID_ALIMENTO + '">' + esc(a.NOMBRE) + ' (' + CLP.format(a.PRECIO) + ')</option>';
      }).join('');
  } catch (err) {
    sel.innerHTML = '<option value="">No se pudieron cargar los alimentos</option>';
  }
}

// Mensaje verde (compra registrada) o rojo (error) dentro de la caja
function mensajeCompra(tipo, texto) {
  $('alertaCompra').innerHTML =
    '<div class="alert alert-' + tipo + ' mb-0 fw-semibold" role="alert">' +
    '<i class="bi ' + (tipo === 'success' ? 'bi-check-circle-fill' : 'bi-x-circle-fill') + ' me-2"></i>' +
    esc(texto) + '</div>';
}

// Dibuja la tabla con las lineas de la compra
function dibujarLineasCompra() {
  const cuerpo = $('lineasCompra');
  if (lineasCompra.length === 0) {
    cuerpo.innerHTML = '<tr><td colspan="3" class="text-muted">Todavía no hay alimentos en la compra</td></tr>';
  } else {
    cuerpo.innerHTML = lineasCompra.map(function (l, i) {
      return '<tr><td>' + esc(l.nombre) + '</td><td>' + l.cantidad + '</td>' +
        '<td class="text-end"><button type="button" class="btn btn-sm btn-outline-danger" data-quitar="' + i + '" aria-label="Quitar ' + esc(l.nombre) + '">' +
        '<i class="bi bi-x-lg"></i></button></td></tr>';
    }).join('');
  }
  $('btn-registrar-compra').disabled = lineasCompra.length === 0;
}

// Boton "Agregar a la compra": solo agrega la linea a la lista (aun no va a Oracle)
function agregarLineaCompra() {
  const idAlimento = Number($('compraAlimento').value);
  const cantidad = Number($('compraCantidad').value);
  const alimento = ALIMENTOS.find(function (a) { return a.ID_ALIMENTO === idAlimento; });

  $('alertaCompra').innerHTML = '';

  if (!alimento) {
    mensajeCompra('danger', 'Elige un alimento de la lista');
    return;
  }
  // La cantidad valida (mayor a 0) la revisa el package: error -20001
  if (!Number.isInteger(cantidad)) {
    mensajeCompra('danger', 'La cantidad debe ser un número entero');
    return;
  }

  lineasCompra.push({ id_alimento: idAlimento, nombre: alimento.NOMBRE, cantidad: cantidad });
  dibujarLineasCompra();
}

// Boton "Registrar compra": envia todas las lineas a Oracle
async function registrarCompra() {
  const salida = $('resultadoCompra');
  salida.classList.remove('consola-error');
  $('alertaCompra').innerHTML = '';
  salida.textContent = 'Registrando la compra en Oracle...';
  $('btn-registrar-compra').disabled = true;

  try {
    const res = await fetch('/api/compras', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        lineas: lineasCompra.map(function (l) {
          return { id_alimento: l.id_alimento, cantidad: l.cantidad };
        })
      })
    });
    const data = await res.json();
    if (data.ok) {
      mensajeCompra('success', 'Compra N° ' + data.id_compra + ' registrada. Total: ' + CLP.format(data.total));
      salida.textContent =
        'pkg_compras.sp_crear_compra -> compra N° ' + data.id_compra + '\n' +
        'pkg_compras.sp_agregar_alimento por cada linea:\n' +
        data.lineas.join('\n') + '\n' +
        '-----------------------------------------\n' +
        'Total calculado por el trigger trg_total_compra: ' + CLP.format(data.total);
      log('pkg_compras.sp_crear_compra + sp_agregar_alimento (x' + lineasCompra.length + ');  COMMIT;  -- Oracle',
          salida.textContent);
      lineasCompra = [];
      dibujarLineasCompra();
    } else {
      // Error lanzado por el package (-20001, -20002) o por Oracle
      mensajeCompra('danger', 'No se pudo registrar la compra: ' + data.error);
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error + '\nSe hizo ROLLBACK: la compra no quedó guardada.';
      log('pkg_compras.sp_crear_compra + sp_agregar_alimento;  ROLLBACK;  -- Oracle', 'ERROR: ' + data.error);
      $('btn-registrar-compra').disabled = false;
    }
  } catch (err) {
    mensajeCompra('danger', 'No se pudo registrar la compra: no hay conexión con el servidor');
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
    $('btn-registrar-compra').disabled = false;
  }
}

/* ---------- Registrar adopcion (procedimiento con parametros en Oracle) ---------- */
// Mensaje verde (adopcion registrada) o rojo (error) dentro de la caja
function mensajeAdopcion(tipo, texto) {
  $('alertaAdopcion').innerHTML =
    '<div class="alert alert-' + tipo + ' mb-0 fw-semibold" role="alert">' +
    '<i class="bi ' + (tipo === 'success' ? 'bi-check-circle-fill' : 'bi-x-circle-fill') + ' me-2"></i>' +
    esc(texto) + '</div>';
}

// Esta operacion es real: guarda la adopcion en Oracle (carpeta servidor)
async function registrarAdopcion(idAnimal, nombre, telefono) {
  const salida = $('resultadoAdopcion');
  const id = Number(idAnimal);

  salida.classList.remove('consola-error');
  $('alertaAdopcion').innerHTML = '';

  if (!Number.isInteger(id) || id <= 0) {
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: el ID debe ser un número entero mayor que 0';
    mensajeAdopcion('danger', 'No se pudo registrar la adopción: el ID debe ser un número entero mayor que 0');
    return;
  }

  // El nombre y el telefono los valida el procedimiento (errores -20013 y -20014)
  salida.textContent = 'Registrando la adopción en Oracle...';
  $('btn-adopcion').disabled = true;

  try {
    const res = await fetch('/api/adopciones', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        id_animal: id,
        nombre_adoptante: nombre.trim(),
        telefono_adoptante: telefono.trim()
      })
    });
    const data = await res.json();
    if (data.ok) {
      mensajeAdopcion('success', 'Adopción N° ' + data.id_adopcion + ' registrada correctamente');
      salida.textContent = data.lineas.join('\n');
      log('sp_registrar_adopcion(' + id + ', \'' + nombre.trim() + '\', \'' + telefono.trim() +
          '\', :id_adopcion);  COMMIT;  -- Oracle', 'Adopción N° ' + data.id_adopcion + ' registrada');
      $('formAdopcion').reset();
    } else {
      // Error lanzado por el procedimiento con RAISE_APPLICATION_ERROR
      mensajeAdopcion('danger', 'No se pudo registrar la adopción: ' + data.error);
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('sp_registrar_adopcion(' + id + ', ...)  ROLLBACK;  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    mensajeAdopcion('danger', 'No se pudo registrar la adopción: no hay conexión con el servidor');
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-adopcion').disabled = false;
  }
}

/* ---------- Actualizar estados (procedimiento sin parametros en Oracle) ---------- */
// Mensaje verde (actualizacion completada) o rojo (error) dentro de la caja
function mensajeEstados(tipo, texto) {
  $('alertaEstados').innerHTML =
    '<div class="alert alert-' + tipo + ' mb-0 fw-semibold" role="alert">' +
    '<i class="bi ' + (tipo === 'success' ? 'bi-check-circle-fill' : 'bi-x-circle-fill') + ' me-2"></i>' +
    esc(texto) + '</div>';
}

// Esta operacion es real: cambia estados en Oracle (carpeta servidor)
async function actualizarEstados() {
  const salida = $('resultadoEstados');
  salida.classList.remove('consola-error');
  $('alertaEstados').innerHTML = '';
  salida.textContent = 'Actualizando estados en Oracle...';
  $('btn-estados').disabled = true;

  try {
    const res = await fetch('/api/estados/actualizar', { method: 'POST' });
    const data = await res.json();
    if (data.ok) {
      mensajeEstados('success', 'Actualización de estados completada');
      salida.textContent = data.lineas.join('\n');
      log('sp_actualizar_estados_sistema;  COMMIT;  -- Oracle', data.lineas.join('\n'));
    } else {
      // Error lanzado por el procedimiento o por un trigger
      mensajeEstados('danger', 'No se pudieron actualizar los estados: ' + data.error);
      salida.classList.add('consola-error');
      salida.textContent = 'ERROR: ' + data.error;
      log('sp_actualizar_estados_sistema;  ROLLBACK;  -- Oracle', 'ERROR: ' + data.error);
    }
  } catch (err) {
    mensajeEstados('danger', 'No se pudieron actualizar los estados: no hay conexión con el servidor');
    salida.classList.add('consola-error');
    salida.textContent = 'ERROR: no se pudo conectar con el servidor.\n' +
      'Inicia la app con "npm start" en la carpeta servidor y abre http://localhost:3000';
  } finally {
    $('btn-estados').disabled = false;
  }
}

/* =====================================================
   EVENTOS
   ===================================================== */

$('btn-estados').addEventListener('click', actualizarEstados);
$('btn-resumen').addEventListener('click', consultarResumen);

// pkg_compras
$('formLineaCompra').addEventListener('submit', function (e) {
  e.preventDefault();
  agregarLineaCompra();
});
$('lineasCompra').addEventListener('click', function (e) {
  const btn = e.target.closest('[data-quitar]');
  if (!btn) return;
  lineasCompra.splice(Number(btn.dataset.quitar), 1);
  dibujarLineasCompra();
});
$('btn-registrar-compra').addEventListener('click', registrarCompra);
cargarAlimentos();

$('formTarifa').addEventListener('submit', function (e) {
  e.preventDefault();
  consultarTarifa($('idTarifa').value);
});

$('formAdopcion').addEventListener('submit', function (e) {
  e.preventDefault();
  registrarAdopcion($('adopIdAnimal').value, $('adopNombre').value, $('adopTelefono').value);
});

$('btn-varray').addEventListener('click', consultarVarray);
$('btn-cursor').addEventListener('click', consultarCursor);

$('formDisponible').addEventListener('submit', function (e) {
  e.preventDefault();
  consultarDisponible($('idDisponible').value);
});

$('formRecord').addEventListener('submit', function (e) {
  e.preventDefault();
  consultarRecord($('idAnimal').value);
});

$('formLogin').addEventListener('submit', function (e) {
  e.preventDefault();
  iniciarSesion($('email').value, false);
});

if ($('btn-usuario-demo')) {
  $('btn-usuario-demo').addEventListener('click', function () {
    $('email').value = 'juan.perez@correo.cl';
    iniciarSesion($('email').value, false);
  });
}

if ($('filtroEstadoAnimal')) {
  $('filtroEstadoAnimal').addEventListener('change', renderAnimales);
}

$('listaAnimales').addEventListener('click', function (e) {
  const btn = e.target.closest('.btn-adoptar');
  if (btn && !btn.disabled) adoptarAnimal(btn.getAttribute('data-animal'));
});

$('alerta').addEventListener('click', function (e) {
  if (e.target.classList.contains('btn-close')) {
    const aviso = e.target.closest('.alert');
    if (aviso) aviso.remove();
    else $('alerta').innerHTML = '';
  }
});

$('btn-perfil').addEventListener('click', function () { cargarPerfil(true); });

$('btn-extras').addEventListener('click', function () {
  if (!perfilActual || !sesion) return;
  const id = sesion.id_usuario;
  const cmdTema = 'db.temas.findOne({ _id: ' + perfilActual.tema_id + ' })';
  const cmdFotos = 'db.fotos_usuario.find({ id_usuario: ' + id + ' })\ndb.fotos_animal.find({ subido_por_id_usuario: ' + id + ' })';
  const temaObj = temaActual || TEMAS.find(function (t) { return t._id === perfilActual.tema_id; });
  const fotosU = (fotosUsuarioActual && fotosUsuarioActual.length ? fotosUsuarioActual : fotosUsuarios.filter(function (f) { return f.id_usuario === id; }));
  const fotosA = (fotosAnimalActual && fotosAnimalActual.length ? fotosAnimalActual : FOTOS_ANIMAL.filter(function (f) { return f.subido_por_id_usuario === id; }));
  log(cmdTema, JSON.stringify(temaObj, null, 2));
  log(cmdFotos, 'Documentos devueltos: ' + (fotosU.length + fotosA.length) + ' (fotos_usuario=' + fotosU.length + ', fotos_animal=' + fotosA.length + ')');
  renderExtras();
  mostrarAlerta('info', 'Tema y fotos consultados en MongoDB.');
});

$('btn-telefono').addEventListener('click', actualizarTelefono);
$('btn-tema').addEventListener('click', actualizarTema);
$('btn-agregar-foto').addEventListener('click', agregarFoto);
$('btn-borrar-foto').addEventListener('click', borrarFoto);
$('btn-reiniciar').addEventListener('click', function () {
  reiniciarDemo();
  mostrarAlerta('info', 'Demo reiniciada con los datos originales.');
});

/* Menu de sesion */
$('btnSesion').addEventListener('click', function (e) {
  e.stopPropagation();
  if ($('menuSesion').classList.contains('show')) cerrarMenu();
  else abrirMenu();
});

document.addEventListener('click', function (e) {
  if (!$('menuSesionCont').contains(e.target)) cerrarMenu();
});

document.addEventListener('keydown', function (e) {
  if (e.key === 'Escape') cerrarMenu();
});

$('menuPerfil').addEventListener('click', function () {
  cerrarMenu();
  if (!sesion) {
    mostrarAlerta('warning', 'Inicia sesión para ver tu perfil.');
    return;
  }
  scrollA('paso2');
  if (!$('btn-perfil').disabled) cargarPerfil(true);
});

$('menuTema').addEventListener('click', function () {
  cerrarMenu();
  if (!perfilActual) {
    mostrarAlerta('warning', 'Carga tu perfil antes de cambiar el tema.');
    return;
  }
  const siguiente = perfilActual.tema_id === 3 ? 1 : perfilActual.tema_id + 1;
  $('tema').value = String(siguiente);
  actualizarTema();
  scrollA('crud');
});

$('menuReiniciar').addEventListener('click', function () {
  cerrarMenu();
  reiniciarDemo();
  mostrarAlerta('info', 'Demo reiniciada con los datos originales.');
});

$('menuCerrar').addEventListener('click', function () {
  cerrarMenu();
  if (!sesion) {
    mostrarAlerta('warning', 'No hay una sesión activa.');
    return;
  }
  sesion = null;
  perfilActual = null;
  ['btn-perfil', 'btn-extras', 'btn-telefono', 'btn-tema', 'tema', 'btn-agregar-foto', 'btn-borrar-foto']
    .forEach(function (id) { $(id).disabled = true; });
  actualizarSesionUI();
  renderAnimales();
  mostrarAlerta('success', 'Sesión cerrada. Los cambios hechos en la demo se conservan hasta reiniciar.');
});

/* Estado inicial */
reiniciarDemo();
