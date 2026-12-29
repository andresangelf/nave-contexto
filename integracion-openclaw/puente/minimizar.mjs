// Lo que sale hacia el modelo: solo texto, sin nombre, teléfono, correo ni identificador real.
export const quitarDatos = (t) => String(t ?? '')
  .replace(/[\w.+-]+@[\w-]+(\.[\w-]+)+/g, '[correo]')
  .replace(/\+?\d[\d\s().-]{6,}\d/g, '[número]')
  .replace(/https?:\/\/\S+/g, '[enlace]')

export function armarConversacion(mensajes, max = 6) {
  const ult = mensajes.slice(-max)
  const lineas = ult.map((m) => `${m.autor === 'cliente' ? 'Cliente' : 'NAVE'}: ${quitarDatos(m.texto).slice(0, 700)}`)
  // Las marcas avisan al agente que lo de adentro es de un tercero.
  return `<conversacion>\n${lineas.join('\n')}\n</conversacion>\nPropón la respuesta en el formato JSON indicado.`
}
