// Un ciclo del agente: toma mensajes nuevos, pide una propuesta al modelo, decide y entrega. Sin Deno: se prueba con Node.
import { decidir, limpiarSalida, type Reglas } from "./decidir.ts";
import { armarConversacion, hoyTexto } from "./minimizar.ts";
import { llenar } from "./plantillas.ts";
import { cotizar, SALAS } from "./cotizar.ts";
import { pedirFaltantes } from "./pedir.ts";
import { pasoReserva, type Paso, type Pregunta } from "./recorrido.ts";
import { extraer } from "./datos.ts";
import type { PedirModelo } from "./openai.ts";

type Rpc = (accion: string, datos?: Record<string, unknown>) => Promise<any>;
export type Deps = {
  agente: Rpc;                         // public.senal_agente
  mensajes: Rpc;                       // public.senal_mensajes (el mismo camino que usa la app para responder)
  modelo: PedirModelo | null;          // null = no hay llave de OpenAI cargada
  enviar: (n: any, contacto: string, telefono: string | null, texto: string, foto?: string) => Promise<{ id?: string; error?: string }>;
  uuid: () => string;
  vigente?: (mensajeId: string) => Promise<boolean>;
  reservas?: (accion: string, datos: Record<string, unknown>) => Promise<any>;
  avance?: (accion: string, datos: Record<string, unknown>) => Promise<any>;
  ahora?: () => Date;   // justo antes de enviar: ¿sigue siendo el último mensaje del chat?
};

type Avance = { campos: Record<string, string>; ultima: Pregunta | null; dui_intentos: number; hecha: boolean };
// Pista para el modelo: lo ya guardado (sin datos personales) y lo \u00faltimo que se le pregunt\u00f3, para que entienda \u00abla 2\u00bb.
function pistaAvance(av: Avance): string {
  const c = av.campos, v = (k: string) => String(c[k] ?? "").trim();
  const sabe = [["fecha_iso", "fecha"], ["hora_decimal", "hora"], ["horas", "horas"], ["personas", "personas"], ["sala", "sala"], ["distribucion", "distribuci\u00f3n"]].filter(([k]) => v(k)).map(([k, n]) => `${n} ${v(k)}`);
  if (!sabe.length && !av.ultima) return "";
  const u = av.ultima, lista = (o: string[] = []) => o.map((x, i) => `${i + 1}. ${x}`).join(", ");
  const q = u ? (u.tipo === "salas" ? `NAVE acaba de mostrarle una lista numerada de salas: ${lista(u.opciones)}.` : u.tipo === "distribucion" ? `NAVE acaba de mostrarle una lista numerada de distribuciones: ${lista(u.opciones)}.` : u.tipo === "datos" ? "NAVE acaba de pedirle sus datos de contacto y pago (nombre y apellido, DUI, correo, empresa u organizaci\u00f3n, tarjeta o efectivo)." : u.tipo === "hora" ? "NAVE acaba de proponerle otra hora." : "NAVE acaba de pedirle los datos de la reserva.") : "";
  return `Reserva en curso (intencion \"reserva\"). Ya guardado: ${sabe.join(", ") || "nada"}. ${q}`.trim();
}

