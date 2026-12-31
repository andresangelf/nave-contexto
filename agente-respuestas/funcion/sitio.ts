// Conexión con la API de cafe.nave.company: salas libres de verdad y reserva de verdad. Sin Deno: se prueba con Node y un fetch simulado.
// Envuelve a «senal_reservas» (base de Señal, que alimenta la hoja del equipo): una sala se ofrece solo si está libre en LOS DOS lados.
// La clave llega por parámetro desde el secreto NAVE_CAFE_API_KEY. Nunca se escribe en el código, en los registros ni en un mensaje.
import { cotizar } from "./cotizar.ts";
import type { Libre, Reservas } from "./recorrido.ts";

const IDS: Record<string, string> = { Artemis: "ctl3", Atlantis: "ctl4", "Founders Room": "ctl2", Voyager: "ctl5", Eagle: "ctl1", Garage: "gar" };
const DIA = 86400000;
/** Lo que el sitio nuevo informa y el agente usa (contrato definitivo, 31 dic). Si el sitio cambia los nombres, cambiarlos SOLO aquí. */
export const API_NUEVA = {
  /** Sala que solo se cotiza (hoy el Hangar): la IA no la ofrece ni la reserva, la pasa al flujo de cotización. */
  soloCotizacion: (e: any): boolean => e?.quoteOnly === true,
  /** Dónde se pide la imagen de la sala armada, y de qué campo sale su dirección. */
  imagenRuta: (spaceId: string, distribucion: string, personas: number): string => `/api/v1/spaces/${spaceId}/layout-image?layout=${encodeURIComponent(distribucion)}&attendees=${personas}`,
  imagenUrl: (j: any): string => String(j?.imageUrl ?? ""),
};
type Resp = { status: number; json: any };

const hhmm = (h: number) => `${String(Math.floor(h)).padStart(2, "0")}:${h % 1 ? "30" : "00"}`;
const no = (motivo: string) => ({ ok: false, motivo });

