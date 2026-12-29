// Lo que la persona ya dijo de su reserva. El modelo solo ve los últimos 6 mensajes (así lo dice la política), y el recorrido es más largo.
// Se guarda en senal.reserva_avance y se borra a las 6 horas. Nunca incluye DUI ni correo.
const CLAVES = ["sala", "fecha_iso", "hora_decimal", "horas", "personas", "nombre", "distribucion", "empresa", "metodo_pago"];

export function paraGuardar(c: Record<string, string>): Record<string, string> {
  return Object.fromEntries(CLAVES.filter((k) => String(c[k] ?? "").trim()).map((k) => [k, String(c[k]).trim()]));
}
/// Lo que dijo ahora manda sobre lo anterior; un campo vacío no borra nada.
export function unirCampos(previos: unknown, ahora: Record<string, string>): Record<string, string> {
  const antes = typeof previos === "object" && previos !== null && !Array.isArray(previos) ? paraGuardar(previos as Record<string, string>) : {};
  return { ...antes, ...Object.fromEntries(Object.entries(ahora).filter(([, v]) => String(v ?? "").trim())) };
}
/// ¿Habla de la reserva que ya se guardó? Un «gracias» después de confirmar no debe volver a buscar sala. Es otra solo si cambia el día o la hora.
export function mismaReserva(ultima: any, c: Record<string, string>): boolean {
  if (!ultima) return false;
  return ["fecha_iso", "hora_decimal"].every((k) => !String(c[k] ?? "").trim() || String(c[k]).trim() === String(ultima[k] ?? "").trim());
}
