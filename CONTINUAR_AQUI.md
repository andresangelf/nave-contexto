# CONTINUAR AQUÍ · nota para otro Claude de Ángel

Última actualización: 28 dic 2026. Este es el único punto de entrada para retomar el trabajo si el agente anterior se quedó sin créditos. El repo es público: no pongas claves, tokens ni datos de clientes.

## Cómo retomar

1. Lee `README.md` y `NAVE_Documento_Maestro.md` (referencia de marca).
2. Lee esta nota completa y, de las secciones de abajo, la del trabajo que vayas a seguir.
3. Habla en español. Ángel es quien decide. Los textos de la web y del agente Houston van **de tú**, no de vos.
4. Todo contexto o archivo nuevo se sube a este repo (`andresangelf/nave-contexto`). Videos de más de 100 MB quedan fuera.
5. Los colores de cualquier arte salen de la paleta NAVE. Nada de degradados suaves en fondos (solo colores sólidos con tramas).
6. Lo irreversible (producción, mensajes a terceros, borrados) se confirma con Ángel antes.

## Dónde está cada cosa

- Reservas y Café (rediseño): carpeta `web-reservas/` (compilado en `web-reservas/compilado/`, UI en `ui-alternativa/`, datos de salas en `datos_vigentes_salas.md` y `salas_datos_actuales.json`, revisión UX en `revision_ux_reserva_de_salas.md`).
- Código de la web nueva: repo https://github.com/andresangelf/nave-new-cafe (público, rama main). Vercel despliega solo con cada push: https://nave-new-cafe.vercel.app. Su nota propia es `NOTAS_PARA_CONTINUAR.md` en ese repo.
- App de macOS para publicar en redes: carpeta `app-senal/` (código, servicio en la nube, guía de conexión y capturas).
- Otras carpetas: `ig-systems/`, `contenido-systems/`, `liftoff-2027/`, `menu-figma/`, `marca/`, `lanzamiento/`, `mujeres-recap/`, `video-lanzamiento/`, `cafe-bienvenida/`, `cafe-stories/`.
- Hangar en 3D, con medidas reales y capacidad por distribución: carpeta `hangar-3d/`.
- Sala Voyager en 3D, en formato escuela con el mobiliario real: carpeta `voyager-3d/`.

## Decisiones vigentes de Ángel (ganan sobre notas viejas)

- Agente Houston y todo el sitio hablan de **tú**.
- Los casos que el agente no resuelve los atiende **marketing**.
- ESI: muestran el carné al llegar; sin carné pagan completo (10% estudiantes).
- Días cerrados 24, 25, 31 dic y 1 ene, cada año.
- Hangar: 70 personas también en escuela y cóctel, por ahora (provisional).
- Hangar (30 dic, reemplaza lo del 28): el agente dice «desde $60 por hora, según el evento», con IVA incluido, pide los datos y se lo pasa al equipo. No se reserva directo ni se da un total. Pendiente: que el sitio cafe.nave.company diga «desde» en vez de $60 fijos (se cambia en su panel; la API no lo permite).
- Calendario único (30 dic): cafe.nave.company. Lo que se toma por teléfono o en persona se anota allí. La hoja de reservas es solo para consultar y ya no acepta reservas nuevas.
- Agente de WhatsApp (30 dic): contesta solo a clientes nuevos y a los chats que Ángel devuelva con «Devolver a la IA».
- Menú: ya no van Órbita, Houston (bebida), pan con pollo, pupusa revuelta ni semita de piña. Pie de **higo**. Valen los precios del menú, no los del sitio.
- Factura: cuatro datos: NRC, nombre, correo y teléfono.
- Código de reserva con formato como NV4821.
- Host también bloquea salas. No hay cerraduras electrónicas (no prometer PIN ni apertura). Montajes del Hangar: auditorio, escuela y cóctel, sin capacidad por montaje inventada.
- Historias de NAVE Café (28 dic): nada interactivo por ahora (encuestas, quiz, preguntas). Todas invitan a venir, pedir o reservar.
- NAVE Café reabre el sábado 2 de enero de 2027, y el 2501 5032 sigue vigente para WhatsApp y llamadas (28 dic).
- Fuentes Standerd y Lenia Mono: Ángel dice que tienen licencia y pidió subirlas al repo público; ya se sirven en producción.

## Pendientes que solo Ángel puede resolver

