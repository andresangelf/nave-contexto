const DIAS = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];
const MESES = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];

export function diaLargo(iso: string | undefined): string | null {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(iso ?? ""));
  if (!m || +m[2] < 1 || +m[2] > 12) return null;
  const d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3]));
  return `${DIAS[d.getUTCDay()]} ${+m[3]} de ${MESES[+m[2] - 1]}`;
}

export function hora12(dec: number): string | null {
  if (!Number.isFinite(dec) || dec < 0 || dec >= 24) return null;
  const t = Math.round(dec * 60), h = Math.floor(t / 60) % 24, mi = t % 60;
  return `${h % 12 || 12}:${String(mi).padStart(2, "0")} ${h < 12 ? "a. m." : "p. m."}`;
}

export const horaDeCampo = (v: string | undefined): string | null => (/^\d{1,2}(\.5)?$/.test(String(v ?? "")) ? hora12(Number(v)) : null);
