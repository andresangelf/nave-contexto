// Lee las respuestas aprobadas (whatsapp/respuestas_rapidas_salas.md) y llena sus [campos].
import { readFileSync } from 'node:fs'

export function leerPlantillas(ruta) {
  const mapa = new Map()
  let cmd = null, lineas = []
  const cerrar = () => { if (cmd) mapa.set(cmd, lineas.join('\n').replace(/\s+$/, '')) ; cmd = null; lineas = [] }
  for (const l of readFileSync(ruta, 'utf8').split('\n')) {
    const m = l.match(/^## (\/[a-z]+) · /)
    if (m) { cerrar(); cmd = m[1]; continue }
    if (/^#{1,2} /.test(l)) { cerrar(); continue }
    if (cmd && !l.startsWith('> Nota')) lineas.push(l)
  }
  cerrar()
  for (const [k, v] of mapa) mapa.set(k, v.trim())
  return mapa
}

// Cambia [campo] por su valor. Devuelve los campos que quedaron sin llenar.
const CLAVES = { sala: 'sala', fecha: 'fecha', hora: 'hora_inicio', total: 'total', numero: 'personas', 'otra sala': 'otra_sala', 'otra hora': 'otra_hora' }
export function llenar(texto, campos = {}, nombre = '') {
  const faltan = new Set()
  const salida = texto.replace(/\[([^\]]+)\]/g, (_, c) => {
    if (c === 'nombre') { if (nombre) return nombre; faltan.add(c); return `[${c}]` }
    const clave = CLAVES[c]
    const v = clave ? String(campos[clave] ?? '').trim() : ''
    if (v) return v
    faltan.add(c); return `[${c}]`
  })
  return { texto: salida, faltan: [...faltan] }
}
