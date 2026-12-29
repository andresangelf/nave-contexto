/**
 * NAVE Café · Reservas de salas · Sincronización con Supabase  (v3)
 *
 * Se pega en la hoja: Extensiones > Apps Script. Ver INSTRUCCIONES.md.
 * La hoja NO guarda ninguna llave de Supabase. Habla con la función
 * "hoja-reservas" usando un código propio (HOJA_TOKEN) que vive solo en
 * Propiedades del script (aquí) y en Secretos de la función (Supabase).
 *
 * Columnas de la pestaña Reservas:
 *  A Fecha  B Sala  C Desde  D Hasta  E Horas(fórmula)  F Personas  G Nombre
 *  H Teléfono  I Estado  J Origen  K Total  L Aviso(fórmula)  M Sincronización  N ID
 *
 * Reglas que cumple:
 *  - Nunca pisa una fila que tenga algo escrito (Hangar, «Faltan datos», rechazadas):
 *    las reservas nuevas del agente solo entran en filas vacías de verdad.
 *  - Todo se calcula en la zona America/El_Salvador (también la de la hoja).
 *  - Lee y escribe en bloque, y solo escribe si algo cambió.
 *  - Una reserva ya guardada no se puede editar: si se cambia, se deshace y se avisa.
 *  - Borra de la hoja lo que ya no existe en Supabase y lo que pasó 12 meses.
 */
var URL_FUNCION = 'https://paiucfqvbgfdzdmcxhxj.supabase.co/functions/v1/hoja-reservas';
var ZONA = 'America/El_Salvador';
var HOJA = 'Reservas';
var FILAS = 1000;          // la hoja se extiende hasta aquí
var DIAS_ATRAS = 365;      // se compara con Supabase todo lo guardado (12 meses)
var MESES_GUARDAR = 12;    // política de privacidad v3: se borra 12 meses después de la fecha
var AVISO_CAMBIO = '⚠ Cambio no guardado. Para cambiarla, cancela y anota otra';

// índices de columna (0-based)
var C = { FECHA: 0, SALA: 1, DESDE: 2, HASTA: 3, HORAS: 4, PERS: 5, NOMBRE: 6, TEL: 7,
          ESTADO: 8, ORIGEN: 9, TOTAL: 10, AVISO: 11, SYNC: 12, ID: 13 };

function onOpen() {
  SpreadsheetApp.getUi().createMenu('NAVE')
    .addItem('Sincronizar ahora', 'sincronizar')
    .addItem('1. Preparar conexión (una sola vez)', 'prepararConexion')
    .addItem('2. Activar sincronización automática', 'activarAutomatica')
    .addItem('Desactivar sincronización automática', 'desactivarAutomatica')
    .addToUi();
}

/** Crea el código de la conexión y lo muestra una sola vez. */
function prepararConexion() {
  var props = PropertiesService.getScriptProperties();
  var ui = SpreadsheetApp.getUi();
  if (props.getProperty('HOJA_TOKEN')) {
    var r = ui.alert('Ya hay un código', 'Ya existe un código de conexión. ¿Crear uno nuevo? El anterior dejará de servir y tendrás que ponerlo otra vez en Supabase.', ui.ButtonSet.YES_NO);
    if (r !== ui.Button.YES) return;
  }
  var token = Utilities.getUuid().replace(/-/g, '') + Utilities.getUuid().replace(/-/g, '');
  props.setProperty('HOJA_TOKEN', token);
  SpreadsheetApp.getActive().setSpreadsheetTimeZone(ZONA);
  extenderFilas_();
  var sh = SpreadsheetApp.getActive().getSheetByName(HOJA);
  sh.getRange(2, C.TEL + 1, FILAS - 1, 1).setNumberFormat('@');   // teléfonos como texto: conservan el «+»
  sh.getRange(1, C.HASTA + 1).setNote('En las reservas guardadas, «Hasta» ya incluye los 30 minutos extra de enero de 2027. No los sumes otra vez.');
  sh.getRange(1, C.SYNC + 1).setNote('Una reserva ya guardada no se puede editar. Para cambiarla: cancélala y anota otra.');
  var html = HtmlService.createHtmlOutput(
    '<div style="font-family:Arial;font-size:13px;color:#012436">' +
    '<p><b>Copia este código y pégalo en Supabase</b> cuando Claude te lo pida (secreto HOJA_TOKEN). No lo compartas por chat ni lo pegues en la hoja.</p>' +
    '<textarea readonly onclick="this.select()" style="width:100%;height:70px;font-family:monospace">' + token + '</textarea>' +
    '<p>Después vuelve al menú NAVE y elige <b>Sincronizar ahora</b>.</p></div>').setWidth(480).setHeight(260);
  ui.showModalDialog(html, 'Código de conexión');
}

