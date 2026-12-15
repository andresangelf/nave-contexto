# NAVE 01 · Video de lanzamiento con textos y SFX

Entrega del 8 de diciembre de 2026. Archivo final: `NAVE_video_lanzamiento_textos_sfx.mp4` (3840 × 2160, 24 fps, 59,54 s, H.264 + AAC 48 kHz).

## Cómo está hecho

- **Imagen base:** el máster ProRes sin texto (`NAVE 01 - VIDEO LANZAMIENTO - NO EFFECTS NOR TEXT.mov`). Los textos y composiciones se renderizaron en 4K con transparencia y se montaron encima.
- **Audio:** la pista original (voz + música) va intacta, sin ecualizar ni comprimir. Los SFX van en un bus aparte que baja solo cuando habla la voz (ducking por banda de voz) y un limitador final a −1 dBTP. Sonoridad integrada medida: −18,1 LUFS (la pista original sola mide −18,3 LUFS).
- **Tipografía y color:** Standerd para las frases (palabra por palabra con la voz), Lenia Mono para rótulos y cuenta regresiva. Crema sobre imagen, Espacio sobre fondos claros, Ámbar como único acento.
- **Cierre:** firma madre NΛVE (vector del Brandbook, nodo 643:886, en Crema) con «NAVE 01» debajo, como pidió Ángel.
- **Textos:** solo lo que dice la voz. Puntuación como en la transcripción.

## Textos y tiempos

Tiempos en segundos del video. «Entra» = la palabra aparece con la sílaba de la voz.

| Entra | Sale | Texto | Tratamiento |
|---|---|---|---|
| 0,74 → 2,62 | 3,86 | ¿Por qué una **nave?** | Palabra por palabra; «nave?» enorme en Espacio, letras que caen en su sitio |
| 8,33 → 10,78 | 11,36 | Nave nace de la necesidad / de tener un **aliado.** | Sobre negro: dos trayectorias de puntos que se encuentran en un punto Ámbar con anillos y grano |
| 12,36 → 13,84 | 15,12 | Uno que **eleve** tu **visión.** | «eleve» sube; «visión.» entra con enfoque (letras que se cierran) |
| 15,38 → 16,36 | 17,42 | Que **mueva** tus **RESULTADOS.** | «mueva» entra de lado; «RESULTADOS.» se descifra en Lenia Mono Ámbar |
| 17,62 → 19,20 | 19,95 | Que te impulse hacia lo que es **extraordinario.** | Sobre negro: salto a velocidad luz (estelas que aceleran), «extraordinario.» llega desde el fondo |
| 24,70 → 25,18 | 26,20 | Y te **transporte** | «transporte» viaja desde la derecha y sale por la izquierda con el corte |
| 26,18 → 27,29 | 29,38 | a esa mejor **versión.** | Con velo suave detrás para leerse sobre casete y carretes |
| 29,62 → 31,12 | — | La mejor versión / de tu **idea.** | Sobre negro: trayectoria de puntos que sube y enciende la idea |
| 31,96 → 34,30 | 34,86 | La mejor versión / de tu **negocio.** | Con el cohete B/N el texto pasa a Espacio; cada palabra se reafirma con la voz; «idea.» se convierte en «negocio.» |
| 36,62 → 37,16 | 38,46 | Y más importante, | Arriba, pequeño |
| 38,92 → 40,44 | 42,60 | **tu** mejor versión. | Grande, una palabra por sílaba, «tu» en Ámbar |
| 43,72 → 45,72 | 46,84 | [ NAVE **01** ] / SE LANZA EN… | Rótulo de instrumento en Lenia Mono, tecleado con la voz |
| 47,04 | 48,95 | T–**3** | Cuenta en Lenia Mono con anillo de instrumento que avanza un tercio por número |
| 49,42 | 50,72 | T–**2** | |
| 50,92 → 51,17 | 51,55 | Y **tú…** | |
| 51,72 | 52,92 | T–**1** | |
| 53,10 → 54,06 | 54,66 | Estás listo para despegar. | Palabra por palabra |
| 54,84 | 55,84 | DESPEGUE. | Letras que despegan; en Espacio para leerse sobre el despegue y el destello blanco |
| 56,22 → 57,38 | fin | Firma NΛVE + «NAVE **01**» | Partículas que convergen al símbolo, destello Ámbar, NΛVE en cascada |

## SFX usados

