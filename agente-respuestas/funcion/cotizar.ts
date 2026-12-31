import { capacidadMax, cuposActivos } from "./cupos.ts";
// La cuenta la hace este código, nunca el modelo. Tarifas y descuentos: GUIA_DEL_AGENTE.md.
export const SALAS: Record<string, { nombre: string; tarifa: number; capacidad: number }> = {
  artemis: { nombre: "Artemis", tarifa: 15, capacidad: 6 }, atlantis: { nombre: "Atlantis", tarifa: 15, capacidad: 6 },
  founders: { nombre: "Founders Room", tarifa: 15, capacidad: 6 }, voyager: { nombre: "Voyager", tarifa: 20, capacidad: 12 },
  eagle: { nombre: "Eagle", tarifa: 25, capacidad: 10 }, garage: { nombre: "Garage", tarifa: 30, capacidad: 16 },
};
const DESCUENTOS: Record<number, number> = { 8: 10, 16: 15, 30: 20 }; // horas -> %, con pago anticipado y no acumulables

export function cotizar(sala: string, horas: string, personas: string, vigente?: { tarifa: number; capacidad: number }): { sala: string; total: string; detalle: string; horas: string } | null {
  const fija = SALAS[String(sala).toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/\s*room\s*$/, "").trim()];
  // Con el sitio conectado, el precio y la capacidad son los del catálogo.
  const base = fija && cuposActivos() ? { ...fija, capacidad: capacidadMax(fija.nombre) || fija.capacidad } : fija;
  const s = base && vigente ? { ...base, tarifa: vigente.tarifa, capacidad: vigente.capacidad } : base;
  const h = Number(String(horas).replace(",", ".").replace(/[^\d.]/g, ""));
  const p = Number(String(personas).replace(/[^\d]/g, ""));
  if (!s || !Number.isFinite(h) || h < 0.5 || h > 30 || (h * 2) % 1 !== 0) return null;
  if (!Number.isFinite(p) || p < 1 || p > s.capacidad) return null;
  const d = DESCUENTOS[h];
  const total = Math.round(s.tarifa * h * (1 - (d ?? 0) / 100) * 100) / 100;
  const fmt = (n: number) => (Number.isInteger(n) ? String(n) : n.toFixed(2));
  return { sala: s.nombre, horas: fmt(h), total: fmt(total), detalle: d ? `$${s.tarifa} por hora, con ${d} % de descuento por pago anticipado` : `$${s.tarifa} por hora` };
}
