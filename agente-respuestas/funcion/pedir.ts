import { diaLargo, horaDeCampo } from "./fechas.ts";
// Pide solo lo que falta para reservar, armado en código con lo que la persona ya dijo (el modelo no redacta nada).
const NECESARIOS: [string, string][] = [["fecha", "el día"], ["hora_inicio", "la hora de inicio"], ["horas", "cuántas horas la necesitas"], ["personas", "cuántas personas serán"]];
const unir = (x: string[]) => (x.length <= 1 ? x.join("") : `${x.slice(0, -1).join(", ")} y ${x[x.length - 1]}`);

export function pedirFaltantes(c: Record<string, string>, reservaDirecta: boolean): string | null {
  const v = (k: string) => String(c[k] ?? "").trim();
  const hay = (k: string) => !!v(k) || (k === "fecha" && !!diaLargo(v("fecha_iso"))) || (k === "hora_inicio" && !!horaDeCampo(v("hora_decimal")));
  const faltan = NECESARIOS.filter(([k]) => !hay(k)).map(([, t]) => t);
  const dados = NECESARIOS.filter(([k]) => hay(k));
  if (!faltan.length || !dados.length) return null;   // nada dicho: va /salas completo; todo dicho: no es este caso
  const partes: string[] = [];
  if (v("sala")) partes.push(`la sala ${v("sala")}`);
  if (v("fecha") || v("fecha_iso")) partes.push(diaLargo(v("fecha_iso")) ? `el ${diaLargo(v("fecha_iso"))}` : v("fecha"));
  if (hay("hora_inicio")) partes.push(`a las ${horaDeCampo(v("hora_decimal")) ?? v("hora_inicio")}`);
  if (v("horas")) partes.push(`por ${v("horas")} ${v("horas") === "1" ? "hora" : "horas"}`);
  if (v("personas")) partes.push(`para ${v("personas")} ${v("personas") === "1" ? "persona" : "personas"}`);
  return `¡Gracias! Ya anoté ${partes.join(" ")}. Para ${reservaDirecta ? "ver qué salas te sirven" : "preparar tu cotización"} solo me ${faltan.length > 1 ? "faltan" : "falta"} ${unir(faltan)}. ${reservaDirecta ? "Con eso te muestro las salas que están libres." : "Con eso te la envío."}`;
}
