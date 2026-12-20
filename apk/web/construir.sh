#!/usr/bin/env bash
# Junta tudo (three.js + código + dados + texturas) em dist/bundle.js e copia o index.html.
set -e
cd "$(dirname "$0")"
mkdir -p dist
node_modules/.bin/esbuild src/main.js --bundle --format=iife --minify --target=chrome80 --outfile=dist/bundle.js --loader:.json=json
cp index.html dist/index.html
ls -la dist
