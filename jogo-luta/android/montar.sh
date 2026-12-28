#!/bin/bash
# Monta duelo-verde.apk sem Gradle. Precisa de Java 11+ e de:
#   BT = pasta build-tools 35 (ou mais novo) do Android SDK    PLAT = android.jar da plataforma 34
#   CHAVE = arquivo .jks da assinatura (criado se não existir; guarde-o: só com ele dá para atualizar o app instalado)
set -eo pipefail; cd "$(dirname "$0")"; : "${BT:?defina BT}" "${PLAT:?defina PLAT}"; CHAVE=${CHAVE:-$PWD/chave.jks}; SENHA=${SENHA:-dueloverde}; O=$(mktemp -d); trap 'rm -rf "$O"' EXIT
../preparar.sh
"$BT/aapt2" compile --dir res -o "$O/res.zip"
mkdir -p "$O/a" "$O/c" "$O/d"; cp -r ../www "$O/a/www"
"$BT/aapt2" link -o "$O/1.apk" -I "$PLAT" --manifest AndroidManifest.xml --min-sdk-version 26 --target-sdk-version 34 -A "$O/a" -0 glb -0 woff2 "$O/res.zip"
javac -nowarn -source 8 -target 8 -bootclasspath "$PLAT" -d "$O/c" $(find src -name '*.java')
"$BT/d8" --release --min-api 26 --lib "$PLAT" --output "$O/d" $(find "$O/c" -name '*.class')
(cd "$O/d" && zip -q "$O/1.apk" classes.dex); "$BT/zipalign" -f -p 4 "$O/1.apk" "$O/2.apk"
[ -f "$CHAVE" ] || keytool -genkeypair -keystore "$CHAVE" -storepass "$SENHA" -alias duelo -keyalg RSA -keysize 2048 -validity 12000 -dname "CN=Duelo Verde" >/dev/null 2>&1
"$BT/apksigner" sign --ks "$CHAVE" --ks-pass "pass:$SENHA" --out ../duelo-verde.apk "$O/2.apk"; rm -f ../duelo-verde.apk.idsig; ls -la ../duelo-verde.apk
