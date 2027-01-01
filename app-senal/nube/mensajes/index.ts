// NAVE Señal · mensajes de WhatsApp. Atiende dos puertas: los avisos de Meta, que llegan firmados, y la app de NAVE, que trae su llave.
import { createClient } from "npm:@supabase/supabase-js@2.121.0";
import { cambios, cierre, conversaciones, reactivacion, reglas, sugerencias } from "./agente.ts";
import { type Aviso, firmaValida, leer } from "./leer.ts";
import { leerRedes } from "./redes.ts";
import { conexion, enviar, leerFoto, medio, type Numero, subir } from "./whatsapp.ts";

const URL_BASE = Deno.env.get("SUPABASE_URL")!;
const db = createClient(URL_BASE, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false, autoRefreshToken: false } });
const GRAPH = "https://graph.facebook.com", VERSION = Deno.env.get("META_VERSION") ?? "v27.0", AVISO = `${URL_BASE}/functions/v1/senal-mensajes`;

const responder = (c: unknown, status = 200) => new Response(JSON.stringify(c), { status, headers: { "Content-Type": "application/json" } });
async function operar(accion: string, datos: unknown = {}, puerta = "senal_mensajes"): Promise<any> {
  const { data, error } = await db.rpc(puerta, { accion, datos });
  if (error) throw new Error(error.message);
  return data;
}
async function huella(t: string) {
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(t));
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
}
const esUUID = (x: unknown) => typeof x === "string" && /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(x);

async function verificar(req: Request) {
  const q = new URL(req.url).searchParams, { verificacion } = await operar("claves");
  const si = q.get("hub.mode") === "subscribe" && !!verificacion && q.get("hub.verify_token") === verificacion;
  return si ? new Response(q.get("hub.challenge") ?? "", { headers: { "Content-Type": "text/plain" } }) : new Response("Sin permiso", { status: 403 });
}

/// Deja constancia de lo que no se guardó. Si el registro falla, los mensajes siguen entrando igual.
async function anotar(avisos: Aviso[], numeros: string[] = [], nuevos = 0) {
  if (!avisos.length && numeros.length <= nuevos) return;
  try { await operar("anotar", { avisos, numeros, nuevos }, "senal_avisos"); } catch (x) { console.error("registro", (x as Error).message.slice(0, 200)); }
}

async function recibir(req: Request) {
  if (Number(req.headers.get("content-length") ?? 0) > 3_000_000) { await anotar([{ tipo: "entrada", motivo: "demasiado_grande" }]); return new Response("Demasiado grande", { status: 413 }); }
  const b = new Uint8Array(await req.arrayBuffer()), { secreto } = await operar("claves");
  if (!(await firmaValida(b, req.headers.get("x-hub-signature-256"), secreto ?? ""))) { await anotar([{ tipo: "entrada", motivo: "firma_no_valida" }]); return new Response("Sin permiso", { status: 401 }); }
  const cuerpo = JSON.parse(new TextDecoder().decode(b));
  // Mensajes directos de Facebook e Instagram: solo se guardan si el interruptor redes_activas está encendido (la base lo revisa).
  if (cuerpo?.object === "page" || cuerpo?.object === "instagram") {
    const r = leerRedes(cuerpo), g = r.mensajes.length ? await operar("recibir", { mensajes: r.mensajes }, "senal_redes") : null;
    // Meta pide borrar lo que la persona anuló. Se hace aunque el interruptor esté apagado.
    if (r.anulados.length) await operar("anular", { mensajes: r.anulados }, "senal_anulados");
    await anotar(r.avisos.concat(g?.ok === false ? [{ tipo: cuerpo.object, motivo: "redes_apagadas" }] : []));
    return new Response("ok");
  }
  const { mensajes, cambios, estados, avisos } = leer(cuerpo);
  const { nuevos } = mensajes.length || cambios.length ? await operar("recibir", { mensajes, cambios }) : { nuevos: 0 };
  if (estados.length) {
    // El primer estado puede llegar antes de que la respuesta de la app quede anotada.
    const { faltan } = await operar("estados", { estados });
    if (faltan.length) {
      await new Promise((r) => setTimeout(r, 1500));
      // Es normal si el mensaje lo envió otra app o si su conversación se borró.
      for (const _ of (await operar("estados", { estados: faltan })).faltan) avisos.push({ tipo: "estado", motivo: "sin_mensaje_guardado" });
    }
  }
  await anotar(avisos, mensajes.map((m) => m.numero_id), nuevos);
  return new Response("ok");
}

