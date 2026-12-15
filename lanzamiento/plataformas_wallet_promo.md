---
name: Comparación de plataformas wallet para promo de lanzamiento
description: Recomendación y brechas para la promo de café del 8 dic 2026
---
# Plataforma para la promo de lanzamiento (corte: 5 dic 2026)

## Requisitos que importan (según el Documento Maestro §5.2)
- Combo USD 5.99, 7 a. m. a 5 p. m. del 8 dic; hasta 2 cafés de 8 oz por día; intransferible; consumo en sitio.
- El Documento Maestro pide acreditar identidad sin guardar números completos ni fotos del DUI si no hacen falta.
- Falta cerrar la regla de canje (P0): cuándo se verifica el DUI y dónde se registra.

## Comparación (solo lo que verifiqué en páginas oficiales)
| | Boomerangme (tarjeta Membership) | PassKit | Loopy Loyalty |
|---|---|---|---|
| Apple + Google Wallet | Sí (pases) | Sí | Sí, todos los planes |
| Formulario de alta con campos propios | Sí: campos de texto, número o email; obligatorios y/o únicos (recomienda único para teléfono). Email es obligatorio | Hay páginas de inscripción; campos propios no confirmados | Formularios incluidos; campos propios no confirmados |
| Límite por día | Sí: "check-ins por día" por titular | No confirmado (API disponible) | No confirmado |
| Vigencia / duración | Sin vencimiento, fecha fija o N días tras emisión | Por API | No confirmado |
| Niveles superiores | Sí: varios niveles con nombre, beneficios y límites; staff puede cambiar el nivel de un cliente | Por API / plantillas | No confirmado |
| Canje por personal | App Scanner: muestra nombre y si es válida; registra visitas | "Validate and redeem" listado, sin detalle | App Stamper incluida |
| Exportar datos | No confirmado | No confirmado | Sí |
| Precio | No verificado | Desde USD 39.50/mes con 1 usuario, más USD 0.045 por pase a partir del 251 | USD 25 / 69 / 95 al mes; prueba de 15 días |

Fuentes: [Boomerangme membership](https://docs.boomerangme.cards/cards-creation/membership), [PassKit tarifas](https://passkit.com/pricing/rates/), [Loopy precios](https://www.loopyloyalty.com/pricing).

No pude verificar Pushwoosh ni LoyaltyPass. No me registré en nada ni envié datos.

## Recomendación
Boomerangme con tarjeta **Membership** es la que cubre los cinco requisitos en la documentación: campos propios, límite diario, duración, niveles y escaneo. Usaría un nivel general (fidelidad) y otro superior para los usuarios especiales.
Alternativa: PassKit si quieren control total por API, pero a 2.5 días del lanzamiento no es realista construirlo.
**Riesgo de tiempo:** hoy es 5 dic por la noche. Hay que probar el flujo completo (alta, instalación en iPhone y Android, escaneo y límite de 2 al día) antes del lunes. Sin eso, usar la hoja de contingencia controlada que ya prevé el Documento Maestro.

## Datos personales (Ley para la Protección de Datos Personales, Decreto 144, nov 2024)
- Vigente; la supervisa la Agencia de Ciberseguridad del Estado. Multas hasta 40 salarios mínimos mensuales del sector comercio ([texto](https://www.icnl.org/wp-content/uploads/Ley-para-la-proteccion-de-datos-personales.pdf)).
- Aviso de privacidad antes de recolectar, con finalidades, derechos ARCO-POL y quién almacena los datos, nube incluida.
- Consentimiento libre, informado, individual y demostrable. Para datos sensibles, por escrito.
- Los datos sensibles listados incluyen salud, biometría, preferencias sexuales y origen étnico. La lista no es cerrada y no menciona género ni DUI de forma expresa. Tratarlos con cautela es una interpretación mía, no una confirmación legal.
- Transferir datos al extranjero (casi todas estas plataformas) exige protección equivalente y consentimiento previo.
- ACE retiró el 12 sep 2026 el plazo del 16 sep para nombrar delegado de datos; el deber de fondo sigue sin aclararse ([nota](https://diario.elmundo.sv/politica/ace-deja-sin-efecto-fecha-limite-para-nombrar-delegados-de-proteccion-de-datos)).
- No es asesoría legal. Conviene que un abogado revise el aviso de privacidad.

**Minimización sugerida:** pedir nombre, teléfono y email. Verificar el DUI a la vista y guardar solo "DUI verificado: sí/no" más fecha y hora. No pedir género, o dejarlo opcional si es necesario para algo concreto.

## Preguntas abiertas para Ángel
1. ¿Aceptas no guardar el número de DUI? Es lo que sugiere el Documento Maestro y evita el problema de dato sensible.
2. ¿Para qué se usa el género? Si no hay un uso claro, lo omitiría.
3. ¿Quiénes son los "ciertos usuarios" del nivel superior y cómo se les asigna?
4. ¿La promo vive solo el 8 dic o el pase dura un año (2 cafés al día)?
5. ¿El pase se emite después de pagar el combo en caja, o antes por registro en línea?
6. ¿Quién es el responsable del tratamiento y el contacto para derechos ARCO-POL?

## Brechas
- Precio de Boomerangme y tiempo real de activación sin verificar.
- Que la regla de "2 al día" funcione con el escáner en la práctica.
- Tarjeta Membership puede exigir email y tener cobros de suscripción (Stripe) que aquí no se usarían.
