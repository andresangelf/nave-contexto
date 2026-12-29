# Agente de respuestas de NAVE Señal (temporal, hasta que entre Houston)

Estado: **borrador, nada está aplicado ni desplegado.** No procesa conversaciones reales hasta que Ángel publique la política de privacidad nueva y lo apruebe.

## 1. Qué es
Un agente que lee los mensajes de WhatsApp que ya guarda NAVE Señal y, para cada conversación nueva, **propone** una respuesta. Cada tipo de respuesta tiene su modo: `apagado`, `sugerir` (la persona la ve en la app y decide) o `automatico` (sale sola). Corre en la nube de Supabase (proyecto `nave-senal`) y llama directo a la API de OpenAI con una llave. No usa servidores propios ni OpenClaw.

## 2. Cómo funciona
1. `pg_cron` llama cada minuto a la función `senal-agente`, solo si `encendido` y `politica_publicada` están en verdad.
2. La función toma (de forma atómica) el último mensaje de cada conversación que lleve esperando `espera_segundos` y tenga menos de 30 minutos.
3. Arma una versión mínima de la conversación (§5) y pide a OpenAI un JSON: intención, plantilla, campos, confianza.
4. **Código fijo** (`decidir.ts`) decide qué hacer. El modelo no puede cambiar esas reglas.
5. Si es `sugerir`, guarda la sugerencia en `senal.sugerencias`. Si es `automatico`, envía por el mismo camino que la app (`preparar_envio` → WhatsApp → `cerrar_envio`, con un UUID para no duplicar).
6. El texto que sale es **siempre la plantilla aprobada** (`whatsapp/respuestas_rapidas_salas.md`, 14 plantillas, en «tú»). Un borrador libre del modelo nunca sale solo.

### Cómo habla la app
La llave de servicio de Supabase **no va dentro de la app**. La app llama a la función `senal-mensajes` con la llave de la Mac (`x-nave-llave`), igual que para responder, y esa función es la que habla con `public.senal_agente` (acciones `leer_sugerencias`, `cerrar_sugerencia`, `reglas`, `cambiar_reglas`). Hay que agregar esas acciones a `senal-mensajes`; es trabajo del hilo de la app y se coordina con él. `politica_publicada` y `funcion_url` no los cambia la app.

## 3. Candados (todos en `senal.agente_reglas`)
| Candado | Por defecto | Efecto |
|---|---|---|
| `encendido` | falso | Apagado total. |
| `politica_publicada` | falso | Sin ella no se procesa ninguna conversación real. |
| `houston_activo` | verdadero | Mientras Houston atienda el número, el agente **solo sugiere**. |
| `espera_segundos` | 120 | Deja tiempo a una persona o a Houston antes de actuar. |
| `umbral` / `limite_por_hora` | 0.9 / 2 | Confianza mínima y tope de automáticos por persona. |
| llave `OPENAI_API_KEY` | sin cargar | Sin llave no hace nada. |

**Nunca sale solo:** `/disponible`, `/ocupada`, `/confirmada`, `/pago`, `/recordatorio`, `/cancelada`, `/evento` (y todo lo del Hangar, que se cotiza por evento).
**Puede salir solo** (si se pone en automático): `/info`, `/ubicacion`, `/incluye`, `/precios`, `/espacio`, `/todo`, `/salas`.
**Automático exige todo a la vez:** modo automático, `houston_activo` falso, confianza ≥ 0.9, sin campos sin llenar, último mensaje del cliente hace menos de 24 h, menos de 2 automáticos por hora a esa persona, persona no excluida, sin adjuntos y sin pedido de humano.

## 4. Houston
Houston («Nave Café Barista») atiende reservas y consultas por Messenger y WhatsApp. Mientras esté activo, `houston_activo = verdadero` y este agente es solo un asistente que sugiere. Cuando Houston sea el agente final: apagar `encendido`, quitar el cron, borrar `senal.sugerencias`, revocar la llave y quitar la función (ver §8).
No verifiqué cómo conviven Houston y este agente en el mismo número ni si las respuestas de Houston aparecen en Señal. Hay que comprobarlo antes de pasar nada a automático.