- Plazo de respuesta de marketing para los casos (propuesta: menos de una hora con el café abierto).
- Cómo se atiende la barra y si el código de barras del pase se lee al llegar.
- Qué capacidad del Hangar se publica. Según el plano (29 dic) caben 70 en auditorio, 32 en escuela y 40 sentadas en cóctel, o unas 70 si 30 se quedan de pie. El dato provisional de 70 no se cumple en escuela.

No inventes esas respuestas: pregúntaselas.

## Estado por hilo (cada hilo actualiza su sección al cerrar un avance)

### 1. Rediseñar la web de reservas en Figma
- Archivo de Figma: `Ol6gNUSuwNLbNZyemQISgG`. Páginas: reservas y Café (nodo 1199:1019) y paneles de admin y host (nodo 1213:865). Claro arriba, oscuro abajo (+6600 en reservas, +4400 en paneles).
- Hecho (22 dic, noche): los cuatro pasos, Mi reserva, descuento de ESI, llegada desde el chat, factura con cuatro datos (1259:15944), Café con todo el pedido, y paneles. Lo último: pedidos de Café para el equipo (lista 1261:3774, pedido abierto 1262:3990, marcar agotado 1262:4155), en computadora, celular y oscuro. Todos los textos están de tú.
- Entregado: 162 pantallas en `web-reservas/NAVE_Cafe_reservas_y_paneles_UI.zip`, y sueltas en `web-reservas/ui-alternativa/` y `ui-alternativa/paneles/`, cada una con su LEEME.md.
- Decidido el 22 dic: para llevar se paga al recoger y lo de la sala, junto con la reserva; el aviso de «listo» lo escribe el equipo a mano, el sistema no lo envía; leche vegetal en bebidas con leche, jarabe en todas y shot en las que llevan café.
- Falta: el visto bueno de Ángel. La segunda tanda de funciones (C2, C5, A3, A4, A5, H3, H4 y H5 de `web-reservas/compilado/funciones_que_faltan.md`) no se empieza hasta que él la pida.
- Al seguir: Ángel edita la página de reservas a mano, así que lee cada pantalla antes de cambiarla. Le gustan el texto suelto en filas amplias, los fondos sólidos, los cortes de esquina de 4 a 6 px y los puntos pequeños. No le gustan los cuadros pequeños ni el amarillo en degradados. El naranja solo marca el botón para avanzar. Si cambias algo, vuelve a exportar y a armar el ZIP.

### 2. Construir la nueva web de reservas (código)
- Hecho (23 dic): flujo completo de reserva, paneles admin y host, /reserva/:ref, ESI, casos, Café con sumar/quitar, tamaño y extras, Tu pedido, confirmar (para llevar o a sala, factura con NRC, nombre, correo y teléfono) y pedido recibido con cancelar. Carrito comparado con `Cafe_*.png` en computadora y celular. **Todos los textos de la web ya están en tú** (commit 1e81885). Pie de higo, fuentes servidas en producción. Todo es **demostración** con datos inventados, y lo dice en pantalla.
- También hecho: pantalla Pedidos del equipo (`/admin/pedidos`, `/host/pedidos`: Recibido, En preparación, Listo, detalle, marcar agotado), factura con campos en el paso 3, «Quiero pedir algo de la barra» (abre `/cafe?sala=CÓDIGO`). Pedidos y agotados viven en el navegador (demo).
- Falta: comparar Pedidos con Figma en detalle (oscuro y celular); conexión a datos reales cuando haya acceso al sistema de cafe.nave.company.
- Dónde seguir: `NOTAS_PARA_CONTINUAR.md` en nave-new-cafe.

### 3. Compilar correcciones de web y mensajes (paquete para Osmaro)
- Hecho: paquete único (ZIP con `00_EMPEZAR_AQUI.md`, contrato de integración, compilado, recursos) entregado y actualizado con las dos aclaraciones de hoy. Osmaro es quien desarrolla el sistema real.
- Lo urgente en el sitio actual: cerrar 24, 25 y 31 dic y 1 ene, y que «Guardar cambios» guarde solo lo tocado.
- Versión final del ZIP entregada (23 dic, código en commit 1042cfa, 166 pantallas). Cerrado: marketing atiende los casos, factura con cuatro datos, carrito (pago, aviso manual, extras). Falta: plazo de respuesta de marketing, cómo se atiende la barra y si se lee el código de barras del pase. El carrito se conecta después de las reservas.
- Dónde seguir: `web-reservas/compilado/` (`00_EMPEZAR_AQUI.md`, `CONTRATO_DE_INTEGRACION.md`, `funciones_que_faltan.md`).

