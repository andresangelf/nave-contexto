// Publica en Instagram y Facebook por pasos cortos. Cada llamada avanza lo que puede y anota dónde quedó,
// para que un corte nunca deje algo a medias ni lo publique dos veces.

export type Archivo = {
  clase: "imagen" | "video"; ruta: string; peso: number; alt: string;
  etiquetas: { username: string; x?: number; y?: number }[]; portadaMs?: number; portada?: string;
};
export type Paquete = {
  red: "instagram" | "facebook"; clase: "texto" | "imagen" | "video" | "carrusel" | "reel" | "historia";
  texto: string; enlace: string; titulo: string; primerComentario: string; archivos: Archivo[]; parametros: Record<string, string>;
};
export type Progreso = { contenedores?: string[]; padre?: string; hechas?: string[]; publicando?: boolean; video?: string; comentado?: boolean };
export type Cuenta = { pagina_id: string; instagram_id: string | null; token: string };
export type Entorno = {
  graph: string; graphVideo: string; subida: string; version: string;
  direccion: (objeto: string) => Promise<string>;               // enlace temporal
  abrir: (objeto: string) => Promise<ArrayBuffer>;
  anotar: (p: Progreso) => Promise<void>;
  ahora: () => number;
};
export type Salida = { listo: boolean; preparado?: boolean; ids?: string[]; enlace?: string; nota?: string };

export class ErrorMeta extends Error {
  constructor(mensaje: string, public reintentable = false, public reiniciar = false, public dudoso = false) { super(mensaje); }
}

const REINTENTABLES = new Set([2207003, 2207020, 2207001, 2207032, 2207053, 2207027, 2207008, 2207052, 1363041, 1363026]);
const REINICIAN = new Set([2207020, 2207008]);
const MENSAJES: Record<number, string> = {
  2207042: "Se alcanzó el máximo de publicaciones por día en Instagram.",
  2207050: "La cuenta de Instagram está restringida. Entra a la app de Instagram y completa lo que pida.",
  2207051: "Instagram frenó la publicación por actividad inusual.",
  2207026: "Instagram no acepta el formato del video.",
  2207009: "La proporción de la imagen queda fuera de 4:5 a 1.91:1.",
  2207052: "Instagram no pudo abrir el archivo.",
};

export function errorDe(e: any, http: number): ErrorMeta {
  const c = Number(e?.code ?? 0), s = Number(e?.error_subcode ?? 0);
  if (c === 190 || c === 102) return new ErrorMeta("El permiso de Meta caducó. Vuelve a conectar la cuenta en la app.");
  if ([10, 200, 294, 3].includes(c)) return new ErrorMeta("La cuenta no tiene permiso para esta acción. Vuelve a conectarla y acepta todos los permisos.");
  const m = MENSAJES[s] ?? `Meta respondió: ${e?.error_user_msg ?? e?.message ?? `error ${http}`}`;
  return new ErrorMeta(m, REINTENTABLES.has(s) || [1, 2, 4, 17, 32, 613].includes(c) || http >= 500, REINICIAN.has(s), http >= 500);
}

async function leer(r: Response): Promise<any> {
  const j = await r.json().catch(() => ({}));
  if (j?.error) throw errorDe(j.error, r.status);
  if (!r.ok) throw new ErrorMeta(j?.debug_info?.message ? `Meta rechazó el archivo: ${j.debug_info.message}` : `Meta respondió ${r.status}.`, j?.debug_info?.retriable ?? r.status >= 500);
  return j;
}

export function cliente(c: Cuenta, e: Entorno) {
  const h = { Authorization: `Bearer ${c.token}` };
  const u = (ruta: string, host = e.graph) => `${host}/${e.version}/${ruta}`;
  return {
    get: async (ruta: string, q: Record<string, string> = {}) => leer(await fetch(`${u(ruta)}?${new URLSearchParams(q)}`, { headers: h })),
    post: async (ruta: string, p: Record<string, string> = {}) => leer(await fetch(u(ruta), { method: "POST", headers: h, body: new URLSearchParams(p) })),
    archivos: async (ruta: string, p: Record<string, string>, a: { campo: string; objeto: string; mime: string }[], video = false) => {
      const f = new FormData();
      for (const [k, v] of Object.entries(p)) f.append(k, v);
      for (const x of a) {
        f.append(x.campo, new Blob([await e.abrir(x.objeto)], { type: x.mime }), x.objeto.split("/").pop());
      }
      return leer(await fetch(u(ruta, video ? e.graphVideo : e.graph), { method: "POST", headers: h, body: f }));
    },
    subir: async (destino: string, objeto: string) => {
      const d = e.subida === "https://rupload.facebook.com" ? destino : destino.replace("https://rupload.facebook.com", e.subida);
      const cuerpo = await e.abrir(objeto);
      return leer(await fetch(d, {
        method: "POST", body: cuerpo,
        headers: { Authorization: `OAuth ${c.token}`, offset: "0", file_size: String(cuerpo.byteLength), "Content-Type": "application/octet-stream" },
      }));
    },
  };
}
type Cliente = ReturnType<typeof cliente>;

