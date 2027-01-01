// Mensajes directos de Facebook Messenger e Instagram. No toca la red ni la base: se prueba solo.
// Los comentarios públicos (campo «feed» / «comments») no se leen. Solo mensajes directos.
import { type Adjunto, type Aviso, clave } from "./leer.ts";

export type MensajeRed = { id: string; canal: "facebook" | "instagram"; cuenta_id: string; contacto: string; nombre: null; autor: "cliente" | "otro"; texto: string; adjuntos: Adjunto[]; fecha: string; estado: string | null };
/// Un mensaje que su autor anuló. Solo se sabe cuál era y de qué conversación.
export type Anulado = { id: string; canal: "facebook" | "instagram"; cuenta_id: string; contacto: string };

const CLASES: Record<string, string> = { image: "imagen", video: "video", audio: "audio", file: "archivo", location: "ubicacion" };
const fecha = (ms: unknown) => new Date(Number(ms) || Date.now()).toISOString();

/// «page» = Facebook Messenger; «instagram» = mensajes directos de Instagram. Lo demás se anota y se ignora.
export function leerRedes(cuerpo: any): { mensajes: MensajeRed[]; anulados: Anulado[]; avisos: Aviso[] } {
  const mensajes: MensajeRed[] = [], anulados: Anulado[] = [], avisos: Aviso[] = [];
  const canal = cuerpo?.object === "page" ? "facebook" : cuerpo?.object === "instagram" ? "instagram" : null;
  if (!canal) return { mensajes, anulados, avisos: [{ tipo: "entrada", motivo: "otro_producto" }] };
  for (const e of cuerpo.entry ?? []) {
    const cuenta = String(e?.id ?? "");
    if (!cuenta) { avisos.push({ tipo: canal, motivo: "sin_cuenta" }); continue; }
    if (!Array.isArray(e.messaging)) { avisos.push({ tipo: canal, motivo: "sin_mensajes_directos" }); continue; } // comentarios, publicaciones, etc.
    for (const ev of e.messaging) {
      const m = ev?.message;
      if (!m?.mid) { avisos.push({ tipo: canal, motivo: ev?.delivery || ev?.read ? "estado" : "otro_evento" }); continue; }
      if (m.is_deleted) {
        // No siempre dice si era de la persona o de NAVE: la conversación es la del otro lado.
        const de = String(ev?.sender?.id ?? ""), con = de && de !== cuenta ? de : String(ev?.recipient?.id ?? "");
        avisos.push({ tipo: canal, motivo: "mensaje_anulado" });
        if (con && con !== cuenta) anulados.push({ id: String(m.mid), canal, cuenta_id: cuenta, contacto: con });
        continue;
      }
      const eco = m.is_echo === true;                       // lo que NAVE escribió desde otro lado
      const contacto = String(eco ? ev?.recipient?.id ?? "" : ev?.sender?.id ?? "");
      if (!contacto || contacto === cuenta) { avisos.push({ tipo: canal, motivo: "sin_remitente" }); continue; }
      const adjuntos: Adjunto[] = (Array.isArray(m.attachments) ? m.attachments : []).map((a: any) => ({ clase: CLASES[a?.type] ?? "otro", url: typeof a?.payload?.url === "string" ? a.payload.url : undefined }));
      // Un archivo que no se reconoce deja anotado su tipo, sin nada de la persona.
      for (const a of Array.isArray(m.attachments) ? m.attachments : []) if (!CLASES[a?.type]) avisos.push({ tipo: canal, motivo: `adjunto ${clave(a?.type)}` });
      mensajes.push({ id: String(m.mid), canal, cuenta_id: cuenta, contacto, nombre: null, autor: eco ? "otro" : "cliente", texto: typeof m.text === "string" ? m.text : "", adjuntos, fecha: fecha(ev.timestamp), estado: eco ? "enviado" : null });
    }
  }
  return { mensajes, anulados, avisos };
}

/// Respuesta de texto por la API de mensajes de la Página (Messenger e Instagram usan la misma). Con la ventana de 24 h de Meta.
export async function enviarRed(token: string, base: string, version: string, cuentaId: string, contacto: string, texto: string, f: typeof fetch = fetch): Promise<{ id?: string; error?: string }> {
  let r: Response;
  try {
    r = await f(`${base}/${version}/${cuentaId}/messages`, { method: "POST", headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ recipient: { id: contacto }, messaging_type: "RESPONSE", message: { text: texto } }), signal: AbortSignal.timeout(25_000) });
  } catch { return { error: "Meta no confirmó el envío. Revisa la conversación antes de repetirlo." }; }
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j?.error) return { error: Number(j?.error?.code) === 10 || Number(j?.error?.error_subcode) === 2018278 ? "Pasó la ventana de 24 horas: Meta ya no permite responder con texto libre." : `Meta respondió: ${String(j?.error?.message ?? `error ${r.status}`).slice(0, 120)}` };
  return j?.message_id ? { id: String(j.message_id) } : { error: "Meta no confirmó el envío. Revisa la conversación antes de repetirlo." };
}
