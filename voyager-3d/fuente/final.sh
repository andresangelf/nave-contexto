#!/bin/zsh
# Imagenes finales de Voyager, una por una. Uso: [PERS=16|12] final.sh carpeta_de_salida "alto entrada fondo"
# Necesita Blender 5 y un Python con numpy y opencv en la variable PY. Antes: distribucion.py, texturas.py . y silla_oficina.py .
AQ=${0:A:h}; OUT=$1; BL=/Applications/Blender.app/Contents/MacOS/Blender
for V in ${=2}; do
  B=$(pmset -g batt | grep -oE '[0-9]+%' | tr -d %); if pmset -g batt | grep -q discharging && [ $B -lt 9 ]; then echo "BATERIA BAJA $B, me detengo antes de $V"; exit 3; fi
  t0=$(date +%s)
  if [ $V = alto ]; then nice -n 5 $BL -b --python "$AQ/voyager.py" -- alto "$OUT/alto.png" pers=${PERS:-16} w=2700 h=2160 s=${S:-128} th=.015 dec=.4 e=.2 2>&1 | grep -E "Error|Traceback|line [0-9]|LISTO"; $PY "$AQ/fondo.py" "$OUT/alto.png" "$OUT/alto.jpg" FFF5EE
  else nice -n 5 $BL -b --python "$AQ/voyager.py" -- $V "$OUT/$V.png" pers=${PERS:-16} w=2400 h=1600 s=${S:-128} th=.015 dec=.8 e=.2 2>&1 | grep -E "Error|Traceback|line [0-9]|LISTO"; $PY "$AQ/brillo.py" "$OUT/$V.png" "$OUT/$V.jpg" 0,0,0,0; fi
  echo "$V $(( $(date +%s)-t0 )) s, bateria $(pmset -g batt | grep -oE '[0-9]+%')"
done; echo FIN
