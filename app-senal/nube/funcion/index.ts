// NAVE Señal · servicio en la nube. Recibe lo que programa la app y lo publica a la hora fijada.
import { createClient } from "npm:@supabase/supabase-js@2.121.0";
import { avanzar, ErrorMeta, type Cuenta, type Entorno, type Paquete, type Progreso } from "./meta.ts";

const URL_BASE = Deno.env.get("SUPABASE_URL")!;
const CLAVE = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const CUBETA = "senal";
const INTENTOS = 5;
const db = createClient(URL_BASE, CLAVE, { auth: { persistSession: false, autoRefreshToken: false } });

const responder = (c: unknown, status = 200) => new Response(JSON.stringify(c), { status, headers: { "Content-Type": "application/json" } });
async function operar(accion: string, datos: unknown = {}): Promise<any> {
  const { data, error } = await db.rpc("senal_operar", { accion, datos });
  if (error) throw new Error(error.message);
  return data;
}
async function huella(t: string) {
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(t));
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
}
const objetosDe = (q?: Paquete) => (q?.archivos ?? []).flatMap((a) => [a.ruta, a.portada]).filter((x): x is string => !!x);
const objetoValido = (o: string) => /^[0-9]{4}-[0-9]{2}\/[0-9a-f-]{36}\.(jpg|mp4)$/.test(o);

async function direccion(objeto: string) {
  const { data, error } = await db.storage.from(CUBETA).createSignedUrl(objeto, 6 * 3600);
  if (error) throw new ErrorMeta("No se encontró el archivo en la nube.");
  return data.signedUrl;
}

class Detenido extends Error {}

