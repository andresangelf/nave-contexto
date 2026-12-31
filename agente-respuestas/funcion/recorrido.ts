// Recorrido de reserva armado en código: el modelo solo lee lo que la persona dijo; aquí se decide qué sigue.
import { cotizar } from "./cotizar.ts";
import { diaLargo, hora12 } from "./fechas.ts";
import { pedirFaltantes } from "./pedir.ts";
import { cuposActivos, distribucionCuposTexto, distribucionesPara, maxPorChat, NOMBRE_DIST as NOMBRE_CUPOS } from "./cupos.ts";
import type { Datos } from "./datos.ts";

export type Libre = { sala: string; tarifa: number; capacidad: number };
export type Reservas = (accion: string, datos: Record<string, unknown>) => Promise<any>;
export type Paso =
  | { tipo: "texto"; texto: string; fotos?: string[]; duiIntentos?: number; imagen?: { sala: string; distribucion: string; personas: number } }
  | { tipo: "cotizacion"; sala: string }
  | { tipo: "avisar"; razon: string }
  | { tipo: "reservada"; campos: Record<string, string>; sala: string; distribucion: string; sitio?: { referencia: string; enlace: string; id: string } };

/** Con esto termina el resumen que pide el sí antes de reservar en el sitio. */
export const PREGUNTA_CONFIRMAR = "¿Confirmo tu reserva? Responde «sí» y la dejo lista.";

