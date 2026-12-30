// Copia de enviarRed() de app-senal/nube/mensajes/redes.ts. Si cambia allá, actualizar aquí.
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

/// Una sala con su render: tarjeta con imagen, título y subtítulo en un solo mensaje (Messenger e Instagram aceptan la plantilla genérica).
export async function enviarRedTarjeta(token: string, base: string, version: string, cuentaId: string, contacto: string, url: string, titulo: string, subtitulo: string, f: typeof fetch = fetch): Promise<{ id?: string; error?: string }> {
  let r: Response;
  try {
    r = await f(`${base}/${version}/${cuentaId}/messages`, { method: "POST", headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ recipient: { id: contacto }, messaging_type: "RESPONSE", message: { attachment: { type: "template", payload: { template_type: "generic", elements: [{ title: titulo.slice(0, 80), subtitle: subtitulo.slice(0, 80), image_url: url }] } } } }), signal: AbortSignal.timeout(25_000) });
  } catch { return { error: "Meta no confirmó el envío de la foto." }; }
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j?.error) return { error: `Meta respondió: ${String(j?.error?.message ?? `error ${r.status}`).slice(0, 120)}` };
  return j?.message_id ? { id: String(j.message_id) } : { error: "Meta no confirmó el envío de la foto." };
}