function activarAutomatica() {
  desactivarAutomatica();
  ScriptApp.newTrigger('sincronizar').timeBased().everyMinutes(5).create();
  SpreadsheetApp.getUi().alert('Listo. La hoja se sincroniza sola cada 5 minutos.');
}
function desactivarAutomatica() {
  ScriptApp.getProjectTriggers().forEach(function (t) {
    if (t.getHandlerFunction() === 'sincronizar') ScriptApp.deleteTrigger(t);
  });
}

function llamar_(cuerpo) {
  var token = PropertiesService.getScriptProperties().getProperty('HOJA_TOKEN');
  if (!token) throw new Error('Falta preparar la conexión (menú NAVE > 1).');
  var resp = UrlFetchApp.fetch(URL_FUNCION, {
    method: 'post', contentType: 'application/json',
    headers: { 'x-hoja-token': token },
    payload: JSON.stringify(cuerpo), muteHttpExceptions: true
  });
  var code = resp.getResponseCode();
  if (code === 401 || code === 403) throw new Error('Supabase no reconoce el código (revisa el secreto HOJA_TOKEN).');
  if (code === 404) throw new Error('La función hoja-reservas aún no está publicada en Supabase.');
  try { return JSON.parse(resp.getContentText()); }
  catch (e) { throw new Error('Respuesta inesperada de Supabase (' + code + ').'); }
}

function sincronizar() {
  var lock = LockService.getScriptLock();
  if (!lock.tryLock(20000)) return;
  try {
    var ss = SpreadsheetApp.getActive();
    if (ss.getSpreadsheetTimeZone() !== ZONA) ss.setSpreadsheetTimeZone(ZONA);
    var sh = ss.getSheetByName(HOJA);
    migrar_(sh);
    var est = leer_(sh);
    subir_(sh, est);
    bajar_(sh, est);
  } catch (e) {
    SpreadsheetApp.getActive().toast(String(e.message || e), 'NAVE · Sincronización', 8);
  } finally { lock.releaseLock(); }
}

/* ---------- ajustes de versión (corren una sola vez por versión) ---------- */

var VERSION = '3';
function migrar_(sh) {
  var props = PropertiesService.getScriptProperties();
  if (props.getProperty('VERSION') === VERSION) return;
  sh.setColumnWidth(C.ESTADO + 1, 120);                       // «Confirmada» ya no se parte en dos líneas
  var f = sh.getRange(2, C.AVISO + 1).getFormula();
  if (f && f.indexOf('AND(I2="Confirmada"') >= 0) {            // Estado vacío cuenta como Confirmada en el aviso de choque
    sh.getRange(2, C.AVISO + 1).setFormula(f.replace('AND(I2="Confirmada"', 'AND(OR(I2="Confirmada",I2="")'));
    sh.getRange(2, C.AVISO + 1).copyTo(sh.getRange(3, C.AVISO + 1, FILAS - 2, 1), SpreadsheetApp.CopyPasteType.PASTE_FORMULA, false);
  }
  props.setProperty('VERSION', VERSION);
}

// Motivos de Supabase -> frase clara para la columna Sincronización
function motivo_(m, sala) {
  m = String(m || '').toLowerCase().trim();
  var mapa = {
    'ocupada': 'No se guardó: ' + sala + ' ya está reservada en ese horario',
    'más personas que la capacidad': 'No se guardó: son más personas de las que caben en ' + sala,
    'falta el nombre': 'No se guardó: falta el nombre',
    'sala desconocida': 'No se guardó: esa sala no existe',
    'cerrado ese día': 'No se guardó: ese día NAVE Café está cerrado',
    'fuera de horario': 'No se guardó: está fuera del horario de NAVE Café',
    'fecha pasada': 'No se guardó: esa fecha ya pasó',
    'horario inválido': 'No se guardó: el horario no es válido (bloques de media hora)',
    'datos inválidos': 'No se guardó: hay datos que no se entienden'
  };
  return mapa[m] || ('No se guardó: ' + (m || 'motivo desconocido'));
}

/* ---------- lectura en bloque ---------- */

