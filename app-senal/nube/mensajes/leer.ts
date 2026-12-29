// Convierte un aviso de WhatsApp en mensajes, cambios y estados. No toca la red ni la base, así se puede probar solo.
export type Adjunto = { clase: string; url?: string; nombre?: string; referencia?: string };
export type Mensaje = { id: string; numero_id: string; contacto: string; telefono: string | null; nombre: string | null; autor: "cliente" | "telefono" | "otro"; texto: string; adjuntos: Adjunto[]; fecha: string; estado: string | null };
export type Cambio = { id: string; texto?: string; retirado?: boolean };
export type Estado = { id: string; estado: string; error: string | null };
/// Algo que llegó y no se guarda como mensaje. Lleva solo palabras clave de Meta, nunca contenido, nombres ni teléfonos.
export type Aviso = { tipo: string; motivo: string };

const MEDIOS: Record<string, string> = { image: "imagen", sticker: "imagen", video: "video", audio: "audio", voice: "audio", document: "archivo" };
const ESTADOS: Record<string, string> = { sent: "enviado", delivered: "entregado", read: "leido", played: "leido", failed: "fallido" };
const fecha = (s: unknown) => new Date((Number(s) || Date.now() / 1000) * 1000).toISOString();
const texto = (x: unknown) => (typeof x === "string" ? x : "");
/// Una palabra clave de Meta. Lo que tenga espacios, números u otros signos se anota como «otro», para que no se cuele un dato personal.
export const clave = (x: unknown) => (typeof x === "string" && /^[A-Za-z_]{1,40}$/.test(x) ? x.toLowerCase() : "otro");

// Lo que Meta avisa sin entregar. 131060 es normal en el primer mensaje de alguien a un número que también está en el celular: ahí sí se puede leer.
const SIN_CONTENIDO: Record<number, string> = { 131051: "no_admitido", 131052: "no_descargado", 131060: "no_disponible" };
const razon = (m: any) => (Array.isArray(m?.errors) && m.errors.length ? SIN_CONTENIDO[Number(m.errors[0]?.code)] ?? "otro_codigo" : "sin_codigo");
const FRASES: Record<string, string> = { no_disponible: "WhatsApp no le pasó este mensaje a la app. Léelo en el celular.", no_descargado: "WhatsApp no pudo entregar este archivo. Pídelo otra vez." };
/// Los tipos que contenido() sabe leer. Los demás se guardan como un mensaje sin contenido y quedan anotados.
const CONOCIDOS = new Set(["text", ...Object.keys(MEDIOS), "location", "button", "interactive", "reaction", "contacts", "order"]);

function contenido(m: any): { texto: string; adjuntos: Adjunto[] } {
  const t = m.type as string, c = m[t] ?? {};
  if (t === "text") return { texto: texto(c.body), adjuntos: [] };
  if (MEDIOS[t]) return { texto: texto(c.caption), adjuntos: [{ clase: MEDIOS[t], nombre: c.filename, referencia: c.id ? String(c.id) : undefined }] };
  if (t === "location") return { texto: [c.name, c.address].filter(Boolean).join(", "), adjuntos: [{ clase: "ubicacion", url: `https://maps.apple.com/?ll=${Number(c.latitude)},${Number(c.longitude)}` }] };
  if (t === "button") return { texto: texto(c.text), adjuntos: [] };
  if (t === "interactive") return { texto: texto(c.button_reply?.title ?? c.list_reply?.title ?? c.nfm_reply?.body), adjuntos: [] };
  if (t === "reaction") return { texto: c.emoji ? `Reaccionó con ${c.emoji}` : "Quitó su reacción", adjuntos: [] };
  if (t === "contacts") return { texto: "Contacto compartido: " + (Array.isArray(c) ? c.map((x: any) => x?.name?.formatted_name).filter(Boolean).join(", ") : ""), adjuntos: [] };
  if (t === "order") return { texto: texto(c.text) || "Envió un pedido del catálogo", adjuntos: [] };
  // La app muestra el nombre tal cual. La clase «otro» quiere decir que no se sabe qué era: no es una foto ni un documento.
  return { texto: "", adjuntos: [{ clase: "otro", nombre: FRASES[razon(m)] ?? "Este tipo de mensaje no llega a la app. Míralo en el celular." }] };
}

