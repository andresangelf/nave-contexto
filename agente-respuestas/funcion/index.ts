// NAVE Señal · agente de respuestas. Edge Function `senal-agente`. BORRADOR: no está desplegada.
// La llama pg_cron cada minuto (solo si el agente está encendido). Secretos: OPENAI_API_KEY (obligatorio), OPENAI_MODEL (opcional).
// Se despliega SIN verificación de JWT (como senal-mensajes): es seguro por diseño, porque solo trabaja sobre mensajes que ya están
// en la base, uno por uno, y con los candados de senal.agente_reglas. Nunca devuelve ni registra el texto de un cliente.
import { createClient } from "npm:@supabase/supabase-js@2.121.0";
import { ciclo } from "./ciclo.ts";
import { enviar } from "./enviar.ts";
import { INSTRUCCIONES } from "./instrucciones.ts";
import { modeloOpenAI } from "./openai.ts";
import { limpiarSalida } from "./decidir.ts";
import { armarConversacion } from "./minimizar.ts";

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false, autoRefreshToken: false } });
const GRAPH = "https://graph.facebook.com", VERSION = Deno.env.get("META_VERSION") ?? "v27.0";
const rpc = (puerta: string) => async (accion: string, datos: Record<string, unknown> = {}) => {
  const { data, error } = await db.rpc(puerta, { accion, datos });
  if (error) throw new Error(error.message);
  return data;
};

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
        const bruto = await m(armarConversacion(mensajes));
        return new Response(JSON.stringify({ modelo: Deno.env.get("OPENAI_MODEL") ?? "gpt-6.1-terra", ms: Date.now() - t0, uso, propuesta: limpiarSalida(bruto) }), { headers: { "Content-Type": "application/json" } });
      } catch (e) { return new Response(JSON.stringify({ error: (e as Error).message.slice(0, 80) }), { status: 200 }); }
    }
    const llave = Deno.env.get("OPENAI_API_KEY");
    const modelo = llave ? modeloOpenAI(llave, Deno.env.get("OPENAI_MODEL") ?? "gpt-6.1-terra", INSTRUCCIONES) : null;
    const r = await ciclo({ agente: rpc("senal_agente"), mensajes: rpc("senal_mensajes"), modelo, uuid: () => crypto.randomUUID(),
      reservas: async (accion, datos) => { const { data, error } = await db.rpc("senal_reservas", { accion, datos }); if (error) throw new Error(error.message); return data; },
      avance: async (accion, datos) => { const { data, error } = await db.rpc("senal_avance", { accion, datos }); if (error) throw new Error(error.message); return data; },
      vigente: async (id) => { const { data, error } = await db.rpc("senal_agente_vigente", { mid: id }); if (error) throw new Error(error.message); return data === true; },
      enviar: (n, contacto, telefono, texto, foto) => enviar(n, GRAPH, VERSION, contacto, telefono, texto, foto) });
    if (r.procesados) console.log("agente", JSON.stringify(r.informe)); // solo ids, acción y razón
    return new Response(JSON.stringify({ procesados: r.procesados, motivo: (r as any).motivo ?? null }), { headers: { "Content-Type": "application/json" } });
  } catch (x) {
    console.error("agente", (x as Error).message.slice(0, 200));
    return new Response(JSON.stringify({ error: "El servicio tuvo un problema." }), { status: 500, headers: { "Content-Type": "application/json" } });
  }
});