function leer_(sh) {
  var n = FILAS - 1;
  var v = sh.getRange(2, 1, n, 14).getValues();
  // C y D se leen como texto: las horas sueltas de Apps Script llegan con desfase de minutos
  var disp = sh.getRange(2, C.DESDE + 1, n, 2).getDisplayValues();
  var crudo = sh.getRange(2, C.DESDE + 1, n, 2).getValues();
  for (var i = 0; i < n; i++) {
    v[i][C.DESDE] = minutos_(disp[i][0]);   // minutos desde medianoche, o null
    v[i][C.HASTA] = minutos_(disp[i][1]);
    // hora escrita de una forma que no se entiende («9am», «9»): se guarda tal cual para no borrarla
    var ilegibleD = String(disp[i][0]).trim() !== '' && v[i][C.DESDE] === null;
    var ilegibleH = String(disp[i][1]).trim() !== '' && v[i][C.HASTA] === null;
    if (ilegibleD || ilegibleH) v[i].ilegible = { d: crudo[i][0], h: crudo[i][1] };
  }
  return { v: v, sucio: {}, nuevas: {}, pendientes: {} };
}

// "9:00 AM" / "9:00 a. m." / "14:30" -> minutos (o null si está vacío o no se entiende)
function minutos_(t) {
  t = String(t || '').trim().toLowerCase();
  var m = t.match(/^(\d{1,2}):(\d{2})(?::\d{2})?\s*(a|p)?/);
  if (!m) return null;
  var h = +m[1], mi = +m[2];
  if (m[3] === 'p' && h < 12) h += 12;
  if (m[3] === 'a' && h === 12) h = 0;
  return h * 60 + mi;
}

// solo los dígitos: «+503 7100-0000», 50371000000 y 71000000 con «+» perdido no deben verse como cambio
function digitos_(t) { return String(t === null || t === undefined ? '' : t).replace(/\D/g, ''); }

function fechaTexto_(d) {
  return (d instanceof Date) ? Utilities.formatDate(d, ZONA, 'yyyy-MM-dd') : '';
}

var COLS_DATOS = [C.FECHA, C.SALA, C.DESDE, C.HASTA, C.PERS, C.NOMBRE, C.TEL, C.ESTADO, C.ORIGEN, C.TOTAL, C.SYNC, C.ID];

function filaVacia_(f) {
  if (f.ilegible) return false;
  for (var k = 0; k < COLS_DATOS.length; k++) {
    var x = f[COLS_DATOS[k]];
    if (x !== '' && x !== null && x !== undefined) return false;
  }
  return true;
}

/* ---------- hoja -> Supabase ---------- */

/** Reservas anotadas a mano -> Supabase; cancelaciones -> Supabase. Cada resultado se escribe al momento. */
function subir_(sh, est) {
  var v = est.v;
  for (var i = 0; i < v.length; i++) {
    var f = v[i];
    var fecha = f[C.FECHA], sala = f[C.SALA], pers = f[C.PERS], nombre = f[C.NOMBRE];
    var estado = f[C.ESTADO], id = f[C.ID], sync = String(f[C.SYNC] || '');
    if (!fecha || !sala) continue;
    if (!estado) {                                   // Estado vacío = Confirmada
      estado = 'Confirmada'; f[C.ESTADO] = estado;
      sh.getRange(i + 2, C.ESTADO + 1).setValue(estado);
    }
    if (sala === 'Hangar') {
      if (sync !== 'Solo en la hoja (Hangar)') marcar_(sh, est, i, 'Solo en la hoja (Hangar)');
      continue;
    }
    if (!id) {
      if (estado === 'Cancelada') continue;
      var hIni = f[C.DESDE], hFin = f[C.HASTA];
      if (f.ilegible) { marcar_(sh, est, i, 'Hora no entendida. Escribe por ejemplo 9:00 AM o 14:30'); continue; }
      if (!(fecha instanceof Date) || hIni === null || hFin === null || !pers || !nombre) {
        marcar_(sh, est, i, 'Faltan datos para guardar'); continue;
      }
      if (hFin <= hIni) { marcar_(sh, est, i, '✗ Hasta debe ser después de Desde'); continue; }
      var r = llamar_({ accion: 'reservar', datos: {
        fecha: fechaTexto_(fecha), hora_inicio: hIni / 60, horas: (hFin - hIni) / 60,
        sala: sala, personas: Number(pers), nombre: String(nombre), telefono: String(f[C.TEL] || ''), origen: 'equipo' } });
      if (r && r.ok) {
        f[C.ORIGEN] = 'equipo';
        if (r.total != null) f[C.TOTAL] = r.total;
        est.nuevas[r.id] = true;
        // se guarda al instante: si algo falla después, esta reserva no se vuelve a enviar
        sh.getRange(i + 2, C.ORIGEN + 1).setValue('equipo');
        if (r.total != null) sh.getRange(i + 2, C.TOTAL + 1).setValue(r.total);
        marcar_(sh, est, i, '✓ Guardada ' + hora_(new Date()), r.id);
      } else {
        marcar_(sh, est, i, '✗ ' + motivo_(r && r.motivo, sala));
      }
    } else if (estado === 'Cancelada' && sync.indexOf('Cancelada') < 0) {
      var c = llamar_({ accion: 'cancelar', datos: { id: id } });
      if (c && c.ok) marcar_(sh, est, i, '✓ Cancelada ' + hora_(new Date()));
      else { est.pendientes[id] = true; marcar_(sh, est, i, '✗ No se canceló: ' + String((c && c.motivo) || 'error desconocido')); }
    }
  }
}

