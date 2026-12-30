# Tutorial para reservar una sala (30 dic 2026)

Video vertical de 46.4 s (1080×1920, 60 cuadros por segundo) que muestra cómo reservar una sala en https://cafe.nave.company. Es para redes y para enviar por WhatsApp.

Los videos están en la Biblioteca del proyecto, en `tutorial-reservar-sala/`. No van en este repo público porque llevan música con licencia.

- `NAVE_Tutorial_reservar_sala_1080x1920_60fps.mp4`: calidad completa, 30 MB.
- `NAVE_Tutorial_reservar_sala_ligero.mp4`: 15 MB, para WhatsApp.

## Estilo que pidió Ángel
«siempre con enfoque Motion Graphics, smooth, crisp, moderno y voz de eleven labs».

## Guion
1. ¿Necesitas una sala? Resérvala en cuatro pasos. Sin llamadas, y sin crear cuenta.
2. Uno. Entra a cafe.nave.company, y dinos cuántos son, qué día, a qué hora y por cuánto tiempo.
3. Dos. Mira las salas libres, con el precio total. Elige la tuya, revisa la hora y toca Reservar.
4. Tres. Escribe tu nombre, tu WhatsApp y tu correo. Tu hora queda apartada diez minutos mientras terminas.
5. Cuatro. Confirma. Y listo: este es tu pase de reserva.
6. Pagas en el local, antes de entrar. ¿Cambio de planes? Cancelar no cuesta nada.
7. Tu sala te espera. Nosotros ponemos el café.

## Voz y música
- Voz: «Luisa - Narrator» de ElevenLabs, modelo Eleven V4. La dirección se le escribe como «café punto náve punto cómpani».
- Música: «Zephyr Sounds» de Chill Cole, y efectos, de Epidemic Sound. Antes de publicar, confirmar que la licencia cubra las cuentas de NAVE.
- Mezcla: −14 LUFS, pico real de −1.1 dBTP o menos.

## Qué es real y qué es simulado
Las pantallas son las del sitio, capturadas el 30 de diciembre de 2026. La reserva se simuló y no quedó nada en el calendario. Valeria Campos, su teléfono, su correo y el código NV4821 son inventados. Si cambian las pantallas, los precios o las reglas de pago y cancelación, hay que actualizar el video.

## Código (`fuente/`)
- `index.html`: la animación, con una función `seek(t)` que dibuja cualquier instante. Usa las pantallas guardadas en `pg/` y las fotos de `img/`.
- `render.js`, `all.sh` y `l.txt`: render en cuatro partes, con Playwright y ffmpeg. Esperan la carpeta de la animación en http://localhost:8099.
- `mix.py`: mezcla de audio. Los audios no están aquí.
- `cap.js` y `lib.js`: captura de pantallas con los envíos al sitio bloqueados o simulados.
- `cover.js`: portada.
- Faltan las fuentes Standerd y Lenia Mono, que `s.css` busca en `fonts/`.
