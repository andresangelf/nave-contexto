# NAVE Café: paquete para rediseñar el proceso de reservas

22 de diciembre de 2026, noche. Es el paquete completo para el desarrollador del sitio de reservas (Osmaro) y para la IA que use. Junta las correcciones del sitio web y del agente de mensajes (Messenger hoy; Instagram y WhatsApp próximamente), los datos vigentes, el diseño en Figma exportado y una web de demostración ya programada.

Empieza por este archivo. Tarda 5 minutos.

## Qué hay y en qué orden leerlo

| Carpeta | Qué es | Cuándo leerla |
| --- | --- | --- |
| `00_EMPEZAR_AQUI.md` | Este archivo: guía, estado y la instrucción para la IA | Primero |
| `01_Compilado/NAVE_Reservas_Compilado_Rediseno.md` | **El documento principal.** Un solo recorrido de cuatro pasos para el sitio y el chat, con datos, reglas, fallos observados, diseño, lista de 45 trabajos con su estado y 15 funciones que faltan | Segundo. Secciones 1, 2, 3, 7 y 11 primero |
| `02_Integracion/CONTRATO_DE_INTEGRACION.md` | Qué hace cada pieza de la demostración y qué hay que construir en el sistema real | Tercero, antes de escribir código |
| `03_Datos/` | Datos vigentes de las siete salas (`.md` y `.json`) y las 19 fotos publicadas | Para cualquier dato de salas |
| `04_Agente/` | Instrucciones de Houston para pegar, 155 ejemplos de su voz (`.md` y `.jsonl`), 26 escenarios de prueba y el informe de la prueba | Para el bot |
| `05_Diseno_Figma/` | 126 pantallas exportadas de Figma: Reservas, Café y Paneles, en claro y oscuro, en computadora y celular | Para ver cómo debe quedar |
| `06_Codigo_demo/` | La web nueva (Vite, React y TypeScript), con datos de demostración | Para correr y tomar piezas |
| `07_Revision_sitio_actual/` | La revisión del sitio publicado: 18 pantallas y 36 cambios | Si hace falta el detalle de cada problema |

## El estado, en una tabla

| Qué | Dónde está |
| --- | --- |
| Las reglas y los datos están decididos | Compilado, secciones 2 y 3 |
| El recorrido de cuatro pasos, los paneles de admin y host, Mi reserva, el descuento de ESI, el enlace del chat, la reserva manual, extender una reserva, los casos del agente y los datos del café están **diseñados y programados como demostración** | `05_Diseno_Figma/` y `06_Codigo_demo/` |
| **Le toca a Osmaro conectarlo al sistema real:** disponibilidad única, apartar, confirmar, cambiar, cancelar, bloquear, horario y días cerrados, estados, casos, y el enlace de cada reserva | `02_Integracion/CONTRATO_DE_INTEGRACION.md` |
| **Le toca al bot (con Osmaro):** confirmar solo con lo que devolvió el sistema, cancelar y cambiar desde el chat, pasar casos al equipo, armar el enlace al sitio | Compilado, secciones 3, 6 y 7 |
| **Urgente en el sitio actual:** cerrar el 24, 25 y 31 de diciembre y el 1 de enero | Compilado, trabajo 1 |
| **Diseñado y programado como demostración, para conectar después de las reservas:** el carrito de Café (el cliente elige tamaño y extras y confirma; el equipo recibe, prepara y entrega en Pedidos) | Contrato, sección 8 |
| Sin diseñar todavía: recordatorios, avisarme si se libera, reportes, avisos al equipo, convenios, mover reserva, preparar la sala, pantalla del café | Compilado, sección 11 |

## Decisiones de Ángel (22 dic) y lo que sigue abierto

Ya decididas, úsalas como regla:

1. Houston es el nombre del agente y todo habla de «tú». Los textos de la demo ya están en «tú».
2. Los casos del agente los atiende una persona del equipo de marketing. Falta el plazo de respuesta (propuesta: menos de una hora con el café abierto).
3. ESI: el carné se muestra al llegar. Sin carné se paga completo.
4. Los días cerrados (24, 25 y 31 de diciembre y 1 de enero) se repiten cada año.
5. Hangar: 70 personas en auditorio, escuela y cóctel, por ahora (provisional).
6. (Cambio del 28 dic) El Hangar ya NO tiene precio por hora ($60 quedó sin efecto): se cotiza únicamente por evento, según uso, tiempo, convenio, etc. No mostrar precio ni calcular total; quien lo elige pide una cotización.
6. Menú: no siguen Órbita, Houston, Pan con pollo, Pupusa revuelta ni Semita de piña. Es «Pie de higo». Valen los precios del menú, no los del sitio actual.
7. Factura: se piden cuatro datos: NRC, nombre, correo y número telefónico.
8. Código de reserva: formato NV4821 (NV y cuatro dígitos).
9. Carrito de Café: para llevar se paga al recoger y a la sala, junto con la reserva. El aviso de «listo» por WhatsApp es manual y no se incluye. Extras: leche vegetal en bebidas con leche, jarabe en todas y shot extra en las que llevan café.
10. El repositorio `nave-new-cafe` queda público y se suben las fuentes tipográficas ahí. Este paquete no las incluye.

