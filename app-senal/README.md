# NAVE Señal

App de macOS para planear, programar y publicar en Facebook e Instagram, para NAVE Café y NAVE Systems. LinkedIn y TikTok están preparadas en el editor y, mientras no estén aprobadas, funcionan como recordatorio con el texto copiado y los archivos listos.

## Qué hace

- Publica post, carrusel, reel, historia y texto, con recorte por foto, corte de video, portada, descripción accesible, etiquetas, colaboradores, ubicación y primer comentario.
- Revisa cada publicación contra los límites de cada red antes de programarla y ofrece el arreglo cuando puede.
- Calendario por mes, semana, lista y cuadrícula. Arrastrar mueve una publicación. Respeta horarios y días cerrados.
- Biblioteca de archivos, textos guardados, grupos de hashtags y plantillas.
- Mensajes de WhatsApp, Facebook e Instagram en una sola bandeja, con respuesta, respuestas guardadas (`/`), datos del chat (`@`), formato de WhatsApp, imágenes, respuestas sugeridas por el agente, archivo y avisos.
- Resultados de campañas y redes por período, contra el período anterior, con exportación a CSV. Solo lee.
- Cada marca se vuelve a vincular por separado, sin perder lo programado.
- Actividad con enlaces, errores, números y exportación a CSV.

## Quién publica a la hora

| Red y tipo | Quién la publica | Con la Mac apagada |
|---|---|---|
| Facebook: post, carrusel, reel y texto | Meta, con su programación propia (de 10 minutos a 30 días) | Sale |
| Facebook: historias o con primer comentario | Servicio en la nube | Sale |
| Instagram: todo | Servicio en la nube | Sale |
| LinkedIn y TikTok | Recordatorio en la Mac | No sale sola |

Instagram no tiene programación propia en su API, por eso existe el servicio. Vive en Supabase, plan gratuito, con archivos de hasta 50 MB. El permiso de Meta se guarda cifrado en Vault y los archivos se borran al publicarse.

## Carpetas

- `Sources/NaveCore`: modelos, reglas de cada red, horarios, preparación de fotos y videos, envío a Meta y conexión con la nube.
- `Sources/NaveSenal`: la app, en SwiftUI, con la línea gráfica de NAVE.
- `Sources/Comprobar`: pruebas del motor.
- `nube`: base de datos, reloj y función del servicio. En `02_reloj.sql` hay que cambiar `PROYECTO` por la referencia del proyecto. La función `senal` publica; `senal-lista` (carpeta `lista`) solo lee lo que hay en espera; `senal-mensajes` recibe y envía WhatsApp, y es la única puerta de la app al agente de respuestas (`mensajes/agente.ts` dice qué puede pedir). `07_listar.sql` le muestra a la app lo que se programó directo en la nube. `09_anulados.sql` borra lo que alguien anula en Facebook o Instagram y se lo dice a la app. `10_medios_redes.sql` le da a la app las notas de voz de Instagram. `05_avisos.sql` crea el registro de avisos de Meta y de cortes, sin datos de personas.
- `recursos/Guia de conexion.md`: pasos para conectar las cuentas de Meta. Va dentro de la app.
- `pruebas`: Meta simulado y ensayos de la nube. Nada de esto publica en cuentas reales.

## Armar la app

Necesita macOS 15 o posterior, las herramientas de línea de comandos de Xcode, Node 24 o posterior y las tipografías Standerd y Lenia Mono instaladas en la Mac.

La primera vez en cada Mac se prepara la firma y la pieza que guarda las claves. Se corre una sola vez:

```bash
herramientas/llaves/preparar.sh
```

Después, para cada versión:

```bash
./construir.sh
```

Deja `NAVE Señal.app` en la carpeta de arriba.

### Por qué no pide contraseñas

macOS recuerda a qué programa exacto le dio permiso para leer cada clave del Llavero. Sin un certificado de Apple, cada versión de la app es un programa distinto y vuelve a preguntar. Un certificado propio no lo cambia.

Por eso las claves las guarda una pieza aparte, `com.nave.senal.llaves.xpc`, que va dentro de la app y no se vuelve a compilar. Para macOS siempre es el mismo programa. La pieza solo le responde a una app firmada con el certificado local de esta Mac.

- `recursos/llaves` tiene la pieza y dos huellas. No va en el repo porque solo sirve en la Mac donde se creó. Si se pierde, hay una copia dentro de la app instalada, en `Contents/XPCServices`.
- El certificado está en un llavero propio, `nave-senal-firma`. Su contraseña es aleatoria y está en el Llavero de inicio de sesión.
- Repetir `preparar.sh` en la misma Mac crea otra pieza, y macOS preguntaría otra vez, una vez por cada clave.
- `NaveSenal --llaves guardar`, y después `--llaves leer` con otra versión, lo comprueba con datos inventados.

## Probar

```bash
node pruebas/meta-simulado.mjs 8099 & swift run Comprobar /tmp/nave-muestras
```

La carpeta de muestras lleva `foto.jpg` (1600 × 1200), `foto45.png` (1080 × 1350), `h169.mov` (1920 × 1080, 8 s) y `v916.mp4` (1080 × 1920, 5 s). Los dos videos llevan audio.

Para recorrer la ventana real con datos de muestra:

```bash
"NAVE Señal.app/Contents/MacOS/NaveSenal" --recorrido /tmp/recorrido --medios carpeta-con-fotos --meta http://127.0.0.1:8099
```

El nombre de las fotos debe llevar un guion bajo, como `sala_1.jpg`. Con `--meta`, los envíos del recorrido van al Meta simulado. Para la recepción de WhatsApp: `deno run --allow-all pruebas/probar-avisos.ts`. Para saber qué mensajes escribió la IA: `deno run --allow-all pruebas/probar-mensajes-ia.ts`. Para los mensajes que alguien anula: `deno run --allow-all pruebas/probar-anulados.ts`. Para las notas de voz de Instagram: `deno run --allow-all pruebas/probar-medios-redes.ts`. Para el registro de avisos: `deno run --allow-all pruebas/probar-registro.ts`. Para cómo se guardan los mensajes: `deno run --allow-all pruebas/probar-mensajes.ts`. Para la lista de lo que hay en la nube: `deno run --allow-all pruebas/probar-lista.ts`.

## Estado

En [ESTADO.md](ESTADO.md): qué funciona con las cuentas reales, qué está probado solo con datos simulados y qué falta.
