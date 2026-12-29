// Pide solo lo que falta para reservar, armado en código con lo que la persona ya dijo (el modelo no redacta nada).
const NECESARIOS: [string, string][] = [["fecha", "el día"], ["hora_inicio", "la hora de inicio"], ["horas", "cuántas horas la necesitas"], ["personas", "cuántas personas serán"], ["nombre", "tu nombre"]];
const unir = (x: string[]) => (x.length <= 1 ? x.join("") : `${x.slice(0, -1).join(", ")} y ${x[x.length - 1]}`);

export function pedirFaltantes(c: Record<string, string>, reservaDirecta: boolean): string | null {
  const v = (k: string) => String(c[k] ?? "").trim();
  const faltan = NECESARIOS.filter(([k]) => !v(k)).map(([, t]) => t);
  const dados = NECESARIOS.filter(([k]) => k !== "nombre" && v(k));
  if (!faltan.length || !dados.length) return null;   // nada dicho: va /salas completo; todo dicho: no es este caso
  const partes: string[] = [];
  if (v("sala")) partes.push(`la sala ${v("sala")}`);
  if (v("fecha")) partes.push(v("fecha"));
  if (v("hora_inicio")) partes.push(`a las ${v("hora_inicio")}`);
  if (v("horas")) partes.push(`por ${v("horas")} ${v("horas") === "1" ? "hora" : "horas"}`);
  if (v("personas")) partes.push(`para ${v("personas")} ${v("personas") === "1" ? "persona" : "personas"}`);
  return `¡Gracias! Ya anoté ${partes.join(" ")}. Para ${reservaDirecta ? "dejar tu reserva lista" : "preparar tu cotización"} solo me ${faltan.length > 1 ? "faltan" : "falta"} ${unir(faltan)}. ${reservaDirecta ? "Con eso reviso que la sala esté libre y te la confirmo." : "Con eso te la envío."}`;
}
