// Edge Function `hoja-reservas` (Supabase, proyecto nave-senal). Copia de la publicada. Contrato en ../INSTRUCCIONES.md.
import { createClient } from "npm:@supabase/supabase-js@2.121.0";

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false, autoRefreshToken: false } });
const json = (o: unknown, status = 200) => new Response(JSON.stringify(o), { status, headers: { "Content-Type": "application/json" } });

function igual(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a), y = new TextEncoder().encode(b);
  let d = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) d |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return d === 0;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ ok: false, motivo: "Solo POST" }, 405);
  const esperado = Deno.env.get("HOJA_TOKEN") ?? "";
  const recibido = req.headers.get("x-hoja-token") ?? "";
  if (!esperado || !recibido || !igual(recibido, esperado)) return json({ ok: false, motivo: "No autorizado" }, 401);
  let cuerpo: { accion?: string; datos?: Record<string, unknown> };
  try { cuerpo = await req.json(); } catch { return json({ ok: false, motivo: "JSON inválido" }, 400); }
  const accion = String(cuerpo.accion ?? "");
  if (!["listar", "reservar", "cancelar"].includes(accion)) return json({ ok: false, motivo: "Acción desconocida" }, 400);
  const datos = { ...(cuerpo.datos ?? {}) } as Record<string, unknown>;
  // Desde el 30 de diciembre de 2026 el calendario único es cafe.nave.company. La hoja solo muestra; lo tomado por teléfono o en persona se anota en el sitio.
  if (accion === "reservar") return json({ ok: false, motivo: "Anótala en cafe.nave.company. La hoja es solo para consultar." });
  const { data, error } = await db.rpc("senal_reservas", { accion, datos });
  if (error) { console.error("hoja-reservas", error.message.slice(0, 120)); return json({ ok: false, motivo: "El servicio tuvo un problema." }, 500); }
  return json(data);
});
