// Prueba con el MODELO REAL (solo bajo demanda). Nada sale por WhatsApp ni se escribe en senal.reservas: base y envío simulados.
// Uso: PRUEBA_TOKEN=... node real.ts   (el token temporal se abre y se cierra en agente_reglas.token_prueba)
import { ciclo } from "./ciclo.ts";
import { readFileSync } from "node:fs";
import { INSTRUCCIONES } from "./instrucciones.ts";
import { parsearPlantillas } from "./plantillas.ts";
const MD = readFileSync(new URL("../../whatsapp/respuestas_agente.md", import.meta.url), "utf8");
const PL = Object.fromEntries(parsearPlantillas(MD));
const TODO_AUTO = Object.fromEntries(Object.keys(PL).map((k) => [k, "automatico"]));
const reglasBase = { encendido: true, politica_publicada: true, houston_activo: false, umbral: 0.9, limite_por_hora: 16, reservas_activas: true, por_plantilla: { ...TODO_AUTO, "/reservada": "automatico" } };
const LIB = [{ sala: "Eagle", tarifa: 25, capacidad: 10 }, { sala: "Garage", tarifa: 30, capacidad: 10 }, { sala: "Artemis", tarifa: 15, capacidad: 6 }, { sala: "Voyager", tarifa: 20, capacidad: 10 }];
const pendiente = () => ({ mensaje_id: "m1", marca: "cafe", contacto: "c1", telefono: "50370000000", adjuntos: false, autos_recientes: 0, bloqueado: false, ventana_abierta: true, nueva: true, humano: false, hubo_nave: false, mensajes: [] as any[] });
const URL_ = "https://paiucfqvbgfdzdmcxhxj.supabase.co/functions/v1/senal-agente-prueba";
// ---- Conversación de varios turnos: el chat crece, la ventana se recorta como en la base y el avance vive en «avance». ----
function conversacionReal(opts: { ventana?: number; telefono?: string | null; reservarRv?: (a: string, d: any) => any } = {}) {
  const transcript: { autor: string; texto: string }[] = [];
  const guardado = new Map<string, any>(); const fotos: string[] = []; const reservas: any[] = []; const prompts: string[] = []; const resultados: any[] = [];
  const ahora = () => new Date();
  const modelo = async (entrada: string) => {
    prompts.push(entrada);
    const r = await fetch(URL_, { method: "POST", headers: { "x-prueba": process.env.PRUEBA_TOKEN!, "Content-Type": "application/json" }, body: JSON.stringify({ entrada, instrucciones: INSTRUCCIONES }) });
    const j = await r.json(); if (!j.bruto) throw new Error(JSON.stringify(j).slice(0, 80)); return j.bruto;
  };
  const run = async (texto: string) => {
    transcript.push({ autor: "cliente", texto });
    const enviados: string[] = [];
    const pend = { ...pendiente(), ...(opts.telefono === null ? { telefono: null } : {}), mensajes: transcript.slice(-(opts.ventana ?? 6)), hubo_nave: transcript.some((m) => m.autor === "nave") };
    const agente = async (a: string, d: any = {}) => { if (a === "reglas") return { ...reglasBase }; if (a === "plantillas") return PL; if (a === "tomar") return { pendientes: [pend] }; if (a === "resultado") resultados.push(d); return {}; };
    const mensajes = async (a: string) => (a === "numero" ? { numero_id: "n", cuenta_id: "c", token: "t" } : a === "preparar_envio" ? { nuevo: true, contacto: "c1", telefono: "50370000000" } : {});
    const avance = async (a: string, d: any) => { const k = `${d.numero_id}|${d.contacto}`; if (a === "leer") return guardado.has(k) ? { existe: true, ...guardado.get(k) } : { existe: false }; if (a === "guardar") { guardado.set(k, { campos: d.campos, ultima: d.ultima, dui_intentos: d.dui_intentos, hecha: d.hecha }); } return { ok: true }; };
    const rvf = opts.reservarRv ?? ((a: string, d: any) => (a === "libres" ? { ok: true, libres: LIB } : (reservas.push(d), { ok: true, id: "r1", total: 40 })));
    await ciclo({ agente, mensajes, modelo, ahora, uuid: () => Math.random().toString(), vigente: async () => true, avance, reservas: async (a: string, d: any) => rvf(a, d),
      enviar: async (_n: any, _c: string, _t: any, t: string, foto?: string) => { if (foto) fotos.push(foto); enviados.push(t); transcript.push({ autor: "nave", texto: t }); return { id: "w" }; } });
    return enviados;
  };
  return { run, fotos, reservas, prompts, guardado, resultados, transcript };
}


const esc = process.env.ESC ?? "1";
const turnosPor: Record<string, string[]> = {
  "1": ["Hola, quiero reservar una sala mañana a las 3 de la tarde, somos 5", "por 2 horas", "la de $20", "escuela", "Marta Pérez, mi DUI es 12345678-4, empresa Café Pruebas S.A., correo marta@correo.test", "pago en efectivo", "gracias", "una duda, ¿tienen parqueo?"],
  "2": ["buenas, necesito una sala para mañana a las 9 am, somos 4, por 3 horas", "la 1", "reunión", "¿para qué necesitan el DUI?", "Luis Gómez, DUI 12345678-9, a título personal, luis@correo.test, tarjeta", "perdón, es 12345678-4", "gracias", "mi teléfono es 7123 4567"],
  "3": ["quiero reservar mañana a las 10, somos 3, 2 horas", "la 2", "auditorio", "Ana Ruiz, a título personal, ana@correo.test, efectivo, no tengo DUI"],
};
const k = conversacionReal({ ventana: 12, telefono: esc === "2" ? null : "50370000000" });
const turnos = process.argv.slice(2).length ? process.argv.slice(2) : turnosPor[esc];
for (const t of turnos) { const e = await k.run(t); const r = k.resultados.at(-1); console.log(`\nCLIENTE: ${t}\n${e.length ? e.map((x) => "NAVE: " + x).join("\n---\n") : `(no responde) [${r?.accion}: ${r?.razon}]`}${k.fotos.length ? `\n[fotos enviadas hasta ahora: ${k.fotos.length}]` : ""}`); }
console.log("\nRESERVAS (simuladas):", JSON.stringify(k.reservas.map((r) => ({ ...r, dui: r.dui ? "(ok)" : "", correo: r.correo ? "(ok)" : "" }))));
console.log("¿El modelo vio DUI/correo?:", k.prompts.some((p) => /12345678|marta@correo|luis@|ana@/.test(p)) ? "SÍ (mal)" : "no");
