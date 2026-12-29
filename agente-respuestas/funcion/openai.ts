// Llamada a la API de OpenAI (Responses). Sin guardar la respuesta en OpenAI (store: false).
import { CAMPOS, PLANTILLAS_VALIDAS } from "./decidir.ts";

const INTENCIONES = ["salas", "precios", "incluye", "disponible", "ocupada", "confirmada", "pago", "ubicacion", "recordatorio", "cancelada", "info", "evento", "espacio", "todo", "persona", "robot", "cotizacion", "reserva", "otro"];
export const ESQUEMA = {
  type: "object", additionalProperties: false,
  required: ["intencion", "plantilla", "campos", "borrador", "necesita_humano", "motivo", "confianza"],
  properties: {
    intencion: { type: "string", enum: INTENCIONES },
    plantilla: { type: "string", enum: ["", ...PLANTILLAS_VALIDAS] },
    campos: { type: "object", additionalProperties: false, required: [...CAMPOS], properties: Object.fromEntries(CAMPOS.map((k) => [k, { type: "string" }])) },
    borrador: { type: "string" }, necesita_humano: { type: "boolean" }, motivo: { type: "string" }, confianza: { type: "number" },
  },
};

export type PedirModelo = (entrada: string) => Promise<string>;
export function modeloOpenAI(llave: string, modelo: string, instrucciones: string, f: typeof fetch = fetch, uso?: (u: unknown) => void): PedirModelo {
  return async (entrada) => {
    const r = await f("https://api.openai.com/v1/responses", {
      method: "POST", headers: { Authorization: `Bearer ${llave}`, "Content-Type": "application/json" },
      body: JSON.stringify({ model: modelo, instructions: instrucciones, input: entrada, store: false, max_output_tokens: 700,
        text: { format: { type: "json_schema", name: "propuesta_nave", strict: true, schema: ESQUEMA } } }),
      signal: AbortSignal.timeout(40_000),
    });
    if (!r.ok) throw new Error(`openai ${r.status}`); // el cuerpo del error no se registra
    const j = await r.json();
    uso?.(j.usage);
    const partes = (j.output ?? []).flatMap((o: any) => (o.content ?? []).filter((c: any) => c.type === "output_text").map((c: any) => c.text));
    return partes.join("");
  };
}
