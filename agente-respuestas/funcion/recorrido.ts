// Recorrido de reserva armado en código: el modelo solo lee lo que la persona dijo; aquí se decide qué sigue.
// El avance (fecha, hora, sala, etc.) vive en la base por chat; cada mensaje solo agrega o cambia campos.
import { cotizar } from "./cotizar.ts";
import { diaLargo, hora12 } from "./fechas.ts";
import { pedirFaltantes } from "./pedir.ts";
import type { Datos } from "./datos.ts";

export type Libre = { sala: string; tarifa: number; capacidad: number };
export type Reservas = (accion: string, datos: Record<string, unknown>) => Promise<any>;
// «pregunta» = lo último que se le preguntó a la persona; se le da al modelo para que entienda «la 2» y similares.
export type Pregunta = { tipo: "basicos" | "salas" | "distribucion" | "datos" | "hora"; opciones?: string[] };
export type Paso =
  | { tipo: "texto"; texto: string; fotos?: string[]; pregunta: Pregunta; duiIntentos?: number }
  | { tipo: "avisar"; razon: string }
  | { tipo: "reservada"; campos: Record<string, string>; sala: string; distribucion: string };

const sinTildes = (x: string) => String(x ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim();
export const DIST_POR_DEFECTO = ["auditorio", "escuela", "reunion"];
const NOMBRE_DIST: Record<string, string> = { auditorio: "auditorio", escuela: "escuela", reunion: "reunión", coctel: "cóctel" };
const unirLista = (x: string[]) => (x.length <= 1 ? x.join("") : `${x.slice(0, -1).join(", ")} y ${x[x.length - 1]}`);

export function permitidas(config: Record<string, string[]> | null | undefined, sala: string): string[] {
  const c = config?.[sala];
  return Array.isArray(c) && c.length ? c.map(sinTildes) : DIST_POR_DEFECTO;
}
export const normDist = (v: string | undefined): string => { const x = sinTildes(v ?? ""); return x === "coctel" || x === "auditorio" || x === "escuela" || x === "reunion" ? x : ""; };
export const normMetodo = (v: string | undefined): string => { const x = sinTildes(v ?? ""); return x.startsWith("tarjeta") ? "tarjeta" : x.startsWith("efectivo") ? "efectivo" : ""; };

export function datosBase(c: Record<string, string>) {
  const fecha = c.fecha_iso ?? "", hora = c.hora_decimal ?? "";
  const horas = Number(String(c.horas ?? "").replace(",", ".")), personas = Number(String(c.personas ?? "").replace(/[^\d]/g, ""));
  if (!diaLargo(fecha) || !/^\d{1,2}(\.5)?$/.test(hora) || !(horas >= 0.5 && horas <= 30 && (horas * 2) % 1 === 0) || !(personas >= 1)) return null;
  return { fecha, hora: Number(hora), horas, personas };
}

export function opcionesTexto(fits: Libre[], b: { fecha: string; hora: number; horas: number; personas: number }, aviso = ""): string {
  const filas = fits.map((s, i) => { const q = cotizar(s.sala, String(b.horas), String(b.personas)); return `${i + 1}. ${s.sala}: hasta ${s.capacidad} personas, $${s.tarifa} la hora${q ? ` ($${q.total} en total)` : ""}`; });
  return `${aviso}Para el ${diaLargo(b.fecha)}, de ${hora12(b.hora)} a ${hora12(b.hora + b.horas)}, estas salas están libres y les caben ${b.personas} ${b.personas === 1 ? "persona" : "personas"}:\n\n${filas.join("\n")}\n\n¿Cuál te gustaría? Puedes responder con el número o con el nombre.`;
}

export function distribucionTexto(plantilla: string, sala: string, permitidasDe: string[]): { texto: string; opciones: string[] } {
  let n = 0; const opciones: string[] = [];
  const lineas = plantilla.replace("[sala]", sala).split("\n").filter((l) => {
    const m = /^\d\. Formato (auditorio|escuela|reunión|cóctel)/i.exec(l);
    return !m || permitidasDe.includes(sinTildes(m[1]));
  }).map((l) => { const m = /^\d\. Formato (auditorio|escuela|reunión|cóctel)/i.exec(l); if (!m) return l; opciones.push(sinTildes(m[1])); return l.replace(/^\d/, String(++n)); });
  return { texto: lineas.join("\n"), opciones };
}

async function otraHora(reservas: Reservas, b: { fecha: string; hora: number; horas: number; personas: number }): Promise<number | null> {
  for (const dh of [1, -1, 2, -2, 3]) {
    const h = b.hora + dh; if (h < 7 || h >= 19) continue;
    const l = await reservas("libres", { fecha: b.fecha, hora_inicio: h, horas: b.horas });
    if (l?.ok && (l.libres as Libre[]).some((s) => s.capacidad >= b.personas)) return h;
  }
  return null;
}

export async function pasoReserva(a: { c: Record<string, string>; config?: Record<string, string[]> | null; plantillas: Record<string, string>; reservas: Reservas; contacto: string; telefono: string | null; numeroId: string; extra?: Datos; duiIntentos?: number }): Promise<Paso | null> {
  const { c } = a, b = datosBase(c);
  if (!b) { const t = pedirFaltantes(c, true); return t ? { tipo: "texto", texto: t, pregunta: { tipo: "basicos" } } : null; }
  if (b.personas > 10) return { tipo: "avisar", razon: "Son más de 10 personas: respóndele tú." };
  const L = await a.reservas("libres", { fecha: b.fecha, hora_inicio: b.hora, horas: b.horas });
  if (!L?.ok) return { tipo: "avisar", razon: `Quiso reservar y no se pudo (${String(L?.motivo ?? "error").slice(0, 60)}): respóndele tú.` };
  const fits = (L.libres as Libre[]).filter((s) => s.capacidad >= b.personas).sort((p, q) => p.capacidad - q.capacidad || p.tarifa - q.tarifa);
  if (!fits.length) {
    const h = await otraHora(a.reservas, b);
    if (h === null) return { tipo: "avisar", razon: "Quiso reservar y no hay sala libre con esa capacidad ese día: respóndele tú." };
    return { tipo: "texto", pregunta: { tipo: "hora" }, texto: `A las ${hora12(b.hora)} no tengo una sala libre para ${b.personas} ${b.personas === 1 ? "persona" : "personas"}. Ese mismo día sí tengo libre a las ${hora12(h)}. ¿Te sirve esa hora u otra? Dime y seguimos.` };
  }
  const pedida = sinTildes(c.sala ?? "");
  const chosen = pedida ? fits.find((s) => sinTildes(s.sala) === pedida || (pedida.length >= 4 && sinTildes(s.sala).startsWith(pedida))) : undefined;
  if (!chosen) return { tipo: "texto", pregunta: { tipo: "salas", opciones: fits.map((x) => x.sala) }, texto: opcionesTexto(fits, b, c.sala ? `La sala ${c.sala} no está libre en ese horario. ` : ""), fotos: fits.slice(0, 3).map((x) => x.sala) };
  const perm = permitidas(a.config, chosen.sala), dist = normDist(c.distribucion);
  if (!perm.includes(dist)) { const d = distribucionTexto(a.plantillas["/distribucion"] ?? "", chosen.sala, perm); return { tipo: "texto", texto: d.texto, pregunta: { tipo: "distribucion", opciones: d.opciones } }; }

  const dui = a.extra?.dui ?? "", correo = a.extra?.correo ?? "", metodo = normMetodo(c.metodo_pago), empresa = (c.empresa ?? "").trim();
  const telefono = (a.telefono ?? "").trim() || (a.extra?.telefono ?? "");
  const nombre = (c.nombre ?? "").trim().split(/\s+/).filter((x) => x.length >= 2).length >= 2 ? (c.nombre ?? "").trim() : "";
  const falta: string[] = [];
  if (!nombre) falta.push("tu nombre y apellido");
  if (!dui) falta.push("tu número de DUI");
  if (!correo) falta.push("tu correo electrónico");
  if (!telefono) falta.push("tu número de teléfono");
  if (!empresa) falta.push("tu empresa u organización (o «a título personal»)");
  if (!metodo) falta.push("cómo pagarás: tarjeta o efectivo");
  if (falta.length) {
    // Un DUI que no valida: se pide revisarlo; al segundo intento fallido pasa a una persona.
    if (!dui && a.extra?.duiMalo) {
      const n = (a.duiIntentos ?? 0) + 1;
      if (n >= 2) return { tipo: "avisar", razon: "El DUI no valida después de dos intentos: respóndele tú." };
      const otros = falta.filter((x) => x !== "tu número de DUI");
      return { tipo: "texto", pregunta: { tipo: "datos" }, duiIntentos: n, texto: `Ese número de DUI no parece completo. ¿Puedes revisarlo y mandármelo otra vez?${otros.length ? ` Además me ${otros.length > 1 ? "faltan" : "falta"} ${unirLista(otros)}.` : ""}` };
    }
    const items = [nombre ? "" : "Nombre y apellido", "Número de DUI (lo pedimos para la factura y por seguridad ante un uso indebido de las salas)", "Correo electrónico", telefono ? "" : "Número de teléfono", "Empresa u organización (o «a título personal»)", "Cómo pagarás: tarjeta o efectivo (siempre en el local)"].filter(Boolean);
    const todo = !nombre && !dui && !correo && !empresa && !metodo;
    const pide = todo
      ? `¡Perfecto! Sala ${chosen.sala} en formato ${NOMBRE_DIST[dist]}. Para dejar tu reserva lista necesito:\n\n${items.map((x, i) => `${i + 1}. ${x}`).join("\n")}\n\n${telefono ? "Tu teléfono ya lo tenemos por este WhatsApp. " : ""}Puedes mandármelos todos juntos.`
      : `¡Gracias! Para dejar tu reserva lista solo me ${falta.length > 1 ? "faltan" : "falta"} ${unirLista(falta)}.`;
    return { tipo: "texto", texto: pide, pregunta: { tipo: "datos" } };
  }

  const rv = await a.reservas("reservar", { sala: chosen.sala, fecha: b.fecha, hora_inicio: b.hora, horas: b.horas, personas: b.personas, nombre, telefono, contacto: a.contacto, numero_id: a.numeroId, distribucion: dist, dui, correo, empresa, metodo_pago: metodo });
  if (!rv?.ok) {
    if (rv?.motivo !== "ocupada") return { tipo: "avisar", razon: `Quiso reservar y no se pudo (${String(rv?.motivo ?? "error").slice(0, 60)}): respóndele tú.` };
    const resto = fits.filter((s) => s.sala !== chosen.sala);
    return resto.length ? { tipo: "texto", pregunta: { tipo: "salas", opciones: resto.map((x) => x.sala) }, texto: opcionesTexto(resto, b, `La sala ${chosen.sala} se acaba de ocupar. `), fotos: resto.slice(0, 3).map((x) => x.sala) } : { tipo: "avisar", razon: "Quiso reservar y la sala se ocupó; no queda otra libre: respóndele tú." };
  }
  const q = cotizar(chosen.sala, String(b.horas), String(b.personas));
  const enero = b.fecha.startsWith("2027-01"), fin = b.hora + b.horas + (enero ? 0.5 : 0);
  return { tipo: "reservada", sala: chosen.sala, distribucion: dist, campos: {
    nombre: nombre.split(" ")[0], sala: chosen.sala, personas: String(b.personas), horas: String(b.horas), total: q?.total ?? String(rv.total ?? ""), detalle: q?.detalle ?? "",
    distribucion: `formato ${NOMBRE_DIST[dist]}`, fecha: diaLargo(b.fecha) ?? "", hora_inicio: hora12(b.hora) ?? "",
    hora_fin: (hora12(fin) ?? "") + (enero ? " (incluye 30 minutos extra por ser enero)" : "") } };
}
