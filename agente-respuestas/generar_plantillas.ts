// Genera nube/05_plantillas.sql desde whatsapp/respuestas_rapidas_salas.md. Uso: node generar_plantillas.ts
import { readFileSync, writeFileSync } from "node:fs";
import { parsearPlantillas } from "./funcion/plantillas.ts";
const md = readFileSync(new URL("../whatsapp/respuestas_rapidas_salas.md", import.meta.url), "utf8");
// Precio del Garage sin confirmar: el agente no lo da. Se quita solo de la versión del agente, no de whatsapp/respuestas_rapidas_salas.md.
const sinGarage = (t: string) => t.replace("• *Garage*: hasta 10 personas, $30\n", "").replace("Voyager $20, Eagle $25 y Garage $30", "Voyager $20 y Eagle $25");
const filas = [...parsearPlantillas(md)].map(([c, t0]) => {
  const t = sinGarage(t0);
  if (t.includes("$nave$")) throw new Error("texto con delimitador");
  return `  ('${c}', $nave$${t}$nave$)`;
});
writeFileSync(new URL("./nube/05_plantillas.sql", import.meta.url), `-- Generado por generar_plantillas.ts desde whatsapp/respuestas_rapidas_salas.md. No editar a mano.\ninsert into senal.agente_plantillas (comando, texto) values\n${filas.join(",\n")}\non conflict (comando) do update set texto = excluded.texto;\n`);
console.log(filas.length, "plantillas");
