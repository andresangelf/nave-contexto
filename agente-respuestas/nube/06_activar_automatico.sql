-- LISTO PERO NO APLICADO. Solo se corre cuando Ángel diga que sí (29 dic 2026).
-- Pone en automático únicamente las siete respuestas básicas, el pase a una persona y la respuesta a «¿eres un robot?».
-- La presentación va unida a la primera respuesta. Reservas, pagos, eventos y cotizaciones siguen siendo sugerencias.
update senal.agente_reglas
   set houston_activo = false,
       por_plantilla = por_plantilla || '{"/info":"automatico","/ubicacion":"automatico","/incluye":"automatico","/precios":"automatico","/espacio":"automatico","/todo":"automatico","/salas":"automatico","/persona":"automatico","/robot":"automatico"}'::jsonb
 where id = 1;
-- Para volver atrás: update senal.agente_reglas set houston_activo = true where id = 1;  (todo vuelve a «solo sugiere»)
-- Respaldo de las plantillas anteriores: tabla senal.agente_plantillas_respaldo_29dic.
