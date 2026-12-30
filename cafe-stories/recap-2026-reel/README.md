# Reel recap 2026 de NAVE Café

Vertical 1080 × 1920, 24 cuadros por segundo, 48 segundos, audio a −14 LUFS. Entregado a Ángel el 30 de diciembre de 2026.

El video **no está en este repo**: salen personas reconocibles y lleva música con licencia. Está en la Biblioteca del proyecto, en `recap-2026-reel/`.

## Guion (de Ángel, 30 dic)

> Los años normales constituyen de doce meses, o 365 días. Pero el nuestro cupo en tan solo 23 días.
> Houston… tuvimos una idea.
> El 8 de diciembre abrimos la puerta al programa espacial. Y entraste tú.
> Con un plan. Con tu equipo. O únicamente con un sueño. Pero fuese lo que fuese, aquí encontraste y seguirás encontrando las condiciones para escalar.
> Una taza de café para pensarlo. Tecnología para construirlo.
> Esto fue tan solo el despegue. ¿Estás listo para el 2027?
> NAVE Café te desea un feliz año nuevo. ¡No te pierdas la órbita!

Los 23 días van del 8 al 30 de diciembre, contando los dos. No son días abiertos: el café cerró el 24 y el 25.

## Decisiones

- Voz: «Luisa - Narrator», ElevenLabs V4, toma 2. La eligió Ángel entre cuatro (dos tomas de Luisa, George y Brian). Para que se pronuncie bien, el nombre se escribe «Náve».
- Música: «Helios Ignites», de Rachel Sandy (Epidemic Sound), 112 BPM. Los dos golpes caen en la ignición (0:13) y en «despegue» (0:36).
- 3D hecho en Blender: contador de paletas, motores, taza en órbita y símbolo de NAVE sobre un planeta.
- Fotos de la cobertura del 8 de diciembre (Drive de NAVE), más clips del video de bienvenida y del de usos de sala.
- Acabado de 16 mm: grano, halo en las luces, temblor de cuadro, fugas de luz y polvo.

## Falta

- Visto bueno de Ángel.
- Confirmar el permiso de las personas que salen y que la licencia de Epidemic cubra las cuentas de NAVE.
- Opcional: cambiar fotos por los clips originales sin texto, que no estaban disponibles.

## Rehacerlo

En `fuente/`. Las rutas apuntan a la máquina donde se hizo; hay que ajustarlas. Las fotos, las tipografías, la voz y la música no están aquí.

1. `sym.py` y `flaps.py` preparan el símbolo y las tarjetas del contador.
2. `python3 A.py -- 0/1` renderiza cada escena (también B, C y D; necesita `bpy`).
3. `python3 comp.py L2 seg/s 0/16` monta un tramo; son 16. `python3 comp.py L2 hoja 3.5,8.2` saca cuadros de prueba.
4. `mix.py` mezcla el audio y `portada.py` hace la portada.

Los tiempos de cada palabra están en `comp.py` (`VO`), para las cuatro voces: con cambiar `L2` se rehace el montaje con otra. En `mix.py` también hay que cambiar el archivo de voz.