Siguen abiertas, no las resuelvas por tu cuenta: déjalas abiertas o pregúntale a Ángel. Mientras tanto usa lo que dice la columna «Se usa mientras tanto» de la sección 8 del compilado.

- En cuánto tiempo responde marketing a un caso.
- Cómo se atiende «Quiero pedir algo de la barra».
- Si el código de barras del pase lo lee el equipo al llegar.

## Instrucción para la IA

Copia este bloque tal cual como instrucción del sistema o como primer mensaje, y adjunta el paquete.

```
Eres el asistente de ingeniería de NAVE Café. Vas a ayudar a conectar su sistema
de reservas de salas con el sitio web, los paneles de admin y host, y el agente
de mensajes Houston.

QUÉ LEER, EN ORDEN
1. 00_EMPEZAR_AQUI.md (este archivo).
2. 01_Compilado/NAVE_Reservas_Compilado_Rediseno.md, secciones 1, 2, 3, 7, 8 y 11.
3. 02_Integracion/CONTRATO_DE_INTEGRACION.md.
4. El resto, solo cuando una tarea lo pida.

REGLAS
- La sección 2 del compilado es la única fuente de datos (salas, precios,
  horarios, reglas, textos). La sección 3 son las reglas del sistema. Si otro
  archivo las contradice, ganan esas dos, y anotas la diferencia: no la ocultes.
- No inventes datos. Si falta uno (el plazo de respuesta de los casos, cómo se atiende
  la barra), di que falta y pregunta. Las decisiones
  abiertas están en la sección 8 del compilado y en este archivo.
- Consulta siempre el catálogo y la disponibilidad reales. No guardes listas de
  salas ni precios dentro del agente ni del código.
- Hora de El Salvador (America/El_Salvador), siempre, en el servidor.
- Se confirma solo lo que el sistema ya guardó. Se dice «quedó cancelada» solo
  cuando el sistema respondió que sí.
- NAVE no tiene cerraduras electrónicas: ni PIN, ni apertura remota. Se paga en
  persona, antes de entrar. Cancelar no cuesta.
- El carrito de Café ya está diseñado y programado en la demo, con la pantalla de Pedidos del equipo. Conéctalo después de las reservas. El aviso de «listo» por WhatsApp lo hace el equipo a mano: no lo automatices.
- Nunca pidas, escribas ni subas claves, tokens ni datos de clientes. Los
  repositorios de NAVE son públicos.
- Los textos de cara al cliente van en español, de tú, sin jerga técnica y sin
  emojis. La voz de Houston está en 04_Agente/.

CÓMO TRABAJAR
- Empieza por la lista de la sección 7 del compilado: primero lo que dice
  «Antes de abrir», en ese orden.
- Antes de cambiar código, lee el archivo y su entrada en el contrato de
  integración. Cada cambio debe decir qué regla de la sección 3 cumple.
- Al terminar una tarea, di qué probaste y qué falta. Si algo falló, dilo con
  la salida del error.
- Para el agente: prueba con los escenarios de 04_Agente/escenarios_de_prueba.md
  y la conversación completa de la sección 10 del compilado, tres veces seguidas,
  comparando cada respuesta con el panel.
```

## Qué no incluye este paquete

- Capturas de conversaciones de clientes ni datos de clientes. Las pruebas del agente usaron una persona inventada (Andrea). Las capturas existen, con nombres y códigos tapados, y quedan con Ángel. El texto del informe describe lo que muestran.
- Las capturas del sitio actual que acompañan a la revisión (`07_Revision_sitio_actual/` trae el texto, sin imágenes).
- Las fuentes tipográficas (Standerd y Lenia Mono): irán al repositorio `nave-new-cafe`, que queda público por decisión de Ángel.
- Claves, tokens ni identificadores de la aplicación de Meta.

## Contacto

Ángel decide cualquier punto abierto. Teléfono y WhatsApp del café: +503 2501 5032.
