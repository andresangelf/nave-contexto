// Copia de enviar() y motivo() de app-senal/nube/mensajes/whatsapp.ts. Si cambian allá, actualizar aquí.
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
      body: JSON.stringify({ messaging_product: "whatsapp", recipient_type: "individual", ...destino, ...(foto ? { type: "image", image: { ...(foto.startsWith("http") ? { link: foto } : { id: foto }), ...(texto ? { caption: texto } : {}) } } : { type: "text", text: { preview_url: true, body: texto } }) }), signal: AbortSignal.timeout(25_000) });
  } catch { return { error: "WhatsApp no confirmó el envío. Revisa la conversación antes de repetirlo." }; }
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j?.error) return { error: motivo(j?.error, r.status).mensaje };
  const id = j?.messages?.[0]?.id;
  return id ? { id } : { error: "WhatsApp no confirmó el envío. Revisa la conversación antes de repetirlo." };
}