function marcar_(sh, est, i, texto, id) {
  if (est.v[i][C.SYNC] !== texto) {
    est.v[i][C.SYNC] = texto;
    sh.getRange(i + 2, C.SYNC + 1).setValue(texto);
  }
  if (id !== undefined) { est.v[i][C.ID] = id; sh.getRange(i + 2, C.ID + 1).setValue(id); }
}

/* ---------- Supabase -> hoja ---------- */

function bajar_(sh, est) {
  var desde = Utilities.formatDate(new Date(Date.now() - DIAS_ATRAS * 86400000), ZONA, 'yyyy-MM-dd');
  var r = llamar_({ accion: 'listar', datos: { desde: desde } });
  if (!r || !r.ok) throw new Error((r && r.motivo) || 'No se pudo leer Supabase');
  var v = est.v;
  var reservas = r.reservas || [];

  // 1) limpieza: borradas en Supabase y vencidas (12 meses)
  var existe = {};
  reservas.forEach(function (b) { existe[b.id] = true; });
  var corte = new Date(); corte.setMonth(corte.getMonth() - MESES_GUARDAR);
  var ventana = Utilities.parseDate(desde, ZONA, 'yyyy-MM-dd');
  var porId = {};
  for (var i = 0; i < v.length; i++) {
    var fecha = v[i][C.FECHA], id = v[i][C.ID];
    if (fecha instanceof Date) {
      var vencida = fecha < corte;
      var borrada = id && fecha >= ventana && !existe[id];
      if (vencida || borrada) { vaciar_(v[i]); est.sucio[i] = true; continue; }
    }
    if (id) porId[id] = i;
  }

  // 2) altas y cambios
  var libres = [];
  for (var j = 0; j < v.length; j++) if (filaVacia_(v[j])) libres.push(j);
  var sig = 0;

  reservas.forEach(function (b) {
    var ini = new Date(b.inicio), fin = new Date(b.fin);
    var sup = {
      fecha: Utilities.formatDate(ini, ZONA, 'yyyy-MM-dd'),
      desde: minutos_(Utilities.formatDate(ini, ZONA, 'H:mm')),
      hasta: minutos_(Utilities.formatDate(fin, ZONA, 'H:mm')),
      sala: b.sala, personas: b.personas, nombre: b.nombre, telefono: b.telefono || '',
      estado: b.estado === 'cancelada' ? 'Cancelada' : 'Confirmada'
    };
    var pos = porId[b.id];
    if (pos === undefined) {                      // reserva nueva (la tomó el agente): solo en una fila vacía de verdad
      if (sig >= libres.length) return;
      pos = libres[sig++];
      escribir_(v[pos], sup, b);
      est.sucio[pos] = true;
      return;
    }
    if (est.pendientes[b.id]) return;             // cancelación sin confirmar: no se toca
    var f = v[pos];
    var mismosDatos = fechaTexto_(f[C.FECHA]) === sup.fecha && f[C.DESDE] === sup.desde && f[C.HASTA] === sup.hasta &&
      f[C.SALA] === sup.sala && Number(f[C.PERS]) === Number(sup.personas) &&
      String(f[C.NOMBRE]).trim() === String(sup.nombre).trim() && digitos_(f[C.TEL]) === digitos_(sup.telefono);
    if (est.nuevas[b.id]) {                        // recién creada desde la hoja: se toma lo que guardó Supabase (p. ej. 30 min extra)
      if (!mismosDatos || f[C.ESTADO] !== sup.estado) { escribir_(f, sup, b); est.sucio[pos] = true; }
      return;
    }
    if (mismosDatos && f[C.ESTADO] === sup.estado) {   // al día: solo refresca total, origen y la nota
      var tot = b.total == null ? '' : b.total, ori = b.origen || '';
      var nota = (sup.estado === 'Cancelada' ? '✓ Cancelada ' : '✓ Al día ') + hora_(new Date());
      var s = String(f[C.SYNC]);
      var cambia = String(f[C.TOTAL]) !== String(tot) || f[C.ORIGEN] !== ori;
      if (cambia) { f[C.TOTAL] = tot; f[C.ORIGEN] = ori; est.sucio[pos] = true; }
      if (s.indexOf('✓') !== 0 && s.indexOf('⚠') !== 0) { f[C.SYNC] = nota; est.sucio[pos] = true; }
      return;
    }
    // La fila no coincide con Supabase. Manda Supabase. Si solo cambió el estado a Cancelada (la cancelaron allá), se acepta sin aviso;
    // si no, alguien editó la reserva en la hoja: se deshace y se avisa.
    var soloCancelada = mismosDatos && sup.estado === 'Cancelada';
    escribir_(f, sup, b);
    if (!soloCancelada) f[C.SYNC] = AVISO_CAMBIO + ' (' + hora_(new Date()) + ')';
    est.sucio[pos] = true;
  });

  volcar_(sh, est);
}

