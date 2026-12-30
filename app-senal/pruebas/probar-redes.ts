// node --test pruebas/probar-redes.ts
import { test } from "node:test"; import assert from "node:assert/strict";
import { leerRedes, enviarRed } from "../nube/mensajes/redes.ts";
const ev = (o: any, objeto = "page") => ({ object: objeto, entry: [{ id: "PAG", messaging: [o] }] });
test("Messenger: texto del cliente", () => { const { mensajes } = leerRedes(ev({ sender: { id: "U1" }, recipient: { id: "PAG" }, timestamp: 1767000000000, message: { mid: "m1", text: "Hola" } })); assert.equal(mensajes.length, 1); assert.deepEqual([mensajes[0].canal, mensajes[0].contacto, mensajes[0].autor, mensajes[0].texto], ["facebook", "U1", "cliente", "Hola"]); });
test("Instagram: canal distinto", () => { const { mensajes } = leerRedes(ev({ sender: { id: "U2" }, recipient: { id: "PAG" }, message: { mid: "m2", text: "Precio?" } }, "instagram")); assert.equal(mensajes[0].canal, "instagram"); });
test("Eco: lo que NAVE escribió queda del lado de la persona", () => { const { mensajes } = leerRedes(ev({ sender: { id: "PAG" }, recipient: { id: "U1" }, message: { mid: "m3", text: "Listo", is_echo: true } })); assert.deepEqual([mensajes[0].contacto, mensajes[0].autor, mensajes[0].estado], ["U1", "otro", "enviado"]); });
test("Foto sin texto", () => { const { mensajes } = leerRedes(ev({ sender: { id: "U1" }, message: { mid: "m4", attachments: [{ type: "image", payload: { url: "https://x/y.jpg" } }] } })); assert.equal(mensajes[0].adjuntos[0].clase, "imagen"); assert.equal(mensajes[0].texto, ""); });
test("Comentarios, estados y anulados no son mensajes", () => {
  assert.equal(leerRedes({ object: "page", entry: [{ id: "PAG", changes: [{ field: "feed", value: { message: "comentario" } }] }] }).mensajes.length, 0);
  assert.equal(leerRedes(ev({ sender: { id: "U1" }, delivery: { mids: ["m1"] } })).mensajes.length, 0);
  assert.equal(leerRedes(ev({ sender: { id: "U1" }, message: { mid: "m5", is_deleted: true } })).mensajes.length, 0);
});
test("WhatsApp u otros productos se ignoran aquí", () => assert.equal(leerRedes({ object: "whatsapp_business_account", entry: [] }).mensajes.length, 0));
test("Enviar: respuesta correcta y ventana vencida", async () => {
  const ok = await enviarRed("T", "https://g", "v27.0", "PAG", "U1", "Hola", (async () => new Response(JSON.stringify({ message_id: "mid.1" }))) as any); assert.equal(ok.id, "mid.1");
  const mal = await enviarRed("T", "https://g", "v27.0", "PAG", "U1", "Hola", (async () => new Response(JSON.stringify({ error: { code: 10, error_subcode: 2018278 } }), { status: 400 })) as any); assert.match(mal.error!, /24 horas/);
});
