#!/bin/bash
# Arma la carpeta completa del visor (sin fuentes) y su .zip. Uso: empaquetar.sh carpeta_de_salida [carpeta con las fotos de Voyager en Reunion]
# Las dos fotos de Voyager no estan en el repo publico: sin ellas, la pestana Fotos de esa distribucion sale vacia.
set -e; R=$(cd "$(dirname "$0")/.." && pwd); G=$(dirname "$R"); D="$1/NAVE_Salas_3D"; rm -rf "$D" "$D.zip"; mkdir -p "$D/renders"
cp -r "$R/Abrir visor.html" "$R/LEEME.md" "$R/visor" "$D/"; cp -r "$R/renders/." "$D/renders/"
mkdir -p "$D/renders/Hangar" "$D/renders/Voyager/Reunion_fotos"; cp -r "$G"/hangar-3d/[123]_* "$D/renders/Hangar/"; cp -r "$G"/voyager-3d/Escuela_* "$D/renders/Voyager/"
[ -n "$2" ] && cp "$2"/Voyager_[12]_5x4.jpg "$D/renders/Voyager/Reunion_fotos/"
cd "$1"; python3 -c "import shutil,sys; shutil.make_archive('NAVE_Salas_3D','zip','.','NAVE_Salas_3D')"; ls -la "$D.zip"
