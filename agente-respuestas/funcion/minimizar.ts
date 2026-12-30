// Lo que sale hacia OpenAI: solo texto, sin nombre, teléfono, correo ni identificador.
export const quitarDatos = (t: unknown): string => String(t ?? "")
  .replace(/(?<!\d)\d(?:[ -]?\d){12,18}(?!\d)/g, "[tarjeta]")
  .replace(/(?<!\d)\d{8}\s*-?\s*\d(?!\d)/g, "[dui]")
  .replace(/[\w.+-]+@[\w-]+(\.[\w-]+)+/g, "[correo]")
  .replace(/\+?\d[\d\s().-]{6,}\d/g, "[número]")
  .replace(/https?:\/\/\S+/g, "[enlace]");

export const hoyTexto = (d: Date): string => { const f = new Intl.DateTimeFormat("es-SV", { timeZone: "America/El_Salvador", weekday: "long", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(d); const g = (t: string) => f.find((x) => x.type === t)?.value ?? ""; return `${g("year")}-${g("month")}-${g("day")} (${g("weekday")})`; };

export function armarConversacion(mensajes: { autor: string; texto: string }[], max = 6, hoy?: string, pista = ""): string {
  // Los pies de las fotos de salas no cuentan como conversaci\u00f3n.
  const lineas = mensajes.filter((m) => !/^.{3,40} \u00b7 hasta \d+ personas \u00b7 \$\d+ la hora$/.test(String(m.texto ?? ""))).slice(-max).map((m) => `${m.autor === "cliente" ? "Cliente" : "NAVE"}: ${quitarDatos(m.texto).slice(0, 700)}`);
  // Las marcas avisan al modelo que lo de adentro es de un tercero.
  return `${hoy ? `Fecha de hoy en El Salvador: ${hoy}.\n` : ""}${pista ? `${pista}\n` : ""}<conversacion>\n${lineas.join("\n")}\n</conversacion>\nPropón la respuesta en el formato JSON indicado.`;
}
