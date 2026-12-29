#!/bin/zsh
# Rehace todas las distribuciones. Uso: PY=python TMP=/tmp/nave FUENTES="carpeta" zsh todo.sh [tex] [muestras] [solo estos ids...]
AQ=${0:A:h}; tex=${1:-3072}; s=${2:-64}; shift 2 2>/dev/null; H="$FUENTES/Hangar 3D/fuente/hangar.py"; V="$FUENTES/Voyager 3D/fuente"; solo=($@)
va(){ [[ ${#solo} -eq 0 || -n ${solo[(r)$1]} ]] && zsh "$AQ/hornear.sh" $1 $tex $s "${@:2}" }
va voyager_reunion "$V/voyager.py" foto1 x.png dec=.03 calib="$V/camaras_fotos.json"
va voyager_escuela12 "$V/voyager.py" entrada x.png pers=12 dec=.03
va voyager_escuela16 "$V/voyager.py" entrada x.png pers=16 dec=.03
va hangar_escuela "$H" escuela fondo x.png dec=.05
va hangar_coctel "$H" coctel fondo x.png dec=.05
va hangar_auditorio "$H" auditorio fondo x.png dec=.05
