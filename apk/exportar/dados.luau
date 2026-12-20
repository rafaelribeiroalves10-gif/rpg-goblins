-- Exporta de roblox/src/shared (somente leitura) tudo que o protótipo de teste usa, em JSON no stdout.
local function mat(m) if m == nil then return "SmoothPlastic" end return (tostring(m):gsub("^Mat%.", "")) end
local Config = REQ("Config")
local function N(x) return num(x) end
local function caixas(L, esc, solido, out)
  esc = esc or Vector3.new(1,1,1)
  for _, b in L do
    table.insert(out, string.format('{"o":[%s,%s,%s],"s":[%s,%s,%s],"c":"%s","m":"%s"%s}',
      N(b.o.X*esc.X),N(b.o.Y*esc.Y),N(b.o.Z*esc.Z),N(b.s.X*esc.X),N(b.s.Y*esc.Y),N(b.s.Z*esc.Z), toHex(b.c), mat(b.mat), solido and ',"k":1' or ''))
  end
end
local partes = {}
-- ===== cidade =====
local C = REQ("CidadeModelo")
local res = {}
local function R(cx, cz, w, d) table.insert(res, { x0 = cx - w/2, z0 = cz - d/2, x1 = cx + w/2, z1 = cz + d/2 }) end
R(0,-79.5,30,22); R(-62,-132,28,22); R(0,-140,32,26); R(66,-136,36,28)
R(210+19.5,-150+4,114,56); R(181-2.5,-25-4,188,42); R(-215+2,-187.5+16,126,107)
R(30,-30,24,24); R(-34,-96,24,24); R(133,90,24,24); R(-30,-86,8,8)
R(0,330-26,284,256); R(340+510,-55,1020,135); R(-130,-75,20,430)
local pl = C.planta(res)
local m = C.montar(pl)
local out = {}
local function dentro(b) return b.o.X > -260 and b.o.X < 260 and b.o.Z > -330 and b.o.Z < 330 end
for _, b in m.solido do if dentro(b) then caixas({b}, nil, true, out) end end
for _, b in m.visual do if dentro(b) then caixas({b}, nil, false, out) end end
table.insert(partes, '"cidade":['..table.concat(out, ",")..']')
-- ===== armas =====
local function V3(x,y,z) return Vector3.new(x,y,z) end
local armas = {
  { "pistola", "PistolaModelo", "PISTOLA", V3(Config.PISTOLA_ESCALA*Config.PISTOLA_GROSSURA, Config.PISTOLA_ESCALA, Config.PISTOLA_ESCALA), "Glock 9mm", false },
  { "pistola40", "Pistola1911Modelo", "P40", V3(Config.P40_ESCALA*Config.P40_GROSSURA, Config.P40_ESCALA, Config.P40_ESCALA), "Pistola .40", false },
  { "sucata", "PistolaSucataModelo", "SUCATA", V3(Config.SUCATA_ESCALA*Config.SUCATA_GROSSURA, Config.SUCATA_ESCALA, Config.SUCATA_ESCALA), "Pistola caseira", false },
  { "revolver", "RevolverModelo", "REVOLVER", V3(Config.REVOLVER_ESCALA, Config.REVOLVER_ESCALA, Config.REVOLVER_ESCALA), "Revólver", false },
  { "fuzil", "FuzilModelo", "FUZIL", V3(Config.FUZIL_ESCALA*Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA), "Fuzil AK", true },
  { "ia2", "IA2Modelo", "IA2", V3(Config.FUZIL_ESCALA*Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA), "Fuzil 5,56", true },
  { "escopeta", "EscopetaModelo", "ESCOPETA", V3(Config.ESCOPETA_ESCALA*Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA*Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA), "Escopeta", false },
}
local js = {}
for _, a in armas do
  local M = REQ(a[2])
  local out = {}
  for _, l in M.montar() do if type(l) == "table" and l[1] and l[1].o then caixas(l, a[4], false, out) end end
  local p, c = M.PEGA, M.CANO
  local pre = a[3]
  local chumbos = Config[pre.."_CHUMBOS"] or 1
  table.insert(js, string.format('"%s":{"nome":"%s","auto":%s,"cx":[%s],"pega":[%s,%s,%s],"cano":[%s,%s,%s],"escala":%s,"dano":%s,"cadencia":%s,"capacidade":%s,"recarga":%s,"alcance":%s,"espalha":%s,"chumbos":%s,"coice":%s}',
    a[1], a[5], tostring(a[6]), table.concat(out, ","),
    N(p.X*a[4].X),N(p.Y*a[4].Y),N(p.Z*a[4].Z), N(c.X*a[4].X),N(c.Y*a[4].Y),N(c.Z*a[4].Z), N(a[4].Z),
    N(Config[pre.."_DANO"]), N(Config[pre.."_CADENCIA"]), N(Config[pre.."_CAPACIDADE"]), N(Config[pre.."_RECARGA"] or Config.FUZIL_RECARGA), N(Config[pre.."_ALCANCE"]), N(Config[pre.."_ESPALHAMENTO"]), N(chumbos),
    N(Config.COICE_CAMERA[a[1]] or 0.5)))
