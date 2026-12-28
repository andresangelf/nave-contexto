// Imita a Graph API para probar sin tocar cuentas reales. Aplica las reglas de la documentación v27.0.
import http from "node:http";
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
  if (u.pathname.startsWith("/_foto/")) { res.setHeader("Content-Type", "image/jpeg"); return res.end(F.get(u.pathname.split("/")[2])?.bytes); }
  const r = await atender(req, u, b);
  res.writeHead(r.status, { "Content-Type": "application/json" }); res.end(JSON.stringify(r.cuerpo));
}).listen(PUERTO, () => console.log("listo", PUERTO));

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
  if (req.method === "GET") {
    if (ruta === "me/accounts") return ok({ data: [{ id: "PAG1", name: "NAVE Café", access_token: "tok-pagina", tasks: ["CREATE_CONTENT", "MANAGE"], instagram_business_account: { id: "IG1", username: "nave.cafesv" } }, { id: "PAG2", name: "Solo lectura", access_token: "tok2", tasks: ["ANALYZE"] }] });
    if (ruta === "oauth/access_token") return ok({ access_token: "largo", token_type: "bearer" });
    if (ruta === "IG1/media" || ruta === "IG1/stories") return ok({ data: [...P.values()].reverse().slice(0, 1).map((x) => ({ id: x.id, permalink: x.permalink })) });
    if (C.has(ruta)) { const c = C.get(ruta); if (c.falta-- > 0) return ok({ status_code: "IN_PROGRESS" }); if (!c.listo) c.listo = true; return ok({ status_code: c.publicado ? "PUBLISHED" : c.fuerza ?? "FINISHED", id: ruta }); }
    if (F.has(ruta)) return ok({ images: [{ width: 320, source: "x" }, { width: 1080, source: `http://127.0.0.1:${PUERTO}/_foto/${ruta}` }] });
    if (V.has(ruta)) { const v = V.get(ruta); return ok({ permalink_url: `/reel/${ruta}/`, published: !!v.publicado, status: { publishing_phase: { status: v.publicado ? "complete" : "not_started" } } }); }
    if (P.has(ruta)) return ok({ permalink: P.get(ruta).permalink, permalink_url: P.get(ruta).permalink, is_published: !P.get(ruta).programado, like_count: 12, comments_count: 3, likes: { summary: { total_count: 12 } }, comments: { summary: { total_count: 3 } } });
    return err(100, 33, "no existe " + ruta);
  }
  if (req.method === "DELETE") { P.delete(ruta); V.delete(ruta); return ok({ success: true }); }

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
