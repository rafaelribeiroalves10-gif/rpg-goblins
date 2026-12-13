#!/usr/bin/env bash
# Gera o APK do ARCA-7 sem Gradle: aapt2 + javac + d8 + zipalign + apksigner.
# Uso: ANDROID_HOME=/caminho/do/sdk ./build-apk.sh
# Precisa de: JDK 17+, Android SDK com "platforms;android-34" e "build-tools;35.0.0" (o d8 da 34 trava com JDK 21).
set -euo pipefail
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/android-sdk}}"
BT="$SDK/build-tools/35.0.0"; PLAT="$SDK/platforms/android-34/android.jar"
[ -x "$BT/aapt2" ] || { echo "Android SDK não encontrado em $SDK (defina ANDROID_HOME)"; exit 1; }
VERSAO_NOME="${VERSAO_NOME:-1.5}"; VERSAO_COD="${VERSAO_COD:-6}"
B=build; rm -rf "$B"; mkdir -p "$B/assets/www" "$B/gen" "$B/classes" "$B/dex"

# 1) copia o jogo (nave/) para dentro dos assets
cp -r ../nave/index.html ../nave/js ../nave/lib "$B/assets/www/"

# 2) recursos + manifesto
"$BT/aapt2" compile --dir res -o "$B/res.zip"
"$BT/aapt2" link -o "$B/base.apk" -I "$PLAT" --manifest AndroidManifest.xml -A "$B/assets" \
  --java "$B/gen" --min-sdk-version 24 --target-sdk-version 34 \
  --version-code "$VERSAO_COD" --version-name "$VERSAO_NOME" "$B/res.zip"

# 3) Java -> .class -> classes.dex
javac -nowarn -Xlint:-options -source 8 -target 8 -bootclasspath "$PLAT" -d "$B/classes" \
  $(find src "$B/gen" -name '*.java')
"$BT/d8" --release --lib "$PLAT" --min-api 24 --output "$B/dex" $(find "$B/classes" -name '*.class')

# 4) monta, alinha e assina
cp "$B/base.apk" "$B/semassinatura.apk"
(cd "$B/dex" && zip -q -j ../semassinatura.apk classes.dex)
"$BT/zipalign" -p -f 4 "$B/semassinatura.apk" "$B/alinhado.apk"
if [ ! -f arca7-teste.keystore ]; then
  keytool -genkeypair -keystore arca7-teste.keystore -alias arca7 -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass arca7teste -keypass arca7teste -dname "CN=ARCA-7, O=Jogo" >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks arca7-teste.keystore --ks-key-alias arca7 --ks-pass pass:arca7teste --key-pass pass:arca7teste \
  --out ARCA-7.apk "$B/alinhado.apk"
"$BT/apksigner" verify ARCA-7.apk && echo "APK pronto: $(pwd)/ARCA-7.apk ($(du -h ARCA-7.apk | cut -f1))"