end
-- corpo a corpo (faca, machado): mesmos golpes do Armas.luau
for _, a in {
  { "faca", "FacaModelo", "FACA", V3(Config.FACA_ESCALA*Config.FACA_GROSSURA, Config.FACA_ESCALA, Config.FACA_ESCALA), "Faca", { 0.14, 0.14, 0.18 } },
  { "machado", "MachadoModelo", "MACHADO", V3(Config.MACHADO_ESCALA*Config.MACHADO_GROSSURA, Config.MACHADO_ESCALA, Config.MACHADO_ESCALA), "Machado", { 0.42, 0.38 } },
} do
  local M = REQ(a[2])
  local out = {}
  for _, l in M.montar() do if type(l) == "table" and l[1] and l[1].o then caixas(l, a[4], false, out) end end
  local p, c = M.PEGA, M.PONTA
  local gs = {}
  for i, dn in Config[a[3].."_DANO"] do table.insert(gs, string.format('{"dano":%s,"atraso":%s}', N(dn), N(a[6][i] or 0.2))) end
  table.insert(js, string.format('"%s":{"nome":"%s","melee":true,"cx":[%s],"pega":[%s,%s,%s],"cano":[%s,%s,%s],"escala":%s,"golpes":[%s],"intervalo":%s,"janela":%s,"alcance":%s,"capacidade":0,"dano":0,"cadencia":%s,"recarga":0,"espalha":0,"chumbos":0,"coice":0,"auto":false}',
    a[1], a[5], table.concat(out, ","), N(p.X*a[4].X),N(p.Y*a[4].Y),N(p.Z*a[4].Z), N(c.X*a[4].X),N(c.Y*a[4].Y),N(c.Z*a[4].Z), N(a[4].Z),
    table.concat(gs, ","), N(Config[a[3].."_INTERVALO"]), N(Config[a[3].."_COMBO_JANELA"]), N(Config[a[3].."_ALCANCE"]), N(Config[a[3].."_INTERVALO"])))
end
table.insert(partes, '"armas":{'..table.concat(js, ",")..'}')
-- ===== zumbis =====
local Z = REQ("ZumbiModelo")
local zs = {}
for id, t in Z.TIPOS do
  table.insert(zs, string.format('"%s":{"nome":"%s","pele":"%s","camisa":"%s","calca":"%s","vida":%s,"vel":%s,"dano":%s,"escala":%s}', id, t.nome, t.pele, t.camisa or t.pele, t.calca, N(t.vida), N(t.velocidade), N(t.dano), N(t.escala)))
