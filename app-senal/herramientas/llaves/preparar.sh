#!/bin/zsh
# Se corre UNA sola vez por Mac. Crea el certificado local que firma NAVE Señal y compila la pieza que guarda las claves.
# Si se repite, la pieza cambia y macOS vuelve a pedir la contraseña una vez por cada clave.
# Uso: ./preparar.sh [nombre] [carpeta]. El nombre «nave-senal-firma» es el de verdad; cualquier otro sirve para ensayar.
set -e
cd "${0:A:h}"
NOMBRE="${1:-nave-senal-firma}"; CARPETA="${2:-$PWD/../../recursos/llaves}"; K="$HOME/Library/Keychains/$NOMBRE.keychain-db"; X="$CARPETA/com.nave.senal.llaves.xpc"
[[ -e "$K" || -e "$X" ]] && { echo "Ya existe. No se cambia nada: $K"; exit 1; }
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk; [[ -d $SDK ]] && export SDKROOT=$SDK
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; chmod 700 "$T"
# La contraseña de este llavero es aleatoria, no se muestra y queda guardada en el Llavero de inicio de sesión.
C="$(openssl rand -hex 32)"
print -r -- "add-generic-password -U -s $NOMBRE -a firma -l \"NAVE Señal, firma de la app\" -T /usr/bin/security -w $C" | security -i
print -r -- "create-keychain -p $C \"$K\"" | security -i
security set-keychain-settings "$K"
print -r -- "unlock-keychain -p $C \"$K\"" | security -i
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$T/k" -out "$T/c" -days 7300 -subj "/CN=NAVE Senal, firma local" -addext "extendedKeyUsage=critical,codeSigning" -addext "keyUsage=critical,digitalSignature" -addext "basicConstraints=critical,CA:false" 2>/dev/null
openssl pkcs12 -export -inkey "$T/k" -in "$T/c" -out "$T/firma.p12" -passout "pass:x" -legacy 2>/dev/null || openssl pkcs12 -export -inkey "$T/k" -in "$T/c" -out "$T/firma.p12" -passout "pass:x"
security import "$T/firma.p12" -k "$K" -f pkcs12 -P x -T /usr/bin/codesign >/dev/null
print -r -- "set-key-partition-list -S apple-tool:,apple: -s -k $C \"$K\"" | security -i >/dev/null
HUELLA="$(openssl x509 -in "$T/c" -noout -fingerprint -sha1 | sed 's/.*=//;s/://g')"
mkdir -p "$X/Contents/MacOS"; sed "s/HUELLA/$HUELLA/" pieza.swift > "$T/main.swift"
swiftc -O -target arm64-apple-macos15.0 "$T/main.swift" -o "$X/Contents/MacOS/llaves"
cat > "$X/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.nave.senal.llaves</string>
<key>CFBundleName</key><string>NAVE Señal</string>
<key>CFBundleExecutable</key><string>llaves</string>
<key>CFBundlePackageType</key><string>XPC!</string>
<key>CFBundleShortVersionString</key><string>1</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>XPCService</key><dict><key>ServiceType</key><string>Application</string><key>JoinExistingSession</key><true/></dict>
</dict></plist>
P
codesign --force --options runtime --sign - "$X"
print -r -- "$HUELLA" > "$CARPETA/certificado.txt"
codesign -dvvv "$X" 2>&1 | sed -n 's/^CDHash=//p' > "$CARPETA/pieza.txt"
echo "Lista la pieza $(cat "$CARPETA/pieza.txt"), para el certificado $HUELLA"
