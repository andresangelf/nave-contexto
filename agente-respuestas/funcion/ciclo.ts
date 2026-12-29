// Un ciclo del agente: toma mensajes nuevos, pide una propuesta al modelo, decide y entrega. Sin Deno: se prueba con Node.
import { decidir, limpiarSalida, type Reglas } from "./decidir.ts";
import { armarConversacion, hoyTexto } from "./minimizar.ts";
import { llenar } from "./plantillas.ts";
import { cotizar } from "./cotizar.ts";
import { pedirFaltantes } from "./pedir.ts";
import { diaLargo, hora12 } from "./fechas.ts";
import type { PedirModelo } from "./openai.ts";

type Rpc = (accion: string, datos?: Record<string, unknown>) => Promise<any>;
export type Deps = {
  agente: Rpc;                         // public.senal_agente
  mensajes: Rpc;                       // public.senal_mensajes (el mismo camino que usa la app para responder)
  modelo: PedirModelo | null;          // null = no hay llave de OpenAI cargada
  enviar: (n: any, contacto: string, telefono: string | null, texto: string) => Promise<{ id?: string; error?: string }>;
  uuid: () => string;
  vigente?: (mensajeId: string) => Promise<boolean>;
  reservas?: (accion: string, datos: Record<string, unknown>) => Promise<any>;
  ahora?: () => Date;   // justo antes de enviar: ¿sigue siendo el último mensaje del chat?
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
    try { r = limpiarSalida(await d.modelo(armarConversacion(p.mensajes, 6, hoyTexto((d.ahora ?? (() => new Date()))())))); }
    catch (e) { await cerrar({ accion: "avisar", razon: `El modelo no respondió (${String((e as Error).message).slice(0, 40)}).` }); continue; }

    // Si la persona pide a alguien del equipo: se le pasa de inmediato y el agente se calla en ese chat (sin insistir ni poner trabas).
    const pidePersona = r?.intencion === "persona" && !p.adjuntos;
    if (pidePersona && r) { r.plantilla = "/persona"; r.necesita_humano = false; r.confianza = 1; }
    // Quiso reservar pero el modelo no armó la cotización (día cerrado, Hangar, etc.): lo atiende una persona, nunca se contesta otra cosa.
    if (r?.intencion === "reserva" && r.plantilla !== "/cotizacion" && !r.necesita_humano) { r.necesita_humano = true; r.motivo = "Quiso reservar y no se pudo armar la reserva: respóndele tú."; }
    // Cotización: el total lo calcula el código con las tarifas de la guía. Si falta un dato o algo no cuadra, se piden los datos (/salas).
    if (r?.plantilla === "/cotizacion") {
      const c = r.campos, q = cotizar(c.sala ?? "", c.horas ?? "", c.personas ?? "");
      if (q && c.fecha && c.hora_inicio) r.campos = { ...c, sala: q.sala, horas: q.horas, total: q.total, detalle: q.detalle };
      else r.plantilla = "/salas";
    }
    // Reservas (interruptor reservas_activas, apagado por defecto): solo en las mismas condiciones del envío automático.
    // La reserva se guarda en la base con candado contra choques y solo si se guarda sale /reservada.
    let reservada = false;
    if (reglas.reservas_activas === true && d.reservas && r?.intencion === "reserva" && r.plantilla === "/cotizacion") {
      const c = r.campos;
      const sonda = decidir({ ...r, plantilla: "/reservada" }, reglas, { adjuntos: p.adjuntos, adjuntoVacio: p.adjunto_vacio === true, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: [], conversacionNueva: p.nueva === true && p.humano !== true });
      const n0 = sonda.accion === "automatico" ? await d.mensajes("numero", { marca: p.marca }) : null;
      const datosOk = /^\d{4}-\d{2}-\d{2}$/.test(c.fecha_iso ?? "") && /^\d{1,2}(\.5)?$/.test(c.hora_decimal ?? "") && (c.nombre ?? "").trim().length >= 2;
      if (n0 && datosOk) {
        if (d.vigente && !(await d.vigente(p.mensaje_id).catch(() => false))) { await cerrar({ plantilla: "/reservada", intencion: "reserva", confianza: r.confianza, accion: "nada", razon: "Alguien escribió en el chat mientras tanto.", texto: "" }); continue; }
        const rv = await d.reservas("reservar", { sala: c.sala, fecha: c.fecha_iso, hora_inicio: c.hora_decimal, horas: c.horas, personas: c.personas, nombre: c.nombre, telefono: p.telefono, contacto: p.contacto, numero_id: n0.numero_id });
        if (!rv?.ok) { await cerrar({ plantilla: "/cotizacion", intencion: "reserva", confianza: r.confianza, accion: "avisar", razon: `Quiso reservar y no se pudo (${String(rv?.motivo ?? "error").slice(0, 60)}): respóndele tú.`, texto: "" }); continue; }
        r.plantilla = "/reservada"; reservada = true;
        const ini = Number(c.hora_decimal), enero = c.fecha_iso.startsWith("2027-01"), fin = ini + Number(c.horas) + (enero ? 0.5 : 0);
        r.campos = { ...r.campos, fecha: diaLargo(c.fecha_iso) ?? c.fecha, hora_inicio: hora12(ini) ?? c.hora_inicio, hora_fin: (hora12(fin) ?? c.hora_fin ?? "") + (enero ? " (incluye 30 minutos extra por ser enero)" : "") };
      }
    }
    const lleno = r?.plantilla ? llenar(plantillas[r.plantilla] ?? "", r.campos, reservada ? (r.campos.nombre ?? "") : "") : { texto: "", faltan: [] as string[] };
    const dec = decidir(r, reglas, { adjuntos: p.adjuntos, adjuntoVacio: p.adjunto_vacio === true, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: lleno.faltan, conversacionNueva: p.nueva === true && p.humano !== true });
    const base = { plantilla: r?.plantilla ?? "", intencion: r?.intencion ?? "", confianza: r?.confianza ?? 0 };
    // Si ya dio una parte de los datos, solo se le pide lo que falta (texto armado en código); si no dio nada, va /salas completo.
    const pedido = r?.plantilla === "/salas" && !pidePersona ? pedirFaltantes(r.campos, reglas.reservas_activas === true) : null;
    let texto = pedido ?? (r?.plantilla ? lleno.texto : (r?.borrador ?? ""));
    // Primera respuesta de NAVE en la conversación: se presenta como asistente virtual y deja la salida a una persona, una sola vez.
    const yaHuboRespuesta = p.hubo_nave === true || (p.mensajes ?? []).some((m: any) => m.autor !== "cliente");
    if (r?.plantilla && !yaHuboRespuesta && !["/info", "/persona", "/robot"].includes(r.plantilla) && plantillas["/presentacion"]) texto = `${plantillas["/presentacion"]}\n\n${texto}`;
    const callar = async () => { if (pidePersona) await d.agente("excluir", { marca: p.marca, contacto: p.contacto }); };
    if (dec.accion !== "automatico") { await cerrar({ ...base, accion: pidePersona ? "avisar" : dec.accion, razon: pidePersona ? "Pidió hablar con una persona: respóndele tú. El agente ya no contesta en este chat." : dec.razon, texto: dec.accion === "nada" ? "" : texto }); await callar(); continue; }

    // Envío automático: mismo camino que la app (un UUID por envío, así un reintento no sale dos veces).
    const n = await d.mensajes("numero", { marca: p.marca });
    if (!n) { await cerrar({ ...base, accion: "sugerir", razon: "WhatsApp no está activado para esta marca.", texto }); continue; }
    // Se vuelve a comprobar con la base: si el cliente siguió escribiendo o una persona respondió (celular o app) mientras el modelo pensaba, no se envía.
    if (d.vigente && !(await d.vigente(p.mensaje_id).catch(() => false))) { await cerrar({ ...base, accion: pidePersona ? "avisar" : "nada", razon: pidePersona ? "Pidió una persona y el chat cambió mientras tanto: respóndele tú." : "Alguien escribió en el chat mientras tanto.", texto: "" }); await callar(); continue; }
    const envio = d.uuid();
    const prep = await d.mensajes("preparar_envio", { marca: p.marca, contacto: p.contacto, texto, envio, adjuntos: [] });
    if (!prep?.nuevo) { await cerrar({ ...base, accion: "avisar", razon: `${reservada ? "La reserva SÍ quedó guardada. " : ""}El envío ya existía.`, texto }); continue; }
    const s = await d.enviar(n, prep.contacto, prep.telefono, texto);
    await d.mensajes("cerrar_envio", { envio, id: s.id, estado: s.id ? "enviado" : "fallido", error: s.error ?? null });
    if (s.id) {
      // Si pidió a una persona, el equipo debe enterarse: queda como «avisar» (la app lo muestra) y sin texto para no reenviarlo.
      if (pidePersona) await cerrar({ ...base, accion: "avisar", razon: "Pidió hablar con una persona. Ya se le dijo que alguien del equipo le escribe: respóndele tú.", texto: "", envio });
      else await cerrar({ ...base, accion: "automatico", razon: dec.razon, texto, envio, estado: "enviada" });
      await callar();
    }
    else await cerrar({ ...base, accion: "avisar", razon: `${reservada ? "La reserva SÍ quedó guardada. " : ""}No salió: ${s.error ?? "sin detalle"}`, texto });
  }
  return { procesados: pendientes.length, informe };
}