end
local sorteio = {}
for _, s in Z.SORTEIO do table.insert(sorteio, string.format('["%s",%s]', s.tipo, N(s.chance))) end
table.insert(partes, '"zumbis":{'..table.concat(zs, ",")..'}')
table.insert(partes, '"sorteio":['..table.concat(sorteio, ",")..']')
-- ===== números do jogador =====
local keys = { "ANDAR_VEL","CORRER_VEL","ANDAR_CANSADO","FOLEGO_GASTO","FOLEGO_RECUPERA","FOLEGO_VOLTA","ROLAR_TEMPO","ROLAR_MOVE","ROLAR_DIST","ROLAR_FOLEGO","ROLAR_RECARGA","ROLAR_MIRA","DEITADO_VEL","DEITADO_CAMERA","DEITADO_FARO",
  "ZUMBIS_MAX","ZUMBIS_FARO","ZUMBIS_FARO_IRRITADO","ZUMBIS_ALCANCE_ATAQUE","ZUMBIS_INTERVALO_ATAQUE" }
local cf = {}
for _, k in keys do table.insert(cf, string.format('"%s":%s', k, N(Config[k]))) end
table.insert(partes, '"config":{'..table.concat(cf, ",")..',"ROLAR_INVENCIVEL":['..N(Config.ROLAR_INVENCIVEL[1])..','..N(Config.ROLAR_INVENCIVEL[2])..']}')
-- ===== lanterna =====
local L = REQ("LanternaModelo")
local lo = {}
for _, l in L.montar() do if type(l) == "table" and l[1] and l[1].o then caixas(l, Vector3.new(L.ESCALA,L.ESCALA,L.ESCALA), false, lo) end end
table.insert(partes, '"lanterna":{"cx":['..table.concat(lo, ",")..'],"luz":['..N(L.LUZ.X*L.ESCALA)..','..N(L.LUZ.Y*L.ESCALA)..','..N(L.LUZ.Z*L.ESCALA)..']}')
-- ===== aparência real (mesma conta do VisualR6.aplicar), em coordenadas do protótipo (frente +Z) =====
local Ap = REQ("Aparencia")
local PARTE = { cabeca = "Head", tronco = "Torso", bracoE = "Right Arm", bracoD = "Left Arm", pernaE = "Right Leg", pernaD = "Left Leg" }
local TAM = { Head = Vector3.new(Config.CABECA_STUDS, Config.CABECA_STUDS, Config.CABECA_STUDS), Torso = Vector3.new(2,2,1),
  ["Right Arm"] = Vector3.new(1,2,1), ["Left Arm"] = Vector3.new(1,2,1), ["Right Leg"] = Vector3.new(1,2,1), ["Left Leg"] = Vector3.new(1,2,1) }
local function limites(nome, w)
  local L = Ap.LIMITES
  if nome == "cabeca" then return L.cabeca.min, L.cabeca.max end
  if nome == "tronco" then return L.tronco.min, L.tronco.max end
  if nome == "pernaE" or nome == "pernaD" then return L.perna.min, L.perna.max end
  local h = w / 2
  return Vector3.new(-h, L.braco.min.Y, L.braco.min.Z), Vector3.new(h, L.braco.max.Y, L.braco.max.Z)
end
local function visual(vis, cores, w)
  local ps = {}
  for nome, lista in vis.partes do
    local parte = PARTE[nome]
    local mn, mx = limites(nome, w)
    local d = mx - mn
    local esc = Vector3.new(TAM[parte].X / d.X, TAM[parte].Y / d.Y, TAM[parte].Z / d.Z)
    local meio = (mn + mx) / 2
    local cx = {}
    for _, b in lista do
      local c = (b.o + b.s / 2 - meio) * esc
      local s = b.s * esc
      table.insert(cx, string.format('[%s,%s,%s,%s,%s,%s,"%s"]', N(c.X),N(c.Y),N(c.Z),N(s.X),N(s.Y),N(s.Z), toHex(b.c)))
    end
    table.insert(ps, string.format('"%s":[%s]', parte, table.concat(cx, ",")))
  end
  return string.format('{"cores":{"cabeca":"%s","bracos":"%s","tronco":"%s","pernas":"%s"},"partes":{%s}}',
    toHex(cores[1]), toHex(cores[2]), toHex(cores[3]), toHex(cores[4]), table.concat(ps, ","))
end
local vs = {}
for id in Z.TIPOS do
  local v = Z.montar(id)
  table.insert(vs, string.format('"%s":%s', id, visual(v, { v.pele, v.pele, v.tronco, v.calca }, 4)))