const sinTildes = (x: string) => String(x ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim();
export const DIST_POR_DEFECTO = ["auditorio", "escuela", "reunion"];
const NOMBRE_DIST = NOMBRE_CUPOS;

export function permitidas(config: Record<string, string[]> | null | undefined, sala: string): string[] {
  const c = config?.[sala];
  return Array.isArray(c) && c.length ? c.map(sinTildes) : DIST_POR_DEFECTO;
}
export const normDist = (v: string | undefined): string => { const x = sinTildes(v ?? ""); return x === "coctel" || x === "auditorio" || x === "escuela" || x === "reunion" || (cuposActivos() && (x === "herradura" || x === "sala")) ? x : ""; };

export const normMetodo = (v: string | undefined): string => { const x = sinTildes(v ?? ""); return x.startsWith("tarjeta") ? "tarjeta" : x.startsWith("efectivo") ? "efectivo" : ""; };
const unirLista = (x: string[]) => (x.length <= 1 ? x.join("") : `${x.slice(0, -1).join(", ")} y ${x[x.length - 1]}`);

export function datosBase(c: Record<string, string>) {
  const fecha = c.fecha_iso ?? "", hora = c.hora_decimal ?? "";
  const horas = Number(String(c.horas ?? "").replace(",", ".")), personas = Number(String(c.personas ?? "").replace(/[^\d]/g, ""));
  if (!diaLargo(fecha) || !/^\d{1,2}(\.5)?$/.test(hora) || !(horas >= 0.5 && horas <= 30 && (horas * 2) % 1 === 0) || !(personas >= 1)) return null;
  return { fecha, hora: Number(hora), horas, personas };
}

export function opcionesTexto(fits: Libre[], b: { fecha: string; hora: number; horas: number; personas: number }, aviso = ""): string {
  const filas = fits.map((s, i) => { const q = cotizar(s.sala, String(b.horas), String(b.personas), s); return `${i + 1}. ${s.sala}: hasta ${s.capacidad} personas${cuposActivos() ? " según la distribución" : ""}, $${s.tarifa} la hora${q ? ` ($${q.total} en total)` : ""}`; });
  return `${aviso}Para el ${diaLargo(b.fecha)}, de ${hora12(b.hora)} a ${hora12(b.hora + b.horas)}, estas salas están libres y les caben ${b.personas} ${b.personas === 1 ? "persona" : "personas"}:\n\n${filas.join("\n")}\n\n¿Cuál te gustaría? Puedes responder con el número o con el nombre.`;
}

export function distribucionTexto(plantilla: string, sala: string, permitidasDe: string[]): string {
  let n = 0;
  const lineas = plantilla.replace("[sala]", sala).split("\n").filter((l) => {
    const m = /^\d\. Formato (auditorio|escuela|reunión|cóctel)/i.exec(l);
    return !m || permitidasDe.includes(sinTildes(m[1]));
  }).map((l) => (/^\d\. Formato/.test(l) ? l.replace(/^\d/, String(++n)) : l));
  return lineas.join("\n");
}

/** Con el sitio conectado, un día cerrado o una hora que no se puede se contesta de una vez, sin esperar a una persona. Lo demás (sitio caído, clave) sí va a una persona. */
export function pedirOtraFecha(L: any, b: { fecha: string; hora: number }): string {
  const m = String(L?.motivo ?? "");
  if (L?.hasta) return `Por ahora reservamos con hasta 60 días de anticipación, es decir, hasta el ${diaLargo(L.hasta)}. ¿Te sirve una fecha antes de ese día?`;
  if (L?.cerrado || m === "cerrado ese día") return `El ${diaLargo(b.fecha)} estamos cerrados. ¿Qué otro día te sirve?`;
  if (m === "fecha pasada") return `El ${diaLargo(b.fecha)} a las ${hora12(b.hora)} ya pasó. ¿Para qué día y a qué hora la necesitas?`;
  if (m === "fuera de horario" && L.cierre) return `Ese día abrimos de 7:00 a. m. a ${hora12(Number(L.cierre))}, y tu reserva tiene que terminar antes del cierre. ¿A qué hora te gustaría empezar?`;
  return "";
}

async function otraHora(reservas: Reservas, b: { fecha: string; hora: number; horas: number; personas: number }): Promise<number | null> {
  for (const dh of [1, -1, 2, -2, 3]) {
    const h = b.hora + dh; if (h < 7 || h >= 19) continue;
    const l = await reservas("libres", { fecha: b.fecha, hora_inicio: h, horas: b.horas });
    if (l?.ok && (l.libres as Libre[]).some((s) => s.capacidad >= b.personas)) return h;
  }
  return null;
}

export async function pasoReserva(a: { c: Record<string, string>; config?: Record<string, string[]> | null; plantillas: Record<string, string>; reservas: Reservas; contacto: string; telefono: string | null; numeroId: string; canal?: string; extra?: Datos; duiIntentos?: number; sitio?: boolean; confirmado?: (resumen: string) => boolean }): Promise<Paso | null> {
  const { c } = a, b = datosBase(c);
  if (!b) { const t = pedirFaltantes(c, true); return t ? { tipo: "texto", texto: t } : null; }
  if (b.personas > maxPorChat()) return { tipo: "avisar", razon: `Son más de ${maxPorChat()} personas: respóndele tú.` };
  // Día completo (todo lo que abre el café ese día) solo desde las 7:00 a. m. (Ángel, 31 dic; con el sitio nuevo).
  if (cuposActivos()) {
    const cierre = new Date(`${b.fecha}T12:00:00Z`).getUTCDay() === 0 ? 18 : 19;
    if (b.horas === cierre - 7 && b.hora > 7) {
      const quedan = cierre - b.hora;
      return { tipo: "texto", texto: `El día completo se reserva desde las 7:00 a. m. (de 7:00 a. m. a ${hora12(cierre)}).${quedan >= 1 ? ` Si empiezas a las ${hora12(b.hora)}, solo quedan ${quedan} ${quedan === 1 ? "hora" : "horas"} hasta el cierre.` : ""} ¿Prefieres empezar a las 7:00 a. m. o reservar${quedan >= 1 ? ` las horas que quedan (de ${hora12(b.hora)} a ${hora12(cierre)})` : " otro día"}?` };
    }
  }
  if (a.sitio && b.horas < 1) return { tipo: "texto", texto: "Las salas se reservan desde una hora. ¿Te la busco por una hora o necesitas más tiempo?" };
  const L = await a.reservas("libres", { fecha: b.fecha, hora_inicio: b.hora, horas: b.horas });
  const otra = a.sitio && !L?.ok ? pedirOtraFecha(L, b) : "";
  if (otra) return { tipo: "texto", texto: otra };
  if (!L?.ok) return { tipo: "avisar", razon: `Quiso reservar y no se pudo (${String(L?.motivo ?? "error").slice(0, 60)}): respóndele tú.` };
  // Una sala que el sitio marca «solo cotización» no se reserva por chat (no solo el Hangar): pasa al flujo de cotización.
  const solo: string[] = Array.isArray(L.solo_cotizacion) ? L.solo_cotizacion : [], quiso = sinTildes(c.sala ?? "");
  if (quiso && solo.some((x) => sinTildes(x) === quiso || (quiso.length >= 4 && sinTildes(x).startsWith(quiso)))) return { tipo: "cotizacion", sala: c.sala ?? "" };
  const fits = (L.libres as Libre[]).filter((s) => s.capacidad >= b.personas).sort((p, q) => p.capacidad - q.capacidad || p.tarifa - q.tarifa);
  if (!fits.length) {
    const h = await otraHora(a.reservas, b);
    if (h === null) return { tipo: "avisar", razon: "Quiso reservar y no hay sala libre con esa capacidad ese día: respóndele tú." };
    return { tipo: "texto", texto: `A las ${hora12(b.hora)} no tengo una sala libre para ${b.personas} ${b.personas === 1 ? "persona" : "personas"}. Ese mismo día sí tengo libre a las ${hora12(h)}. ¿Te sirve esa hora u otra? Dime y seguimos.` };
  }
  const pedida = sinTildes(c.sala ?? "");
  const chosen = pedida ? fits.find((s) => sinTildes(s.sala) === pedida || (pedida.length >= 4 && sinTildes(s.sala).startsWith(pedida))) : undefined;
  if (!chosen) return { tipo: "texto", texto: opcionesTexto(fits, b, c.sala ? `La sala ${c.sala} no está libre en ese horario. ` : ""), fotos: fits.slice(0, 3).map((x) => x.sala) };
  const dist = normDist(c.distribucion);
  // Con los cupos por distribución, solo se ofrecen las distribuciones donde caben las personas.
  if (cuposActivos()) { const validas = distribucionesPara(chosen.sala, b.personas); if (!validas.includes(dist)) return { tipo: "texto", texto: distribucionCuposTexto(chosen.sala, b.personas, validas) }; }
  else { const perm = permitidas(a.config, chosen.sala); if (!perm.includes(dist)) return { tipo: "texto", texto: distribucionTexto(a.plantillas["/distribucion"] ?? "", chosen.sala, perm) }; }
  // Con el sitio nuevo, se manda la imagen de cómo se vería la sala con lo elegido (una por elección).
  const imagen = cuposActivos() && a.sitio ? { sala: chosen.sala, distribucion: dist, personas: b.personas } : undefined;
  const dui = a.extra?.dui ?? "", correo = a.extra?.correo ?? "", metodo = normMetodo(c.metodo_pago), empresa = (c.empresa ?? "").trim();
  const telefono = (a.telefono ?? "").trim() || (a.extra?.telefono ?? "");
  const nombre = (c.nombre ?? "").trim().split(/\s+/).filter((x) => x.length >= 2).length >= 2 ? (c.nombre ?? "").trim() : "";
  // El sitio exige el teléfono que entrega WhatsApp, nunca uno escrito por la persona.
  // En Facebook e Instagram no hay teléfono verificado: se usa el que la persona escribe y se anota como no verificado.
  const enRed = a.canal === "facebook" || a.canal === "instagram";
  if (a.sitio && !enRed && !(a.telefono ?? "").trim()) return { tipo: "avisar", razon: "Quiso reservar y WhatsApp no entregó su teléfono: respóndele tú." };
  const falta: string[] = [];
  if (!nombre) falta.push("tu nombre y apellido");
  if (!dui) falta.push("tu número de DUI");
  if (!correo) falta.push("tu correo electrónico");
  if (!telefono) falta.push("tu número de teléfono");
  if (!empresa) falta.push("tu empresa u organización (o «a título personal»)");
  if (!metodo) falta.push("cómo pagarás: tarjeta o efectivo");
  if (falta.length) {
    // Pedirle el DUI una y otra vez a quien no lo tiene (o lo escribe mal) no ayuda: tras dos intentos sin DUI válido sigue una persona.
    const intentos = dui ? 0 : (a.duiIntentos ?? 0) + 1;
    if (intentos > 2) return { tipo: "avisar", razon: "Quiso reservar y no se logró leer un DUI válido: respóndele tú." };
    const otros = falta.filter((x) => x !== "tu número de DUI");
    const items = [nombre ? "" : "Nombre y apellido", "Número de DUI (lo pedimos para la factura y por seguridad ante un uso indebido de las salas)", "Correo electrónico", telefono ? "" : "Número de teléfono", "Empresa u organización (o «a título personal»)", "Cómo pagarás: tarjeta o efectivo (siempre en el local)"].filter(Boolean);
    const pide = !dui && a.extra?.duiMalo
      ? `Ese número de DUI no parece completo. ¿Puedes revisarlo y mandármelo otra vez?${otros.length ? ` Además me ${otros.length > 1 ? "faltan" : "falta"} ${unirLista(otros)}.` : ""}`
      : falta.length === items.length
        ? `¡Perfecto! Sala ${chosen.sala} en formato ${NOMBRE_DIST[dist]}. Para dejar tu reserva lista necesito:\n\n${items.map((x, i) => `${i + 1}. ${x}`).join("\n")}\n\n${telefono ? "Tu teléfono ya lo tenemos por este WhatsApp. " : ""}Puedes mandármelos todos juntos.`
        : `¡Gracias! Para dejar tu reserva lista solo me ${falta.length > 1 ? "faltan" : "falta"} ${unirLista(falta)}.`;
    return { tipo: "texto", texto: pide, duiIntentos: intentos, imagen };
  }
  const q = cotizar(chosen.sala, String(b.horas), String(b.personas), chosen);
  const enero = b.fecha.startsWith("2027-01"), fin = b.hora + b.horas + (enero ? 0.5 : 0);
  if (a.sitio) {
    // Con el sitio nuevo el descuento lo aplica el sitio: si su total no coincide con el dicho, la reserva no se confirma (ver sitio.ts). Antes, el sitio cobraba completo y pasa a una persona.
    if (!cuposActivos() && q?.detalle.includes("descuento")) return { tipo: "avisar", razon: `Quiso reservar ${b.horas} horas con descuento y el sitio cobra completo: respóndele tú.` };
    // Antes de reservar en el sitio, la persona ve todo junto y dice que sí. Si cambia algo, el resumen cambia y se vuelve a preguntar.
    const resumen = `Revisa que todo esté bien:\n\n• Sala: *${chosen.sala}*, en formato ${NOMBRE_DIST[dist]}\n• Fecha: ${diaLargo(b.fecha)}\n• Hora: de ${hora12(b.hora)} a ${hora12(fin)}${enero ? " (incluye 30 minutos extra por ser enero)" : ""}\n• Personas: ${b.personas}\n• Total: $${q?.total} (${q?.detalle})\n• A nombre de: ${nombre}${enRed ? `\n• Teléfono: ${telefono} (el que me escribiste; revísalo, por ahí te contactamos)` : ""}\n\nAl confirmar aceptas las normas de la sala: se paga en persona antes de entrar y se usa para reuniones, estudio, clases, talleres o charlas. Cancelar no tiene costo.\n\n${PREGUNTA_CONFIRMAR}`;
    if (!a.confirmado?.(resumen)) return { tipo: "texto", texto: resumen, imagen };
  }
  const rv = await a.reservas("reservar", { sala: chosen.sala, fecha: b.fecha, hora_inicio: b.hora, horas: b.horas, personas: b.personas, nombre, telefono, contacto: a.contacto, numero_id: a.numeroId, canal: a.canal ?? "whatsapp", telefono_verificado: !enRed, distribucion: dist, dui, correo, empresa, metodo_pago: metodo });
  if (!rv?.ok) {
    if (rv?.motivo !== "ocupada") return { tipo: "avisar", razon: `Quiso reservar y no se pudo (${String(rv?.motivo ?? "error").slice(0, 60)}): respóndele tú.` };
    const resto = fits.filter((s) => s.sala !== chosen.sala);
    return resto.length ? { tipo: "texto", texto: opcionesTexto(resto, b, `La sala ${chosen.sala} se acaba de ocupar. `), fotos: resto.slice(0, 3).map((x) => x.sala) } : { tipo: "avisar", razon: "Quiso reservar y la sala se ocupó; no queda otra libre: respóndele tú." };
  }
  return { tipo: "reservada", sala: chosen.sala, distribucion: dist, ...(rv.referencia ? { sitio: { referencia: String(rv.referencia), enlace: String(rv.enlace ?? ""), id: String(rv.reserva_sitio ?? "") } } : {}), campos: {
    nombre: nombre.split(" ")[0], sala: chosen.sala, personas: String(b.personas), horas: String(b.horas), total: q?.total ?? String(rv.total ?? ""), detalle: q?.detalle ?? "",
    distribucion: `formato ${NOMBRE_DIST[dist]}`, fecha: diaLargo(b.fecha) ?? "", hora_inicio: hora12(b.hora) ?? "",
    hora_fin: (hora12(fin) ?? "") + (enero ? " (incluye 30 minutos extra por ser enero)" : "") } };
}