const id = (r: any): string => { if (!r?.id) throw new ErrorMeta("Meta no devolvió un identificador.", true); return String(r.id); };

/** Avanza un trabajo. `puntual` indica si ya llegó la hora; antes solo prepara. */
export async function avanzar(q: Paquete, c: Cuenta, prog: Progreso, puntual: boolean, e: Entorno): Promise<Salida> {
  const g = cliente(c, e);
  return q.red === "instagram" ? await instagram(q, c, prog, puntual, e, g) : await facebook(q, c, prog, puntual, e, g);
}

async function contenedorIG(q: Paquete, a: Archivo, hijo: boolean, ig: string, e: Entorno, g: Cliente): Promise<string> {
  const historia = q.clase === "historia";
  const p: Record<string, string> = hijo ? { is_carousel_item: "true" } : { ...q.parametros };
  if (!hijo && !historia && q.texto) p.caption = q.texto;
  if (a.clase === "imagen") {
    p.image_url = await e.direccion(a.ruta);
    if (historia) p.media_type = "STORIES"; else if (a.alt) p.alt_text = a.alt;
    if (a.etiquetas?.length) p.user_tags = JSON.stringify(a.etiquetas);
    return id(await g.post(`${ig}/media`, p));
  }
  p.upload_type = "resumable";
  p.media_type = historia ? "STORIES" : hijo ? "VIDEO" : "REELS";
  if (!hijo && !historia) {
    if (a.portada) p.cover_url = await e.direccion(a.portada);
    else if (a.portadaMs != null) p.thumb_offset = String(a.portadaMs);
  }
  if (a.etiquetas?.length) p.user_tags = JSON.stringify(a.etiquetas.map((t) => ({ username: t.username })));
  const r = await g.post(`${ig}/media`, p);
  const cid = id(r);
  await g.subir(r.uri ?? `https://rupload.facebook.com/ig-api-upload/${e.version}/${cid}`, a.ruta);
  return cid;
}

async function estadoIG(cid: string, g: Cliente): Promise<string> {
  const r = await g.get(cid, { fields: "status_code,status" });
  if (r.status_code === "ERROR") throw new ErrorMeta(`Instagram no pudo procesar el archivo. ${r.status ?? ""}`.trim());
  if (r.status_code === "EXPIRED") throw new ErrorMeta("El archivo preparado caducó.", true, true);
  return r.status_code;
}

async function instagram(q: Paquete, c: Cuenta, prog: Progreso, puntual: boolean, e: Entorno, g: Cliente): Promise<Salida> {
  const ig = c.instagram_id;
  if (!ig) throw new ErrorMeta("La página no tiene un Instagram profesional vinculado.");
  prog.contenedores ??= []; prog.hechas ??= [];

  // 1. Contenedores
  while (prog.contenedores.length < q.archivos.length) {
    prog.contenedores.push(await contenedorIG(q, q.archivos[prog.contenedores.length], q.clase === "carrusel", ig, e, g));
    await e.anotar(prog);
  }
  // 2. Proceso
  for (const k of prog.contenedores) if (!["FINISHED", "PUBLISHED"].includes(await estadoIG(k, g))) return { listo: false };
  if (q.clase === "carrusel" && !prog.padre) {
    const p: Record<string, string> = { ...q.parametros, media_type: "CAROUSEL", children: prog.contenedores.join(",") };
    if (q.texto) p.caption = q.texto;
    prog.padre = id(await g.post(`${ig}/media`, p)); await e.anotar(prog);
  }
  const salida = q.clase === "carrusel" ? [prog.padre!] : prog.contenedores;
  if (q.clase === "carrusel" && !["FINISHED", "PUBLISHED"].includes(await estadoIG(prog.padre!, g))) return { listo: false };
  if (!puntual) return { listo: false, preparado: true };

  // 3. Publicar. Si un corte dejó la marca «publicando», primero se mira si ya había salido.
  while (prog.hechas.length < salida.length) {
    const k = salida[prog.hechas.length];
    let hecha: string | null = null;
    if (prog.publicando && await estadoIG(k, g) === "PUBLISHED") {
      const m = await g.get(`${ig}/${q.clase === "historia" ? "stories" : "media"}`, { fields: "id", limit: "1" });
      hecha = m?.data?.[0]?.id ?? k;
    }
    if (!hecha) {
      prog.publicando = true; await e.anotar(prog);
      hecha = id(await g.post(`${ig}/media_publish`, { creation_id: k }));
    }
    prog.hechas.push(hecha!); prog.publicando = false; await e.anotar(prog);
  }
  const ultimo = prog.hechas[prog.hechas.length - 1];
  const enlace = await g.get(ultimo, { fields: "permalink" }).then((r) => r.permalink as string).catch(() => undefined);
  const nota = q.clase === "historia" ? undefined : await comentar(ultimo, q, g);
  return { listo: true, ids: prog.hechas, enlace, nota };
}

async function comentar(destino: string, q: Paquete, g: Cliente): Promise<string | undefined> {
  if (!q.primerComentario) return;
  try { await g.post(`${destino}/comments`, { message: q.primerComentario }); }
  catch (x) { return `Salió, pero no se pudo dejar el primer comentario: ${(x as Error).message}`; }
}