end
local vj = Ap.montar(Ap.validar({}))
table.insert(vs, '"jogador":' .. visual(vj, { vj.pele, vj.pele, vj.camisa, vj.calca }, vj.larguraBraco))
table.insert(partes, '"visuais":{' .. table.concat(vs, ",") .. '}')
-- ===== itens de sobrevivência (nome, efeito, ícone 16x16 e modelo no chão) =====
local I = REQ("Itens")
local its = {}
for _, id in { "comida", "barra", "maca", "bolacha", "agua", "bandagem", "kit" } do
  local d = I.POR_ID[id]
  local ic = {}
  for _, r in d.icone do table.insert(ic, string.format('[%s,%s,%s,%s,"%s"]', N(r[1]), N(r[2]), N(r[3]), N(r[4]), toHex(r[5]))) end
  local cx = {}
  caixas(d.caixas(), Vector3.new(d.escala, d.escala, d.escala), false, cx)
  table.insert(its, string.format('"%s":{"nome":"%s","fome":%s,"sede":%s,"icone":[%s],"cx":[%s],"peso":%s,"pilha":%s}', id, d.nome, N(d.fome or 0), N(d.sede or 0), table.concat(ic, ","), table.concat(cx, ","), N(d.loot.peso), N(d.pilha or 1)))
end
table.insert(partes, '"itens":{' .. table.concat(its, ",") .. '}')
local lt = {}
for _, v in m.loot do if v.X > -260 and v.X < 260 and v.Z > -330 and v.Z < 330 then table.insert(lt, string.format('[%s,%s,%s]', N(v.X), N(v.Y), N(v.Z))) end end
table.insert(partes, '"loot":[' .. table.concat(lt, ",") .. ']')
local extra = { "FOME_DURACAO","FOME_DANO","SEDE_DURACAO","SEDE_DANO","COMER_TEMPO","AGUA_GARRAFA","BEBER_TEMPO","BANDAGEM_CURA","BANDAGEM_TEMPO","KIT_CURA","KIT_TEMPO","TIRO_CABECA",
  "DESMEMBRAR_CABECA","DESMEMBRAR_BRACO","DESMEMBRAR_PERNA","DESMEMBRAR_CORTE","DESMEMBRAR_EXPLOSAO","DESMEMBRAR_VEL_UMA_PERNA","DESMEMBRAR_VEL_SEM_PERNAS","DESMEMBRAR_DANO_POR_BRACO","DESMEMBRAR_PEDACO_DURA","DESMEMBRAR_PEDACOS_MAX",
  "CAMERA_COICE_PITCH","CAMERA_COICE_LADO","CAMERA_COICE_MAX" }
local ex = {}
for _, k in extra do table.insert(ex, string.format('"%s":%s', k, N(Config[k]))) end
local ct = {}
for k, v in Config.COMER_TEMPOS do table.insert(ct, string.format('"%s":%s', k, N(v))) end
table.insert(partes, '"config2":{' .. table.concat(ex, ",") .. ',"COMER_TEMPOS":{' .. table.concat(ct, ",") .. '}}')

-- ===== v3: customização, equipamentos, roupas, porte das armas, animação do corpo =====
-- listas em coordenadas da parte R6 do protótipo (mesma conta do visual() acima)
local function conv(lista, nome, w)
  local parte = PARTE[nome]
  local mn, mx = limites(nome, w)
  local d = mx - mn
  local esc = Vector3.new(TAM[parte].X / d.X, TAM[parte].Y / d.Y, TAM[parte].Z / d.Z)
  local meio = (mn + mx) / 2
  local cx = {}
  for _, b in lista do
    local c = (b.o + b.s / 2 - meio) * esc
    local s = b.s * esc
    table.insert(cx, string.format('[%s,%s,%s,%s,%s,%s,"%s"]', N(c.X),N(c.Y),N(c.Z),N(s.X),N(s.Y),N(s.Z), toHex(b.c)))
  end
  return '[' .. table.concat(cx, ",") .. ']'