### 4. App para publicar en redes (NAVE Señal)
- Decidido por Ángel (28 dic): Facebook e Instagram ahora, LinkedIn y TikTok pendientes pero previstas; se publica **con la nube** para que salga con la Mac apagada.
- Hecho: versión 1.3.3 (30 dic), con el botón «Devolver a la IA» en las conversaciones de WhatsApp que lleva una persona: la IA contesta desde el próximo mensaje y se puede deshacer. La 1.3.2 quedó en la Mac de Ángel el 29 dic (quita las contraseñas del Llavero en cada actualización, agrega `/distribucion` y aclara los mensajes que WhatsApp no entrega), conectada con las páginas de Café y Systems. La app de Meta «Nave Señal» está publicada (es aparte de «Nave Café Barista», la de Houston, que no se toca). La primera publicación real salió el 28 dic a las 12:30 p. m.: una historia de Café en Instagram y Facebook, desde la nube. Ya incluye mensajes de WhatsApp, Facebook e Instagram, resultados de campañas y redes con exportación a CSV, y volver a vincular una sola página.
- El 29 dic Meta desconectó dos veces el WhatsApp de Café de la nube, y Ángel lo reconectó las dos (la última, antes de las 3:19 p. m.). Meta no dice la causa. Desde entonces «Nave Café Barista» no aparece suscrita a la cuenta, así que Houston no recibiría mensajes. La app avisa si se repite y trae los pasos. Detalle en `app-senal/ESTADO.md`.
- WhatsApp ya recibe y responde mensajes reales, y muestra lo que se contesta desde el celular. Las respuestas de salas (`whatsapp/respuestas_rapidas_salas.md`) están cargadas en la app desde el 28 dic; si cambia el archivo, hay que cambiarlas también en la app. Desde la 1.2.0 (29 dic), en la caja de respuesta `/` escribe una respuesta guardada, `@` escribe datos del chat como el nombre, y hay formato de WhatsApp e imágenes. El servicio que envía fotos por WhatsApp está publicado en la nube; falta ver salir la primera foto real. No registrar el 2501 5032 en la API.
- Reservas por WhatsApp (29 dic, noche): publicado el recorrido completo en conversaciones nuevas, con salas libres, fotos, distribución, datos y confirmación. Falta verlo con una conversación real. Cómo funciona y cómo apagarlo: `agente-respuestas/README.md`.
- La IA de `agente-respuestas/` contesta sola la información fija en conversaciones nuevas desde el 29 dic a las 2:51 p. m.; en las demás solo sugiere. Se controla en Ajustes, Respuestas con IA, y se apaga con ese interruptor. Desde la 1.3.1 la lista y cada conversación muestran si la lleva la IA, si necesita una persona, si falta responder y si hay una reserva hecha.
- Falta: elegir la cuenta publicitaria y destrabar los mensajes de Instagram: Meta rechazó la verificación del negocio «Nave Company» el 28 dic (el nombre legal no coincide con el documento y falta la dirección), hay que volver a enviarla y pedir la revisión de `instagram_manage_messages`. La solicitud no se ha enviado. Detalle y qué depende de Ángel en `app-senal/ESTADO.md`.
- Decidido por Ángel: las conversaciones se guardan 180 días, en la Mac y en la nube. La política publicada dice lo mismo, así que no se cambia una sin la otra.
- Dónde seguir: `app-senal/ESTADO.md`, `app-senal/README.md` y `app-senal/recursos/Guia de conexion.md`.

### 5. Historias de NAVE Café
- Hecho (28 dic): 15 historias del martes 29 de diciembre al viernes 1 de enero y dos artes (cerrado y año nuevo), entregadas a Ángel. Están en `cafe-stories/fin-de-ano-2026/`, con notas, los datos que usa cada una y el código. Cada video se llama `STORY_NÚMERO_FECHA_HORA.mp4`, como pidió Ángel el 29 de diciembre, y las horas están en `Horarios_de_publicacion.md`.
- Falta: el visto bueno de Ángel y que confirme si la historia 03 se sube aquí, porque salen cuatro personas reconocibles.
- Dónde seguir: `cafe-stories/fin-de-ano-2026/README.md`.

### 6. Hangar en 3D
- Hecho (29 dic): el Hangar modelado sobre el plano acotado que mandó Ángel (salas 7, 8 y 9 unidas) y tres distribuciones: cóctel, escuela y auditorio. Hay una carpeta por distribución con tres vistas (desde arriba, desde la entrada y desde el fondo) y todo junto en `Hangar_3D_imagenes.zip`.
- Falta: el visto bueno de Ángel y que diga si se corrige la capacidad publicada.
- Dónde seguir: `hangar-3d/README.md`, con las medidas, las capacidades y cómo cambiar las imágenes. El plano no se subió aquí; está en la Biblioteca del proyecto.

