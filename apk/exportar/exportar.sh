#!/usr/bin/env bash
# Gera apk/web/assets/dados.json a partir de roblox/src/shared (só leitura). Precisa do luau CLI em $LUAU.
set -e
AQUI="$(cd "$(dirname "$0")" && pwd)"
LUAU="${LUAU:-/tmp/claude-0/s/356731663810/scratchpad/ferr/luau}"
MODS=Types,Config,Aparencia,ColeteModelo,MochilaModelo,CintoModelo,CapaceteModelo,PorteModelo,Acessorios,GranadaModelo,MetralhadoraModelo,RoupaModelo,FogueiraModelo,Itens,CidadeModelo,CarroModelo,PistolaModelo,Pistola1911Modelo,PistolaSucataModelo,RevolverModelo,FuzilModelo,IA2Modelo,EscopetaModelo,FacaModelo,MachadoModelo,ZumbiModelo,LanternaModelo
python3 "$AQUI/../../roblox/ferramentas/vitrine/empacotar.py" "$AQUI/dados.luau" "$MODS"
"$LUAU" "$AQUI/../../roblox/ferramentas/vitrine/bundle.luau" > "$AQUI/../web/assets/dados.json"
rm -f "$AQUI/../../roblox/ferramentas/vitrine/bundle.luau"
python3 - <<PY
import json;d=json.load(open("$AQUI/../web/assets/dados.json"))
print("cidade:",len(d["cidade"]),"caixas; armas:",list(d["armas"]),"; zumbis:",list(d["zumbis"]))
PY
# poses-chave do AnimCorpo (rolamento, kit e as mordidas de cada comida), lidas direto do controlador do Roblox
python3 - "$AQUI/../../roblox/src/client/Controllers/AnimCorpo.luau" "$AQUI/../web/assets/dados.json" <<'PY'
import re,json,sys
s=open(sys.argv[1]).read();d=json.load(open(sys.argv[2]))
def tabela(nome):
    m=re.search(r'local '+nome+r'[^=]*=\s*\{(.*?)\n\}',s,re.S)
    return [[float(x) for x in l.split(',') if x.strip()] for l in re.findall(r'\{([-\d., ]+)\}',m.group(1))]
comer={}
m=re.search(r'local COMER[^=]*=\s*\{(.*?)\n\}',s,re.S)
for nome,corpo in re.findall(r'(\w+) = \{(.*?)\},\s*(?:--[^\n]*)?\n',m.group(1)+'\n'):
    p={}
    for k,v in re.findall(r'(\w+) = (\{[^}]*\}|[\w.]+)',corpo):
        p[k]=[float(x) for x in v.strip('{}').split(',')] if v.startswith('{') else (True if v=='true' else float(v))
    comer[nome]=p
d['anim']={'rolo':tabela('ROLO'),'kit':tabela('KIT'),'comer':comer}
json.dump(d,open(sys.argv[2],'w'),separators=(',',':'))
print('anim:',len(d['anim']['rolo']),'chaves de rolamento,',len(d['anim']['kit']),'do kit, comidas',list(comer))
PY
