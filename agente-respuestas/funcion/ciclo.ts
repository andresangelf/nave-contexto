// Un ciclo del agente: toma mensajes nuevos, pide una propuesta al modelo, decide y entrega. Sin Deno: se prueba con Node.
import { decidir, limpiarSalida, type Reglas } from "./decidir.ts";
import { armarConversacion } from "./minimizar.ts";
import { llenar } from "./plantillas.ts";
import type { PedirModelo } from "./openai.ts";

type Rpc = (accion: string, datos?: Record<string, unknown>) => Promise<any>;
export type Deps = {
  agente: Rpc;                         // public.senal_agente
  mensajes: Rpc;                       // public.senal_mensajes (el mismo camino que usa la app para responder)
  modelo: PedirModelo | null;          // null = no hay llave de OpenAI cargada
  enviar: (n: any, contacto: string, telefono: string | null, texto: string) => Promise<{ id?: string; error?: string }>;
  uuid: () => string;
};

export async function ciclo(d: Deps) {
  const reglas = (await d.agente("reglas")) as Reglas;
  // Candados antes de leer o enviar nada: interruptor, política publicada y llave de OpenAI.
  if (!reglas?.encendido) return { procesados: 0, motivo: "apagado" };
  if (!reglas.politica_publicada) return { procesados: 0, motivo: "politica" };
  if (!d.modelo) return { procesados: 0, motivo: "sin llave" };
  const plantillas = (await d.agente("plantillas")) as Record<string, string>;
  const { pendientes = [] } = await d.agente("tomar", { limite: 10 });
  const informe: { id: string; accion: string; razon: string }[] = [];

  for (const p of pendientes) {
    const cerrar = async (x: Record<string, unknown>) => { await d.agente("resultado", { mensaje_id: p.mensaje_id, ...x }); informe.push({ id: p.mensaje_id, accion: String(x.accion), razon: String(x.razon ?? "") }); };
    let r = null;
    try { r = limpiarSalida(await d.modelo(armarConversacion(p.mensajes))); }
    catch (e) { await cerrar({ accion: "avisar", razon: `El modelo no respondió (${String((e as Error).message).slice(0, 40)}).` }); continue; }

    const lleno = r?.plantilla ? llenar(plantillas[r.plantilla] ?? "", r.campos) : { texto: "", faltan: [] as string[] };
    const dec = decidir(r, reglas, { adjuntos: p.adjuntos, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: lleno.faltan });
    const base = { plantilla: r?.plantilla ?? "", intencion: r?.intencion ?? "", confianza: r?.confianza ?? 0 };
    const texto = r?.plantilla ? lleno.texto : (r?.borrador ?? "");
    if (dec.accion !== "automatico") { await cerrar({ ...base, accion: dec.accion, razon: dec.razon, texto: dec.accion === "nada" ? "" : texto }); continue; }

    // Envío automático: mismo camino que la app (un UUID por envío, así un reintento no sale dos veces).
    const n = await d.mensajes("numero", { marca: p.marca });
    if (!n) { await cerrar({ ...base, accion: "sugerir", razon: "WhatsApp no está activado para esta marca.", texto }); continue; }
    const envio = d.uuid();
    const prep = await d.mensajes("preparar_envio", { marca: p.marca, contacto: p.contacto, texto, envio, adjuntos: [] });
    if (!prep?.nuevo) { await cerrar({ ...base, accion: "avisar", razon: "El envío ya existía.", texto }); continue; }
    const s = await d.enviar(n, prep.contacto, prep.telefono, texto);
    await d.mensajes("cerrar_envio", { envio, id: s.id, estado: s.id ? "enviado" : "fallido", error: s.error ?? null });
    if (s.id) await cerrar({ ...base, accion: "automatico", razon: dec.razon, texto, envio, estado: "enviada" });
    else await cerrar({ ...base, accion: "avisar", razon: `No salió: ${s.error ?? "sin detalle"}`, texto });
  }
  return { procesados: pendientes.length, informe };
}