### 7. Sala Voyager en 3D
- Hecho (29 dic): Voyager modelada con las dos fotos y el plano que mandó Ángel, solo en formato escuela, como pidió. La versión que vale es la de 16 personas: 8 mesas con ruedas y 16 sillas naranjas como las de la sala, en tres vistas (desde arriba, desde la entrada y desde el fondo). También queda la primera, de 12 personas, más cómoda y con la pizarra.
- Falta: el visto bueno de Ángel y medir el muro de la ventana. Las fotos dan 4.23 m y el plano, a escala, 3.86 m: con el ancho del plano no caben 16. En las fotos se ven 6 mesas y 7 sillas, así que para 16 faltarían 2 mesas y 9 sillas. Hoy se publica para 10 personas.
- Dónde seguir: `voyager-3d/README.md`. El plano no se subió aquí; está en la Biblioteca del proyecto.

## Cómo seguir sin contexto

Abre un hilo nuevo en el proyecto NAVE de claude.ai/code, pega «Lee CONTINUAR_AQUI.md en andresangelf/nave-contexto y sigue con [el trabajo]», y adjunta el repo. Trabaja con Sonnet 5.6 u Opus 5.6 según el uso, como pidió Ángel.

- (hilo 2, 23 dic) Cerrado por Ángel: para llevar se paga al recoger y a la sala con la reserva; el aviso «listo» por WhatsApp es manual (el sistema no envía nada); extras como en `src/lib/pedido.tsx`.

### NAVE Señal · política de privacidad (28 dic)
- Publicada en Vercel (proyecto `nave-senal-privacidad`): https://nave-senal-privacidad-angel-b9fe.vercel.app/privacidad-senal/ y https://nave-senal-privacidad-angel-b9fe.vercel.app/eliminar-datos-senal/ (para los campos de Meta). Textos en `app-senal/privacidad/`.
- Decisiones de Ángel: contacto marketing@nave.company, borrado a pedido en 30 días, conversaciones 180 días (WhatsApp en Supabase us-east-1 y Mac; FB/IG solo en Mac). 29 dic 2026: política v2 con uso de IA (OpenAI por API desde Supabase; Claude con ajuste de entrenamiento apagado, solo conversaciones posteriores). Si cambia algo en la app, actualiza los textos y vuelve a desplegar.
- Dirección corta de la política (29 dic): https://nave-privacidad.vercel.app/privacidad (alias del mismo proyecto Vercel `nave-senal-privacidad`, con una ruta `/privacidad` que reescribe a `/privacidad-senal/`). Las direcciones anteriores siguen abiertas porque están registradas en Meta. Página de eliminación: https://nave-privacidad.vercel.app/eliminar-datos-senal/.

### Tutorial para reservar una sala (30 dic)
- Hecho: video vertical de 57 s en motion graphics (versión 2, con entrada nueva y ritmo más pausado, como pidió Ángel), con las pantallas reales de cafe.nave.company y voz de ElevenLabs, en versión completa y ligera, con portada y textos. Están en la Biblioteca del proyecto, en `tutorial-reservar-sala/`; aquí van el guion, la portada, los textos y el código.
- Falta: el visto bueno de Ángel y confirmar que la licencia de Epidemic Sound cubra las cuentas de NAVE.
- Dónde seguir: `cafe-stories/tutorial-reservar-sala/README.md`.

### Story: reserva en la web o por WhatsApp (30 dic)
- Hecho: versión 2, con el mensaje que pidió Ángel: ya puedes reservar tu sala para el próximo año. Dura 33.5 s y hay una variante que dice «este nuevo año» para publicarla desde enero. También está en 4:5 para mandarla por WhatsApp. El paquete suma una imagen fija con espacio para el sticker de enlace y la portada de la destacada «Reservar». Los videos están en la Biblioteca del proyecto, en `story-web-y-whatsapp/`; aquí van el guion y el código.
- Falta: el visto bueno de Ángel y una reserva real de prueba por WhatsApp antes de publicarla.
- Ojo: hoy solo se reserva con hasta 60 días de anticipación, no todo 2027.
- Dónde seguir: `cafe-stories/story-web-y-whatsapp/README.md`.
