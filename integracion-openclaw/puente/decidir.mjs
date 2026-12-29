// Decide qué hacer con la propuesta del agente. Es código común y corriente: el modelo no puede cambiar estas reglas.
// Resultado: { accion: 'nada'|'sugerir'|'automatico'|'avisar', razon }

// Estas respuestas comprometen a NAVE (disponibilidad, plata, reservas): NUNCA salen solas, diga lo que diga la nube.
export const NUNCA_AUTO = new Set(['/disponible', '/ocupada', '/confirmada', '/pago', '/recordatorio', '/cancelada', '/evento'])
// Lo único que puede salir solo, y solo si la regla de la nube lo pone en «automatico». Información fija, sin compromisos.
export const PUEDE_AUTO = new Set(['/info', '/ubicacion', '/incluye', '/precios', '/espacio', '/todo', '/salas'])

export const PLANTILLAS_VALIDAS = new Set([...NUNCA_AUTO, ...PUEDE_AUTO])

export function limpiarSalida(x) {
  // Acepta JSON con texto alrededor, pero solo el primer objeto.
  const i = x.indexOf('{'), j = x.lastIndexOf('}')
  if (i < 0 || j < i) return null
  let o
  try { o = JSON.parse(x.slice(i, j + 1)) } catch { return null }
  if (typeof o !== 'object' || o === null) return null
  const campos = {}
  for (const k of ['sala', 'fecha', 'hora_inicio', 'hora_fin', 'personas', 'total', 'otra_sala', 'otra_hora', 'numero'])
    if (typeof o.campos?.[k] === 'string' || typeof o.campos?.[k] === 'number') campos[k] = String(o.campos[k]).slice(0, 60)
  const plantilla = PLANTILLAS_VALIDAS.has(o.plantilla) ? o.plantilla : ''
  return {
    intencion: String(o.intencion ?? 'otro').slice(0, 30),
    plantilla, campos,
    borrador: typeof o.borrador === 'string' ? o.borrador.slice(0, 1000) : '',
    necesita_humano: o.necesita_humano === true,
    motivo: String(o.motivo ?? '').slice(0, 160),
    confianza: Math.min(1, Math.max(0, Number(o.confianza) || 0)),
  }
}

// reglas: { encendido, houston_activo, espera_segundos, umbral, por_plantilla: { '/info': 'apagado'|'sugerir'|'automatico' }, limite_por_hora }
// contexto: { adjuntos, autosRecientes, contactoBloqueado, ventanaAbierta, faltan }
export function decidir(r, reglas, contexto) {
  if (!reglas?.encendido) return { accion: 'nada', razon: 'El agente está apagado.' }
  if (!r) return { accion: 'avisar', razon: 'La respuesta del agente no se pudo leer.' }
  if (contexto.contactoBloqueado) return { accion: 'nada', razon: 'La persona está excluida del agente.' }
  if (contexto.adjuntos) return { accion: 'avisar', razon: 'Trae foto, audio o documento.' }
  if (r.necesita_humano) return { accion: 'avisar', razon: r.motivo || 'El agente pide a una persona.' }
  if (!r.plantilla) return { accion: r.borrador ? 'sugerir' : 'avisar', razon: 'Sin plantilla aprobada.' }
  const modo = reglas.por_plantilla?.[r.plantilla] ?? 'apagado'
  if (modo === 'apagado') return { accion: 'nada', razon: `${r.plantilla} está apagada.` }
  if (modo === 'sugerir') return { accion: 'sugerir', razon: 'Modo sugerir.' }
  // Si Houston ya atiende este número, el agente jamás contesta solo: contestarían los dos.
  if (reglas.houston_activo) return { accion: 'sugerir', razon: 'Houston atiende este número: el agente solo sugiere.' }
  // modo === 'automatico': todas las condiciones tienen que cumplirse a la vez.
  if (NUNCA_AUTO.has(r.plantilla) || !PUEDE_AUTO.has(r.plantilla)) return { accion: 'sugerir', razon: 'Esta respuesta nunca sale sola.' }
  if (r.confianza < (reglas.umbral ?? 0.9)) return { accion: 'sugerir', razon: 'Confianza baja.' }
  if (contexto.faltan?.length) return { accion: 'sugerir', razon: `Faltan datos: ${contexto.faltan.join(', ')}.` }
  if (!contexto.ventanaAbierta) return { accion: 'sugerir', razon: 'Pasaron más de 24 horas del último mensaje.' }
  if ((contexto.autosRecientes ?? 0) >= (reglas.limite_por_hora ?? 2)) return { accion: 'sugerir', razon: 'Ya salieron respuestas automáticas a esta persona hace poco.' }
  return { accion: 'automatico', razon: 'Cumple todas las condiciones.' }
}
