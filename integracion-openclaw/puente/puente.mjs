#!/usr/bin/env node
// NAVE · puente entre NAVE Señal (nube) y OpenClaw (loopback, en el servidor de NAVE). BORRADOR: no está conectado a nada.
// Solo hace conexiones SALIENTES: pide mensajes a la nube y le pregunta al agente local. Nunca abre un puerto.
// Uso real (cuando Ángel lo apruebe):  NAVE_AGENTE_ACTIVO=si node puente.mjs
// Prueba sin tocar nada:                node probar.mjs
import { randomUUID } from 'node:crypto'
import { armarConversacion } from './minimizar.mjs'
import { limpiarSalida, decidir } from './decidir.mjs'
import { leerPlantillas, llenar } from './plantillas.mjs'

// ---- Conexión con la nube de Señal (acciones nuevas, todavía no existen; ver nube-borrador/) ----
export const nubeHTTP = ({ url, llave }) => async (accion, datos = {}) => {
  const r = await fetch(url, { method: 'POST', headers: { 'content-type': 'application/json', 'x-nave-agente': llave }, body: JSON.stringify({ accion, ...datos }), signal: AbortSignal.timeout(15000) })
  if (!r.ok) throw new Error(`nube ${accion}: ${r.status}`)
  return r.json()
}

// ---- Conexión con OpenClaw local (Chat Completions, solo loopback) ----
export const agenteHTTP = ({ url = 'http://127.0.0.1:19789', token, agente = 'salas' }) => async (contenido, usuario) => {
  const u = new URL(url)
  if (!['127.0.0.1', 'localhost', '[::1]'].includes(u.hostname)) throw new Error('OpenClaw solo se usa por loopback.')
  const r = await fetch(`${url}/v1/chat/completions`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${token}` },
    body: JSON.stringify({ model: `openclaw/${agente}`, user: usuario, messages: [{ role: 'user', content: contenido }] }),
    signal: AbortSignal.timeout(90000),
  })
  if (!r.ok) throw new Error(`openclaw: ${r.status}`)
  return (await r.json()).choices?.[0]?.message?.content ?? ''
}

// ---- Un ciclo: pide pendientes, consulta al agente, decide y entrega ----
export async function ciclo({ nube, agente, plantillas, activoLocal }) {
  const reglas = await nube('agente_reglas')
  // Doble llave: la nube Y este servidor tienen que estar de acuerdo para que el agente trabaje.
  if (!activoLocal || !reglas?.encendido) return { procesados: 0, motivo: 'apagado' }
  const { pendientes = [] } = await nube('agente_pendientes', { limite: 10 })
  const informe = []
  for (const p of pendientes) {
    let r = null
    try {
      const texto = await agente(armarConversacion(p.mensajes), p.alias)
      r = limpiarSalida(texto)
    } catch (e) { informe.push({ id: p.mensaje_id, accion: 'avisar', razon: `Fallo del agente: ${e.message.slice(0, 60)}` }) ; await nube('agente_resultado', { mensaje_id: p.mensaje_id, accion: 'avisar', razon: 'El agente no respondió.' }); continue }
    const lleno = r?.plantilla ? llenar(plantillas.get(r.plantilla) ?? '', r.campos) : { texto: '', faltan: [] }
    // Para decidir si sale solo, [nombre] también cuenta como dato faltante: solo salen respuestas completas.
    const d = decidir(r, reglas, { adjuntos: p.adjuntos, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: lleno.faltan })
    const texto = r?.plantilla ? lleno.texto : (r?.borrador ?? '')
    const envio = d.accion === 'automatico' ? randomUUID() : undefined // la nube lo usa para no enviar dos veces
    await nube('agente_resultado', { mensaje_id: p.mensaje_id, accion: d.accion, razon: d.razon, plantilla: r?.plantilla ?? '', intencion: r?.intencion ?? '', confianza: r?.confianza ?? 0, texto: d.accion === 'nada' ? '' : texto, envio })
    informe.push({ id: p.mensaje_id, accion: d.accion, razon: d.razon })
  }
  return { procesados: pendientes.length, informe }
}

// ---- Arranque real ----
if (import.meta.url === `file://${process.argv[1]}`) {
  const e = process.env
  for (const k of ['NAVE_NUBE_URL', 'NAVE_AGENTE_LLAVE', 'OPENCLAW_TOKEN', 'NAVE_PLANTILLAS']) if (!e[k]) { console.error(`Falta ${k}`); process.exit(1) }
  const nube = nubeHTTP({ url: e.NAVE_NUBE_URL, llave: e.NAVE_AGENTE_LLAVE })
  const agente = agenteHTTP({ token: e.OPENCLAW_TOKEN, url: e.OPENCLAW_URL })
  const plantillas = leerPlantillas(e.NAVE_PLANTILLAS)
  for (;;) {
    try { const r = await ciclo({ nube, agente, plantillas, activoLocal: e.NAVE_AGENTE_ACTIVO === 'si' }); if (r.procesados) console.log(new Date().toISOString(), JSON.stringify(r.informe)) } // el registro nunca lleva el texto del cliente
    catch (x) { console.error('ciclo', x.message.slice(0, 120)) }
    await new Promise((r) => setTimeout(r, 15000))
  }
}
