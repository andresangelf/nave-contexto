// Respuestas aprobadas (whatsapp/respuestas_rapidas_salas.md). La nube las guarda en senal.agente_plantillas.

export function parsearPlantillas(md: string): Map<string, string> {
  const mapa = new Map<string, string>();
  let cmd: string | null = null, lineas: string[] = [];
  const cerrar = () => { if (cmd) mapa.set(cmd, lineas.join("\n").trim()); cmd = null; lineas = []; };
  for (const l of md.split("\n")) {
    const m = l.match(/^## (\/[a-z]+) · /);
    if (m) { cerrar(); cmd = m[1]; continue; }
    if (/^#{1,2} /.test(l)) { cerrar(); continue; }
    if (cmd && !l.startsWith("> Nota")) lineas.push(l);
  }
  cerrar();
  return mapa;
}

// Cambia [campo] por su valor. Devuelve los campos que quedaron sin llenar (la app llena [nombre] al abrir la sugerencia).
const CLAVES: Record<string, string> = { sala: "sala", fecha: "fecha", hora: "hora_inicio", total: "total", numero: "personas", horas: "horas", detalle: "detalle", distribucion: "distribucion", "otra sala": "otra_sala", "otra hora": "otra_hora" };
export function llenar(texto: string, campos: Record<string, string> = {}, nombre = ""): { texto: string; faltan: string[] } {
  const faltan = new Set<string>();
  let horas = 0; // «de [hora] a [hora]»: la primera es el inicio y la segunda el fin
  const salida = texto.replace(/\[([^\]]+)\]/g, (_, c: string) => {
    if (c === "nombre") { if (nombre) return nombre; faltan.add(c); return `[${c}]`; }
    const clave = c === "hora" ? (horas++ === 0 ? "hora_inicio" : "hora_fin") : CLAVES[c];
    const v = clave ? String(campos[clave] ?? "").trim() : "";
    if (v) return v;
    faltan.add(c); return `[${c}]`;
  });
  return { texto: salida, faltan: [...faltan] };
}
