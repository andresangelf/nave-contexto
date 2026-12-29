#!/bin/zsh
# Imagenes finales del Hangar, una por una. Uso: final.sh carpeta_de_salida "alto ojo fondo" "coctel escuela auditorio"
# Necesita Blender 5 y un Python con numpy y opencv en la variable PY.
AQ=${0:A:h}; OUT=$1; BL=/Applications/Blender.app/Contents/MacOS/Blender
for V in ${=2}; do for L in ${=3}; do
  B=$(pmset -g batt | grep -oE '[0-9]+%' | tr -d %); if pmset -g batt | grep -q discharging && [ $B -lt 9 ]; then echo "BATERIA BAJA $B, me detengo antes de $V $L"; exit 3; fi
  t0=$(date +%s)
  if [ $V = alto ]; then nice -n 5 $BL -b --python "$AQ/hangar.py" -- $L alto "$OUT/alto_$L.png" w=2700 h=2160 s=${S:-128} th=.015 dec=.4 e=.12 di=19.4 az=41 el=42 tx=-3.6 ty=4.15 2>&1 | grep -E "Error|Traceback|line [0-9]|LISTO"; $PY "$AQ/fondo.py" "$OUT/alto_$L.png" "$OUT/alto_$L.jpg" FFF5EE
  else nice -n 5 $BL -b --python "$AQ/hangar.py" -- $L $V "$OUT/${V}_$L.png" w=2400 h=1600 s=${S:-128} th=.015 dec=.8 e=.35 2>&1 | grep -E "Error|Traceback|line [0-9]|LISTO"; if [ $V = ojo ]; then $PY "$AQ/brillo.py" "$OUT/ojo_$L.png" "$OUT/ojo_$L.jpg"; else $PY "$AQ/brillo.py" "$OUT/${V}_$L.png" "$OUT/${V}_$L.jpg" 0,0,0,0; fi; fi
  echo "$V $L $(( $(date +%s)-t0 )) s, bateria $(pmset -g batt | grep -oE '[0-9]+%')"
done; done; echo FIN
