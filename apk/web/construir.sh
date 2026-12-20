#!/usr/bin/env bash
# Junta tudo (three.js + código + dados + texturas) em dist/bundle.js e monta o index.html com as fontes embutidas.
set -e
cd "$(dirname "$0")"
mkdir -p dist
node_modules/.bin/esbuild src/main.js --bundle --format=iife --minify --target=chrome80 --outfile=dist/bundle.js --loader:.json=json --log-level=warning
python3 - <<'PY'
import base64
def fonte(nome, arq):
    b = base64.b64encode(open(arq, 'rb').read()).decode()
    return "@font-face{font-family:%s;src:url(data:font/woff2;base64,%s) format('woff2');font-display:block}" % (nome, b)
css = fonte('HQ', 'node_modules/@fontsource/luckiest-guy/files/luckiest-guy-latin-400-normal.woff2') + \
      fonte('Texto', 'node_modules/@fontsource/fredoka-one/files/fredoka-one-latin-400-normal.woff2')
html = open('index.html').read().replace('/*FONTES*/', css)
open('dist/index.html', 'w').write(html)
PY
ls -la dist | tail -2
