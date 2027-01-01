// Un ciclo del agente: toma mensajes nuevos, pide una propuesta al modelo, decide y entrega. Sin Deno: se prueba con Node.
import { capacidadMax, cuposActivos, maxPorChat, NOMBRE_DIST as NOMBRE_CUPOS, usarCupos } from "./cupos.ts";
import { decidir, limpiarSalida, type Reglas } from "./decidir.ts";
import { armarConversacion, hoyTexto } from "./minimizar.ts";
import { llenar } from "./plantillas.ts";
import { cotizar, SALAS } from "./cotizar.ts";
import { pedirFaltantes } from "./pedir.ts";
import { pasoReserva, PREGUNTA_CONFIRMAR, type Paso } from "./recorrido.ts";
import { extraer } from "./datos.ts";
import { diaLargo } from "./fechas.ts";
import { mismaReserva, paraGuardar, unirCampos } from "./memoria.ts";
import type { PedirModelo } from "./openai.ts";

type Rpc = (accion: string, datos?: Record<string, unknown>) => Promise<any>;
export type Deps = {
  agente: Rpc;                         // public.senal_agente
  mensajes: Rpc;                       // public.senal_mensajes (el mismo camino que usa la app para responder)
  modelo: PedirModelo | null;          // null = no hay llave de OpenAI cargada
  ahora?: () => Date;                  // solo para las pruebas
  enviar: (n: any, contacto: string, telefono: string | null, texto: string, foto?: string) => Promise<{ id?: string; error?: string }>;
  redes?: { rpc: Rpc; enviar: (token: string, cuentaId: string, contacto: string, texto: string) => Promise<{ id?: string; error?: string }>; tarjeta?: (token: string, cuentaId: string, contacto: string, url: string, titulo: string, subtitulo: string) => Promise<{ id?: string; error?: string }> }; // Facebook e Instagram (senal_redes)
  uuid: () => string;
  vigente?: (mensajeId: string) => Promise<boolean>;
  reservas?: (accion: string, datos: Record<string, unknown>) => Promise<any>;
  sitio?: boolean;      // reservas conectadas a cafe.nave.company: antes de reservar se muestra un resumen y se espera el sí
  avance?: (accion: string, datos: Record<string, unknown>) => Promise<any>; // public.senal_avance: la reserva a medias y lo que envió el agente
  ahora?: () => Date;   // justo antes de enviar: ¿sigue siendo el último mensaje del chat?
};

// Lo que se envía de cada sala son los renders (30 dic): la distribución de reunión vista desde la entrada. Voyager aún no tiene render de reunión: va su escuela de 12.
const FOTOS = "https://raw.githubusercontent.com/andresangelf/nave-contexto/main/";
export const RENDER: Record<string, string> = {
  Artemis: "salas-3d/renders/Artemis/Artemis_reunion_desde_la_entrada.jpg", Atlantis: "salas-3d/renders/Atlantis/Atlantis_reunion_desde_la_entrada.jpg",
  "Founders Room": "salas-3d/renders/Founders/Founders_reunion_desde_la_entrada.jpg", Eagle: "salas-3d/renders/Eagle/Eagle_reunion_desde_la_entrada.jpg",
  Garage: "salas-3d/renders/Garage/Garage_sala_desde_la_entrada.jpg", Voyager: "voyager-3d/Escuela_12_personas/Voyager_escuela_12_desde_la_entrada.jpg" };
const pieFoto = (sala: string) => { const s = Object.values(SALAS).find((x) => x.nombre === sala); return s ? `${s.nombre} · hasta ${cuposActivos() ? capacidadMax(s.nombre) : s.capacidad} personas · $${s.tarifa} la hora` : sala; };

