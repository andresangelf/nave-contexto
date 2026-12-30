# Story: reserva en la web o por WhatsApp (30 dic 2026)

Story vertical de 33.5 s (1080×1920, 60 cuadros por segundo). Presenta https://cafe.nave.company y cuenta que la misma reserva se puede hacer por WhatsApp, al 2501 5032. Ángel la pidió como un video corto para stories y, al ver la primera versión, pidió que el mensaje fuera que ya puedes reservar tu sala para el próximo año. Esta es la versión 2.

Los videos están en la Biblioteca del proyecto, en `story-web-y-whatsapp/`. No van en este repo público porque llevan música con licencia.

- `NAVE_Story_reserva_2027_1080x1920_60fps.mp4` y `NAVE_Story_reserva_2027_ligero.mp4`: dicen «el próximo año», así que sirven hasta el 31 de diciembre.
- `NAVE_Story_reserva_2027_desde_enero_1080x1920_60fps.mp4` y `NAVE_Story_reserva_2027_desde_enero_ligero.mp4`: iguales, pero dicen «este nuevo año».
- `NAVE_Reserva_2027_WhatsApp_4x5.mp4` y `NAVE_Reserva_2027_WhatsApp_4x5_desde_enero.mp4`: el mismo video en 4:5 (1080×1350) y ligero, para mandarlo por WhatsApp.
- Los dos archivos `NAVE_Story_web_y_WhatsApp_…` son la primera versión.

Los textos y lo que hay que leer quedan entre los 250 px de arriba y los 384 px de abajo, donde Instagram pone sus botones.

## Imágenes del paquete
- `NAVE_Arte_story_enlace_reserva_1080x1920.png`: imagen fija para stories, con el teléfono en el sitio. El sticker de enlace va entre las cuatro esquinas ámbar. Enlace: https://cafe.nave.company
- `Destacada_Reservar_9x16.png`: portada de la historia destacada, a juego con Horarios, Parqueo y Salas de `ig-systems/salas-5x4/00_Portadas_destacadas/salas_v2/`.
- `Destacada_Reservar_linea_9x16.png`: la misma, a juego con el juego `estilo_linea`.
- Nombre sugerido para la destacada: «Reservar».

## Guion
1. Ya puedes reservar tu sala para el próximo año. (Desde enero: «para este nuevo año».)
2. En cafe.nave.company ves las salas libres, con fotos y precio total. Elige la tuya, confirma, y recibe tu pase.
3. ¿Prefieres escribir? Haz la misma reserva por WhatsApp. Dinos qué día, a qué hora, y cuántos son. Elige tu sala, danos tus datos, y confirma con un sí.
4. En la web, o por WhatsApp. Empieza el año con tu sala lista.

## Qué es real y qué es simulado
- Las pantallas son las del sitio, capturadas el 30 de diciembre, con la fecha cambiada al martes 9 de febrero. En enero el agente suma 30 minutos extra al resumen y el sitio no, y la story dice que es la misma reserva.
- El chat es simulado. Sus mensajes salen de los textos del agente en `agente-respuestas/funcion/`, algunos acortados. Es una conversación resumida: el agente también pregunta por el formato de la sala antes de pedir los datos.
- Valeria Campos, su correo y el código NV4821 son inventados. No se creó ninguna reserva.
- Antes de publicarla conviene hacer una reserva real de prueba por WhatsApp, porque el agente todavía no ha hecho ninguna.
- El sitio y el agente reservan con hasta 60 días de anticipación. El 30 de diciembre eso llega hasta el 28 de febrero de 2027, no a todo el año. Por eso el cierre dice «Reserva con hasta 60 días de anticipación».
- No se menciona el Hangar, los grupos de más de 10 ni los pedidos de café, porque esos casos pasan a una persona.

## Voz y música
- Voz: «Luisa - Narrator» de ElevenLabs, modelo Eleven V4.
- Música: «Zephyr Sounds» de Chill Cole, y efectos, de Epidemic Sound. Confirmar que la licencia cubra las cuentas de NAVE.
- Mezcla: −14 LUFS.

## Código (`fuente/`)
`story.html` usa las pantallas de `pgs/` y, del tutorial (`../tutorial-reservar-sala/fuente/`), las imágenes de `img/` y `s.css`. `story.html?45` hace el encuadre 4:5 (con `H=1350` al renderizar). `story.html?enero` y `mix.py enero` hacen la variante de enero. `render.js` espera la carpeta en http://localhost:8099. Faltan las fuentes y los audios.