end
local function strs(t) local r = {} for _, v in t do table.insert(r, '"' .. tostring(v) .. '"') end return '[' .. table.concat(r, ",") .. ']' end
local function pares(t) local r = {} for _, p in t do table.insert(r, '["' .. tostring(p[1]) .. '","' .. p[2] .. '"]') end return '[' .. table.concat(r, ",") .. ']' end
do -- opções do menu (Aparencia.luau); a montagem das caixas foi portada para web/src/aparencia.js
  local P = Ap.PADRAO
  table.insert(partes, string.format('"aparencia":{"PELES":%s,"CORES_CABELO":%s,"OLHOS":%s,"CALCAS":%s,"CABELOS":%s,"BARBAS":%s,"SEXOS":%s,"DESGASTES":%s,"PADRAO":{"sexo":"%s","pele":"%s","olhos":"%s","cabelo":"%s","corCabelo":"%s","barba":"%s","calca":"%s","desgaste":%s}}',
    strs(Ap.PELES), strs(Ap.CORES_CABELO), strs(Ap.OLHOS), strs(Ap.CALCAS), pares(Ap.CABELOS), pares(Ap.BARBAS), pares(Ap.SEXOS), pares(Ap.DESGASTES),
    P.sexo, P.pele, P.olhos, P.cabelo, P.corCabelo, P.barba, P.calca, N(P.desgaste)))
end
do -- equipamentos vestidos
  local Col, Moc, Cin, Cap = REQ("ColeteModelo"), REQ("MochilaModelo"), REQ("CintoModelo"), REQ("CapaceteModelo")
  table.insert(partes, string.format('"equip":{"colete":%s,"mochila":%s,"mochilaC":%s,"cinto":%s,"cintoC":%s,"capacete":%s}',
    conv(Col.montar().colete, "tronco", 4), conv(Moc.montar(false).mochila, "tronco", 4), conv(Moc.montar(true).mochila, "tronco", 4),
    conv(Cin.montar(false).cinto, "tronco", 4), conv(Cin.montar(true).cinto, "tronco", 4), conv(Cap.montar().capacete, "cabeca", 4)))
end
do -- roupas (RoupaModelo): números + caixas para braço largo (4) e fino (3)
  local Ro = REQ("RoupaModelo")
  local rs = {}
  for _, r in Ro.LISTA do
    local vs = {}
    for _, w in { 4, 3 } do
      local ps = {}
      for nome, lista in Ro.montar(r.id, w) do if #lista > 0 then table.insert(ps, string.format('"%s":%s', PARTE[nome], conv(lista, nome, w))) end end
      table.insert(vs, '"w' .. w .. '":{' .. table.concat(ps, ",") .. '}')
    end
    table.insert(rs, string.format('"%s":{"nome":"%s","lugar":"%s","calor":%s,"frio":%s,"defesa":%s,"bolsos":%s,"vel":%s,"folego":%s,"cor":"%s",%s}',
      r.id, r.nome, r.lugar, N(r.calor), N(r.frio), N(r.defesa), N(r.bolsos), N(r.vel), N(r.folego), r.cor, table.concat(vs, ",")))
  end
  table.insert(partes, '"roupas":{' .. table.concat(rs, ",") .. '}')