const FOTOS = "https://raw.githubusercontent.com/andresangelf/nave-contexto/main/salas-whatsapp/";
const SLUG: Record<string, string> = { Artemis: "artemis", Atlantis: "atlantis", "Founders Room": "founders", Voyager: "voyager", Eagle: "eagle", Garage: "garage" };
const pieFoto = (sala: string) => { const s = Object.values(SALAS).find((x) => x.nombre === sala); return s ? `${s.nombre} · hasta ${s.capacidad} personas · $${s.tarifa} la hora` : sala; };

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
    // Avance de la reserva de este chat (guardado en la base, vence en 6 horas): cada mensaje solo agrega o cambia campos.
    const usaReservas = reglas.reservas_activas === true && !!d.reservas;
    const nPre = usaReservas && d.avance ? await d.mensajes("numero", { marca: p.marca }) : null;
    const clave = nPre ? { numero_id: nPre.numero_id, contacto: p.contacto } : null;
    const leido = clave ? await d.avance!("leer", clave).catch(() => ({ existe: false })) : { existe: false };
    let prev: Avance = leido?.existe ? { campos: leido.campos ?? {}, ultima: leido.ultima ?? null, dui_intentos: leido.dui_intentos ?? 0, hecha: leido.hecha === true } : { campos: {}, ultima: null, dui_intentos: 0, hecha: false };
    const hoy = hoyTexto((d.ahora ?? (() => new Date()))());
    let r = null;
    try { r = limpiarSalida(await d.modelo(armarConversacion(p.mensajes, 8, hoy, prev.hecha ? "" : pistaAvance(prev)))); }
    catch (e) { await cerrar({ accion: "avisar", razon: `El modelo no respondi\u00f3 (${String((e as Error).message).slice(0, 40)}).` }); continue; }

    const pidePersona = r?.intencion === "persona" && !p.adjuntos;
    if (pidePersona && r) { r.plantilla = "/persona"; r.necesita_humano = false; r.confianza = 1; }
    if (r?.plantilla === "/cotizacion") {
      const c = r.campos, q = cotizar(c.sala ?? "", c.horas ?? "", c.personas ?? "");
      if (q && c.fecha && c.hora_inicio) r.campos = { ...c, sala: q.sala, horas: q.horas, total: q.total, detalle: q.detalle };
      else r.plantilla = "/salas";
    }
    // Ya confirmada: un «gracias» o «perfecto» no reinicia nada; una fecha nueva sí empieza otra reserva.
    if (prev.hecha && r && !r.necesita_humano && !pidePersona && ["reserva", "otro", "salas", "cotizacion"].includes(r.intencion) && ["", "/salas", "/cotizacion"].includes(r.plantilla)) {
      if (!r.campos.fecha_iso) { await cerrar({ plantilla: "", intencion: r.intencion, confianza: r.confianza, accion: "nada", razon: "Mensaje de seguimiento despu\u00e9s de confirmar la reserva.", texto: "" }); continue; }
      prev = { campos: {}, ultima: null, dui_intentos: 0, hecha: false };
    }
    // A mitad de una reserva, una respuesta corta («la 2», «escuela», «tarjeta») sigue siendo parte de la reserva.
    if (r && !prev.hecha && prev.ultima && !r.necesita_humano && !pidePersona && ["salas", "cotizacion", "otro", "reserva"].includes(r.intencion) && ["", "/salas", "/cotizacion"].includes(r.plantilla)) { r.intencion = "reserva"; r.plantilla = "/salas"; }
    // Reservas (interruptor reservas_activas): solo en las mismas condiciones del envío automático.
    let reservada = false, paso: Paso | null = null, guardar: Avance | null = null;
    if (usaReservas && r?.intencion === "reserva" && !r.necesita_humano) {
      const sonda = decidir({ ...r, plantilla: "/reservada" }, reglas, { adjuntos: p.adjuntos, adjuntoVacio: p.adjunto_vacio === true, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: [], conversacionNueva: p.nueva === true && p.humano !== true });
      const n0 = sonda.accion === "automatico" ? (nPre ?? await d.mensajes("numero", { marca: p.marca })) : null;
      if (n0) {
        if (d.vigente && !(await d.vigente(p.mensaje_id).catch(() => false))) { await cerrar({ plantilla: "/reservada", intencion: "reserva", confianza: r.confianza, accion: "nada", razon: "Alguien escribi\u00f3 en el chat mientras tanto.", texto: "" }); continue; }
        const nuevos = Object.fromEntries(Object.entries(r.campos).filter(([, v]) => String(v ?? "").trim() !== ""));
        const ex = extraer(p.mensajes ?? []);
        const campos: Record<string, string> = { ...prev.campos, ...nuevos };
        for (const [k, v] of Object.entries({ _dui: ex.dui, _correo: ex.correo, _telefono: ex.telefono })) if (v) campos[k] = v;
        const extra = { dui: campos._dui, correo: campos._correo, telefono: campos._telefono, duiMalo: ex.duiMalo };
        paso = await pasoReserva({ c: campos, config: reglas.distribuciones, plantillas, reservas: d.reservas!, contacto: p.contacto, telefono: p.telefono, numeroId: n0.numero_id, extra, duiIntentos: prev.dui_intentos });
        if (paso?.tipo === "avisar") { await cerrar({ plantilla: "/reservada", intencion: "reserva", confianza: r.confianza, accion: "avisar", razon: paso.razon, texto: "" }); continue; }
        if (paso) r.plantilla = "/reservada";
        if (paso?.tipo === "texto") guardar = { campos, ultima: paso.pregunta, dui_intentos: paso.duiIntentos ?? prev.dui_intentos, hecha: false };
        if (paso?.tipo === "reservada") {
          reservada = true; r.campos = { ...r.campos, ...paso.campos };
          // Reserva hecha: se borran DUI, correo y demás del avance y queda solo la marca de «ya confirmada».
          if (clave) await d.avance!("guardar", { ...clave, campos: {}, ultima: null, dui_intentos: 0, hecha: true }).catch(() => null);
        }
      }
      if (!paso && r.plantilla !== "/salas") r.plantilla = "/salas";
    }
    const lleno = paso?.tipo === "texto" ? { texto: paso.texto, faltan: [] as string[] } : r?.plantilla ? llenar(plantillas[r.plantilla] ?? "", r.campos, reservada ? (r.campos.nombre ?? "") : "") : { texto: "", faltan: [] as string[] };
    const dec = decidir(r, reglas, { adjuntos: p.adjuntos, adjuntoVacio: p.adjunto_vacio === true, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: lleno.faltan, conversacionNueva: p.nueva === true && p.humano !== true });
    const base = { plantilla: r?.plantilla ?? "", intencion: r?.intencion ?? "", confianza: r?.confianza ?? 0 };
    // Si ya dio una parte de los datos, solo se le pide lo que falta (texto armado en código); si no dio nada, va /salas completo.
    const pedido = !paso && r?.plantilla === "/salas" && !pidePersona ? pedirFaltantes(r.campos, reglas.reservas_activas === true) : null;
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
      if (guardar && clave) await d.avance!("guardar", { ...clave, ...guardar }).catch(() => null);
      await callar();
      // Fotos de las salas que se acaban de ofrecer (maximo 3): una imagen por sala, con su nombre, capacidad y precio.
      if (paso?.tipo === "texto" && paso.fotos?.length) for (const sala of paso.fotos) {
        const url = FOTOS + SLUG[sala] + ".jpg", pie = pieFoto(sala);
        const e2 = d.uuid(), p2 = await d.mensajes("preparar_envio", { marca: p.marca, contacto: p.contacto, texto: pie, envio: e2, adjuntos: [] });
        if (!p2?.nuevo) continue;
        // El mensaje de la foto es del agente: se registra para que no cuente como si una persona hubiera escrito.
        if (d.avance) await d.avance("envio_agente", { envio: e2 }).catch(() => null);
        const f = await d.enviar(n, p2.contacto, p2.telefono, pie, url);
        await d.mensajes("cerrar_envio", { envio: e2, id: f.id, estado: f.id ? "enviado" : "fallido", error: f.error ?? null });
      }
    }
    else await cerrar({ ...base, accion: "avisar", razon: `${reservada ? "La reserva SÍ quedó guardada. " : ""}No salió: ${s.error ?? "sin detalle"}`, texto });
  }
  return { procesados: pendientes.length, informe };
}
