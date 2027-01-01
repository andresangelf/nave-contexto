// Decide qué hacer con la propuesta del modelo. Código común y corriente: el modelo no puede cambiar estas reglas.
export type Propuesta = { intencion: string; plantilla: string; campos: Record<string, string>; borrador: string; necesita_humano: boolean; motivo: string; confianza: number };
export type Reglas = { encendido: boolean; reservas_activas?: boolean; politica_publicada?: boolean; houston_activo?: boolean; umbral?: number; limite_por_hora?: number; distribuciones?: Record<string, string[]> | null; mensajes_modelo?: number; por_plantilla?: Record<string, string> };
export type Contexto = { adjuntos?: boolean; adjuntoVacio?: boolean; canal?: string; autosRecientes?: number; contactoBloqueado?: boolean; ventanaAbierta?: boolean; faltan?: string[]; conversacionNueva?: boolean };
export type Decision = { accion: "nada" | "sugerir" | "automatico" | "avisar"; razon: string };

// Estas respuestas comprometen a NAVE (disponibilidad, plata, reservas): NUNCA salen solas, diga lo que diga la base de datos.
export const NUNCA_AUTO = new Set(["/disponible", "/ocupada", "/confirmada", "/pago", "/recordatorio", "/cancelada", "/cotizacion"]);
// Lo único que puede salir solo, y solo si la regla lo pone en «automatico»: información fija, sin compromisos.
export const PUEDE_AUTO = new Set(["/info", "/ubicacion", "/incluye", "/precios", "/espacio", "/todo", "/salas", "/persona", "/robot", "/reservada", "/dui", "/evento"]);
// /reservada la pone el código solo después de guardar la reserva; el modelo no puede elegirla.
export const PLANTILLAS_VALIDAS = new Set([...NUNCA_AUTO, ...PUEDE_AUTO].filter((x) => x !== "/reservada"));
export const CAMPOS = ["sala", "fecha", "hora_inicio", "hora_fin", "personas", "total", "otra_sala", "otra_hora", "numero", "horas", "nombre", "fecha_iso", "hora_decimal", "distribucion", "empresa", "metodo_pago"] as const;

export function limpiarSalida(x: string): Propuesta | null {
  const i = x.indexOf("{"), j = x.lastIndexOf("}");
  if (i < 0 || j < i) return null;
  let o: any;
  try { o = JSON.parse(x.slice(i, j + 1)); } catch { return null; }
  if (typeof o !== "object" || o === null) return null;
  const campos: Record<string, string> = {};
  for (const k of CAMPOS) if (typeof o.campos?.[k] === "string" || typeof o.campos?.[k] === "number") campos[k] = String(o.campos[k]).slice(0, 60);
  return {
    intencion: String(o.intencion ?? "otro").slice(0, 30),
    plantilla: PLANTILLAS_VALIDAS.has(o.plantilla) ? o.plantilla : "",
    campos,
    borrador: typeof o.borrador === "string" ? o.borrador.slice(0, 1000) : "",
    necesita_humano: o.necesita_humano === true,
    motivo: String(o.motivo ?? "").slice(0, 160),
    confianza: Math.min(1, Math.max(0, Number(o.confianza) || 0)),
  };
}

export function decidir(r: Propuesta | null, reglas: Reglas, c: Contexto): Decision {
  if (!reglas?.encendido) return { accion: "nada", razon: "El agente está apagado." };
  if (!r) return { accion: "avisar", razon: "La respuesta del modelo no se pudo leer." };
  if (c.contactoBloqueado) return { accion: "nada", razon: "La persona está excluida del agente." };
  if (c.adjuntos) return { accion: "avisar", razon: c.adjuntoVacio ? `${c.canal === "instagram" ? "Instagram" : c.canal === "facebook" ? "Facebook" : "WhatsApp"} no entregó el contenido de este mensaje.` : "Trae foto, audio o documento." };
  if (r.necesita_humano) return { accion: "avisar", razon: r.motivo || "El modelo pide a una persona." };
  if (!r.plantilla) return { accion: r.borrador ? "sugerir" : "avisar", razon: "Sin plantilla aprobada." };
  const modo = reglas.por_plantilla?.[r.plantilla] ?? "apagado";
  if (modo === "apagado") return { accion: "nada", razon: `${r.plantilla} está apagada.` };
  if (modo === "sugerir") return { accion: "sugerir", razon: "Modo sugerir." };
  // modo === 'automatico'. Si Houston atiende este número, jamás contesta solo: contestarían los dos.
  if (reglas.houston_activo !== false) return { accion: "sugerir", razon: "Houston atiende este número: el agente solo sugiere." };
  if (c.conversacionNueva !== true) return { accion: "sugerir", razon: "Conversación que ya existía o con una persona del equipo: solo sugiere." };
  if (NUNCA_AUTO.has(r.plantilla) || !PUEDE_AUTO.has(r.plantilla)) return { accion: "sugerir", razon: "Esta respuesta nunca sale sola." };
  if (r.confianza < (reglas.umbral ?? 0.9)) return { accion: "sugerir", razon: "Confianza baja." };
  if (c.faltan?.length) return { accion: "sugerir", razon: `Faltan datos: ${c.faltan.join(", ")}.` };
  if (!c.ventanaAbierta) return { accion: "sugerir", razon: "Pasaron más de 24 horas del último mensaje." };
  if ((c.autosRecientes ?? 0) >= (reglas.limite_por_hora ?? 2)) return { accion: "sugerir", razon: "Ya salieron respuestas automáticas a esta persona hace poco." };
  return { accion: "automatico", razon: "Cumple todas las condiciones." };
}
