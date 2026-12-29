// Responde por WhatsApp y abre los archivos que mandan los clientes.
export type Numero = { numero_id: string; cuenta_id: string; token: string };
type Error_ = { mensaje: string; dudoso: boolean };

const CODIGOS: Record<number, string> = {
  131047: "Pasaron más de 24 horas desde el último mensaje del cliente. WhatsApp ya no permite responder con texto libre.",
  131026: "WhatsApp no pudo entregar el mensaje a este número.",
  131021: "No se puede escribir al mismo número de NAVE.",
  131031: "WhatsApp bloqueó la cuenta. Revisa el Administrador de WhatsApp.",
  131042: "WhatsApp necesita un método de pago en la cuenta. Revísalo en el Administrador de WhatsApp.",
  131056: "Son demasiados mensajes seguidos a la misma persona. Espera un momento.",
  130429: "WhatsApp pidió bajar el ritmo. Espera un momento.",
  133010: "El número no está registrado para enviar por la nube de WhatsApp.",
  190: "El permiso de WhatsApp caducó. Vuelve a entrar con Facebook en Ajustes.",
  10: "La app no tiene permiso para responder por WhatsApp.",
  200: "La app no tiene permiso para responder por WhatsApp.",
};
export function motivo(e: any, http: number): Error_ {
  const c = Number(e?.code ?? 0);
  return { mensaje: CODIGOS[c] ?? (http >= 500 ? "WhatsApp no confirmó el envío. Revisa la conversación antes de repetirlo." : `WhatsApp respondió: ${e?.error_data?.details ?? e?.message ?? `error ${http}`}`), dudoso: http >= 500 && !CODIGOS[c] };
}

export async function enviar(n: Numero, base: string, version: string, contacto: string, telefono: string | null, texto: string, foto?: string): Promise<{ id?: string; error?: string }> {
  const destino = telefono ? { to: telefono } : /^\d+$/.test(contacto) ? { to: contacto } : { recipient: contacto };
  let r: Response;
  try {
    r = await fetch(`${base}/${version}/${n.numero_id}/messages`, { method: "POST", headers: { Authorization: `Bearer ${n.token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ messaging_product: "whatsapp", recipient_type: "individual", ...destino, ...(foto ? { type: "image", image: { id: foto, ...(texto ? { caption: texto } : {}) } } : { type: "text", text: { preview_url: true, body: texto } }) }), signal: AbortSignal.timeout(25_000) });
  } catch { return { error: "WhatsApp no confirmó el envío. Revisa la conversación antes de repetirlo." }; }
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j?.error) return { error: motivo(j?.error, r.status).mensaje };
  const id = j?.messages?.[0]?.id;
  return id ? { id } : { error: "WhatsApp no confirmó el envío. Revisa la conversación antes de repetirlo." };
}

/// Entrega la foto a WhatsApp y devuelve su referencia. Aquí solo pasa por memoria: no se guarda.
export async function subir(n: Numero, base: string, version: string, foto: Uint8Array): Promise<{ referencia?: string; error?: string }> {
  const f = new FormData(); f.set("messaging_product", "whatsapp"); f.set("type", "image/jpeg"); f.set("file", new Blob([foto as BlobPart], { type: "image/jpeg" }), "foto.jpg");
  let r: Response;
  try { r = await fetch(`${base}/${version}/${n.numero_id}/media`, { method: "POST", headers: { Authorization: `Bearer ${n.token}` }, body: f, signal: AbortSignal.timeout(40_000) }); }
  catch { return { error: "WhatsApp no recibió la foto. No se envió nada." }; }
  const j = await r.json().catch(() => ({}));
  if (!r.ok || !j?.id) return { error: r.status >= 500 ? "WhatsApp no recibió la foto. No se envió nada." : motivo(j?.error, r.status).mensaje };
  return { referencia: String(j.id) };
}

/// La foto llega en base64. Solo se acepta JPEG de hasta 5 MB, que es lo que admite WhatsApp.
export function leerFoto(t: unknown): Uint8Array | null {
  if (typeof t !== "string" || t.length < 8 || t.length > 7_000_000) return null;
  try { const b = Uint8Array.from(atob(t), (c) => c.charCodeAt(0)); return b.length <= 5_000_000 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff ? b : null; } catch { return null; }
}

export async function medio(n: Numero, base: string, version: string, id: string): Promise<{ bytes?: ArrayBuffer; mime?: string; error?: string }> {
  const h = { Authorization: `Bearer ${n.token}` };
  const r = await fetch(`${base}/${version}/${id}?phone_number_id=${n.numero_id}`, { headers: h }), j = await r.json().catch(() => ({}));
  if (!r.ok || !j?.url) return { error: "WhatsApp ya no tiene este archivo. Solo lo guarda por unos días." };
  if (Number(j.file_size) > 20_000_000) return { error: "El archivo pesa más de 20 MB. Ábrelo en el celular." };
  // El permiso solo viaja a los servidores de Meta.
  const host = new URL(j.url).hostname;
  if (!/(^|\.)(fbsbx\.com|facebook\.com|fbcdn\.net|whatsapp\.net)$/.test(host) && !base.startsWith("http://127.0.0.1")) return { error: "WhatsApp devolvió una dirección desconocida." };
  const d = await fetch(j.url, { headers: h });
  if (!d.ok) return { error: "WhatsApp no entregó el archivo. Intenta de nuevo." };
  return { bytes: await d.arrayBuffer(), mime: String(j.mime_type ?? "application/octet-stream") };
}

/// Si el número sigue conectado a la nube de WhatsApp. Es nulo cuando Meta no contesta o responde algo distinto: no se da por cortado sin saberlo.
export async function conexion(n: Numero, base: string, version: string): Promise<boolean | null> {
  try {
    const r = await fetch(`${base}/${version}/${n.numero_id}?fields=status,platform_type`, { headers: { Authorization: `Bearer ${n.token}` }, signal: AbortSignal.timeout(15_000) });
    const j = await r.json(); if (!r.ok) return null;
    if (j.status === "DISCONNECTED" || j.platform_type === "ON_PREMISE") return false;
    return j.platform_type === "CLOUD_API" ? true : null;
  } catch { return null; }
}
