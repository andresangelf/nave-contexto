// Imita a Graph API para probar sin tocar cuentas reales. Aplica las reglas de la documentación v27.0.
import http from "node:http";
import { cambios, cierre, conversaciones, reactivacion, reglas, sugerencias } from "../nube/mensajes/agente.ts";   // las mismas reglas que corren en la nube
const PUERTO = Number(process.argv[2] ?? 8099);
let n = 1000; const nuevo = () => String(++n);
const C = new Map(), V = new Map(), F = new Map(), P = new Map(); let registro = [], fallas = [];
const err = (code, sub, message, status = 400) => ({ status, cuerpo: { error: { code, error_subcode: sub, message } } });
const ok = (cuerpo) => ({ status: 200, cuerpo });
const leer = (req) => new Promise((r) => { const t = []; req.on("data", (d) => t.push(d)); req.on("end", () => r(Buffer.concat(t))); });

function partes(b, tipo) {
  const lim = Buffer.from("--" + tipo.match(/boundary=(.+)$/)[1].replace(/"/g, "")), o = {}, arch = {};
  let i = b.indexOf(lim);
  while (i >= 0) {
    const s = b.indexOf(lim, i + lim.length); if (s < 0) break;
    const p = b.subarray(i + lim.length + 2, s - 2), c = p.indexOf("\r\n\r\n"), cab = p.subarray(0, c).toString(), val = p.subarray(c + 4);
    const nom = cab.match(/name="([^"]+)"/)?.[1];
    if (/filename=/.test(cab)) arch[nom] = val; else o[nom] = val.toString();
    i = s;
  }
  return { o, arch };
}

http.createServer(async (req, res) => {
  const u = new URL(req.url, "http://x"), b = await leer(req);
  if (u.pathname === "/_registro") return res.end(JSON.stringify(registro));
  if (u.pathname === "/_limpiar") { registro = []; fallas = []; return res.end("{}"); }
  if (u.pathname === "/_fallar") { fallas.push(JSON.parse(b.toString())); return res.end("{}"); }
  if (u.pathname === "/_llega") { llega(JSON.parse(b.toString())); return res.end("{}"); }
  if (u.pathname.startsWith("/functions/v1/senal")) { const c = JSON.parse(b.toString()), e = fallas.findIndex((x) => x.ruta === c.accion && x.espera), t = e >= 0 ? fallas.splice(e, 1)[0].espera : 0, r = nube(req, c); if (t) await new Promise((l) => setTimeout(l, t)); res.writeHead(r.status, { "Content-Type": "application/json" }); return res.end(JSON.stringify(r.cuerpo)); }
  if (u.pathname === "/_nube") { const x = JSON.parse(b.toString()); N.sabe = x.sabe ?? true; N.trabajos = x.trabajos ?? N.trabajos; for (const [k, v] of Object.entries(x.archivos ?? {})) N.archivos.set(k, Buffer.from(v, "base64")); return res.end("{}"); }
  if (u.pathname.startsWith("/_objeto/")) { const a = N.archivos.get(u.pathname.slice(9)); res.writeHead(a ? 200 : 404); return res.end(a); }
  if (u.pathname.startsWith("/_foto/")) { res.setHeader("Content-Type", "image/jpeg"); return res.end(F.get(u.pathname.split("/")[2])?.bytes); }
  const r = await atender(req, u, b);
  res.writeHead(r.status, { "Content-Type": "application/json" }); res.end(JSON.stringify(r.cuerpo));
}).listen(PUERTO, () => console.log("listo", PUERTO));

// Conversaciones de Facebook e Instagram
const T = new Map(), hace = (min) => new Date(Date.now() - min * 60000).toISOString().replace(/\.\d+Z$/, "+0000");
function hilo(id, red, persona, ms) { T.set(id, { id, red, persona, ms: ms.map(([de, texto, min, extra], i) => ({ id: `${id}_m${i}`, de, texto, cuando: hace(min), extra })) }); }
hilo("t_fb1", "messenger", { id: "P1", name: "Lucía Prado" }, [["P1", "¿Tienen sala para seis?", 30]]);
hilo("t_fb2", "messenger", { id: "P2", name: "Mario Cea" }, [["P2", "¿A qué hora cierran?", 300], ["PAG1", "Cerramos a las 7:00 p. m.", 299]]);
hilo("t_fb3", "messenger", { id: "P3", name: "Ana Ruiz" }, [["P3", "Gracias", 60 * 24 * 9]]);
hilo("t_ig1", "instagram", { id: "I1", username: "sofi.cafe" }, [["I1", "", 90, { attachments: { data: [{ image_data: { url: "https://ejemplo.test/a.jpg" } }] } }], ["I1", "Qué bonito lugar", 89]]);
// El agente de respuestas, apagado como en la nube de verdad
const A = { redes: true, anulados: [], vieja: false, activo: false, reactivable: true, conv: {}, encendido: false, houston_activo: true, politica_publicada: false, por_plantilla: {}, l: [{ mensaje_id: "wamid.1", accion: "sugerir", plantilla: "/precios", texto: "¡Hola, [nombre]! Tenemos *cuatro salas*. ¿Para qué día la necesitas?", razon: "Modo sugerir.", estado: "nueva" }] };
// La nube anterior no decía el canal ni sabía devolver conversaciones de Facebook.
const sinRedes = (r) => { if (A.redes) return r; delete r.reactivable_redes; delete r.anulados; for (const x of r.conversaciones) { delete x.canal; delete x.mensajes_ia; } return r; };
function agente(c) {
  if (c.accion === "whatsapp_agente") return ok(reglas(A));
  if (c.accion === "whatsapp_agente_cambiar") { const d = cambios(c, A); if (!d) return { status: 400, cuerpo: { error: "Ese cambio no está permitido." } }; Object.assign(A, d); return ok(reglas(A)); }
  if (c.accion === "whatsapp_conversaciones") return A.vieja ? { status: 400, cuerpo: { error: "Acción desconocida" } } : ok(sinRedes(conversaciones({ activo: A.activo, reactivable: A.reactivable, conversaciones: Object.values(A.conv) }, Object.values(A.conv).map((v) => ({ canal: v.canal, contacto: v.contacto, mensajes: v.suyos })), A.anulados)));
  if (c.accion === "whatsapp_reactivar_ia") {
    const d = reactivacion(c), k = `${d?.canal}:${d?.contacto}`, v = d && A.conv[k]; if (!v) return { status: 409, cuerpo: { error: "La nube no encontró esa conversación." } };
    if (!d.activa) { A.conv[k] = v.antes ?? v; return ok({ ok: true, desde: null }); }
    const desde = new Date().toISOString(); A.conv[k] = { ...v, lleva: "ia", motivo: null, escalo: null, razon: null, reactivada: desde, antes: v }; return ok({ ok: true, desde });
  }
  if (c.accion === "whatsapp_sugerencias") return ok(sugerencias({ sugerencias: A.l.filter((x) => x.estado === "nueva") }));
  const d = cierre(c); if (!d) return { status: 400, cuerpo: { error: "La sugerencia llegó incompleta." } };
  const s = A.l.find((x) => x.mensaje_id === d.mensaje_id); if (s) s.estado = d.estado; return ok({ ok: true });
}
function llega(x) {
  if (x.medios) { A.medios = x.medios; return; }
  if (x.anula) { A.anulados.push(x.anula); if (x.hilo) { const t = T.get(x.hilo); t.ms = t.ms.filter((m) => m.texto !== x.quita); } return; }   // «quita»: Meta deja de entregarlo
  if (x.conectado !== undefined) { W.conectado = x.conectado; return; }
  if (x.lleva) { A.activo = x.activo ?? true; A.vieja = x.vieja ?? false; A.reactivable = x.reactivable ?? true; A.redes = x.redes ?? true; for (const l of [].concat(x.lleva)) A.conv[`${l.canal ?? "whatsapp"}:${l.contacto}`] = { marca: "cafe", canal: "whatsapp", motivo: null, procesando: false, escalo: null, razon: null, envios: [], reserva: null, ...l }; return; }
  if (x.wa) { W.ms.push({ id: x.id, marca: "cafe", contacto: x.wa, telefono: null, nombre: null, autor: x.autor ?? "cliente", texto: x.texto, adjuntos: [], fecha: new Date(Date.now() - (x.hace ?? 0) * 1000).toISOString(), estado: null, envio: x.envio }); if (x.propuesta !== undefined) A.l.push({ mensaje_id: x.id, accion: x.accion ?? "sugerir", plantilla: x.plantilla ?? "", texto: x.propuesta, razon: x.razon ?? "", estado: "nueva" }); return; }
  const t = T.get(x.hilo); t.ms.push({ id: `${t.id}_m${t.ms.length}`, de: x.de ?? t.persona.id, texto: x.texto, cuando: hace(0), extra: x.extra }); }
const ultima = (t) => t.ms[t.ms.length - 1].cuando;
// Nube de mentira para WhatsApp
const W = { conectado: true, consultas: 0, numeros: {}, ms: [{ id: "wamid.1", marca: "cafe", contacto: "SV.1", telefono: "50370000001", nombre: "Carla", autor: "cliente", texto: "Hola, ¿reservan mesas?", adjuntos: [], fecha: new Date(Date.now() - 600000).toISOString(), estado: null }, { id: "wamid.2", marca: "cafe", contacto: "SV.2", telefono: "50370000002", nombre: "Diego", autor: "telefono", texto: "Listo, te esperamos", adjuntos: [], fecha: new Date(Date.now() - 500000).toISOString(), estado: "enviado" }] };
// Lo que espera en la nube, incluido lo que no programó la app. Al principio contesta como una nube sin actualizar.
const N = { sabe: false, trabajos: [], archivos: new Map() };
function trabajos(c) {
  const t = N.trabajos.find((x) => x.id === c.id), no = { status: 409, cuerpo: { error: "Ya no se puede." } };
  if (c.accion === "listar") return N.sabe ? ok({ hora: new Date().toISOString(), trabajos: N.trabajos.filter((x) => x.estado !== "cancelado") }) : { status: 400, cuerpo: { error: "Acción desconocida" } };
  if (c.accion === "consultar") return ok({ trabajos: N.trabajos.filter((x) => c.ids.includes(x.id)) });
  if (c.accion === "direccion") return ok({ url: `http://127.0.0.1:${PUERTO}/_objeto/${c.objeto}` });
  if (!t || t.estado !== "programado") return no;
  if (c.accion === "mover") t.publicar_el = c.publicar_el; else t.estado = "cancelado";
  return ok({ ok: true });
}
function nube(req, c) {
  registro.push({ metodo: "POST", ruta: "nube/" + c.accion, o: Object.fromEntries(Object.entries(c).map(([k, v]) => [k, typeof v === "string" ? v : JSON.stringify(v)])), archivos: {}, bytes: 0 });
  if (!req.headers["x-nave-llave"]) return { status: 401, cuerpo: { error: "Falta la llave" } };
  const f = fallas.findIndex((x) => x.ruta === c.accion); if (f >= 0) { const x = fallas.splice(f, 1)[0]; return { status: x.status ?? 409, cuerpo: { error: x.mensaje } }; }
  const sit = () => ({ aviso: "https://ejemplo.test/avisos", verificacion: "palabra", con_clave: true, fotos: W.consultas > 2, numeros: Object.keys(W.numeros).map((marca) => ({ marca })) });
  if (["listar", "consultar", "direccion", "mover", "cancelar"].includes(c.accion)) return trabajos(c);
  if (c.accion === "whatsapp_guardar") { W.numeros[c.marca] = c.numero_id; return ok(sit()); }
  if (c.accion === "whatsapp_situacion") { W.consultas++; return ok(sit()); }   // las dos primeras veces contesta como una nube sin actualizar
  if (c.accion === "whatsapp_conexion") return ok({ conectado: W.conectado, desde: W.conectado === false ? new Date(Date.now() - 300000).toISOString() : null, motivo: null });
  if (c.accion === "whatsapp_leer") return ok({ mensajes: W.ms, hasta: new Date(Date.now() - 120000).toISOString().replace("Z", "123+00:00"), mas: false });
  if (c.accion === "whatsapp_responder") { const id = "wamid." + nuevo(); W.ms.push({ id, marca: c.marca, contacto: c.contacto, telefono: null, nombre: null, autor: "app", texto: c.texto, adjuntos: c.imagen ? [{ clase: "imagen", referencia: "M" + id }] : [], fecha: new Date().toISOString(), estado: "entregado", envio: c.envio }); return ok({ id, estado: "enviado", ...(c.imagen ? { referencia: "M" + id } : {}) }); }
  if (/^whatsapp_(agente|sugerencias|cerrar|conversaciones|reactivar)/.test(c.accion)) return agente(c);
  if (c.accion === "whatsapp_medios_redes") return A.medios ? ok({ mensajes: c.ids.filter((i) => A.medios[i]).map((id) => ({ id, adjuntos: [A.medios[id]] })) }) : { status: 400, cuerpo: { error: "Acción desconocida" } };
  if (c.accion === "whatsapp_borrar") { W.ms = W.ms.filter((m) => m.contacto !== c.contacto); return ok({ borrados: 1 }); }
  return ok({ ok: true, hora: new Date().toISOString(), en_cola: 0, cuentas: [], trabajos: [] });
}
// Campañas y medidas
const dia = (s) => new Date(s + "T00:00:00Z"), dias = (a, b) => { const r = []; for (let d = dia(a); d <= dia(b); d = new Date(+d + 864e5)) r.push(d.toISOString().slice(0, 10)); return r; };
function campanas(o) {
  const { since, until } = JSON.parse(o.time_range), ds = dias(since, until), f = (n, x) => ({ spend: (n * x).toFixed(2), impressions: String(n * 1000 * x), reach: String(n * 400 * x), inline_link_clicks: String(n * 20 * x), actions: [{ action_type: "link_click", value: String(n * 20 * x) }, { action_type: "onsite_conversion.messaging_conversation_started_7d", value: String(n * 2 * x) }] });
  if (o.level === "account") return [f(ds.length, 3)];
  const cs = [["C1", "Salas de reunión", 2], ["C2", "Café de temporada", 1]];
  if (o.time_increment === "1") return ds.flatMap((d) => cs.map(([campaign_id, campaign_name, x]) => ({ campaign_id, campaign_name, date_start: d, date_stop: d, ...f(1, x) })));
  return cs.map(([campaign_id, campaign_name, x]) => ({ campaign_id, campaign_name, objective: "OUTCOME_ENGAGEMENT", ...f(ds.length, x), ...(/results/.test(o.fields) ? { results: [{ indicator: "actions:onsite_conversion.messaging_conversation_started_7d", values: [{ value: String(ds.length * 2 * x) }] }], cost_per_result: [{ indicator: "x", values: [{ value: "0.5" }] }] } : {}) }));
}
function medidas(o) {
  const a = Number(o.since), b = Number(o.until), n = Math.round((b - a) / 86400);
  if (o.metric_type && n > 30) return err(100, 0, "There cannot be more than 30 days between since and until");
  if (n > 90) return err(100, 0, "mas de 90 dias"); if (b > Date.now() / 1000 + 86400) return err(100, 0, "until en el futuro");
  if (o.metric_type === "total_value") return ok({ data: [{ name: o.metric, total_value: { value: n * 10 } }] });
  // Cada valor lleva la hora en que cierra el día en California.
  const v = []; for (let t = Math.ceil((a - 8 * 3600) / 86400) * 86400 + 8 * 3600; t <= b; t += 86400) v.push({ value: new Date((t - 43200) * 1000).getUTCDate(), end_time: new Date(t * 1000).toISOString().replace(/\.\d+Z$/, "+0000") });
  return ok({ data: [{ name: o.metric, period: "day", values: v }] });
}

async function atender(req, u, b) {
  const token = (req.headers.authorization ?? "").replace(/^(Bearer|OAuth) /, "");
  const tipo = req.headers["content-type"] ?? "";
  const ruta = u.pathname.replace(/^\/v27\.0\//, "").replace(/^\//, "");
  let o = Object.fromEntries(u.searchParams), arch = {};
  if (req.method === "POST" && tipo.startsWith("multipart/")) ({ o, arch } = partes(b, tipo));
  else if (req.method === "POST" && tipo.startsWith("application/x-www-form-urlencoded")) o = { ...o, ...Object.fromEntries(new URLSearchParams(b.toString())) };
  registro.push({ metodo: req.method, ruta, o, archivos: Object.fromEntries(Object.entries(arch).map(([k, v]) => [k, v.length])), bytes: b.length });
  if (!token) return err(190, 0, "falta el token", 401);
  if (token === "vencido") return err(190, 463, "Error validating access token", 401);
  const f = fallas.findIndex((x) => ruta.endsWith(x.ruta) && req.method === (x.metodo ?? "POST"));
  if (f >= 0) { const x = fallas.splice(f, 1)[0]; if (x.despues) await proceso(req, ruta, o, arch, b, u); return err(x.code, x.sub ?? 0, x.mensaje ?? "falla simulada", x.status ?? 400); }
  return proceso(req, ruta, o, arch, b, u);
}

async function proceso(req, ruta, o, arch, b, u) {
  const p = ruta.split("/"), ig = p[0] === "IG1";
  if (ruta.startsWith("ig-api-upload/") || ruta.startsWith("video-upload/")) {
    const id = p[p.length - 1], x = C.get(id) ?? V.get(id);
    if (!x) return err(100, 0, "subida desconocida");
    if (req.headers.offset !== "0" || Number(req.headers.file_size) !== b.length) return { status: 400, cuerpo: { debug_info: { retriable: false, message: `peso distinto: ${req.headers.file_size} y ${b.length}` } } };
    if (b.subarray(4, 8).toString() !== "ftyp") return { status: 400, cuerpo: { debug_info: { retriable: false, message: "no es mp4" } } };
    x.subido = b.length; return ok({ success: true, message: "Upload successful." });
  }
  // Una segunda página, sin Instagram ni conversaciones, para probar el cambio de página.
  if (ruta === "PAG3/conversations") return ok({ data: [] });
  if (p[0] === "PAG3") return proceso(req, ruta.replace("PAG3", "PAG1"), o, arch, b, u);
  if (req.method === "GET") {
    if (ruta === "me/accounts") return ok({ data: [{ id: "PAG1", name: "NAVE Café", access_token: "tok-pagina", tasks: ["CREATE_CONTENT", "MANAGE"], instagram_business_account: { id: "IG1", username: "nave.cafesv" } }, { id: "PAG2", name: "Solo lectura", access_token: "tok2", tasks: ["ANALYZE"] }, { id: "PAG3", name: "NAVE Systems", access_token: "tok3", tasks: ["CREATE_CONTENT"] }] });
    if (ruta === "me/permissions") return ok({ data: ["pages_show_list", "pages_manage_posts", "pages_messaging", "ads_read"].map(permission => ({ permission, status: "granted" })).concat([{ permission: "read_insights", status: "declined" }]) });
    if (ruta === "PAG1/conversations") { const l = [...T.values()].filter((t) => t.red === o.platform).sort((a, z) => (ultima(a) < ultima(z) ? 1 : -1)); return ok({ data: l.map((t) => ({ id: t.id, updated_time: ultima(t), participants: { data: [t.persona, t.red === "messenger" ? { id: "PAG1", name: "NAVE Café" } : { id: "IG1", username: "nave.cafesv" }] }, ...(/unread/.test(o.fields) ? { unread_count: t.ms[t.ms.length - 1].de === t.persona.id ? 1 : 0 } : {}) })) }); }
    if (T.has(ruta)) { const t = T.get(ruta); return ok({ id: ruta, messages: { data: [...t.ms].reverse().slice(0, 20).map((m) => ({ id: m.id, created_time: m.cuando, message: m.texto, from: m.de === t.persona.id ? t.persona : t.red === "messenger" ? { id: "PAG1" } : { id: "IG1", username: "nave.cafesv" }, ...(m.extra ?? {}) })) } }); }
    if (ruta === "PAG1" && o.fields?.startsWith("business")) return ok({ id: "PAG1", business: { id: "E1", verification_status: "pending_need_more_info" } });
    if (ruta === "me/businesses") return ok({ data: [{ id: "E1", name: "Nave Company" }] });
    if (ruta === "E1/owned_whatsapp_business_accounts") return ok({ data: [{ id: "WABA1", name: "NAVE Café", phone_numbers: { data: [{ id: "111", display_phone_number: "+503 2501 5032", verified_name: "NAVE Café" }] } }] });
    if (ruta === "E1/client_whatsapp_business_accounts") return ok({ data: [] });
    if (ruta === "me/adaccounts") return ok({ data: [{ id: "act_1", name: "NAVE Café", currency: "USD" }] });
    if (ruta === "act_1/campaigns") return ok({ data: [{ id: "C1", effective_status: "ACTIVE" }, { id: "C2", effective_status: "PAUSED" }] });
    if (ruta === "act_1/insights") { const t = campanas(o), i = Number(o.after ?? 0), l = Math.min(Number(o.limit ?? 25), 25); return ok({ data: t.slice(i, i + l), paging: i + l < t.length ? { cursors: { after: String(i + l) }, next: "x" } : { cursors: { after: "fin" } } }); }
    if (ruta === "PAG1/insights" || ruta === "IG1/insights") return medidas(o);
    if ((ruta === "PAG1" || ruta === "IG1") && o.fields === "followers_count") return ok({ followers_count: 1234 });
    if (ruta === "PAG1/published_posts") return ok({ data: [{ id: "PAG1_9", message: "Salas", created_time: hace(60 * 30), permalink_url: "https://fb.test/9", likes: { summary: { total_count: 9 } }, comments: { summary: { total_count: 2 } } }] });
    if (ruta === "IG1/media" && /caption/.test(o.fields)) return ok({ data: [{ id: "7", caption: "Café", timestamp: hace(60 * 50), permalink: "https://ig.test/7", like_count: 40, comments_count: 5 }, { id: "8", caption: "Vieja", timestamp: hace(60 * 24 * 60), like_count: 900, comments_count: 5 }] });
    if (ruta === "oauth/access_token") return ok({ access_token: "largo", token_type: "bearer" });
    if (ruta === "IG1/media" || ruta === "IG1/stories") return ok({ data: [...P.values()].reverse().slice(0, 1).map((x) => ({ id: x.id, permalink: x.permalink })) });
    if (C.has(ruta)) { const c = C.get(ruta); if (c.falta-- > 0) return ok({ status_code: "IN_PROGRESS" }); if (!c.listo) c.listo = true; return ok({ status_code: c.publicado ? "PUBLISHED" : c.fuerza ?? "FINISHED", id: ruta }); }
    if (F.has(ruta)) return ok({ images: [{ width: 320, source: "x" }, { width: 1080, source: `http://127.0.0.1:${PUERTO}/_foto/${ruta}` }] });
    if (V.has(ruta)) { const v = V.get(ruta); return ok({ permalink_url: `/reel/${ruta}/`, published: !!v.publicado, status: { publishing_phase: { status: v.publicado ? "complete" : "not_started" } } }); }
    if (P.has(ruta)) return ok({ permalink: P.get(ruta).permalink, permalink_url: P.get(ruta).permalink, is_published: !P.get(ruta).programado, like_count: 12, comments_count: 3, likes: { summary: { total_count: 12 } }, comments: { summary: { total_count: 3 } } });
    return err(100, 33, "no existe " + ruta);
  }
  if (req.method === "DELETE") { P.delete(ruta); V.delete(ruta); return ok({ success: true }); }

  if (p[0] === "PAG1" && p[1] === "messages") {
    const a = JSON.parse(o.recipient).id, j = JSON.parse(o.message), m = j.text ?? "", t = [...T.values()].find((x) => x.persona.id === a); if (!t) return err(100, 2018001, "No matching user found");
    const ult = [...t.ms].reverse().find((x) => x.de === a), h = (Date.now() - Date.parse(ult.cuando.replace("+0000", "Z"))) / 36e5;
    if (h > 24 && o.tag !== "HUMAN_AGENT") return err(10, 2018278, "fuera de la ventana"); if (o.tag === "HUMAN_AGENT" && h > 168) return err(10, 2018278, "fuera de la ventana");
    if (j.attachment && (j.text !== undefined || j.attachment.type !== "image" || !arch?.filedata)) return err(100, 2018008, "adjunto mal formado"); if (!j.attachment && !m) return err(100, 2018034, "mensaje vacío");
    const id = `${t.id}_m${t.ms.length}`; t.ms.push({ id, de: "PAG1", texto: m, cuando: hace(0) }); return ok({ recipient_id: a, message_id: id });
  }
  if (p[0] === "WABA1" && p[1] === "subscribed_apps") return ok({ success: true });
  if (ig && p[1] === "media") {
    const id = nuevo(), hijos = o.children?.split(",");
    if (hijos) {
      if (hijos.length < 2 || hijos.length > 20) return err(100, 2207028, "carrusel");
      if (!hijos.every((h) => C.get(h)?.o.is_carousel_item && C.get(h)?.listo)) return err(9007, 2207027, "hijos sin terminar");
    } else if (o.image_url) {
      if (o.image_url.startsWith("http")) {
        const r = await fetch(o.image_url).catch(() => null), d = r?.ok ? Buffer.from(await r.arrayBuffer()) : null;
        if (!d) return err(9004, 2207052, "no se pudo abrir " + o.image_url);
        if (d[0] !== 0xff || d[1] !== 0xd8) return err(36001, 2207005, "no es jpeg");
      } else return err(9004, 2207052, "direccion");
    } else if (o.upload_type !== "resumable") return err(100, 0, "falta image_url o upload_type");
    if ((o.caption ?? "").length > 2200) return err(36004, 2207010, "texto largo");
    for (const k of ["collaborators", "user_tags", "poll_attachment", "trial_params"]) if (o[k]) JSON.parse(o[k]);
    if (o.media_type === "STORIES" && (o.caption || o.collaborators || o.alt_text)) return err(100, 0, "parametro no admitido en historias");
    if (o.is_carousel_item && (o.caption || o.is_ai_generated)) return err(100, 0, "parametro no admitido en hijos");
    C.set(id, { o, falta: 1, video: !!o.upload_type });
    return ok({ id, ...(o.upload_type ? { uri: `https://rupload.facebook.com/ig-api-upload/v27.0/${id}` } : {}) });
  }
  if (ig && p[1] === "media_publish") {
    const c = C.get(o.creation_id);
    if (!c) return err(24, 2207008, "no existe"); if (c.publicado) return err(100, 0, "YA PUBLICADO: duplicado"); if (!c.listo || (c.video && !c.subido)) return err(9007, 2207027, "no listo");
    c.publicado = true; const id = nuevo(); P.set(id, { id, permalink: `https://www.instagram.com/p/${id}/`, o: c.o }); return ok({ id });
  }
  if (p[0] === "PAG1" && p[1] === "photos") {
    if (!arch.source) return err(324, 0, "falta la foto"); const id = nuevo(); F.set(id, { bytes: arch.source, o }); return ok({ id });
  }
  if (p[0] === "PAG1" && p[1] === "feed") {
    if (o.scheduled_publish_time) { const d = Number(o.scheduled_publish_time) - Date.now() / 1000; if (o.published !== "false" || d < 600 || d > 30 * 86400) return err(100, 0, "fecha programada fuera de rango"); }
    for (const [k, v] of Object.entries(o)) if (k.startsWith("attached_media")) { const x = F.get(JSON.parse(v).media_fbid); if (!x || x.usada) return err(100, 0, "foto no valida"); if (o.scheduled_publish_time && x.o.temporary !== "true") return err(100, 0, "falta temporary"); x.usada = true; }
    if (!o.message && !o.link && !Object.keys(o).some((k) => k.startsWith("attached"))) return err(100, 0, "vacio");
    const id = "PAG1_" + nuevo(); P.set(id, { id, permalink: "https://www.facebook.com/" + id, o, programado: !!o.scheduled_publish_time }); return ok({ id });
  }
  if (p[0] === "PAG1" && p[1] === "videos") { if (!arch.source) return err(352, 0, "falta video"); const id = nuevo(); V.set(id, { o, publicado: o.published !== "false" }); return ok({ id }); }
  if (p[0] === "PAG1" && ["video_reels", "video_stories"].includes(p[1])) {
    if (o.upload_phase === "start") { const id = nuevo(); V.set(id, {}); return ok({ video_id: id, upload_url: `https://rupload.facebook.com/video-upload/v27.0/${id}` }); }
    const v = V.get(o.video_id); if (!v?.subido) return err(6000, 1363026, "sin subir");
    if (p[1] === "video_reels" && !["PUBLISHED", "SCHEDULED", "DRAFT"].includes(o.video_state)) return err(100, 0, "video_state");
    v.o = o; v.publicado = o.video_state !== "SCHEDULED"; return ok({ success: true, post_id: nuevo() });
  }
  if (p[0] === "PAG1" && p[1] === "photo_stories") { const x = F.get(o.photo_id); if (!x || x.usada) return err(100, 0, "foto ya usada"); x.usada = true; return ok({ success: true, post_id: nuevo() }); }
  if (p[1] === "thumbnails") return ok({ success: true });
  if (p[1] === "comments") { if (!o.message) return err(100, 0, "comentario vacio"); return ok({ id: nuevo() }); }
  if (P.has(ruta) || V.has(ruta)) { Object.assign((P.get(ruta) ?? V.get(ruta)).o ?? {}, o); return ok({ success: true }); }
  return err(100, 0, "ruta desconocida " + ruta);
}