async function correr(t: any) {
  const id = t.id as string;
  // Cada anotación confirma que nadie canceló ni movió el trabajo. Si cambió, este intento se detiene.
  const anotar = async (d: Record<string, unknown>) => { if (!(await operar("anotar", { id, revision: t.revision, ...d })).sigue) throw new Detenido(); };
  const q = t.paquete as Paquete;
  const progreso = (t.progreso ?? {}) as Progreso;
  const publicarEl = Date.parse(t.publicar_el);
  const limite = Date.now() + 120_000;
  const entorno: Entorno = {
    graph: "https://graph.facebook.com", graphVideo: "https://graph-video.facebook.com", subida: "https://rupload.facebook.com",
    version: Deno.env.get("META_VERSION") ?? "v27.0", ahora: () => Date.now(), direccion,
    abrir: async (o) => {
      const r = await fetch(await direccion(o));
      if (!r.ok) throw new ErrorMeta("No se pudo leer el archivo en la nube.", true);
      return await r.arrayBuffer();
    },
    anotar: (p) => anotar({ progreso: p, estado: "en_proceso" }),
  };
  try {
    if (t.ensayo) {
      // Prueba completa sin tocar Meta: comprueba que cada archivo se pueda abrir y cierra a la hora.
      for (const o of objetosDe(q)) if (!(await entorno.abrir(o)).byteLength) throw new ErrorMeta("El archivo llegó vacío.");
      while (Date.now() < publicarEl) { if (Date.now() > limite) { await anotar({ soltar: true }); return; } await new Promise((r) => setTimeout(r, 1000)); }
      await anotar({ estado: "publicado", nota: "Ensayo completo", publicado_el: new Date().toISOString(), soltar: true, error: null });
      await db.storage.from(CUBETA).remove(objetosDe(q));
      return;
    }
    const cuenta = await operar("cuenta", { marca: t.marca }) as Cuenta | null;
    if (!cuenta) throw new ErrorMeta("La marca no tiene cuenta conectada en la nube.");
    for (;;) {
      const r = await avanzar(q, cuenta, progreso, Date.now() >= publicarEl, entorno);
      if (r.listo) {
        await anotar({ estado: "publicado", progreso, ids_remotos: r.ids ?? [], enlace: r.enlace ?? null, nota: r.nota ?? null, error: null, publicado_el: new Date().toISOString(), soltar: true });
        await db.storage.from(CUBETA).remove(objetosDe(q));
        return;
      }
      const falta = publicarEl - Date.now();
      // Todo listo y falta más de un minuto: se suelta y el reloj lo retoma justo antes.
      if (r.preparado && falta > 75_000) { await anotar({ soltar: true, proximo: new Date(publicarEl - 65_000).toISOString() }); return; }
      const espera = falta > 0 && falta < 8000 ? falta + 50 : 5000;
      if (Date.now() + espera > limite) { await anotar({ soltar: true }); return; }
      await new Promise((s) => setTimeout(s, espera));
    }
  } catch (x) {
    if (x instanceof Detenido) return;
    const e = x as Error, meta = x instanceof ErrorMeta;
    const intentos = (t.intentos ?? 0) + 1;
    const sigue = (!meta || (x as ErrorMeta).reintentable) && intentos < INTENTOS;
    if (meta && (x as ErrorMeta).reiniciar && !progreso.hechas?.length) { delete progreso.contenedores; delete progreso.padre; delete progreso.publicando; }
    await anotar({
      estado: sigue ? "en_proceso" : "fallido", progreso, ids_remotos: progreso.hechas ?? [], intentos, soltar: true,
      error: meta ? e.message : "El servicio tuvo un problema.", proximo: sigue ? new Date(Date.now() + [60, 180, 600, 1200][intentos - 1] * 1000).toISOString() : null,
    }).catch(() => {});
    if (!meta) console.error("fallo interno", id, e.message);
  }
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return responder({ error: "Solo POST" }, 405);
  let c: any;
  try { c = await req.json(); } catch { return responder({ error: "Cuerpo no válido" }, 400); }
  try {
    if (c.accion === "tick" || c.accion === "limpieza") {
      const l = req.headers.get("x-nave-reloj") ?? "";
      if (!l || !(await operar("llave_reloj", { llave: l })).valida) return responder({ error: "Sin permiso" }, 401);
      if (c.accion === "limpieza") {
        const { objetos } = await operar("viejos");
        if (objetos.length) await db.storage.from(CUBETA).remove(objetos);
        return responder({ borrados: objetos.length });
      }
      const ts = await operar("tomar") as any[];
      // @ts-ignore disponible en Supabase
      EdgeRuntime.waitUntil(Promise.all(ts.map(correr)));
      return responder({ tomados: ts.length });
    }

    const llave = req.headers.get("x-nave-llave") ?? "";
    if (llave.length < 32) return responder({ error: "Falta la llave" }, 401);
    const h = await huella(llave);
    const { valido } = await operar("dispositivo_valido", { huella: h });

    if (c.accion === "vincular") {
      if (valido) return responder({ ok: true });
      let autorizado = false;
      const otra = req.headers.get("x-nave-autoriza");
      if (otra) autorizado = (await operar("dispositivo_valido", { huella: await huella(otra) })).valido;
      const r = await operar("vincular", { huella: h, nombre: String(c.nombre ?? "Mac"), autorizado });
      return r.ok ? responder({ ok: true }) : responder({ error: "La nube ya está vinculada a otra Mac." }, 401);
    }
    if (!valido) return responder({ error: "La nube no reconoce esta Mac." }, 401);

    switch (c.accion) {
      case "estado": return responder(await operar("estado"));
      case "guardar_cuenta":
        if (!["cafe", "systems"].includes(c.marca) || !c.pagina_id || !c.token) return responder({ error: "Faltan datos de la cuenta" }, 400);
        return responder(await operar("guardar_cuenta", { marca: c.marca, pagina_id: c.pagina_id, instagram_id: c.instagram_id, token: c.token }));
      case "quitar_cuenta": return responder(await operar("quitar_cuenta", { marca: c.marca }));
      case "subida": {
        const ext = c.extension === "mp4" ? "mp4" : "jpg";
        if (Number(c.peso) > 50_000_000) return responder({ error: "El archivo pesa más de 50 MB." }, 400);
        const objeto = `${new Date().toISOString().slice(0, 7)}/${crypto.randomUUID()}.${ext}`;
        const { data, error } = await db.storage.from(CUBETA).createSignedUploadUrl(objeto);
        if (error) throw new Error(error.message);
        return responder({ objeto, url: data.signedUrl });
      }
      case "direccion":
        if (!objetoValido(c.objeto ?? "")) return responder({ error: "Archivo no válido" }, 400);
        return responder({ url: await direccion(c.objeto) });
      case "programar": {
        const q = c.paquete as Paquete;
        if (!["instagram", "facebook"].includes(q?.red) || !objetosDe(q).every(objetoValido)) return responder({ error: "La publicación llegó incompleta." }, 400);
        if (!Number.isFinite(Date.parse(c.publicar_el))) return responder({ error: "La fecha no es válida." }, 400);
        const r = await operar("programar", { id: c.id, marca: c.marca, publicar_el: c.publicar_el, paquete: q, ensayo: !!c.ensayo });
        return r.ok ? responder(r) : responder({ error: "Ya se está publicando." }, 409);
      }
      case "mover": { const r = await operar("mover", { id: c.id, publicar_el: c.publicar_el }); return r.ok ? responder(r) : responder({ error: "Ya no se puede mover." }, 409); }
      case "cancelar": {
        const r = await operar("cancelar", { id: c.id });
        if (r.ok) await db.storage.from(CUBETA).remove(objetosDe(r.paquete));
        return r.ok ? responder({ ok: true }) : responder({ error: "Ya no se puede cancelar." }, 409);
      }
      case "reintentar": { const r = await operar("reintentar", { id: c.id }); return r.ok ? responder(r) : responder({ error: "No hay nada que reintentar." }, 409); }
      case "consultar": return responder(await operar("consultar", { ids: (c.ids ?? []).slice(0, 200) }));
      case "listar": {
        const { data, error } = await db.rpc("senal_listar");
        if (error) throw new Error(error.message);
        return responder(data);
      }
      default: return responder({ error: "Acción desconocida" }, 400);
    }
  } catch (x) {
    console.error("error", c?.accion, (x as Error).message);
    return responder({ error: "El servicio tuvo un problema. Intenta de nuevo." }, 500);
  }
});
