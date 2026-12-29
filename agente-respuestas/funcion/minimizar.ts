// Lo que sale hacia OpenAI: solo texto, sin nombre, teléfono, correo ni identificador.
export const quitarDatos = (t: unknown): string => String(t ?? "")
  .replace(/[\w.+-]+@[\w-]+(\.[\w-]+)+/g, "[correo]")
  .replace(/\+?\d[\d\s().-]{6,}\d/g, "[número]")
  .replace(/https?:\/\/\S+/g, "[enlace]");

export function armarConversacion(mensajes: { autor: string; texto: string }[], max = 6): string {
  const lineas = mensajes.slice(-max).map((m) => `${m.autor === "cliente" ? "Cliente" : "NAVE"}: ${quitarDatos(m.texto).slice(0, 700)}`);
  // Las marcas avisan al modelo que lo de adentro es de un tercero.
  return `<conversacion>\n${lineas.join("\n")}\n</conversacion>\nPropón la respuesta en el formato JSON indicado.`;
}
