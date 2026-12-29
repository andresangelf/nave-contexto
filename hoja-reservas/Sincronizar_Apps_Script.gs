/**
 * NAVE Café · Reservas de salas · Sincronización con Supabase
 *
 * Se pega en la hoja: Extensiones > Apps Script. Ver INSTRUCCIONES.md.
 * La hoja NO guarda ninguna llave de Supabase. Habla con la función
 * "hoja-reservas" usando un código propio (HOJA_TOKEN) que vive solo en
 * Propiedades del script (aquí) y en Secretos de la función (Supabase).
 *
 * Columnas de la pestaña Reservas:
 *  A Fecha  B Sala  C Desde  D Hasta  E Horas(fórmula)  F Personas  G Nombre
 *  H Teléfono  I Estado  J Origen  K Total  L Aviso(fórmula)  M Sincronización  N ID
 */
var URL_FUNCION = 'https://paiucfqvbgfdzdmcxhxj.supabase.co/functions/v1/hoja-reservas';
var ZONA = 'America/El_Salvador';
var HOJA = 'Reservas';
var FILAS = 1000;          // la hoja se extiende hasta aquí
var DIAS_ATRAS = 365;      // se compara con Supabase todo lo guardado (12 meses)
var MESES_GUARDAR = 12;    // política de privacidad: se borra 12 meses después de la fecha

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
  extenderFormulas_();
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
    var sh = SpreadsheetApp.getActive().getSheetByName(HOJA);
    subir_(sh);
    bajar_(sh);
  } catch (e) {
    SpreadsheetApp.getActive().toast(String(e.message || e), 'NAVE · Sincronización', 8);
  } finally { lock.releaseLock(); }
}

/** Reservas anotadas a mano -> Supabase; cancelaciones -> Supabase. */
function subir_(sh) {
  var n = FILAS - 1;
  var v = sh.getRange(2, 1, n, 14).getValues();
  for (var i = 0; i < n; i++) {
    var f = v[i], fila = i + 2;
    var fecha = f[0], sala = f[1], desde = f[2], hasta = f[3], pers = f[5], nombre = f[6];
    var estado = f[8], id = f[13], sync = String(f[12] || '');
    if (!fecha || !sala) continue;
    if (sala === 'Hangar') { if (sync !== 'Solo en la hoja (Hangar)') sh.getRange(fila, 13).setValue('Solo en la hoja (Hangar)'); continue; }
    if (!id) {
      if (estado === 'Cancelada') continue;
      if (!(fecha instanceof Date) || !(desde instanceof Date) || !(hasta instanceof Date) || !pers || !nombre) {
        sh.getRange(fila, 13).setValue('Faltan datos para guardar'); continue;
      }
      var hIni = horaDecimal_(desde), hFin = horaDecimal_(hasta);
      if (hFin <= hIni) { sh.getRange(fila, 13).setValue('✗ Hasta debe ser después de Desde'); continue; }
      var r = llamar_({ accion: 'reservar', datos: {
        fecha: Utilities.formatDate(fecha, ZONA, 'yyyy-MM-dd'), hora_inicio: hIni, horas: hFin - hIni,
        sala: sala, personas: Number(pers), nombre: String(nombre), telefono: String(f[7] || ''), origen: 'equipo' } });
      if (r.ok) {
        sh.getRange(fila, 14).setValue(r.id);
        if (r.total != null) sh.getRange(fila, 11).setValue(r.total);
        sh.getRange(fila, 10).setValue('equipo');
        sh.getRange(fila, 13).setValue('✓ Guardada ' + hora_(new Date()));
      } else {
        sh.getRange(fila, 13).setValue('✗ ' + (r.motivo || 'No se pudo guardar'));
      }
    } else if (estado === 'Cancelada' && sync.indexOf('Cancelada') < 0) {
      var c = llamar_({ accion: 'cancelar', datos: { id: id } });
      sh.getRange(fila, 13).setValue(c.ok ? '✓ Cancelada ' + hora_(new Date()) : '✗ ' + (c.motivo || 'No se pudo cancelar'));
    }
  }
}