| Golpe (s) | Momento | Archivo | Ganancia |
|---|---|---|---|
| 4.04 | corte Tierra → planetas | `whoosh_transition_light` | 0.5 |
| 8.00 | negro 'Nave nace…' | `drone_dark_space_62s` | 0.35 |
| 8.35 | entra el negro | `sub_drop_50hz` | 0.45 |
| 10.82 | 'aliado.' encuentro de trayectorias | `shimmer_bright` | 0.5 |
| 10.82 | 'aliado.' | `boom_darklow` | 0.35 |
| 11.60 | corte al fuego del cohete | `boom_lowboom` | 0.5 |
| 13.30 | 'eleve' sube | `whoosh_soft_airy` | 0.85 |
| 15.67 | 'mueva' entra de lado | `whoosh_passby_fast` | 1.0 |
| 16.32 | 'RESULTADOS.' se descifra | `data_stream` | 0.55 |
| 17.40 | negro del warp | `drone_dark_space_62s` | 0.35 |
| 19.30 | warp hacia 'extraordinario.' | `riser_build` | 0.65 |
| 19.30 | 'extraordinario.' | `boom_deep` | 0.6 |
| 25.40 | 'transporte' viaja | `whoosh_passby_fast` | 1.0 |
| 29.50 | negro 'La mejor versión de tu idea' | `drone_dark_space_62s` | 0.35 |
| 29.73 | entra el negro de 'idea' | `sub_drop_50hz` | 0.5 |
| 31.17 | la idea enciende | `shimmer_bright` | 0.5 |
| 31.17 | 'idea.' | `boom_darklow` | 0.3 |
| 31.98 | corte al cohete B/N | `whoosh_soft_airy` | 0.7 |
| 34.32 | 'idea.' → 'negocio.' | `data_stream` | 0.5 |
| 38.96 | subida hacia 'tu mejor versión.' | `riser_soft_reversed_gong` | 0.6 |
| 38.96 | 'tu' | `boom_big_rumble` | 0.45 |
| 41.12 | cortes rápidos de planetas | `whoosh_transition_light` | 0.6 |
| 43.80 | '[ NAVE 01 ]' | `data_stream` | 0.5 |
| 44.85 | 'SE LANZA EN…' tecleado | `data_stream` | 0.4 |
| 47.04 | T–3 | `boom_deep` | 0.5 |
| 49.42 | T–2 | `boom_lowboom` | 0.45 |
| 51.72 | T–1 | `boom_darklow` | 0.6 |
| 53.40 | Saturno V | `rocket_blastoff` | 0.3 |
| 54.00 | tensión de la cuenta hasta el despegue | `riser_reverse_impact` | 0.55 |
| 54.88 | 'Despegue.' | `boom_big_rumble` | 0.4 |
| 56.22 | símbolo NΛVE | `shimmer_bright` | 0.35 |
| 56.22 | partículas convergen | `whoosh_soft_airy` | 0.6 |

## Licencia de los SFX

Todos los efectos vienen de **Epidemic Sound**, descargados con la cuenta conectada de Ángel el 8 de diciembre de 2026 (WAV 96 kHz, convertidos a 48 kHz / 24 bits para el proyecto). Su uso queda cubierto por la licencia de la suscripción de Epidemic Sound mientras esa suscripción cubra el canal donde se publique. Conviene registrar el canal o el video en la cuenta si se sube a YouTube o redes, para evitar reclamos de Content ID.

| Archivo | Título (o descripción) en Epidemic Sound | ID |
|---|---|---|
| `whoosh_transition_light` | Whoosh, transition, light | `c36576a8-64a0-4596-bca2-24986e848295` |
| `drone_dark_space_62s` | Designed, Drone, Dark Space, Sub Rumble (recortado a 62 s) | `454a607b-ba1d-4cc9-8242-846271b8f035` |
| `sub_drop_50hz` | Sub drop 50 Hz | `91b28e95-2a6b-4233-86fa-f1715f23ab75` |
| `shimmer_bright` | Shimmer, bright | `59869c0c-1388-480e-b06d-4592db0c3415` |
| `boom_darklow` | Designed, Boom, Impact, Dark, Cinematic, Low Hit | `d106e784-e06e-4673-ae48-a36e145a715d` |
| `boom_lowboom` | Designed, Boom, Cinematic Hit, Low Boom | `240e5b47-f13f-49e8-a66a-75720e0a2428` |
| `whoosh_soft_airy` | Whoosh, soft, airy | `073cf199-3d1b-4a67-9128-a5abd13870ff` |
| `whoosh_passby_fast` | Whoosh, pass-by, fast | `558b9994-34c0-4026-8e1f-20914ff21106` |
| `data_stream` | User Interface, Glitch, Rhythmical Data Stream 01 | `032417ca-9671-47b6-86c4-653028d2b457` |
| `riser_build` | Riser, build | `c0b19a7b-f315-4361-b493-4c0b445b4b9f` |
| `boom_deep` | Designed, Boom, Cinematic, Deep, Boom, Impact | `2f0a40ab-f23a-4927-a911-1d70459d52e7` |
| `riser_soft_reversed_gong` | Riser, soft, reversed gong | `7799b7fb-b222-4c0e-bd2a-cf60ef188301` |
| `boom_big_rumble` | Designed, Boom, Big, Deep, Low Rumble, Reverberant, Suspense 03 | `de5eecf8-c1c6-49e4-91e0-5115fabbefe2` |
| `riser_reverse_impact` | Riser, reverse into impact | `7aa69876-60e5-4d60-a1c6-dd48ce5edcc7` |
| `rocket_blastoff` | Aircraft, Rocket, Blastoff | `cdc70576-6473-4c18-a5d9-2c8f24b768ab` |

## Avisos

- **Música de la pista original:** el video trae música además de la voz. No es de Epidemic y no la toqué. Si es una canción comercial sin licencia, no se debe proyectar en público ni subir a redes.
- **Fuentes:** Standerd y Lenia Mono son licenciadas. Van dentro del proyecto editable solo para que renderice; no se deben redistribuir.
- **Mezcla:** los niveles se ajustaron midiendo, no escuchando. Vale una pasada de oído antes de proyectar.
- «Estás listo para despegar» va con punto, como en la transcripción; si se prefiere pregunta («¿Estás listo para despegar?»), es un cambio de una línea.

## Proyecto editable

`proyecto/` es un proyecto HyperFrames (HTML + GSAP):

- `index.html`: línea de tiempo principal, placa de video (proxy 1080p), narración y SFX.
- `compositions/s01…s10`: una escena por frase.
- `tools/cues.json`: tiempos y ganancias de los SFX. `python3 tools/sfx.py --html --mix salida.wav` regenera las etiquetas de audio y la mezcla.
- `tools/build_s10.mjs`: genera el cierre desde el vector de la firma.
- `tools/build_overlay.py`: crea la copia sin placa para renderizar solo los gráficos con transparencia.
- Vista previa: `npx hyperframes preview` dentro de `proyecto/`.
