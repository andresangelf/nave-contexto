#!/bin/zsh
# Junta lo que sala.py necesita junto a si y que en el repo vive en hangar-3d/ y voyager-3d/. Uso: PY=python REPO=raiz_del_repo zsh preparar.sh
# PY necesita numpy, opencv y shapely. Falta aparte st800.ttf (fuente de los letreros, no va en el repo publico): cualquier fuente bold con ese nombre sirve.
AQ=${0:A:h}; V="$REPO/voyager-3d/fuente"; H="$REPO/hangar-3d/fuente"
cp "$V"/{util.py,texturas.py,silla_oficina.npz,tv.png,fondo.py,brillo.py} "$H"/{silla.npz,silla_alta.npz} "$AQ"/
cd "$AQ"; $PY texturas.py . crema alfombra; $PY texturas_salas.py .; $PY distribuciones.py
