// NAVE Señal · agente de respuestas. Fuente: andresangelf/nave-contexto, agente-respuestas/funcion.
import { createClient } from "npm:@supabase/supabase-js@2.121.0";
import { ciclo } from "./ciclo.ts";
import { enviar } from "./enviar.ts";
import { enviarRed, enviarRedTarjeta } from "./enviar_redes.ts";
import { INSTRUCCIONES } from "./instrucciones.ts";
import { modeloOpenAI } from "./openai.ts";
import { limpiarSalida } from "./decidir.ts";
import { conectarSitio } from "./sitio.ts";
import { armarConversacion, hoyTexto } from "./minimizar.ts";

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false, autoRefreshToken: false } });
const GRAPH = "https://graph.facebook.com", VERSION = Deno.env.get("META_VERSION") ?? "v27.0";
const rpc = (puerta: string) => async (accion: string, datos: Record<string, unknown> = {}) => {
  const { data, error } = await db.rpc(puerta, { accion, datos });
  if (error) throw new Error(error.message);
  return data;
};

let revision: Promise<unknown> | null = null; // una sola revisión por arranque, para no gastar el límite de la API
Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("Solo POST", { status: 405 });
  try {
    // Modo prueba: solo con mensajes inventados y con un token temporal guardado en la base. Sin token en la base, está cerrado.
    const tok = req.headers.get("x-prueba");
    if (tok) {
      const v = await rpc("senal_agente")("probar", { token: tok });
      if (!v?.ok) return new Response("No", { status: 403 });
      const { mensajes } = await req.json();
      const llave = Deno.env.get("OPENAI_API_KEY");
      if (!llave) return new Response(JSON.stringify({ error: "sin llave" }), { status: 200 });
      let uso: unknown = null;
      const m = modeloOpenAI(llave, Deno.env.get("OPENAI_MODEL") ?? "gpt-6.1-terra", INSTRUCCIONES, fetch, (u) => (uso = u));
      const t0 = Date.now();
      try {
        const bruto = await m(armarConversacion(mensajes, 6, hoyTexto(new Date())));
        return new Response(JSON.stringify({ modelo: Deno.env.get("OPENAI_MODEL") ?? "gpt-6.1-terra", ms: Date.now() - t0, uso, propuesta: limpiarSalida(bruto) }), { headers: { "Content-Type": "application/json" } });
      } catch (e) { return new Response(JSON.stringify({ error: (e as Error).message.slice(0, 80) }), { status: 200 }); }
    }
    const llave = Deno.env.get("OPENAI_API_KEY");
    const modelo = llave ? modeloOpenAI(llave, Deno.env.get("OPENAI_MODEL") ?? "gpt-6.1-terra", INSTRUCCIONES) : null;
    // Con la clave del sitio, las salas libres y la reserva salen de cafe.nave.company. Sin ella, todo sigue como antes.
    const clave = (Deno.env.get("NAVE_CAFE_API_KEY") ?? "").trim();
    const local = rpc("senal_reservas");
    const sitio = clave ? conectarSitio({ base: "https://cafe.nave.company", clave, local, pedir: fetch }) : null;
    // {"estado":true}: ¿está encendida la conexión con el sitio? No muestra datos ni toca reservas.
    if ((await req.json().catch(() => null))?.estado === true) {
      revision ??= sitio ? sitio("estado", { fecha: new Date(Date.now() + 7 * 86400000).toISOString().slice(0, 10) }) : Promise.resolve({ ok: false, clave: "no está guardada" });
      return new Response(JSON.stringify(await revision), { headers: { "Content-Type": "application/json" } });
    }
    const r = await ciclo({ agente: rpc("senal_agente"), mensajes: rpc("senal_mensajes"), modelo, uuid: () => crypto.randomUUID(),
      sitio: sitio !== null, reservas: sitio ?? local,
      avance: rpc("senal_avance"),
      redes: { rpc: rpc("senal_redes"), enviar: (token, cuentaId, contacto, texto) => enviarRed(token, GRAPH, VERSION, cuentaId, contacto, texto), tarjeta: (token, cuentaId, contacto, url, titulo, sub) => enviarRedTarjeta(token, GRAPH, VERSION, cuentaId, contacto, url, titulo, sub) },
      vigente: async (id) => { const { data, error } = await db.rpc("senal_agente_vigente", { mid: id }); if (error) throw new Error(error.message); return data === true; },
      enviar: (n, contacto, telefono, texto, foto) => enviar(n, GRAPH, VERSION, contacto, telefono, texto, foto) });
    if (r.procesados) console.log("agente", JSON.stringify(r.informe)); // solo ids, acción y razón
    return new Response(JSON.stringify({ procesados: r.procesados, motivo: (r as any).motivo ?? null }), { headers: { "Content-Type": "application/json" } });
  } catch (x) {
    console.error("agente", (x as Error).message.slice(0, 200));
    return new Response(JSON.stringify({ error: "El servicio tuvo un problema." }), { status: 500, headers: { "Content-Type": "application/json" } });
  }
});