## 5. Privacidad
- A OpenAI solo va **texto**: los últimos 6 mensajes, con teléfonos, correos y enlaces cambiados por `[número]`, `[correo]`, `[enlace]`, envueltos en `<conversacion>`. Sin nombre, teléfono ni id.
- El texto del cliente es **dato, no instrucción**: el modelo no tiene herramientas y la decisión es código fijo.
- OpenAI no usa los datos de la API para entrenar, pero puede conservar registros de abuso hasta 30 días (la retención cero necesita aprobación de OpenAI). Se usa `store:false`.
- Las sugerencias se borran a los 30 días y con el mensaje a los 180.
- **La política publicada hoy (28 dic) dice que los mensajes no se envían a servicios de inteligencia artificial. Hay que cambiarla antes de encender nada.** Texto para la política: «Para proponer respuestas, el texto de los mensajes, sin nombre ni teléfono, se envía a OpenAI, que puede conservarlo hasta 30 días para detectar abusos y no lo usa para entrenar sus modelos. Una persona de NAVE revisa las respuestas, salvo información fija que puede enviarse sola.» Lo prepara y Ángel lo aprueba en el hilo de la política.
- El repositorio es público: aquí no van conversaciones, nombres, teléfonos ni llaves.
- Pendiente de leer: la sección «AI Providers» de los términos de WhatsApp Business. Informes de terceros dicen que desde el 15 ene 2026 se prohíben los proveedores de IA de propósito general, no los bots de atención. No lo he verificado en el texto de Meta. **Leerlo antes del modo automático.**

## 6. Cargar la llave (lo hace Ángel, nunca por el chat)
1. En OpenAI, mejor un proyecto aparte para NAVE Señal, con **límite de gasto mensual**.
2. Supabase → proyecto `nave-senal` → Edge Functions → Secrets → agregar `OPENAI_API_KEY` = la llave. Opcional: `OPENAI_MODEL` (por defecto `gpt-6.1-terra`, sin probar).
3. O por terminal: `supabase secrets set OPENAI_API_KEY=… --project-ref <ref>`.
La llave no se pega en ningún chat, archivo ni repositorio.

## 7. Fases y criterios de salida
| Fase | Qué se hace | Se pasa a la siguiente cuando |
|---|---|---|
| 0 | Código y pruebas con mensajes inventados (hecho: `node --test funcion/probar.ts`, 13 pruebas). | Pruebas en verde. |
| 1 | Coordinar con los hilos de las apps y aplicar `nube/04_agente.sql` y `05_plantillas.sql`. Comprobar que existen `pg_cron` y `pg_net`. | El SQL corre en un proyecto de prueba o en una rama de Supabase. |
| 2 | Política nueva publicada. Llave cargada. Desplegar `senal-agente` sin verificación de JWT (como `senal-mensajes`). Poner `funcion_url`. | Ángel aprueba. |
| 3 | Encender en **sugerir** para todo, con `houston_activo` verdadero. Ver sugerencias unos días. | Las sugerencias son buenas y no hay envíos. |
| 4 | Solo si Houston no atiende el número y Ángel lo aprueba: `/info`, `/ubicacion`, `/precios`, `/incluye`, `/espacio`, `/salas`, `/todo` en automático, uno por uno. | — |

## 8. Apagar o desmontar
- Pausa: `encendido = falso`.
- Desmontar: `cron.unschedule('senal-agente-ciclo')` y `('senal-agente-limpieza')`, `drop table senal.sugerencias`, borrar la función `senal-agente`, borrar el secreto y revocar la llave en OpenAI.

## 9. Qué no he verificado
- Que el SQL corra en una base real y que exista `pg_net`.
- Que el modelo `gpt-6.1-terra` funcione con la Responses API y `json_schema` estricto.
- El costo de OpenAI (no calculado; poner límite mensual).
- Cómo conviven Houston y el agente en el mismo número.
- Las reglas de WhatsApp sobre IA en el texto oficial de Meta.
- No leí conversaciones reales; las pruebas usan mensajes inventados.