end
do -- porte (PorteModelo): onde cada arma prende, a posição dela no tronco e os coldres
  local Po = REQ("PorteModelo")
  local function E(e, g, x) return Vector3.new(Config[e .. "_ESCALA"] * (g and Config[e .. "_GROSSURA"] or 1), Config[e .. "_ESCALA"] * (x or 1), Config[e .. "_ESCALA"]) end
  local escDe = { pistola = E("PISTOLA", true), pistola40 = E("P40", true), sucata = E("SUCATA", true), revolver = E("REVOLVER", false),
    fuzil = E("FUZIL", true), ia2 = E("FUZIL", true), escopeta = E("ESCOPETA", true, Config.ESCOPETA_GROSSURA), faca = E("FACA", true), machado = E("MACHADO", true) }
  local ts = {}
  for tipo, lista in Po.ANCORAS do
    local vs = {}
    for _, a in lista do
      for _, col in { false, true } do
        local v = Po.vaga(tipo, a, col)
        local base = Po.montar({}, col).porte
        local tudo = Po.montar({ [tipo] = a }, col).porte
        local extra = {}
        for i = #base + 1, #tudo do table.insert(extra, tudo[i]) end
        local q = ""
        if v and escDe[tipo] then
          local cf = Po.quadro(v, escDe[tipo])
          local r = { cf:GetComponents() }
          local nn = {} for _, x in r do table.insert(nn, N(x)) end
          q = '"q":[' .. table.concat(nn, ",") .. '],'
        end
        table.insert(vs, string.format('"%s%s":{%s"cx":%s}', a, col and "C" or "", q, conv(extra, "tronco", 4)))
      end
    end
    table.insert(ts, string.format('"%s":{"ancoras":%s,%s}', tipo, strs(lista), table.concat(vs, ",")))
  end
  table.insert(partes, string.format('"porte":{"base":%s,"baseC":%s,"armas":{%s}}', conv(Po.montar({}, false).porte, "tronco", 4), conv(Po.montar({}, true).porte, "tronco", 4), table.concat(ts, ",")))
end
do -- números do corpo, equipamento, granada, ciclo e infecção
  local ks = { "CORPO_INCLINA_ANDAR","CORPO_INCLINA_CORRER","CORPO_INCLINA_ACEL","CORPO_INCLINA_CURVA","CORPO_INCLINA_LADO","CORPO_INCLINA_MAX",
    "POUSO_AGACHA","POUSO_TEMPO","POUSO_DESCE","CAMERA_POUSO","VIDA_MANCANDO","INVENTARIO_ESPACOS","MOCHILA_ESPACOS","CINTO_ESPACOS",
    "COLETE_DURABILIDADE","CAPACETE_DURABILIDADE","GRANADA_CAPACIDADE","GRANADA_INTERVALO","GRANADA_SOLTA","GRANADA_ALCANCE","GRANADA_PAVIO","GRANADA_RAIO","GRANADA_DANO","GRANADA_EMPURRAO",
    "DIA_SEGUNDOS","NOITE_SEGUNDOS","HORDA_POR_NOITE","INFECCAO_CHANCE","INFECCAO_MINIMO","INFECCAO_DURACAO","INFECCAO_MORDIDA","INFECCAO_LIMPAR","INFECCAO_TOSSE_DANO","INFECCAO_TERMINAL_DANO" }
  local r = {}
  for _, k in ks do if Config[k] ~= nil then table.insert(r, string.format('"%s":%s', k, N(Config[k]))) end end
  local function tab(t) local x = {} for k, v in t do table.insert(x, string.format('"%s":%s', k, N(v))) end return '{' .. table.concat(x, ",") .. '}' end
  table.insert(r, '"COLETE_ABSORVE":' .. tab(Config.COLETE_ABSORVE)); table.insert(r, '"COLETE_DESGASTE":' .. tab(Config.COLETE_DESGASTE))
  table.insert(r, '"CAPACETE_ABSORVE":' .. tab(Config.CAPACETE_ABSORVE)); table.insert(r, '"CAPACETE_DESGASTE":' .. tab(Config.CAPACETE_DESGASTE))
  table.insert(r, string.format('"INFECCAO_TOSSE":[%s,%s]', N(Config.INFECCAO_TOSSE[1]), N(Config.INFECCAO_TOSSE[2])))
  table.insert(partes, '"config3":{' .. table.concat(r, ",") .. '}')
end
do -- granada (modelo)
  local G = REQ("GranadaModelo")
  local o = {}
  local e = Config.GRANADA_ESCALA
  for _, l in G.montar() do if type(l) == "table" and l[1] and l[1].o then caixas(l, Vector3.new(e, e, e), false, o) end end
  table.insert(partes, '"granada":{"cx":[' .. table.concat(o, ",") .. ']}')
end
print('{'..table.concat(partes, ",")..'}')
