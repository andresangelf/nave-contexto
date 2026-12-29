# Contrato nube ↔ puente (borrador)

La función `senal-mensajes` ya tiene dos puertas (avisos firmados de Meta y la app con `x-nave-llave`). Se agrega una **tercera**, con su propia llave, que no puede hacer nada más que lo de abajo.

Encabezado: `x-nave-agente: <llave>`. La nube guarda solo su huella (SHA-256), igual que con las llaves de las Macs. La llave del agente **no** sirve para enviar mensajes ni leer teléfonos o nombres.

| Acción | Entrada | Salida |
|---|---|---|
| `agente_reglas` | — | `{encendido, umbral, limite_por_hora, por_plantilla}` |
| `agente_pendientes` | `{limite}` | `{pendientes:[{mensaje_id, alias, adjuntos, ventana_abierta, bloqueado, autos_recientes, mensajes:[{autor,texto}]}]}` |
| `agente_resultado` | `{mensaje_id, accion, razon, plantilla, intencion, confianza, texto, envio?}` | `{nuevo}` |

Cuando `accion = "automatico"`, la **nube** (no el puente, no el modelo) vuelve a comprobar las reglas y recién ahí envía por el mismo camino de `whatsapp_responder` (mismo `envio` UUID, así un reintento no sale dos veces). Si las reglas cambiaron entre tanto, lo deja como `sugerir`.

Las acciones de la app (`leer_sugerencias`, `cerrar_sugerencia`, `cambiar_reglas`, `excluir`) van por la puerta de la app y solo las usa NAVE Señal.

Límites: el puente nunca recibe el teléfono, el nombre ni el identificador de la persona (en WhatsApp el identificador puede ser el propio número). Recibe un `alias` que la nube calcula con una sal guardada en el Vault (`senal_agente_sal`, que hay que crear al aplicar la migración).
