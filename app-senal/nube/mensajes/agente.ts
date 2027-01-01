// Lo único que la app puede pedirle al agente de respuestas. La base acepta más ajustes, pero aquí no pasan.
export const COMANDOS = new Set(["/salas", "/precios", "/incluye", "/ubicacion", "/info", "/espacio", "/todo", "/disponible", "/ocupada", "/confirmada", "/pago", "/recordatorio", "/cancelada", "/evento", "/cotizacion", "/robot", "/persona"]);
// Solo la información fija puede salir sola. Lo que compromete disponibilidad, dinero o una reserva siempre lo envía una persona desde la app.
const FIJAS = new Set(["/salas", "/precios", "/incluye", "/ubicacion", "/info", "/espacio", "/todo", "/robot", "/persona"]);
const MODOS = new Set(["apagado", "sugerir"]), ESTADOS = new Set(["usada", "editada", "descartada"]);
type Mapa = Record<string, unknown>;
const esMapa = (x: unknown): x is Mapa => typeof x === "object" && x !== null && !Array.isArray(x);

/// Las reglas que la app necesita ver.
export function reglas(r: any) {
  return { encendido: r?.encendido === true, houston_activo: r?.houston_activo !== false, por_plantilla: esMapa(r?.por_plantilla) ? r.por_plantilla : {} };
}
/// Lo que se puede cambiar, o null si algo no está permitido. Un tipo de respuesta que no viene se queda como estaba.
export function cambios(c: any, actual: any): Mapa | null {
  const d: Mapa = {};
  for (const k of ["encendido", "houston_activo"]) if (c?.[k] !== undefined) { if (typeof c[k] !== "boolean") return null; d[k] = c[k]; }
  if (c?.por_plantilla !== undefined) {
    if (!esMapa(c.por_plantilla) || !Object.entries(c.por_plantilla).every(([k, v]) => COMANDOS.has(k) && (MODOS.has(v as string) || (v === "automatico" && FIJAS.has(k))))) return null;
    d.por_plantilla = { ...reglas(actual).por_plantilla, ...c.por_plantilla };
  }
  return Object.keys(d).length ? d : null;
}
export function sugerencias(r: any) {
  const l = Array.isArray(r?.sugerencias) ? r.sugerencias : [];
  return { sugerencias: l.map((s: any) => ({ mensaje_id: s.mensaje_id, accion: s.accion, plantilla: s.plantilla ?? "", texto: s.texto ?? "", razon: s.razon ?? "" })) };
}
const hora = (x: unknown) => (typeof x === "string" && !isNaN(Date.parse(x)) ? x : null), corto = (x: unknown, n: number) => (typeof x === "string" && x ? x.slice(0, n) : null);
/// Quién lleva cada conversación. Pasan solo los campos acordados, así nada nuevo de la base llega a la app sin revisarlo.
export function conversaciones(r: any, ia: any = [], anulados: any = []) {
  const l = Array.isArray(r?.conversaciones) ? r.conversaciones : [];
  // Lo que la IA escribió en Facebook e Instagram. La app lee esos canales directo de Meta y solo conoce el identificador del mensaje.
  const suyos = new Map((Array.isArray(ia) ? ia : []).map((x: any) => [`${x?.canal}:${x?.contacto}`, (Array.isArray(x?.mensajes) ? x.mensajes : []).filter((m: unknown) => typeof m === "string")]));
  // «reactivable» le dice a la app que la base ya sabe devolverle una conversación a la IA. «reactivable_redes», que este servicio también pasa el canal.
  return { activo: r?.activo === true, reactivable: r?.reactivable === true, reactivable_redes: r?.reactivable === true,
    // Lo que la persona anuló en Facebook o Instagram: la app borra su copia.
    anulados: (Array.isArray(anulados) ? anulados : []).filter((x: any) => (x?.canal === "facebook" || x?.canal === "instagram") && typeof x.contacto === "string" && typeof x.id === "string").map((x: any) => ({ canal: x.canal, contacto: x.contacto, id: x.id })),
    conversaciones: l.filter((x: any) => typeof x?.contacto === "string" && (x.lleva === "ia" || x.lleva === "persona")).map((x: any) => ({
    marca: x.marca, canal: x.canal === "facebook" || x.canal === "instagram" ? x.canal : "whatsapp", contacto: x.contacto, lleva: x.lleva, motivo: corto(x.motivo, 40), procesando: x.procesando === true, escalo: hora(x.escalo), razon: corto(x.razon, 200), reactivada: hora(x.reactivada),
    envios: (Array.isArray(x.envios) ? x.envios : []).filter((e: unknown) => typeof e === "string"), mensajes_ia: suyos.get(`${x.canal}:${x.contacto}`) ?? [],
    reserva: esMapa(x.reserva) && hora(x.reserva.inicio) ? { estado: corto(x.reserva.estado, 20), sala: corto(x.reserva.sala, 60), inicio: x.reserva.inicio, fin: hora(x.reserva.fin) } : null,
  })) };
}
/// Devolverle una conversación a la IA, o dejarla como estaba. Sin canal es WhatsApp, como lo pide la app 1.3.4 y anteriores.
export function reactivacion(c: any): Mapa | null {
  const canal = c?.canal ?? "whatsapp";
  return ["cafe", "systems"].includes(c?.marca) && ["whatsapp", "facebook", "instagram"].includes(canal) && typeof c.contacto === "string" && c.contacto.length > 0 && c.contacto.length <= 200 && typeof c.activa === "boolean" ? { marca: c.marca, canal, contacto: c.contacto, activa: c.activa } : null;
}
export function cierre(c: any): Mapa | null {
  return typeof c?.mensaje_id === "string" && c.mensaje_id.length > 0 && c.mensaje_id.length <= 300 && ESTADOS.has(c.estado) ? { mensaje_id: c.mensaje_id, estado: c.estado } : null;
}
