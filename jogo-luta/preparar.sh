#!/bin/sh
# copia os modelos leves (gerados em ../modelos) para dentro do jogo
cd "$(dirname "$0")" && cp ../modelos/olhos-verdes/heroi-leve.glb www/modelos/olhos-verdes.glb && cp ../modelos/relogio/heroi-leve.glb www/modelos/relogio.glb