export function conectarSitio(o: { base: string; clave: string; local: Reservas; pedir: typeof fetch; ahora?: () => Date }): Reservas {
  const base = o.base.replace(/\/+$/, ""), ahora = o.ahora ?? (() => new Date());
  const catalogos = new Map<string, Resp>();
  const llamar = async (metodo: string, ruta: string, cuerpo?: unknown): Promise<Resp> => {
    const r = await o.pedir(base + ruta, { method: metodo, signal: AbortSignal.timeout(8000),
      headers: { Accept: "application/json", ...(cuerpo === undefined ? {} : { "Content-Type": "application/json", "x-api-key": o.clave }) },
      ...(cuerpo === undefined ? {} : { body: JSON.stringify(cuerpo) }) });
    let json: any = null; try { json = await r.json(); } catch { /* sin cuerpo */ }
    return { status: r.status, json };
  };
  const catalogo = async (fecha: string, fresco = false): Promise<Resp> => {
    if (fresco || !catalogos.has(fecha)) {
      const c = await llamar("GET", `/api/v1/agent/catalog?date=${encodeURIComponent(fecha)}`).catch(() => ({ status: 0, json: null }));
      if (c.status !== 200) return c;
      catalogos.set(fecha, c);
    }
    return catalogos.get(fecha)!;
  };
  /** La sala en el catálogo y la hora exacta que da la API, si ahí caben las horas pedidas. */
  const cupo = async (cat: any, fecha: string, sala: string, hora: number, horas: number) => {
    const e = (cat?.spaces ?? []).find((x: any) => x.id === IDS[sala]);
    if (!e || e.bookable !== true || API_NUEVA.soloCotizacion(e)) return null;
    const a = (e.availability ?? []).find((x: any) => x.time === hhmm(hora));
    if (!a?.startTime) return null;
    // El catálogo solo enumera las duraciones que ofrece el sitio (1, 2, 3, 4 y a veces 8). Para 5, 6 o 7 horas se mira el máximo real de la sala.
    if (!(Math.max(0, ...(a.durationsHours ?? []).map(Number)) >= horas)) {
      const h = await llamar("GET", `/api/v1/spaces/${e.id}/availability?date=${encodeURIComponent(fecha)}`).catch(() => ({ status: 0, json: null }));
      const t = h.status === 200 ? (h.json?.slots ?? []).find((x: any) => x.time === hhmm(hora)) : null;
      if (t?.available !== true || !(Number(t.maxDurationHours) >= horas)) return null;
    }
    return { id: String(e.id), inicio: String(a.startTime), tarifa: Number(e.pricePerHour), capacidad: Number(e.capacityMax) };
  };
  const libres = async (d: Record<string, unknown>, fresco = false) => {
    const fecha = String(d.fecha), hora = Number(d.hora_inicio), horas = Number(d.horas);
    // El sitio ofrece reservar hasta 60 días adelante; la API no lo revisa.
    if (Date.parse(`${fecha}T06:00:00Z`) > ahora().getTime() + 60 * DIA) return { ...no("es para dentro de más de 60 días"), hasta: new Date(ahora().getTime() + 60 * DIA - 6 * 3600000).toISOString().slice(0, 10) };
    const L = await o.local("libres", d);
    if (!L?.ok) return L;
    const c = await catalogo(fecha, fresco);
    if (c.status !== 200) return no("el sitio de reservas no respondió");
    if (c.json?.open === false) return { cerrado: true, ...no(`el sitio marca cerrado ese día${c.json.closedReason ? `: ${String(c.json.closedReason).slice(0, 30)}` : ""}`) };
    const lista = (await Promise.all((L.libres as Libre[]).map(async (s) => { const q = await cupo(c.json, fecha, s.sala, hora, horas); return q ? [{ sala: s.sala, tarifa: q.tarifa || s.tarifa, capacidad: Math.min(s.capacidad, q.capacidad || s.capacidad) }] : []; }))).flat();
    const nombres: Record<string, string> = { ...Object.fromEntries(Object.entries(IDS).map(([n, id]) => [id, n])), hng: "Hangar" };
    const solo_cotizacion = (c.json?.spaces ?? []).filter((x: any) => API_NUEVA.soloCotizacion(x) && nombres[x.id]).map((x: any) => nombres[x.id]);
    return { ok: true, libres: lista, cat: c.json, solo_cotizacion };
  };
  /** Apartar y confirmar no avisan si la clave está mal; buscar una reserva sí. Se busca una que no existe, con un teléfono inventado. */
  const claveSirve = async (): Promise<string | null> => {
    const n = String(Math.floor(Math.random() * 1e7)).padStart(7, "0");
    const r = await llamar("POST", "/api/v1/agent/bookings/find", { bookingReference: `BK-PRUEBA-${n}`, phone: `2${n}` }).catch(() => ({ status: 0, json: null }));
    if (r.status === 404 || r.status === 429) return null;
    return r.status === 401 || r.status === 403 ? "el sitio rechazó la clave del agente" : "el sitio de reservas no respondió";
  };

  const reservar = async (d: Record<string, unknown>) => {
    const sala = String(d.sala), hora = Number(d.hora_inicio), horas = Number(d.horas);
    const L = await libres(d, true) as any;
    if (!L.ok) return L;
    const libre = (L.libres as Libre[]).find((s) => s.sala === sala), q = libre ? await cupo(L.cat, String(d.fecha), sala, hora, horas) : null;
    if (!libre || !q) return no("ocupada");
    const mala = await claveSirve(); if (mala) return no(mala);

    const fin = new Date(Date.parse(q.inicio) + horas * 3600000).toISOString();
    const ap = await llamar("POST", `/api/v1/spaces/${q.id}/hold-slot`, { startTime: q.inicio, endTime: fin, attendeesCount: Number(d.personas) }).catch(() => ({ status: 0, json: null }));
    if (ap.status !== 201 || !ap.json?.holdToken) return no(ap.json?.code === "SLOT_ALREADY_RESERVED" ? "ocupada" : `el sitio no apartó la sala: ${String(ap.json?.code ?? "sin respuesta").slice(0, 34)}`);
    // Lo que se le dijo a la persona y lo que cobraría el sitio tienen que ser lo mismo. Si no, no se confirma (el apartado vence solo en 10 minutos).
    const dicho = Number(cotizar(sala, String(horas), String(d.personas), libre)?.total), cobra = Number(ap.json.rentalAmount);
    if (!(Math.abs(dicho - cobra) < 0.005)) return no(`se le dijo $${dicho} y el sitio cobra $${cobra}`);

    const loc = await o.local("reservar", d);
    if (!loc?.ok) return loc;
    const cuerpo = { holdToken: ap.json.holdToken, spaceId: q.id, channel: d.canal === "facebook" ? "MESSENGER" : d.canal === "instagram" ? "INSTAGRAM" : "WHATSAPP", paymentMethodId: "pago-en-local", paymentMethodType: "PAY_ON_SITE",
      billingDetails: { fullName: d.nombre, email: d.correo, phone: d.telefono }, idempotencyKey: `senal-${loc.id}`, agreeToRules: true,
      notes: `${d.canal === "facebook" ? "Messenger" : d.canal === "instagram" ? "Instagram" : "WhatsApp"}.${d.telefono_verificado === false ? " Teléfono escrito por la persona, NO verificado." : ""} Formato ${d.distribucion}. Paga con ${d.metodo_pago}.${loc.fin_extra_min ? ` Promoción de enero: ${loc.fin_extra_min} minutos extra al final.` : ""}` };
    let co: Resp = { status: 0, json: null };
    // Misma idempotencyKey al reintentar: si la primera sí entró, devuelve la misma reserva.
    for (let i = 0; i < 2 && (co.status === 0 || co.status >= 500); i++) co = await llamar("POST", "/api/v1/bookings/checkout", cuerpo).catch(() => ({ status: 0, json: null }));
    if (co.status === 200 && co.json?.status === "CONFIRMED" && co.json.bookingReference) {
      const m = String(co.json.manageUrl ?? "");
      return { ...loc, total: cobra, referencia: String(co.json.bookingReference), reserva_sitio: String(co.json.bookingId ?? ""), enlace: m.startsWith("/") ? base + m : m.startsWith(base + "/") ? m : "" };
    }
    // Sin respuesta clara no se sabe si quedó: se deja bloqueada en la hoja y lo revisa una persona. Con un «no» claro, se libera.
    if (co.status === 0 || co.status >= 500 || co.status === 200) return no("no se sabe si el sitio la guardó: revísalo allí");
    await o.local("cancelar", { id: loc.id });
    return no(`el sitio no la confirmó: ${String(co.json?.code ?? co.status).slice(0, 34)}`);
  };

  /** La imagen de cómo se vería la sala con esa distribución y esas personas. Sin imagen no pasa nada: la reserva sigue sin prometerla. */
  const imagen = async (d: Record<string, unknown>) => {
    const id = IDS[String(d.sala)]; if (!id) return no("sala sin identificador");
    const r = await llamar("GET", API_NUEVA.imagenRuta(id, String(d.distribucion), Number(d.personas))).catch(() => ({ status: 0, json: null }));
    const url = r.status === 200 ? API_NUEVA.imagenUrl(r.json) : "";
    return /^https:\/\/[^\s]+$/.test(url) ? { ok: true, url } : no("sin imagen");
  };
  // Revisión sin efectos: ni aparta ni reserva. Solo dice si el sitio acepta la clave y cuántas salas da el catálogo de un día.
  const estado = async (d: Record<string, unknown>) => {
    const mala = await claveSirve(), c = await catalogo(String(d.fecha));
    return { ok: !mala && c.status === 200, clave: mala ?? "aceptada", catalogo: c.status, salas: (c.json?.spaces ?? []).filter((x: any) => x.bookable === true).length };
  };
  return async (accion, datos) => (accion === "estado" ? await estado(datos) : accion === "libres" ? await libres(datos) : accion === "imagen" ? await imagen(datos) : accion === "reservar" ? await reservar(datos) : await o.local(accion, datos));
}