/** Un «gracias» o «perfecto» suelto después de confirmar no necesita respuesta. Solo calla si TODAS las palabras son de agradecimiento o cortesía y no hay pregunta; ante la duda, una persona. */
const CORTESIA = new Set(["muchas", "mil", "gracias", "perfecto", "listo", "genial", "excelente", "ok", "okey", "vale", "super", "estupendo", "bendiciones", "muy", "amable", "de", "acuerdo", "dios", "le", "te", "los", "las", "bendiga", "bendigan", "buen", "buena", "dia", "tarde", "noche", "saludos", "hasta", "luego", "pronto", "ahi", "nos", "vemos", "por", "todo", "su", "tu", "ayuda", "atencion", "y", "a", "usted", "ustedes", "equipo", "nave", "entendido", "recibido", "queda", "asi", "bien", "claro", "si", "que"]);
export function agradecimiento(mensajes: { autor: string; texto: string }[]): boolean {
  const ult = [...mensajes].reverse().find((m) => m.autor === "cliente"); if (!ult) return false;
  const orig = String(ult.texto ?? "");
  if (/[?¿]/.test(orig) || orig.length > 60) return false;
  const palabras = orig.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^a-z\s]/g, " ").split(/\s+/).filter(Boolean);
  return palabras.length > 0 && palabras.some((w) => ["gracias", "perfecto", "listo", "genial", "excelente", "ok", "okey", "vale", "super", "estupendo", "entendido", "recibido"].includes(w)) && palabras.every((w) => CORTESIA.has(w));
}

/** ¿El último mensaje es un sí limpio al resumen? Solo cuenta si NAVE acababa de preguntar; cualquier palabra de más pasa por el modelo. */
const SI = new Set(["si", "confirmo", "confirmado", "confirmada", "confirmar", "confirmala", "dale", "ok", "okey", "vale", "listo", "correcto", "perfecto", "acepto", "claro", "acuerdo", "reservala"]);
const RELLENO = new Set(["por", "favor", "porfa", "gracias", "muchas", "de", "todo", "bien", "esta", "la", "reserva", "mi", "que", "asi", "excelente"]);
// Días que NAVE Café no abre, cada año (Ángel): 24, 25 y 31 de diciembre y 1 de enero.
const CERRADO = new Set(["12-24", "12-25", "12-31", "01-01"]);
const aSV = (d: Date) => new Date(d.getTime() - 6 * 3600000).toISOString().slice(0, 10);
const cerrado = (iso: string) => CERRADO.has(iso.slice(5));
const mas = (iso: string, n: number) => new Date(Date.parse(`${iso}T12:00:00Z`) + n * 86400000).toISOString().slice(0, 10);
/// Aviso de cierre para el horario: hoy o mañana cerrado, y cuándo reabre. Vacío si no aplica.
export function avisoCierre(ahora: Date): string {
  const hoy = aSV(ahora), manana = mas(hoy, 1);
  if (!cerrado(hoy) && !cerrado(manana)) return "";
  let r = mas(hoy, 1); while (cerrado(r)) r = mas(r, 1);
  const reabre = `reabrimos el ${diaLargo(r)} a las 7:00 a. m.`;
  return cerrado(hoy) ? `Hoy estamos cerrados (cerramos el 24, 25 y 31 de diciembre y el 1 de enero); ${reabre}` : `Ojo: mañana cerramos; ${reabre}`;
}
export const sinNegritas = (t: string) => t.replace(/\*([^*\n]+)\*/g, "$1").replace(/WhatsApp no me dejó leer tu mensaje/g, "No pude leer tu mensaje").replace(/este WhatsApp/g, "este chat");
const plano = (t: string) => String(t ?? "").replace(/\*/g, "").replace(/\s+/g, " ").trim();
export function dijoSi(mensajes: { autor: string; texto: string }[], resumen?: string): boolean {
  const i = mensajes.map((m) => m.autor).lastIndexOf("cliente"), antes = mensajes[i - 1];
  if (i < 1 || antes.autor === "cliente") return false;
  const pregunta = plano(antes.texto);
  if (resumen ? !pregunta.endsWith(plano(resumen)) : !pregunta.endsWith(plano(PREGUNTA_CONFIRMAR))) return false;
  const orig = String(mensajes[i].texto ?? "");
  if (/[?¿]/.test(orig) || orig.length > 60) return false;
  const w = orig.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^a-z0-9\s]/g, " ").split(/\s+/).filter(Boolean);
  return w.some((x) => SI.has(x)) && w.every((x) => SI.has(x) || RELLENO.has(x));
}

