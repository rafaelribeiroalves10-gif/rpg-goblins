-- Exporta os modelos de caixas (armas, veículos, equipamentos, itens) em JSON, já em studs, para modelos.html.
-- Uso: python3 empacotar.py modelos.luau <módulos> && luau bundle.luau > modelos.json   (ver foto_modelos.sh)
local function mat(m) if m == nil then return "SmoothPlastic" end local s = tostring(m) return (s:gsub("^Mat%.", "")) end
local function eV3(v) return type(v) == "table" and type(v.X) == "number" and type(v.Y) == "number" and type(v.Z) == "number" and v.o == nil end
local DESL, GIRA = nil, false -- deslocamento por grupo (peças montadas em volta de um pivô) e carro deitado em X
local function caixas(L, esc, out, d)
  d = d or Vector3.new(0,0,0)
  for _, b in L do
    if type(b) == "table" and b.o and b.s then
      local o, t = b.o + d, b.s
      if GIRA then o = Vector3.new(-(o.Z + t.Z), o.Y, o.X) t = Vector3.new(t.Z, t.Y, t.X) end
      table.insert(out, string.format('{"o":[%s,%s,%s],"s":[%s,%s,%s],"c":"%s","m":"%s"%s}', num(o.X*esc.X),num(o.Y*esc.Y),num(o.Z*esc.Z),
        num(t.X*esc.X),num(t.Y*esc.Y),num(t.Z*esc.Z), toHex(b.c), mat(b.mat), b.sobe and (',"sobe":"'..b.sobe..'"') or ""))
    end
  end
end
-- percorre qualquer tabela de partes ({nome = {caixas}} ou {nome = {sub = {caixas}}})
local function grupos(t, esc, pre, out)
  for k, v in t do
    if type(v) == "table" then
      if v[1] and type(v[1]) == "table" and v[1].o then
        local cx = {} caixas(v, esc, cx, DESL and DESL[pre..tostring(k)])
        table.insert(out, string.format('"%s%s":[%s]', pre, tostring(k), table.concat(cx, ",")))
      elseif not eV3(v) and v[1] == nil then grupos(v, esc, pre..tostring(k)..".", out) end
    end
  end
end
local function pontos(M, esc)
  local out = {}
  for k, v in M do
    if type(k) == "string" and k:match("^[A-Z_]+$") and eV3(v) then
      table.insert(out, string.format('"%s":[%s,%s,%s]', k, num(v.X*esc.X), num(v.Y*esc.Y), num(v.Z*esc.Z)))
    end
  end
  return "{"..table.concat(out, ",").."}"
