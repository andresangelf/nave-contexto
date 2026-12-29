#!/bin/zsh
# Hornea una distribucion y la deja lista para el visor. Uso: zsh hornear.sh <id> <tex> <muestras> <guion.py> <argumentos del guion...>
# Variables: PY = python con numpy y opencv, TMP = carpeta temporal, FUENTES = carpeta con "Hangar 3D" y "Voyager 3D"
AQ=${0:A:h}; id=$1; tex=$2; s=$3; g=$4; shift 4; mkdir -p $TMP
/Applications/Blender.app/Contents/MacOS/Blender -b --python "$AQ/exportar.py" -- $id "$g" $TMP tex=$tex s=$s tmp=$TMP -- "$@" 2>&1 | grep -E "LISTO|Error|rror:|Traceback|line |horneado"
$PY "$AQ/empacar.py" $id $TMP "$AQ/../visor/datos"