/** Supabase -> hoja: reservas del agente y cambios. */
function bajar_(sh) {
  var desde = Utilities.formatDate(new Date(Date.now() - DIAS_ATRAS * 86400000), ZONA, 'yyyy-MM-dd');
  var r = llamar_({ accion: 'listar', datos: { desde: desde } });
  if (!r.ok) throw new Error(r.motivo || 'No se pudo leer Supabase');
  var n = FILAS - 1;
  limpiar_(sh, r.reservas || [], desde);
  var ids = sh.getRange(2, 14, n, 1).getValues().map(function (x) { return x[0]; });
  var libre = ids.indexOf('');
  (r.reservas || []).forEach(function (b) {
    var pos = ids.indexOf(b.id);
    if (pos < 0) { pos = libre; if (pos < 0) return; ids[pos] = b.id; libre = ids.indexOf(''); }
    var fila = pos + 2;
    var ini = new Date(b.inicio), fin = new Date(b.fin);
    var fecha = Utilities.formatDate(ini, ZONA, 'yyyy-MM-dd').split('-');
    sh.getRange(fila, 1).setValue(new Date(+fecha[0], +fecha[1] - 1, +fecha[2]));
    sh.getRange(fila, 2).setValue(b.sala);
    sh.getRange(fila, 3).setValue(hora_(ini, true));
    sh.getRange(fila, 4).setValue(hora_(fin, true));
    sh.getRange(fila, 6).setValue(b.personas);
    sh.getRange(fila, 7).setValue(b.nombre);
    sh.getRange(fila, 8).setValue(b.telefono || '');
    sh.getRange(fila, 9).setValue(b.estado === 'cancelada' ? 'Cancelada' : 'Confirmada');
    sh.getRange(fila, 10).setValue(b.origen || '');
    sh.getRange(fila, 11).setValue(b.total == null ? '' : b.total);
    sh.getRange(fila, 13).setValue((b.estado === 'cancelada' ? '✓ Cancelada ' : '✓ Al día ') + hora_(new Date()));
    sh.getRange(fila, 14).setValue(b.id);
  });
}

/** Borra de la hoja lo que ya no existe en Supabase y lo que pasó el plazo de 12 meses. */
function limpiar_(sh, reservas, desde) {
  var n = FILAS - 1;
  var existe = {};
  reservas.forEach(function (b) { existe[b.id] = true; });
  var corte = new Date(); corte.setMonth(corte.getMonth() - MESES_GUARDAR);
  var ventana = new Date(desde + 'T00:00:00');
  var datos = sh.getRange(2, 1, n, 14).getValues();
  for (var i = 0; i < n; i++) {
    var fecha = datos[i][0], id = datos[i][13];
    if (!fecha || !(fecha instanceof Date)) continue;
    var vencida = fecha < corte;
    var borradaEnSupabase = id && fecha >= ventana && !existe[id];
    if (vencida || borradaEnSupabase) {
      var fila = i + 2;
      sh.getRange(fila, 1, 1, 4).clearContent();
      sh.getRange(fila, 6, 1, 6).clearContent();   // F..K
      sh.getRange(fila, 13, 1, 2).clearContent();  // M..N
    }
  }
}

// hora como fracción de día (para que la celda se vea 9:00 AM)
function hora_(d, comoFraccion) {
  if (!comoFraccion) return Utilities.formatDate(d, ZONA, 'h:mm a');
  var p = Utilities.formatDate(d, ZONA, 'H:m').split(':');
  return (+p[0] * 60 + +p[1]) / 1440;
}
// hora de una celda de tiempo, en horas decimales (14.5 = 2:30 p. m.)
function horaDecimal_(d) {
  var z = SpreadsheetApp.getActive().getSpreadsheetTimeZone();
  var p = Utilities.formatDate(d, z, 'H:m').split(':');
  return +p[0] + (+p[1]) / 60;
}

/** Deja fórmulas, formato y listas de la pestaña Reservas hasta la fila 1000. */
function extenderFormulas_() {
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
