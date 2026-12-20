#!/bin/bash
# Gera modelos.json e tira as fotos. Uso: ./foto_modelos.sh pasta_saida id[:tex] ...   (LUAU = caminho do luau CLI)
cd "$(dirname "$0")"
MODS=$(ls ../../src/shared/*.luau | xargs -n1 basename | sed 's/\.luau$//' | grep -E 'Modelo$|^Types$|^Config$' | paste -sd,)
python3 empacotar.py modelos.luau "$MODS" && ${LUAU:-luau} bundle.luau > /tmp/modelos_vitrine.json && rm -f bundle.luau
node foto_modelos.js /tmp/modelos_vitrine.json "$@"