function vaciar_(f) {
  delete f.ilegible;
  COLS_DATOS.forEach(function (k) { f[k] = ''; });
}

function escribir_(f, sup, b) {
  delete f.ilegible;
  f[C.FECHA] = Utilities.parseDate(sup.fecha, ZONA, 'yyyy-MM-dd');
  f[C.SALA] = sup.sala;
  f[C.DESDE] = sup.desde;
  f[C.HASTA] = sup.hasta;
  f[C.PERS] = sup.personas;
  f[C.NOMBRE] = sup.nombre;
  f[C.TEL] = sup.telefono;
  f[C.ESTADO] = sup.estado;
  f[C.ORIGEN] = b.origen || '';
  f[C.TOTAL] = b.total == null ? '' : b.total;
  f[C.ID] = b.id;
  f[C.SYNC] = (sup.estado === 'Cancelada' ? '✓ Cancelada ' : '✓ Al día ') + hora_(new Date());
}

/** Escribe en bloque y solo si algo cambió. Las fórmulas (E y L) no se tocan. */
function volcar_(sh, est) {
  var filas = Object.keys(est.sucio).map(Number).sort(function (a, b) { return a - b; });
  if (!filas.length) return;
  var v = est.v;
  var fr = function (min) { return (min === null || min === '') ? '' : min / 1440; };
  var p = filas[0], q = filas[filas.length - 1], k = q - p + 1;
  var a = [], b = [], c = [];
  for (var i = p; i <= q; i++) {
    var f = v[i];
    var dd = f[C.DESDE], hh = f[C.HASTA];
    if (f.ilegible) { if (dd === null) dd = f.ilegible.d; else dd = fr(dd); if (hh === null) hh = f.ilegible.h; else hh = fr(hh); }
    else { dd = fr(dd); hh = fr(hh); }
    a.push([f[C.FECHA], f[C.SALA], dd, hh]);                      // A..D
    b.push([f[C.PERS], f[C.NOMBRE], f[C.TEL], f[C.ESTADO], f[C.ORIGEN], f[C.TOTAL]]);     // F..K
    c.push([f[C.SYNC], f[C.ID]]);                                                         // M..N
  }
  sh.getRange(p + 2, 1, k, 4).setValues(a);
  sh.getRange(p + 2, 6, k, 6).setValues(b);
  sh.getRange(p + 2, 13, k, 2).setValues(c);
}

function hora_(d) { return Utilities.formatDate(d, ZONA, 'h:mm a'); }

/** Deja la pestaña con FILAS filas, con el mismo formato, listas y fórmulas que la fila 250. */
function extenderFilas_() {
  var sh = SpreadsheetApp.getActive().getSheetByName(HOJA);
  var actual = sh.getMaxRows();
  if (actual < FILAS) sh.insertRowsAfter(actual, FILAS - actual);
  var ultima = 250;
  var origen = sh.getRange(ultima, 1, 1, 14);
  var destino = sh.getRange(ultima + 1, 1, FILAS - ultima, 14);
  origen.copyTo(destino, SpreadsheetApp.CopyPasteType.PASTE_FORMAT, false);
  origen.copyTo(destino, SpreadsheetApp.CopyPasteType.PASTE_DATA_VALIDATION, false);
  sh.getRange(ultima, 5, 1, 1).copyTo(sh.getRange(ultima + 1, 5, FILAS - ultima, 1), SpreadsheetApp.CopyPasteType.PASTE_FORMULA, false);
  sh.getRange(ultima, 12, 1, 1).copyTo(sh.getRange(ultima + 1, 12, FILAS - ultima, 1), SpreadsheetApp.CopyPasteType.PASTE_FORMULA, false);
}
