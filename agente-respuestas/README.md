# agente-respuestas

Agente temporal de NAVE Señal: propone o envía respuestas de WhatsApp usando plantillas aprobadas. Corre en Supabase y llama a OpenAI con una llave. Plan completo en [PLAN.md](PLAN.md).

- `nube/04_agente.sql`: tablas, función `senal_agente` y tareas programadas. Sin aplicar.
- `nube/05_plantillas.sql`: las 14 plantillas, generado con `node generar_plantillas.ts`.
- `funcion/`: Edge Function `senal-agente` (Deno) y su lógica. Sin desplegar.
- `funcion/probar.ts`: pruebas con mensajes inventados: `node --test funcion/probar.ts`.

Secretos de la función: `OPENAI_API_KEY` (obligatorio) y `OPENAI_MODEL` (opcional). Nunca en el repositorio.
