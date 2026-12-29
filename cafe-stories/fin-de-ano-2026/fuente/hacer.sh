#!/bin/zsh
# hacer.sh pieza            -> captura texto, mezcla audio, compone y revisa el video completo
# hacer.sh pieza t1,t2,...  -> solo cuadros sueltos en out/
T=${TRABAJO:-$HOME/.nave-historias}; export NM=${NM:-$T/node} OV=${OV:-$T/ov} PY=${PY:-$T/venv/bin/python}
cd "${0:A:h}/st"; mkdir -p out snd "$OV"
if [ -n "$2" ]; then nice -n 10 node shoot.mjs $1 $2 && nice -n 10 $PY -I comp.py $1 --still $2; exit; fi
nice -n 10 node shoot.mjs $1 && nice -n 10 $PY -I mix.py $1 && time nice -n 10 $PY -I comp.py $1 && $PY -I ../scripts/check.py out/$1.mp4