async function atender(req: Request, llave: string) {
  const { valido } = await operar("dispositivo_valido", { huella: await huella(llave) }, "senal_operar");
  if (!valido) return responder({ error: "La nube no reconoce esta Mac." }, 401);
  let c: any;
  try { c = await req.json(); } catch { return responder({ error: "Cuerpo no válido" }, 400); }
  const numero = async () => await operar("numero", { marca: c.marca }) as Numero | null;
  const APAGADO = () => responder({ error: "WhatsApp no está activado para esta marca." }, 409);
  switch (c.accion) {
    // «fotos» le dice a la app que este servicio ya sabe enviarlas.
    case "whatsapp_situacion": return responder({ ...(await operar("situacion")), aviso: AVISO, fotos: true });
    // Se lo pregunta a Meta, porque un número desconectado no da ningún error: solo dejan de llegar mensajes.
    case "whatsapp_conexion": {
      const n = await numero(); if (!n) return APAGADO();
      const conectado = await conexion(n, GRAPH, VERSION);
      const corte = conectado === false ? await operar("ultimo_corte", {}, "senal_avisos").catch(() => null) : null;
      return responder({ conectado, desde: corte?.fecha ?? null, motivo: corte?.motivo ?? null });
    }
    case "whatsapp_guardar": {
      if (!["cafe", "systems"].includes(c.marca) || !/^\d+$/.test(c.numero_id ?? "") || !/^\d+$/.test(c.cuenta_id ?? "") || !c.token) return responder({ error: "Faltan datos del número." }, 400);
      return responder({ ...(await operar("guardar_numero", { marca: c.marca, numero_id: c.numero_id, cuenta_id: c.cuenta_id, numero: c.numero, nombre: c.nombre, token: c.token, secreto: c.secreto })), aviso: AVISO });
    }
    case "whatsapp_quitar": return responder(await operar("quitar_numero", { marca: c.marca }));
    case "whatsapp_leer": return responder(await operar("leer", { desde: c.desde ?? null }));
    case "whatsapp_borrar": return c.contacto ? responder(await operar("borrar", { marca: c.marca, contacto: String(c.contacto) })) : responder({ error: "Falta la persona." }, 400);
    case "whatsapp_responder": {
      const texto = String(c.texto ?? "").trim();
      const foto = c.imagen === undefined ? undefined : leerFoto(c.imagen);
      if (foto === null) return responder({ error: "La foto no es válida o pesa demasiado." }, 400);
      if (!esUUID(c.envio) || (!texto && !foto) || texto.length > (foto ? 1024 : 4096) || !c.contacto) return responder({ error: "El mensaje llegó incompleto." }, 400);
      const n = await numero(); if (!n) return APAGADO();
      const p = await operar("preparar_envio", { marca: c.marca, contacto: String(c.contacto), texto, envio: c.envio, adjuntos: foto ? [{ clase: "imagen" }] : [] });
      // Un reintento de la app con el mismo envío no vuelve a salir.
      if (!p?.nuevo) return p?.estado === "fallido" ? responder({ error: p.error }, 409) : responder({ id: p?.id, estado: p?.estado, referencia: p?.adjuntos?.[0]?.referencia });
      const s = foto ? await subir(n, GRAPH, VERSION, foto) : {};
      const r = s.error ? { error: s.error } as { id?: string; error?: string } : await enviar(n, GRAPH, VERSION, p.contacto, p.telefono, texto, s.referencia);
      await operar("cerrar_envio", { envio: c.envio, id: r.id, estado: r.id ? "enviado" : "fallido", error: r.error ?? null, ...(s.referencia ? { adjuntos: [{ clase: "imagen", referencia: s.referencia }] } : {}) });
      return r.id ? responder({ id: r.id, estado: "enviado", referencia: s.referencia }) : responder({ error: r.error }, 409);
    }
    case "whatsapp_medio": {
      if (!/^[\w-]{1,120}$/.test(c.referencia ?? "")) return responder({ error: "Archivo no válido" }, 400);
      const n = await numero(); if (!n) return APAGADO();
      const m = await medio(n, GRAPH, VERSION, c.referencia);
      return m.bytes ? new Response(m.bytes, { headers: { "Content-Type": m.mime! } }) : responder({ error: m.error }, 409);
    }
    // Los archivos que Meta entrega en el aviso y no al leer la conversación, como las notas de voz de Instagram.
    case "whatsapp_medios_redes": {
      const ids = (Array.isArray(c.ids) ? c.ids : []).filter((x: unknown) => typeof x === "string" && x.length > 0 && x.length <= 300).slice(0, 50);
      return responder({ mensajes: ids.length ? await operar("buscar", { ids }, "senal_medios_redes") : [] });
    }
    // El agente de respuestas. Su función solo acepta la llave de servicio, que se queda aquí.
    case "whatsapp_sugerencias": return responder(sugerencias(await operar("leer_sugerencias", {}, "senal_agente")));
    case "whatsapp_cerrar_sugerencia": {
      const d = cierre(c); if (!d) return responder({ error: "La sugerencia llegó incompleta." }, 400);
      return responder(await operar("cerrar_sugerencia", d, "senal_agente"));
    }
    case "whatsapp_conversaciones": {
      // Sin la lista de lo que escribió la IA en redes, o de lo que se anuló, lo demás se entrega igual.
      const lista = (puerta: string) => operar("listar", {}, puerta).catch(() => []);
      const [r, ia, anulados] = await Promise.all([operar("conversaciones", {}, "senal_agente"), lista("senal_mensajes_ia"), lista("senal_anulados")]);
      return responder(conversaciones(r, ia, anulados));
    }
    case "whatsapp_reactivar_ia": {
      const d = reactivacion(c); if (!d) return responder({ error: "Falta decir qué conversación." }, 400);
      const r = await operar("reactivar", d, "senal_agente");
      return r?.ok === true ? responder({ ok: true, desde: r.desde ?? null }) : responder({ error: "La nube no encontró esa conversación." }, 409);
    }
    case "whatsapp_agente": return responder(reglas(await operar("reglas", {}, "senal_agente")));
    case "whatsapp_agente_cambiar": {
      const d = cambios(c, await operar("reglas", {}, "senal_agente")); if (!d) return responder({ error: "Ese cambio no está permitido." }, 400);
      await operar("cambiar_reglas", d, "senal_agente");
      return responder(reglas(await operar("reglas", {}, "senal_agente")));
    }
    default: return responder({ error: "Acción desconocida" }, 400);
  }
}

Deno.serve(async (req) => {
  try {
    if (req.method === "GET") return await verificar(req);
    if (req.method !== "POST") return new Response("Solo GET y POST", { status: 405 });
    const llave = req.headers.get("x-nave-llave");
    return llave && llave.length >= 32 ? await atender(req, llave) : await recibir(req);
  } catch (x) {
    // Con un 500 Meta lo vuelve a intentar. El registro nunca lleva el contenido.
    console.error("mensajes", (x as Error).message.slice(0, 200));
    return responder({ error: "El servicio tuvo un problema. Intenta de nuevo." }, 500);
  }
});
