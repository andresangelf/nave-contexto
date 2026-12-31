// Cupos por distribución (Ángel, 31 dic). Solo rigen cuando agente_reglas.cupos_por_distribucion está encendido,
// que se hace al publicar el sitio nuevo (nube/17_activar_cupos.sql). Mientras tanto, todo sigue como antes.
export const CUPOS: Record<string, Record<string, number>> = {
  Hangar: { escuela: 36, auditorio: 70, coctel: 40, herradura: 24 },
  Voyager: { escuela: 16, auditorio: 23, reunion: 18, herradura: 8 },
  Atlantis: { escuela: 8, auditorio: 12, reunion: 8 },
  Artemis: { escuela: 8, auditorio: 12, reunion: 6 },
  "Founders Room": { escuela: 5, auditorio: 10, reunion: 10 },
  Eagle: { escuela: 12, auditorio: 15, reunion: 10, herradura: 8 },
  // «Sala» es como está hoy en las fotos; máximo 6 personas (Ángel, 31 dic).
  Garage: { escuela: 15, auditorio: 25, reunion: 13, coctel: 21, sala: 6 }, // con el sofá (4) y la silla café (1)
};
/** Aclaraciones que se dicen junto al cupo. */
export const NOTA_CUPO: Record<string, Record<string, string>> = { Garage: { escuela: "10 en mesa" } };
export const NOMBRE_DIST: Record<string, string> = { auditorio: "auditorio", escuela: "escuela", reunion: "reunión", coctel: "cóctel", herradura: "herradura", sala: "sala" };
const PARA: Record<string, string> = { auditorio: "charlas y presentaciones", escuela: "clases y talleres", reunion: "juntas y conversaciones en mesa", coctel: "convivios y eventos sociales", herradura: "talleres y presentaciones cara a cara", sala: "sala de estar, como en las fotos" };

let activo = false;
/** Se llama en cada ciclo con lo que dicen las reglas. */
export const usarCupos = (v: unknown) => { activo = v === true; };
export const cuposActivos = () => activo;

const sinMarcas = (x: string) => String(x).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\s*room\s*$/, "").trim();
const llave = (sala: string) => Object.keys(CUPOS).find((k) => sinMarcas(k) === sinMarcas(sala)) ?? "";
/** Lo más que cabe en la sala, en su mejor distribución. */
export const capacidadMax = (sala: string): number => Math.max(0, ...Object.values(CUPOS[llave(sala)] ?? {}));
/** Lo más que se reserva por chat: la sala más grande que no es el Hangar. */
export const MAX_POR_CHAT_NUEVO = Math.max(...Object.entries(CUPOS).filter(([k]) => k !== "Hangar").map(([, v]) => Math.max(...Object.values(v))));
export const MAX_POR_CHAT_ANTES = 16;
export const maxPorChat = () => (activo ? MAX_POR_CHAT_NUEVO : MAX_POR_CHAT_ANTES);
/** Distribuciones de esa sala donde caben las personas, de la más pequeña a la más grande. */
export const distribucionesPara = (sala: string, personas: number): string[] =>
  Object.entries(CUPOS[llave(sala)] ?? {}).filter(([, n]) => n >= personas).sort((a, b) => a[1] - b[1]).map(([d]) => d);

/** Texto para elegir distribución, solo con las que caben. Cada línea cabe en 80 caracteres para que «la 2» se entienda. */
export function distribucionCuposTexto(sala: string, personas: number, validas: string[]): string {
  const k = llave(sala), filas = validas.map((d, i) => `${i + 1}. Formato ${NOMBRE_DIST[d]} (hasta ${CUPOS[k][d]}${NOTA_CUPO[k]?.[d] ? `, ${NOTA_CUPO[k][d]}` : ""}): ${PARA[d]}`);
  return `¿Qué distribución te gustaría para la sala ${sala}? Para ${personas} ${personas === 1 ? "persona" : "personas"} puede armarse así:\n\n${filas.join("\n")}\n\nResponde con el número o con el nombre.`;
}
