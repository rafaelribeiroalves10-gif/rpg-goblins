#!/usr/bin/env bash
# Gera o APK de teste: exporta os dados do Roblox (só leitura) -> junta o jogo web -> empacota no Android (Gradle).
# Precisa de: node/npm, python3 (Pillow), luau CLI ($LUAU), JDK 17+, Gradle e o Android SDK em $ANDROID_HOME.
# O código do Roblox (roblox/) NÃO é alterado: o protótipo só LÊ roblox/src/shared e roblox/texturas.
set -e
AQUI="$(cd "$(dirname "$0")" && pwd)"
export ANDROID_HOME="${ANDROID_HOME:-/tmp/claude-0/s/356731663810/scratchpad/android-sdk}"
GRADLE="${GRADLE:-gradle}"
"$AQUI/exportar/exportar.sh"
python3 "$AQUI/exportar/texturas.py"
(cd "$AQUI/web" && { [ -d node_modules ] || npm install; } && ./construir.sh >/dev/null)
rm -rf "$AQUI/android/app/src/main/assets" && mkdir -p "$AQUI/android/app/src/main/assets"
cp "$AQUI/web/dist/index.html" "$AQUI/web/dist/bundle.js" "$AQUI/android/app/src/main/assets/"
echo "sdk.dir=$ANDROID_HOME" > "$AQUI/android/local.properties"
(cd "$AQUI/android" && "$GRADLE" --no-daemon -q clean assembleDebug)
mkdir -p "$AQUI/saida"
cp "$AQUI/android/app/build/outputs/apk/debug/app-debug.apk" "$AQUI/saida/FimDoMundo-teste.apk"
ls -la "$AQUI/saida/FimDoMundo-teste.apk"
