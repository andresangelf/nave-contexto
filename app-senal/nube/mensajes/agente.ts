// Lo único que la app puede pedirle al agente de respuestas. La base acepta más ajustes, pero aquí no pasan.
export const COMANDOS = new Set(["/salas", "/precios", "/incluye", "/ubicacion", "/info", "/espacio", "/todo", "/disponible", "/ocupada", "/confirmada", "/pago", "/recordatorio", "/cancelada", "/evento"]);
// «automatico» no está: falta confirmar los términos de WhatsApp. Al agregarlo, /disponible, /ocupada, /confirmada, /pago, /recordatorio, /cancelada y /evento siguen fuera.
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
    if (!esMapa(c.por_plantilla) || !Object.entries(c.por_plantilla).every(([k, v]) => COMANDOS.has(k) && MODOS.has(v as string))) return null;
    d.por_plantilla = { ...reglas(actual).por_plantilla, ...c.por_plantilla };
  }
  return Object.keys(d).length ? d : null;
}
export function sugerencias(r: any) {
  const l = Array.isArray(r?.sugerencias) ? r.sugerencias : [];
  return { sugerencias: l.map((s: any) => ({ mensaje_id: s.mensaje_id, accion: s.accion, plantilla: s.plantilla ?? "", texto: s.texto ?? "", razon: s.razon ?? "" })) };
}
export function cierre(c: any): Mapa | null {
  return typeof c?.mensaje_id === "string" && c.mensaje_id.length > 0 && c.mensaje_id.length <= 300 && ESTADOS.has(c.estado) ? { mensaje_id: c.mensaje_id, estado: c.estado } : null;
}
