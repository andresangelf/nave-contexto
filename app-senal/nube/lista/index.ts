// NAVE Señal · le muestra a la app lo que hay en la nube, también lo que no se programó en ella. Solo lee.
// Va aparte de `senal` para no volver a publicar el servicio que saca las publicaciones.
import { createClient } from "npm:@supabase/supabase-js@2.121.0";

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false, autoRefreshToken: false } });
const responder = (c: unknown, status = 200) => new Response(JSON.stringify(c), { status, headers: { "Content-Type": "application/json" } });
async function pedir(funcion: string, datos?: Record<string, unknown>): Promise<any> {
  const { data, error } = await db.rpc(funcion, datos);
  if (error) throw new Error(error.message);
  return data;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return responder({ error: "Solo POST" }, 405);
  try {
    const llave = req.headers.get("x-nave-llave") ?? "";
    if (llave.length < 32) return responder({ error: "Falta la llave" }, 401);
    const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(llave));
    const huella = [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
    if (!(await pedir("senal_operar", { accion: "dispositivo_valido", datos: { huella } })).valido) return responder({ error: "La nube no reconoce esta Mac." }, 401);
    return responder(await pedir("senal_listar"));
  } catch (x) {
    console.error("error", (x as Error).message);
    return responder({ error: "El servicio tuvo un problema. Intenta de nuevo." }, 500);
  }
});