// Con el sitio conectado el agente sí ve las salas libres: el primer mensaje de reserva ya no promete que una persona confirma.
export const FOTOS_TEXTO = "¡Claro! Te comparto fotos de nuestras salas. Si quieres reservar, cuéntame qué día, a qué hora y para cuántas personas, y te muestro las que están libres con su total.";
export const AVISO_SITIO = "Si prefieres, también puedes reservar por tu cuenta en https://cafe.nave.company.";
export const SEGUIMIENTO_EVENTO = "¡Gracias por los datos! Ya se los pasé a una persona del equipo, que te prepara la cotización y te escribe por aquí lo antes posible.";
export const SALAS_SITIO = "¡Con gusto te ayudo a reservar! Cuéntame:\n\n• Qué día\n• A qué hora y por cuánto tiempo\n• Cuántas personas serán\n\nCon eso te muestro las salas que están libres, con el total.";

// Primer mensaje de alguien que WhatsApp avisó sin contenido y nunca completó: se le pide que lo repita, en vez de dejarlo sin respuesta.
export const SIN_CONTENIDO = "¡Hola! Qué gusto saludarte. Soy el asistente de IA de NAVE Café. WhatsApp no me dejó leer tu mensaje. ¿Me lo escribes otra vez, por favor?\n\nPuedo ayudarte con las salas, los precios, la dirección y el horario. Si prefieres hablar con una persona del equipo, solo pídemelo.";

