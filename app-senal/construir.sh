#!/bin/zsh
# Arma "NAVE Señal.app". Uso: ./construir.sh [carpeta de destino]
# La primera vez en una Mac hay que correr herramientas/llaves/preparar.sh.
set -e
cd "${0:A:h}"
DESTINO="${1:-${PWD:h}}"; OBRA="${NAVE_OBRA:-$PWD/.build}"; APP="$OBRA/NAVE Señal.app"
FIRMA="${NAVE_FIRMA:-nave-senal-firma}"; LLAVES="${NAVE_LLAVES:-$PWD/recursos/llaves}"; PIEZA="$LLAVES/com.nave.senal.llaves.xpc"; LLAVERO="$HOME/Library/Keychains/$FIRMA.keychain-db"
huella() { codesign -dvvv "$1" 2>&1 | sed -n 's/^CDHash=//p' }
[[ -e "$LLAVERO" && -e "$PIEZA" && "$(huella "$PIEZA")" == "$(cat "$LLAVES/pieza.txt")" ]] || { echo "Falta la firma o la pieza de las claves. Mira herramientas/llaves/preparar.sh"; exit 1; }
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk; [[ -d $SDK ]] && export SDKROOT=$SDK
swift build -c release --scratch-path "$OBRA" --product NaveSenal
BIN="$(swift build -c release --scratch-path "$OBRA" --show-bin-path)/NaveSenal"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/Letras"
cp "$BIN" "$APP/Contents/MacOS/NaveSenal"
# Las tipografías de NAVE se copian de esta Mac. No van en el repo.
for f in StanderdVF LeniaMono-Regular LeniaMono-Medium LeniaMono-SemiBold LeniaMono-Bold LeniaMono-ExtraBold; do cp "$HOME/Library/Fonts/$f.ttf" "$APP/Contents/Resources/Letras/"; done
node herramientas/guia.mjs "recursos/Guia de conexion.md" "$APP/Contents/Resources/Guia de conexion.html"
"$BIN" --icono "$OBRA/Icono.iconset"; iconutil -c icns "$OBRA/Icono.iconset" -o "$APP/Contents/Resources/Icono.icns"
cat > "$APP/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>NAVE Señal</string>
<key>CFBundleDisplayName</key><string>NAVE Señal</string>
<key>CFBundleIdentifier</key><string>com.nave.senal</string>
<key>CFBundleExecutable</key><string>NaveSenal</string>
<key>CFBundleIconFile</key><string>Icono</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.3.6</string>
<key>CFBundleVersion</key><string>12</string>
<key>CFBundleDevelopmentRegion</key><string>es</string>
<key>CFBundleLocalizations</key><array><string>es</string></array>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.social-networking</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSSupportsAutomaticTermination</key><false/>
<key>NSSupportsSuddenTermination</key><false/>
</dict></plist>
P
# La pieza se copia tal cual, con su propia firma. Si cambiara, macOS volvería a pedir la contraseña.
mkdir -p "$APP/Contents/XPCServices"; ditto "$PIEZA" "$APP/Contents/XPCServices/com.nave.senal.llaves.xpc"
print -r -- "unlock-keychain -p $(security find-generic-password -s "$FIRMA" -a firma -w) \"$LLAVERO\"" | security -i
codesign --force --options runtime --sign "$(cat "$LLAVES/certificado.txt")" --keychain "$LLAVERO" --identifier com.nave.senal "$APP"
codesign --verify --strict "$APP"
[[ "$(huella "$APP/Contents/XPCServices/com.nave.senal.llaves.xpc")" == "$(cat "$LLAVES/pieza.txt")" ]] || { echo "La pieza de las claves cambió. No uses esta versión."; exit 1; }
mkdir -p "$DESTINO"; rm -rf "$DESTINO/NAVE Señal.app"; ditto "$APP" "$DESTINO/NAVE Señal.app"
echo "Lista: $DESTINO/NAVE Señal.app"