export function leer(cuerpo: any): { mensajes: Mensaje[]; cambios: Cambio[]; estados: Estado[]; avisos: Aviso[] } {
  const mensajes: Mensaje[] = [], cambios: Cambio[] = [], estados: Estado[] = [], avisos: Aviso[] = [];
  const anotar = (tipo: unknown, motivo: string) => { avisos.push({ tipo: clave(tipo), motivo }); };
  if (cuerpo?.object !== "whatsapp_business_account") { anotar(cuerpo?.object, "otro_producto"); return { mensajes, cambios, estados, avisos }; }
  for (const e of cuerpo.entry ?? []) for (const ch of e?.changes ?? []) {
    const v = ch?.value ?? {}, numero = String(v.metadata?.phone_number_id ?? "");
    // Los avisos de la cuenta, como una desconexión, no traen mensajes: se anota qué pasó y por qué.
    if (!v.messages?.length && !v.message_echoes?.length && !v.statuses?.length) {
      const d = v.disconnection_info, que = [v.event, d?.reason, d?.initiated_by].filter(Boolean).map(clave).join(" ");
      anotar(ch?.field, que || "sin_mensajes"); continue;
    }
    if (!numero) { anotar(ch?.field, "sin_numero"); continue; }
    const gente = (v.contacts ?? []) as any[];
    // Alguien borró o corrigió un mensaje: se cambia el que ya estaba, no entra uno nuevo.
    const cambio = (m: any): boolean => {
      if (m.type !== "revoke" && m.type !== "edit") return false;
      const o = m[m.type]?.original_message_id, n = m.edit?.message;
      if (m.type === "revoke" && o) cambios.push({ id: String(o), texto: "Mensaje eliminado", retirado: true });
      else if (o && n) cambios.push({ id: String(o), texto: contenido(n).texto });
      else anotar(m.type, "cambio_incompleto");
      return true;
    };
    const revisar = (m: any) => { if (!CONOCIDOS.has(m.type)) anotar(m.type, m.unsupported?.type ? `${razon(m)} ${clave(m.unsupported.type)}` : razon(m)); };
    for (const m of v.messages ?? []) {
      if (!m?.id) { anotar(m?.type, "sin_identificador"); continue; }
      if (cambio(m)) continue;
      if (m.type === "system") { anotar(m.system?.type, "del_sistema"); continue; }
      const tel = m.from ? String(m.from) : null, uid = m.from_user_id ? String(m.from_user_id) : null;
      if (!tel && !uid) { anotar(m.type, "sin_remitente"); continue; }
      revisar(m);
      const p = gente.find((x) => (uid && x?.user_id === uid) || (tel && x?.wa_id === tel)) ?? (gente.length === 1 ? gente[0] : null);
      mensajes.push({ id: String(m.id), numero_id: numero, contacto: uid ?? tel!, telefono: tel, nombre: p?.profile?.name ?? (p?.profile?.username ? `@${p.profile.username}` : null), autor: "cliente", ...contenido(m), fecha: fecha(m.timestamp), estado: null });
    }
    // Lo que NAVE respondió por otro medio: el celular o, si está habilitado, otra app conectada al número.
    for (const m of v.message_echoes ?? []) {
      if (!m?.id) { anotar(m?.type, "eco_sin_identificador"); continue; }
      if (cambio(m)) continue;
      const tel = m.to ? String(m.to) : null, uid = m.to_user_id ? String(m.to_user_id) : null;
      if (!tel && !uid) { anotar(m.type, "sin_destinatario"); continue; }
      revisar(m);
      mensajes.push({ id: String(m.id), numero_id: numero, contacto: uid ?? tel!, telefono: tel, nombre: null, autor: ch.field === "smb_message_echoes" ? "telefono" : "otro", ...contenido(m), fecha: fecha(m.timestamp), estado: "enviado" });
    }
    for (const s of v.statuses ?? []) {
      const estado = ESTADOS[s?.status]; if (!s?.id || !estado) { anotar(s?.status, estado ? "estado_sin_identificador" : "estado_desconocido"); continue; }
      const x = s.errors?.[0]; estados.push({ id: String(s.id), estado, error: estado === "fallido" ? texto(x?.error_data?.details) || texto(x?.title) || "WhatsApp no entregó el mensaje." : null });
    }
  }
  return { mensajes, cambios, estados, avisos };
}

const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
/// Solo Meta conoce la clave con la que se firma cada aviso.
export async function firmaValida(cuerpo: Uint8Array, cabecera: string | null, secreto: string): Promise<boolean> {
  if (!cabecera?.startsWith("sha256=") || !secreto) return false;
  const k = await crypto.subtle.importKey("raw", new TextEncoder().encode(secreto), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const a = hex(await crypto.subtle.sign("HMAC", k, cuerpo as BufferSource)), b = cabecera.slice(7).toLowerCase();
  if (a.length !== b.length) return false;
  let d = 0; for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}