export async function ciclo(d: Deps) {
  const reglas = (await d.agente("reglas")) as Reglas;
  // Candados antes de leer o enviar nada: interruptor, política publicada y llave de OpenAI.
  if (!reglas?.encendido) return { procesados: 0, motivo: "apagado" };
  if (!reglas.politica_publicada) return { procesados: 0, motivo: "politica" };
  if (!d.modelo) return { procesados: 0, motivo: "sin llave" };
  usarCupos((reglas as any).cupos_por_distribucion);
  const plantillas = (await d.agente("plantillas")) as Record<string, string>;
  const { pendientes = [] } = await d.agente("tomar", { limite: 10 });
  const informe: { id: string; accion: string; razon: string }[] = [];

  for (const p0 of pendientes) {
    // Un adjunto que el canal no entregó (llega vacío, a veces junto con el texto) no tapa el texto que lo acompaña: se contesta ese texto.
    // Si solo llega el vacío, sigue pasando a una persona, como siempre.
    const vacioAcompanado = p0.adjunto_vacio === true && (() => { const m = p0.mensajes ?? [], i = m.map((x: any) => x.autor).lastIndexOf("cliente"); let j = i; while (j >= 0 && m[j].autor === "cliente") j--; return m.slice(j + 1).some((x: any) => x.autor === "cliente" && String(x.texto ?? "").trim()); })();
    const p = vacioAcompanado ? { ...p0, adjuntos: false, adjunto_vacio: false } : p0;
    const cerrar = async (x: Record<string, unknown>) => { await d.agente("resultado", { mensaje_id: p.mensaje_id, ...x }); informe.push({ id: p.mensaje_id, accion: String(x.accion), razon: String(x.razon ?? "") }); };
    let r = null;
    const ilegible = p.adjunto_vacio === true && p.nueva === true && p.humano !== true && p.hubo_nave !== true && (p.mensajes ?? []).every((m: any) => !m.texto);
    if (ilegible) r = { intencion: "info", plantilla: "/info", campos: {}, borrador: "", necesita_humano: false, motivo: "", confianza: 1 };
    else if (d.sitio && reglas.reservas_activas === true && dijoSi(p.mensajes ?? [])) r = { intencion: "reserva", plantilla: "/salas", campos: {}, borrador: "", necesita_humano: false, motivo: "", confianza: 1 }; // los datos salen del avance guardado
    else try { r = limpiarSalida(await d.modelo(armarConversacion(p.mensajes, Math.min(40, Math.max(1, Number((reglas as any).mensajes_modelo) || 6)), hoyTexto((d.ahora ?? (() => new Date()))())))); }
    catch (e) { await cerrar({ accion: "avisar", razon: `El modelo no respondió (${String((e as Error).message).slice(0, 40)}).` }); continue; }

    // Un «gracias» suelto después de confirmar la reserva no se contesta ni reinicia nada; cualquier otra cosa sigue su camino.
    if (reglas.reservas_activas === true && d.avance && r && ["otro", "reserva"].includes(r.intencion) && agradecimiento(p.mensajes ?? [])) {
      const nx = await d.mensajes("numero", { marca: p.marca });
      const ya = nx ? await d.avance("leer", { numero_id: nx.numero_id, contacto: p.contacto }).catch(() => null) : null;
      if (ya?.hecha) { await cerrar({ plantilla: "", intencion: r.intencion, confianza: r.confianza, accion: "nada", razon: "Agradecimiento después de confirmar la reserva.", texto: "" }); continue; }
    }
    // Si la persona pide a alguien del equipo: se le pasa de inmediato y el agente se calla en ese chat (sin insistir ni poner trabas).
    // Facebook e Instagram: no dan un teléfono verificado (el sitio lo exige) y no se envían fotos: reservar lo atiende una persona,
    // pero la persona que escribió no se queda sin respuesta: se le dice que alguien del equipo sigue con ella.
    const red = p.canal === "facebook" || p.canal === "instagram";
    // Con redes_reservas apagado (por defecto), reservar por Facebook o Instagram lo atiende una persona. Encendido, sigue el mismo recorrido que en WhatsApp.
    const reservaRed = red && r?.intencion === "reserva" && !p.adjuntos && reglas.redes_reservas !== true;
    const pidePersona = (r?.intencion === "persona" && !p.adjuntos) || reservaRed;
    const razonP = reservaRed ? "Quiere reservar por Facebook o Instagram, sin teléfono verificado" : "Pidió hablar con una persona";
    if (pidePersona && r) { r.plantilla = "/persona"; r.necesita_humano = false; r.confianza = 1; }
    // Evento, Hangar o más de 16 personas: la primera vez se da el precio «desde», se piden los datos y el equipo queda avisado. Lo que siga lo atiende una persona.
    const grupo = Number(String(r?.campos.personas ?? "").replace(/[^\d]/g, "")) > maxPorChat();
    let evento = false, seguimiento = false;
    if (r && !pidePersona && !r.necesita_humano && (r.intencion === "evento" || r.plantilla === "/evento" || (grupo && ["reserva", "cotizacion"].includes(r.intencion)))) {
      const inicio = (plantillas["/evento"] ?? "").split("\n")[0].trim();
      if (inicio && (p.mensajes ?? []).some((m: any) => m.autor !== "cliente" && String(m.texto ?? "").includes(inicio))) { r.necesita_humano = true; r.motivo = "Quiere un evento o el Hangar y ya se le pidieron los datos: respóndele tú."; seguimiento = !(p.mensajes ?? []).some((m: any) => m.autor !== "cliente" && String(m.texto ?? "").includes(SEGUIMIENTO_EVENTO.slice(0, 40))); }
      else { r.intencion = "evento"; r.plantilla = "/evento"; evento = true; }
    }
    // Preguntar por una sala para un día concreto también es el recorrido: se le muestran las libres con el total.
    if (r && reglas.reservas_activas === true && r.intencion === "cotizacion" && !r.necesita_humano) { r.intencion = "reserva"; r.plantilla = "/salas"; }
    // Quiso reservar pero el modelo no armó la cotización (día cerrado, Hangar, etc.): lo atiende una persona, nunca se contesta otra cosa.
    if (r?.plantilla === "/cotizacion") {
      const c = r.campos, q = cotizar(c.sala ?? "", c.horas ?? "", c.personas ?? "");
      if (q && c.fecha && c.hora_inicio) r.campos = { ...c, sala: q.sala, horas: q.horas, total: q.total, detalle: q.detalle };
      else r.plantilla = "/salas";
    }
    if (red && r?.intencion === "reserva" && !pidePersona && reglas.redes_reservas !== true) { r.necesita_humano = true; r.motivo = "Quiere reservar por Facebook o Instagram, sin teléfono verificado: respóndele tú."; }
    // Reservas (interruptor reservas_activas, apagado por defecto): solo en las mismas condiciones del envío automático.
    // La reserva se guarda en la base con candado contra choques y solo si se guarda sale /reservada.
    let reservada = false, paso: Paso | null = null;
    if (reglas.reservas_activas === true && d.reservas && r?.intencion === "reserva" && !r.necesita_humano && !pidePersona) {
      const sonda = decidir({ ...r, plantilla: "/reservada" }, reglas, { adjuntos: p.adjuntos, adjuntoVacio: p.adjunto_vacio === true, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: [], conversacionNueva: p.nueva === true && p.humano !== true });
      const n00 = sonda.accion === "automatico" ? (red ? await d.redes?.rpc("numero", { marca: p.marca, canal: p.canal }) : await d.mensajes("numero", { marca: p.marca })) : null;
      const n0 = n00 ? { ...n00, numero_id: n00.numero_id ?? n00.cuenta_id } : null;
      if (n0) {
        if (d.vigente && !(await d.vigente(p.mensaje_id).catch(() => false))) { await cerrar({ plantilla: "/reservada", intencion: "reserva", confianza: r.confianza, accion: "nada", razon: "Alguien escribió en el chat mientras tanto.", texto: "" }); continue; }
        // El modelo solo ve los últimos 6 mensajes: lo que ya había dicho de esta reserva se une con lo de ahora.
        const quien = { numero_id: n0.numero_id, contacto: p.contacto };
        const av = d.avance ? await d.avance("leer", quien) : null;
        if (av?.hecha && mismaReserva(av.ultima, r.campos)) { await cerrar({ plantilla: "/reservada", intencion: "reserva", confianza: r.confianza, accion: "avisar", razon: "La reserva SÍ quedó guardada y volvió a escribir sobre ella: respóndele tú.", texto: "" }); continue; }
        if (av?.existe && !av.hecha) r.campos = unirCampos(av.campos, r.campos);
        paso = await pasoReserva({ duiIntentos: av?.existe && !av.hecha ? Number(av.dui_intentos) || 0 : 0, c: r.campos, config: reglas.distribuciones, plantillas, reservas: d.reservas, contacto: p.contacto, telefono: red ? null : p.telefono, numeroId: n0.numero_id, canal: red ? p.canal : "whatsapp", extra: extraer(p.mensajes ?? []), sitio: d.sitio === true, confirmado: (resumen) => dijoSi(p.mensajes ?? [], resumen) });
        const hecha = paso?.tipo === "reservada";
        // Si no se puede guardar el avance, la reserva ya hecha igual se confirma.
        if (d.avance) await d.avance("guardar", { ...quien, campos: hecha ? {} : paraGuardar(r.campos), ultima: hecha ? { ...paraGuardar({ ...r.campos, nombre: "", empresa: "" }), ...(paso?.tipo === "reservada" && paso.sitio ? { referencia: paso.sitio.referencia, reserva_sitio: paso.sitio.id } : {}) } : null, dui_intentos: paso?.tipo === "texto" ? paso.duiIntentos ?? 0 : 0, hecha }).catch((e) => console.error("agente avance", String((e as Error).message).slice(0, 120)));
        // Sala que el sitio marca «solo cotización»: se atiende como evento (se explica la cotización y se piden los datos).
        if (paso?.tipo === "cotizacion") { r.intencion = "evento"; r.plantilla = "/evento"; r.necesita_humano = false; evento = true; paso = null; }
        if (paso?.tipo === "avisar") { await cerrar({ plantilla: "/reservada", intencion: "reserva", confianza: r.confianza, accion: "avisar", razon: paso.razon, texto: "" }); continue; }
        if (paso) r.plantilla = "/reservada";
        if (paso?.tipo === "reservada") { reservada = true; r.campos = { ...r.campos, ...paso.campos }; }
      }
      if (!paso && !evento && r.plantilla !== "/salas") r.plantilla = "/salas";
    }
    // Sigue dando datos de un evento que ya pasó al equipo: se le confirma una vez que una persona lo atiende (antes quedaba sin respuesta).
    if (seguimiento && r && !paso) { r.necesita_humano = false; r.plantilla = "/persona"; r.confianza = Math.max(r.confianza, 0.95); paso = { tipo: "texto", texto: SEGUIMIENTO_EVENTO }; }
    // Una persona del equipo pidió reintentar este mensaje como pedido de fotos (tabla agente_reintentos).
    if (p.forzar === true && r && !pidePersona) r.intencion = "fotos";
    // Piden fotos de las salas o del lugar: se mandan los renders de todas, sin pasar a una persona.
    if (r?.intencion === "fotos" && !p.adjuntos && !paso) {
      r.plantilla = "/salas"; r.necesita_humano = false; r.confianza = Math.max(r.confianza, 0.95);
      paso = { tipo: "texto", texto: FOTOS_TEXTO, fotos: Object.keys(RENDER) };
    }
    const lleno = paso?.tipo === "texto" ? { texto: paso.texto, faltan: [] as string[] } : r?.plantilla ? llenar(plantillas[r.plantilla] ?? "", r.campos, reservada ? (r.campos.nombre ?? "") : "") : { texto: "", faltan: [] as string[] };
    const dec = decidir(r, reglas, { adjuntos: p.adjuntos && !ilegible, adjuntoVacio: p.adjunto_vacio === true, canal: p.canal, autosRecientes: p.autos_recientes, contactoBloqueado: p.bloqueado, ventanaAbierta: p.ventana_abierta, faltan: lleno.faltan, conversacionNueva: p.nueva === true && p.humano !== true });
    const base = { plantilla: r?.plantilla ?? "", intencion: r?.intencion ?? "", confianza: r?.confianza ?? 0 };
    // Si ya dio una parte de los datos, solo se le pide lo que falta (texto armado en código); si no dio nada, va /salas completo.
    const pedido = !paso && r?.plantilla === "/salas" && !pidePersona ? pedirFaltantes(r.campos, reglas.reservas_activas === true) : null;
    let texto = pedido ?? (r?.plantilla ? lleno.texto : (r?.borrador ?? ""));
    if (d.sitio && reglas.reservas_activas === true && !paso && !pedido && r?.plantilla === "/salas") texto = SALAS_SITIO;
    if (ilegible) texto = SIN_CONTENIDO;
    const cierre = texto.includes("Abrimos de lunes a sábado") ? avisoCierre(d.ahora?.() ?? new Date()) : "";
    if (cierre) texto = texto.replace(/(Abrimos de lunes a sábado[^\n]*)/, `$1\n\n${cierre}`);
    // Al ofrecer reservar, se dice una sola vez que también puede hacerlo ella misma en el sitio (Ángel, 31 dic).
    const yaDijoSitio = (p.mensajes ?? []).some((m: any) => m.autor !== "cliente" && String(m.texto ?? "").includes("cafe.nave.company"));
    if (reglas.reservas_activas === true && r?.intencion === "reserva" && !evento && !pidePersona && !ilegible && !yaDijoSitio && paso?.tipo !== "reservada" && texto && !texto.includes("Al confirmar aceptas")) texto += `\n\n${AVISO_SITIO}`;
    if (paso?.tipo === "reservada" && paso.sitio) texto += `\n\nTu referencia es ${paso.sitio.referencia}.${paso.sitio.enlace ? ` Aquí puedes verla, cambiarla de hora o cancelarla: ${paso.sitio.enlace}` : ""}`;
    // Primera respuesta de NAVE en la conversación: se presenta como asistente virtual y deja la salida a una persona, una sola vez.
    const yaHuboRespuesta = p.hubo_nave === true || (p.mensajes ?? []).some((m: any) => m.autor !== "cliente");
    if (r?.plantilla && !yaHuboRespuesta && !["/info", "/persona", "/robot"].includes(r.plantilla) && plantillas["/presentacion"]) texto = `${plantillas["/presentacion"]}\n\n${texto}`;
    const callar = async () => { if (pidePersona) await d.agente("excluir", { marca: p.marca, contacto: p.contacto, canal: red ? p.canal : "whatsapp" }); };
    if (dec.accion !== "automatico") { await cerrar({ ...base, accion: pidePersona ? "avisar" : dec.accion, razon: pidePersona ? `${razonP}: respóndele tú. El agente ya no contesta en este chat.` : dec.razon, texto: dec.accion === "nada" ? "" : texto }); await callar(); continue; }

    // Envío automático: mismo camino que la app (un UUID por envío, así un reintento no sale dos veces).
    const n = red ? await d.redes?.rpc("numero", { marca: p.marca, canal: p.canal }) : await d.mensajes("numero", { marca: p.marca });
    if (!n) { await cerrar({ ...base, accion: "sugerir", razon: red ? "Facebook o Instagram no está activado para esta marca." : "WhatsApp no está activado para esta marca.", texto }); continue; }
    // Se vuelve a comprobar con la base: si el cliente siguió escribiendo o una persona respondió (celular o app) mientras el modelo pensaba, no se envía.
    if (d.vigente && !(await d.vigente(p.mensaje_id).catch(() => false))) { await cerrar({ ...base, accion: pidePersona ? "avisar" : "nada", razon: pidePersona ? `${razonP} y el chat cambió mientras tanto: respóndele tú.` : "Alguien escribió en el chat mientras tanto.", texto: "" }); await callar(); continue; }
    // Messenger e Instagram no muestran las negritas con asteriscos ni saben qué es «este WhatsApp»: lo único que cambia del texto.
    if (red) texto = sinNegritas(texto);
    // Imagen de cómo se vería la sala armada (una por elección; otra si cambia sala, distribución o personas). Va ANTES del texto: así el texto sigue siendo lo último que dijo NAVE.
    // Si el sitio no la entrega o falla, la reserva sigue sin prometerla.
    if (paso?.tipo === "texto" && paso.imagen && d.avance && d.sitio) try {
      const im = paso.imagen, pie = `Así se vería ${im.sala} en ${NOMBRE_CUPOS[im.distribucion] ?? im.distribucion} para ${im.personas} ${im.personas === 1 ? "persona" : "personas"}.`;
      if (!(p.mensajes ?? []).some((m: any) => m.autor !== "cliente" && String(m.texto ?? "") === pie)) {
        const g = await d.reservas?.("imagen", im);
        if (g?.ok === true && typeof g.url === "string") {
          const e2 = d.uuid();
          await d.avance("envio_agente", { envio: e2, foto: true });
          if (red && d.redes?.tarjeta) {
            const p2 = await d.redes.rpc("preparar_envio", { marca: p.marca, canal: p.canal, contacto: p.contacto, texto: pie, envio: e2 });
            if (p2?.nuevo) { const f = await d.redes.tarjeta(n.token, n.cuenta_id, p2.contacto, g.url, `${im.sala} · ${NOMBRE_CUPOS[im.distribucion] ?? im.distribucion}`, `Para ${im.personas} ${im.personas === 1 ? "persona" : "personas"}`); await d.redes.rpc("cerrar_envio", { envio: e2, id: f.id, estado: f.id ? "enviado" : "fallido", error: f.error ?? null }); }
          } else if (!red) {
            const p2 = await d.mensajes("preparar_envio", { marca: p.marca, contacto: p.contacto, texto: pie, envio: e2, adjuntos: [{ clase: "imagen" }] });
            if (p2?.nuevo) { const f = await d.enviar(n, p2.contacto, p2.telefono, pie, g.url); await d.mensajes("cerrar_envio", { envio: e2, id: f.id, estado: f.id ? "enviado" : "fallido", error: f.error ?? null }); }
          }
        }
      }
    } catch (e) { console.error("agente imagen sala", String((e as Error).message).slice(0, 120)); }
    const envio = d.uuid();
    // Se anota antes de enviar: así nunca se confunde con un mensaje escrito por una persona.
    if (d.avance) await d.avance("envio_agente", { envio }).catch((e) => console.error("agente envio", String((e as Error).message).slice(0, 120)));
    const prep = red ? await d.redes!.rpc("preparar_envio", { marca: p.marca, canal: p.canal, contacto: p.contacto, texto, envio }) : await d.mensajes("preparar_envio", { marca: p.marca, contacto: p.contacto, texto, envio, adjuntos: [] });
    if (!prep?.nuevo) { await cerrar({ ...base, accion: "avisar", razon: `${reservada ? "La reserva SÍ quedó guardada. " : ""}El envío ya existía.`, texto }); continue; }
    const s = red ? await d.redes!.enviar(n.token, n.pagina_id ?? n.cuenta_id, prep.contacto, texto) : await d.enviar(n, prep.contacto, prep.telefono, texto);
    await (red ? d.redes!.rpc : d.mensajes)("cerrar_envio", { envio, id: s.id, estado: s.id ? "enviado" : "fallido", error: s.error ?? null });
    if (s.id) {
      // Si pidió a una persona, el equipo debe enterarse: queda como «avisar» (la app lo muestra) y sin texto para no reenviarlo.
      if (pidePersona) await cerrar({ ...base, accion: "avisar", razon: `${razonP}. Ya se le dijo que alguien del equipo le escribe: respóndele tú.`, texto: "", envio });
      else if (seguimiento) await cerrar({ ...base, accion: "avisar", razon: "Siguió dando datos de su evento. Ya se le dijo que una persona prepara la cotización: respóndele tú.", texto: "", envio });
      else if (evento) await cerrar({ ...base, accion: "avisar", razon: "Quiere un evento o el Hangar. Ya se le dijo que se cotiza según el evento y se le pidieron los datos: prepara la cotización.", texto: "", envio });
      else await cerrar({ ...base, accion: "automatico", razon: dec.razon, texto, envio, estado: "enviada" });
      await callar();
      // Fotos de las salas que se acaban de ofrecer (maximo 3): una imagen por sala, con su nombre, capacidad y precio.
      if (d.avance && red && d.redes?.tarjeta && paso?.tipo === "texto" && paso.fotos?.length) for (const sala of paso.fotos) {
        try {
          const url = FOTOS + RENDER[sala], pie = pieFoto(sala), e2 = d.uuid(), [titulo, ...resto] = pie.split(" · ");
          await d.avance("envio_agente", { envio: e2, foto: true });
          const p2 = await d.redes.rpc("preparar_envio", { marca: p.marca, canal: p.canal, contacto: p.contacto, texto: pie, envio: e2 });
          if (!p2?.nuevo) continue;
          const f = await d.redes.tarjeta(n.token, n.pagina_id ?? n.cuenta_id, p2.contacto, url, titulo, resto.join(" · "));
          await d.redes.rpc("cerrar_envio", { envio: e2, id: f.id, estado: f.id ? "enviado" : "fallido", error: f.error ?? null });
        } catch (e) { console.error("agente foto red", String((e as Error).message).slice(0, 120)); }
      }
      if (d.avance && !red && paso?.tipo === "texto" && paso.fotos?.length) for (const sala of paso.fotos) {
        // Una foto que falla no detiene las demás ni a los otros clientes. Sin registro no se envía: contaría como escrita por una persona.
        try {
          const url = FOTOS + RENDER[sala], pie = pieFoto(sala), e2 = d.uuid();
          await d.avance("envio_agente", { envio: e2, foto: true });
          const p2 = await d.mensajes("preparar_envio", { marca: p.marca, contacto: p.contacto, texto: pie, envio: e2, adjuntos: [{ clase: "imagen" }] });
          if (!p2?.nuevo) continue;
          const f = await d.enviar(n, p2.contacto, p2.telefono, pie, url);
          await d.mensajes("cerrar_envio", { envio: e2, id: f.id, estado: f.id ? "enviado" : "fallido", error: f.error ?? null });
        } catch (e) { console.error("agente foto", String((e as Error).message).slice(0, 120)); }
      }
    }
    else await cerrar({ ...base, accion: "avisar", razon: `${reservada ? "La reserva SÍ quedó guardada. " : ""}No salió: ${s.error ?? "sin detalle"}`, texto });
  }
  return { procesados: pendientes.length, informe };
}
