local function mat(m) if m == nil then return "SmoothPlastic" end local s = tostring(m) return (s:gsub("^Mat%.", "")) end
local function lista(L, esc, out)
  esc = esc or Vector3.new(1,1,1)
  for _, b in L do
    table.insert(out, string.format('{"o":[%s,%s,%s],"s":[%s,%s,%s],"c":"%s","m":"%s"}', num(b.o.X*esc.X),num(b.o.Y*esc.Y),num(b.o.Z*esc.Z),num(b.s.X*esc.X),num(b.s.Y*esc.Y),num(b.s.Z*esc.Z), toHex(b.c), mat(b.mat)))
  end
end
local Config = REQ("Config")
local cenas = {}
-- carros
local CM = REQ("CarroModelo")
local s = 77
local function r(a, b) s = (s * 1103515245 + 12345) % 2147483648 local x = s / 2147483648 if a and b then return a + (b - a) * x end return x end
local cores = { seda = 1, hatch = 2, picape = 5, kombi = 6, taxi = 3, policia = 4 }
local carros = {}
for _, tp in CM.TIPOS do
  for _, es in { "largado", "batido" } do
    local m = CM.montar(tp, CM.CORES[cores[tp]], es, r)
    local out = {}
    lista(m.solido, nil, out); lista(m.visual, nil, out)
    table.insert(carros, string.format('"%s_%s":[%s]', tp, es, table.concat(out, ",")))
  end
end
table.insert(cenas, '"carros":{'..table.concat(carros, ",")..'}')
-- armas (em studs)
local function V3(x,y,z) return Vector3.new(x,y,z) end
local armas = {
  { "escopeta", "EscopetaModelo", V3(Config.ESCOPETA_ESCALA*Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA*Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA), "CANO" },
  { "pistola", "PistolaModelo", V3(Config.PISTOLA_ESCALA*Config.PISTOLA_GROSSURA, Config.PISTOLA_ESCALA, Config.PISTOLA_ESCALA), "CANO" },
  { "pistola40", "Pistola1911Modelo", V3(Config.P40_ESCALA*Config.P40_GROSSURA, Config.P40_ESCALA, Config.P40_ESCALA), "CANO" },
  { "revolver", "RevolverModelo", V3(Config.REVOLVER_ESCALA, Config.REVOLVER_ESCALA, Config.REVOLVER_ESCALA), "CANO" },
  { "fuzil", "FuzilModelo", V3(Config.FUZIL_ESCALA*Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA), "CANO" },
  { "ia2", "IA2Modelo", V3(Config.FUZIL_ESCALA*Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA), "CANO" },
  { "faca", "FacaModelo", V3(Config.FACA_ESCALA*Config.FACA_GROSSURA, Config.FACA_ESCALA, Config.FACA_ESCALA), "PONTA" },
  { "machado", "MachadoModelo", V3(Config.MACHADO_ESCALA*Config.MACHADO_GROSSURA, Config.MACHADO_ESCALA, Config.MACHADO_ESCALA), "PONTA" },
  { "sucata", "PistolaSucataModelo", V3(Config.SUCATA_ESCALA*Config.SUCATA_GROSSURA, Config.SUCATA_ESCALA, Config.SUCATA_ESCALA), "CANO" },
  { "lanterna", "LanternaModelo", V3(0.05, 0.05, 0.05), "LUZ" },
  { "granada", "GranadaModelo", V3(Config.GRANADA_ESCALA, Config.GRANADA_ESCALA, Config.GRANADA_ESCALA), "CENTRO" },
}
local js = {}
for _, a in armas do
  local M = REQ(a[2])
  local partes = M.montar()
  local out = {}
  for _, l in partes do if type(l) == "table" and l[1] and l[1].o then lista(l, a[3], out) end end
  local c = M[a[4]] or Vector3.new(0,0,0)
  table.insert(js, string.format('"%s":{"cx":[%s],"cano":[%s,%s,%s],"esc":%s}', a[1], table.concat(out, ","), num(c.X*a[3].X), num(c.Y*a[3].Y), num(c.Z*a[3].Z), num(a[3].Z)))
end
table.insert(cenas, '"armas":{'..table.concat(js, ",")..'}')
-- viatura
local VM = REQ("ViaturaModelo")
local vm = VM.montar()
local out = {} lista(vm.corpo, nil, out)
table.insert(cenas, '"viatura":['..table.concat(out, ",")..']')
print('{'..table.concat(cenas, ",")..'}')