async function facebook(q: Paquete, c: Cuenta, prog: Progreso, puntual: boolean, e: Entorno, g: Cliente): Promise<Salida> {
  if (!puntual) return { listo: false, preparado: true };
  const pag = c.pagina_id;
  prog.hechas ??= [];
  const foto = async (a: Archivo) => {
    const p: Record<string, string> = { published: "false" };
    if (a.alt) p.alt_text_custom = a.alt;
    return id(await g.archivos(`${pag}/photos`, p, [{ campo: "source", objeto: a.ruta, mime: "image/jpeg" }]));
  };
  const porFases = async (ruta: string, a: Archivo) => {
    const i = await g.post(ruta, { upload_phase: "start" });
    if (!i.video_id) throw new ErrorMeta("Facebook no abrió la subida del video.", true);
    await g.subir(i.upload_url ?? `https://rupload.facebook.com/video-upload/${e.version}/${i.video_id}`, a.ruta);
    return String(i.video_id);
  };

  const DUDA = "Se cortó la conexión justo al publicar en Facebook. Revisa la página antes de reintentar, por si ya salió.";
  // Marca el paso final. Si Meta contesta que no, se puede repetir; si no contesta nadie, se detiene y avisa.
  const final = async (f: () => Promise<any>) => {
    prog.publicando = true; await e.anotar(prog);
    try { const r = await f(); prog.publicando = false; return r; }
    catch (x) { if (x instanceof ErrorMeta && !x.dudoso) { prog.publicando = false; throw x; } throw new ErrorMeta(DUDA); }
  };

  if (q.clase === "historia") {
    if (prog.publicando) throw new ErrorMeta(DUDA);
    while (prog.hechas.length < q.archivos.length) {
      const a = q.archivos[prog.hechas.length];
      let r: any, base: string;
      if (a.clase === "imagen") { base = await foto(a); r = await final(() => g.post(`${pag}/photo_stories`, { photo_id: base, ...q.parametros })); }
      else { base = await porFases(`${pag}/video_stories`, a); r = await final(() => g.post(`${pag}/video_stories`, { upload_phase: "finish", video_id: base, ...q.parametros })); }
      prog.hechas.push(String(r.post_id ?? base)); await e.anotar(prog);
    }
    return { listo: true, ids: prog.hechas };
  }

  if (!prog.hechas.length && prog.publicando) {
    const v = prog.video ? await g.get(prog.video, { fields: "published" }).catch(() => null) : null;
    if (!v?.published) throw new ErrorMeta(DUDA);
    prog.hechas.push(prog.video!); prog.publicando = false; await e.anotar(prog);
  }
  if (!prog.hechas.length) {
    const p: Record<string, string> = { ...q.parametros };
    let hecho: string;
    if (q.clase === "texto") {
      if (q.texto) p.message = q.texto;
      if (q.enlace) p.link = q.enlace;
      hecho = id(await final(() => g.post(`${pag}/feed`, p)));
    } else if (q.clase === "imagen" || q.clase === "carrusel") {
      for (const [i, a] of q.archivos.entries()) p[`attached_media[${i}]`] = JSON.stringify({ media_fbid: await foto(a) });
      if (q.texto) p.message = q.texto;
      hecho = id(await final(() => g.post(`${pag}/feed`, p)));
    } else if (q.clase === "video") {
      if (q.texto) p.description = q.texto;
      if (q.titulo) p.title = q.titulo;
      const a = q.archivos[0], f = [{ campo: "source", objeto: a.ruta, mime: "video/mp4" }];
      if (a.portada) f.push({ campo: "thumb", objeto: a.portada, mime: "image/jpeg" });
      hecho = id(await final(() => g.archivos(`${pag}/videos`, p, f, true)));
    } else {
      if (!prog.video) { prog.video = await porFases(`${pag}/video_reels`, q.archivos[0]); await e.anotar(prog); }
      if (q.archivos[0].portada) await g.archivos(`${prog.video}/thumbnails`, { is_preferred: "true" }, [{ campo: "source", objeto: q.archivos[0].portada!, mime: "image/jpeg" }]).catch(() => {});
      Object.assign(p, { upload_phase: "finish", video_id: prog.video, video_state: "PUBLISHED" });
      if (q.texto) p.description = q.texto;
      if (q.titulo) p.title = q.titulo;
      await final(() => g.post(`${pag}/video_reels`, p));
      hecho = prog.video!;
    }
    prog.hechas.push(hecho); await e.anotar(prog);
  }
  const h = prog.hechas[0];
  let enlace: string | undefined = `https://www.facebook.com/${h}`;
  if (q.clase === "video" || q.clase === "reel") {
    enlace = await g.get(h, { fields: "permalink_url" }).then((r) => r.permalink_url?.startsWith("/") ? `https://www.facebook.com${r.permalink_url}` : r.permalink_url).catch(() => undefined);
  }
  return { listo: true, ids: prog.hechas, enlace, nota: await comentar(h, q, g) };
}
