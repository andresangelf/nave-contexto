// Lo que sale hacia OpenAI: solo texto, sin nombre, teléfono, correo ni identificador.
export const quitarDatos = (t: unknown): string => String(t ?? "")
  .replace(/(?<!\d)\d(?:[ -]?\d){12,18}(?!\d)/g, "[tarjeta]")
  .replace(/(?<!\d)\d{8}\s*-?\s*\d(?!\d)/g, "[dui]")
  .replace(/[\w.+-]+@[\w-]+(\.[\w-]+)+/g, "[correo]")
  .replace(/\+?\d[\d\s().-]{6,}\d/g, "[número]")
  .replace(/https?:\/\/\S+/g, "[enlace]");

export const hoyTexto = (d: Date): string => { const f = new Intl.DateTimeFormat("es-SV", { timeZone: "America/El_Salvador", weekday: "long", year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(d); const g = (t: string) => f.find((x) => x.type === t)?.value ?? ""; return `${g("year")}-${g("month")}-${g("day")} (${g("weekday")})`; };

const PIE_FOTO = /^(.{3,40} \u00b7 hasta \d+ personas \u00b7 \$\d+ la hora|Así se vería .{3,40} en .{3,20} para \d+ personas?\.)$/;
/** La última lista numerada que mostró NAVE (salas o distribuciones), solo si es lo último que dijo: así «la 2» se entiende aunque la lista ya no entre en los 6 mensajes. */
export function pistaLista(mensajes: { autor: string; texto: string }[]): string {
  const nave = mensajes.filter((m) => m.autor !== "cliente" && !PIE_FOTO.test(String(m.texto ?? "")));
  const ult = nave[nave.length - 1]; if (!ult) return "";
  if (/Para dejar tu reserva lista|Ese número de DUI/.test(ult.texto)) return "";
  const filas = String(ult.texto ?? "").split("\n").map((l) => /^(\d)\. (.{2,80})$/.exec(l.trim())).filter(Boolean).map((x) => `${x![1]}. ${x![2].replace(/^Formato /i, "").split(":")[0].split(",")[0]}`);
  return filas.length >= 2 ? `NAVE acaba de mostrar una lista numerada de opciones (${filas.join("; ")}). Si la persona responde con un número, «la de $20» o un nombre, se refiere a esa lista.` : "";
}
export function armarConversacion(mensajes: { autor: string; texto: string }[], max = 6, hoy?: string): string {
  const pista = pistaLista(mensajes);
  const lineas = mensajes.filter((m) => !PIE_FOTO.test(String(m.texto ?? ""))).slice(-max).map((m) => `${m.autor === "cliente" ? "Cliente" : "NAVE"}: ${quitarDatos(m.texto).slice(0, 700)}`);
  // Las marcas avisan al modelo que lo de adentro es de un tercero.
  return `${hoy ? `Fecha de hoy en El Salvador: ${hoy}.\n` : ""}${pista ? `${pista}\n` : ""}<conversacion>\n${lineas.join("\n")}\n</conversacion>\nPropón la respuesta en el formato JSON indicado.`;
}
