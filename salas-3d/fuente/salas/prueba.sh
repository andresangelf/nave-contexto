#!/bin/zsh
# Borrador rapido: zsh prueba.sh <carpeta> <sala> <distribucion> "alto entrada fondo" [opciones]
AQ=${0:A:h}; for V in ${=4}; do nice -n 5 /Applications/Blender.app/Contents/MacOS/Blender -b --python "$AQ/sala.py" -- $2 $3 $V "$1/$2_$3_$V.png" w=${ANCHO:-900} h=${ALTO_:-600} s=${S:-32} dec=.2 "${@:5}" 2>&1 | grep -E "Error|Traceback|line [0-9]|LISTO"; done