end
local Config = REQ("Config")
local function V3(x,y,z) return Vector3.new(x,y,z) end
local s = 77
local function r(a, b) s = (s * 1103515245 + 12345) % 2147483648 local x = s / 2147483648 if a and b then return a + (b - a) * x end return x end
local TRONCO = V3(0.25, 2/12, 0.25)
local L = {
  -- id, módulo, função que monta, escala (studs/px), tipo (arma = usa regras de textura de arma)
  { "pistola", "PistolaModelo", function(M) return M.montar() end, V3(Config.PISTOLA_ESCALA*Config.PISTOLA_GROSSURA, Config.PISTOLA_ESCALA, Config.PISTOLA_ESCALA), "arma" },
  { "pistola_sucata", "PistolaSucataModelo", function(M) return M.montar() end, V3(0.06*1.6, 0.06, 0.06), "arma" }, -- (ainda sem Config: ver NOTAS_MODELAGEM.md)
  { "lanterna", "LanternaModelo", function(M) return M.montar() end, V3(0.05, 0.05, 0.05), "arma" },
  { "pistola40", "Pistola1911Modelo", function(M) return M.montar() end, V3(Config.P40_ESCALA*Config.P40_GROSSURA, Config.P40_ESCALA, Config.P40_ESCALA), "arma" },
  { "revolver", "RevolverModelo", function(M) return M.montar() end, V3(Config.REVOLVER_ESCALA, Config.REVOLVER_ESCALA, Config.REVOLVER_ESCALA), "arma" },
  { "fuzil", "FuzilModelo", function(M) return M.montar() end, V3(Config.FUZIL_ESCALA*Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA), "arma" },
  { "ia2", "IA2Modelo", function(M) return M.montar() end, V3(Config.FUZIL_ESCALA*Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA), "arma" },
  { "escopeta", "EscopetaModelo", function(M) return M.montar() end, V3(Config.ESCOPETA_ESCALA*Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA*Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA), "arma" },
  { "faca", "FacaModelo", function(M) return M.montar() end, V3(Config.FACA_ESCALA*Config.FACA_GROSSURA, Config.FACA_ESCALA, Config.FACA_ESCALA), "arma" },
  { "machado", "MachadoModelo", function(M) return M.montar() end, V3(Config.MACHADO_ESCALA*Config.MACHADO_GROSSURA, Config.MACHADO_ESCALA, Config.MACHADO_ESCALA), "arma" },
  { "granada", "GranadaModelo", function(M) return M.montar() end, V3(Config.GRANADA_ESCALA, Config.GRANADA_ESCALA, Config.GRANADA_ESCALA), "arma" },
  { "teleguiada", "GuiadaModelo", function(M) return M.montar() end, V3(0.1, 0.1, 0.1), "arma" },
  { "bazuca", "BazucaModelo", function(M) return M.montar() end, V3(0.1, 0.1, 0.1), "arma" },
  { "sniper", "SniperModelo", function(M) return M.montar() end, V3(0.15, 0.15, 0.1), "arma" },
  { "dupla", "DuplaModelo", function(M) return M.montar() end, V3(0.15, 0.15, 0.1), "arma" },
  { "giratoria", "GiratoriaModelo", function(M) return M.montar() end, V3(0.1, 0.1, 0.1), "arma" },
  { "metralhadora", "MetralhadoraModelo", function(M) return M.montar() end, V3(1,1,1), "arma" },
  { "moto", "MotoModelo", function(M) DESL = { garfo = M.PIVO_GARFO, rodaF = M.PIVO_GARFO + V3(0, M.EIXO_GARFO, 0), rodaT = M.PIVO_RODA_T } return M.montar("#8a2a24", 1) end, V3(Config.MOTO_ESCALA, Config.MOTO_ESCALA, Config.MOTO_ESCALA), "mundo" },
  { "viatura", "ViaturaModelo", function(M) local m = M.montar() DESL = {} for k, c in M.RODAS do DESL["rodas."..k] = c end return { corpo = m.corpo, rodas = m.rodas } end, V3(1,1,1), "mundo" },
  { "carro_seda", "CarroModelo", function(M) GIRA = true return M.montar("seda", M.CORES[1], "largado", r) end, V3(1,1,1), "mundo" },
  { "carro_picape", "CarroModelo", function(M) GIRA = true return M.montar("picape", M.CORES[5], "batido", r) end, V3(1,1,1), "mundo" },
  { "carro_kombi", "CarroModelo", function(M) GIRA = true return M.montar("kombi", M.CORES[6], "largado", r) end, V3(1,1,1), "mundo" },
  { "carro_policia", "CarroModelo", function(M) GIRA = true return M.montar("policia", M.CORES[3], "largado", r) end, V3(1,1,1), "mundo" },
  { "capacete", "CapaceteModelo", function(M) return M.montar() end, V3(0.15,0.15,0.15), "eq" },
  { "mochila", "MochilaModelo", function(M) return M.montar(false) end, TRONCO, "eq" },
  { "colete", "ColeteModelo", function(M) return M.montar() end, TRONCO, "eq" },
  { "cinto", "CintoModelo", function(M) return M.montar(false) end, TRONCO, "eq" },
  { "fogueira", "FogueiraModelo", function(M) return { fogueira = M.montar() } end, V3(0.18,0.18,0.18), "mundo" },
}
-- módulos extras (novos) entram pela variável EXTRAS do empacotador, se existirem
for _, e in (EXTRAS or {}) do table.insert(L, e) end
local filtro = FILTRO
local js = {}
for _, a in L do
  if MODS[a[2]] and (filtro == nil or filtro[a[1]]) then
    local M = REQ(a[2])
    DESL, GIRA = nil, false
    local g = {} grupos(a[3](M), a[4], "", g)
    table.insert(js, string.format('"%s":{"tipo":"%s","grupos":{%s},"pontos":%s}', a[1], a[5], table.concat(g, ","), pontos(M, a[4])))
  end
end
print("{"..table.concat(js, ",").."}")
