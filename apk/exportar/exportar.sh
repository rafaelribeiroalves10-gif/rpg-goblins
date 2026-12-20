#!/usr/bin/env bash
# Gera apk/web/assets/dados.json a partir de roblox/src/shared (só leitura). Precisa do luau CLI em $LUAU.
set -e
AQUI="$(cd "$(dirname "$0")" && pwd)"
LUAU="${LUAU:-/tmp/claude-0/s/356731663810/scratchpad/ferr/luau}"
MODS=Types,Config,Aparencia,Acessorios,GranadaModelo,MetralhadoraModelo,RoupaModelo,FogueiraModelo,Itens,CidadeModelo,CarroModelo,PistolaModelo,Pistola1911Modelo,PistolaSucataModelo,RevolverModelo,FuzilModelo,IA2Modelo,EscopetaModelo,FacaModelo,MachadoModelo,ZumbiModelo,LanternaModelo
python3 "$AQUI/../../roblox/ferramentas/vitrine/empacotar.py" "$AQUI/dados.luau" "$MODS"
"$LUAU" "$AQUI/../../roblox/ferramentas/vitrine/bundle.luau" > "$AQUI/../web/assets/dados.json"
rm -f "$AQUI/../../roblox/ferramentas/vitrine/bundle.luau"
python3 - <<PY
import json;d=json.load(open("$AQUI/../web/assets/dados.json"))
print("cidade:",len(d["cidade"]),"caixas; armas:",list(d["armas"]),"; zumbis:",list(d["zumbis"]))
PY
