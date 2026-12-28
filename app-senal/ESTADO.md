# NAVE Señal: estado al 28 de diciembre de 2026, 12:40 p. m.

Versión 1.1, instalada en la Mac de Ángel. La app de Meta se llama «Nave Señal» y ya está publicada.

## Resumen

La app ya publica en las cuentas reales de NAVE Café. La primera publicación salió hoy a las 12:30 p. m.: una historia en Instagram y Facebook, enviada desde la nube. Los mensajes de Facebook ya se leen. Falta activar WhatsApp, elegir la cuenta publicitaria y revisar los mensajes de Instagram.

## Funciona con las cuentas reales

| Qué | Cómo se comprobó |
|---|---|
| Entrar con Facebook | Los 17 permisos quedaron aceptados |
| NAVE Café vinculada | Página de Facebook e Instagram @nave.cafesv, también en la nube |
| NAVE Systems vinculada | Página de Facebook, también en la nube. No tiene Instagram vinculado |
| Publicar a la hora desde la nube | Historia programada para las 12:30. Instagram la publicó a las 12:30:08 y Facebook a las 12:30:13 |
| Leer mensajes de Facebook de Café | Llegaron 29 conversaciones |

## Construido y probado solo con datos simulados

Pasa 94 comprobaciones del motor, 61 de la ventana, 16 de la nube y 13 de la recepción de WhatsApp. Ninguna usa cuentas reales.

- **Publicar post, carrusel, reel y texto.** Con la cuenta real solo se ha probado una historia.
- **Volver a vincular una página.** En Ajustes, Cuentas, cada marca tiene su botón. **Renovar** pide otra vez el permiso y conserva lo programado. **Cambiar a esta** pasa la marca a otra página y mueve lo que Facebook tenía programado. La otra marca no se toca.
- **Responder mensajes** de Facebook, Instagram y WhatsApp, con respuestas guardadas, archivo, búsqueda y avisos.
- **WhatsApp.** La nube ya está lista para recibir y enviar. Todavía no tiene ningún número.
- **Campañas.** Inversión, alcance, clics, costo por clic y conversaciones, por período y contra el anterior, con detalle por campaña.
- **Redes.** Visualizaciones, alcance, interacciones, visitas y seguidores, y las publicaciones con más interacción.
- **Exportar** el resumen o el día por día en CSV.

## Depende de Ángel

1. **Permitir el Llavero.** Al abrir Resultados o Cuentas, macOS puede preguntar si NAVE Señal puede usar sus claves guardadas. Escribe la contraseña de la Mac y elige **Permitir siempre**.
2. **Elegir la cuenta publicitaria** de cada marca. Resultados la pide la primera vez.
3. **Revisar los mensajes de Instagram.** La lectura no dio error, pero no llegó ninguna conversación. Lo primero que conviene revisar está en la app de Instagram, en la cuenta @nave.cafesv: Configuración, Mensajes y respuestas a historias, Controles de mensajes, Herramientas conectadas, **Permitir acceso a los mensajes**.
4. **Activar WhatsApp.** En Ajustes, Mensajes y resultados, elige el +503 2501 5032. La app muestra una dirección y una palabra que se pegan en Meta, en WhatsApp, Configuración, con los campos `messages` y `smb_message_echoes`. Después presiona **Empezar a recibir**. No registres el número en la API: saldría del celular.
5. **Vincular un Instagram a la página de Systems**, si se va a usar. Después, **Volver a vincular** en Systems.

## Puntos por confirmar

- **Acceso avanzado de Meta.** Su documentación lo pide para leer y responder a personas sin un rol en la app o en la página. Facebook ya entrega conversaciones de Café sin él. Si Instagram sigue vacío después del punto 3, o si una respuesta sale rechazada, hay que verificar el negocio y pedir la revisión de `instagram_manage_messages`, `pages_messaging` y `whatsapp_business_messaging`.
- **Responder después de 24 horas.** En Facebook e Instagram, Meta permite hasta 7 días con la función de agente humano, que también pide aprobación. Sin ella se responde dentro de las 24 horas.

## Pendiente

- **LinkedIn y TikTok.** El editor ya los incluye y la app avisa a la hora. Publicar solo depende de que cada red apruebe su acceso.
- **Permiso del Llavero en cada actualización.** La app tiene firma local, así que macOS vuelve a preguntar con cada versión nueva, una vez por cada clave. Se puede reducir a una sola pregunta guardándolas juntas.

## Límites conocidos

- Las historias salen como imagen o video. Meta no permite agregar música, encuestas, stickers ni enlaces por esta vía.
- WhatsApp no entrega conversaciones anteriores. Aparece lo que llegue desde que se active.
- El permiso de la persona vence el 26 de febrero de 2027. Afecta a campañas y WhatsApp, y se renueva entrando otra vez. Publicar y leer Facebook e Instagram no vence.
- La nube acepta archivos de hasta 50 MB.
- La app está en una sola Mac. Los mensajes de Facebook e Instagram se guardan solo ahí.

## Datos y privacidad

Los mensajes se borran a los 180 días, en la Mac y en la nube. Las claves están en el Llavero y en el almacén cifrado de la nube. La política de privacidad y la página para eliminar datos están publicadas. Houston y el WhatsApp del celular no cambiaron.

## Dónde está cada cosa

- App: `NAVE Señal.app`, en la carpeta APP MANAGEMENT del escritorio.
- Código: `app-senal/` en este repo. Para armarla, `app-senal/README.md`.
- Conexión con Meta, paso a paso: `app-senal/recursos/Guia de conexion.md`, y dentro de la app en Ajustes, Cuentas.
- Privacidad: `app-senal/privacidad/`.
