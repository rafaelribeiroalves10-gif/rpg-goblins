--!strict
-- Monta os prédios abandonados e a farmácia (Shared/PredioModelo) nos lugares de PredioModelo.LUGARES.
--   Paredes, lajes e entulho grande colidem; enfeites não. A escada de mão do prédio comercial é um TrussPart (dá
--   para subir até o telhado). Itens nascem dentro da farmácia (remédios) e no telhado do comercial (qualquer coisa),
--   sempre nos mesmos pontos, voltando um tempo depois de pegos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Itens = require(ReplicatedStorage.Shared.Itens)
local PredioModelo = require(ReplicatedStorage.Shared.PredioModelo)
local EscolaModelo = require(ReplicatedStorage.Shared.EscolaModelo)
local BairrosModelo = require(ReplicatedStorage.Shared.BairrosModelo)
local EsgotoModelo = require(ReplicatedStorage.Shared.EsgotoModelo)
local ParqueModelo = require(ReplicatedStorage.Shared.ParqueModelo)
local RuasModelo = require(ReplicatedStorage.Shared.RuasModelo)
local CidadeModelo = require(ReplicatedStorage.Shared.CidadeModelo)
local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local Inventario = require(script.Parent.Inventario)
local Avenida = require(script.Parent.Avenida)
local Vila = require(script.Parent.Vila)
local Centro = require(script.Parent.Centro)
local Supermercado = require(script.Parent.Supermercado)
local Fabrica = require(script.Parent.Fabrica)
local Hospital = require(script.Parent.Hospital)
local Portas = require(script.Parent.Portas)
local Ciclo = require(script.Parent.Ciclo)
local Quartel = require(script.Parent.Quartel)

local Predios = {}
local pronto = false

-- ninhos de zumbi: onde os grupos nascem nas ruínas (os mesmos pontos do loot, que ficam no chão lá dentro)
export type PontoNinho = { pos: Vector3, grande: boolean, chefe: string? }
local ninhos: { PontoNinho } = {}
local RUINAS_GRANDES: { [string]: boolean } = { hotel = true, torre = true, shopping = true }
function Predios.ninhos(): { PontoNinho }
	return ninhos
end
-- carros abandonados da cidade (o sistema Carros põe o "vasculhar" e o alarme neles); vazia até a cidade ser montada
local carros: { CarroModelo.Vaga } = {}
-- o mapa já foi todo montado? (os carros do quartel entram por último)
function Predios.pronto(): boolean return pronto end

function Predios.carros(): { CarroModelo.Vaga }
	return carros
end

local rng = Random.new()
local pasta: Folder

-- o que se acha na farmácia (id, peso, quantidade mínima e máxima)
local FARMACIA: { { id: string, peso: number, min: number, max: number } } = {
	{ id = "bandagem", peso = 3, min = 1, max = 3 },
	{ id = "remedio", peso = 3, min = 1, max = 2 },
	{ id = "antibiotico", peso = 2, min = 1, max = 2 },
	{ id = "kit", peso = 1.2, min = 1, max = 1 },
	{ id = "agua", peso = 1, min = 1, max = 2 },
	{ id = "soro", peso = 0.3, min = 1, max = 1 },
}

local function sortearFarmacia(): (string, number)
	local total = 0
	for _, f in FARMACIA do total += f.peso end
	local r = rng:NextNumber(0, total)
	for _, f in FARMACIA do
		r -= f.peso
		if r <= 0 then return f.id, rng:NextInteger(f.min, f.max) end
	end
	return "bandagem", 1
end

local function sortearQualquer(): (string, number)
	return Itens.sortear(rng)
end

-- o mapa inteiro tem ~20 mil peças: a cada lote o servidor respira um quadro (sem "Script timeout" nem travada)
local criadas = 0
local LOTE = 1500

-- asfalto e concreto compridos são divididos em pedaços de até 64 studs: textura pixelada distorce no celular depois
-- de ~16 repetições numa peça só (IDENTIDADE_VISUAL.md)
local PEDACO, DIVIDIR = 64, 96
local function parte(pai: Instance, cx: { o: Vector3, s: Vector3, c: Color3, mat: Enum.Material?, letra: boolean?, fixa: boolean?, carro: boolean? }, base: Vector3, colide: boolean, giro: CFrame?)
	if (cx.mat == Enum.Material.Asphalt or cx.mat == Enum.Material.Concrete) and cx.s.Y < 4 then
		for _, e in { "X", "Z" } do
			local len = if e == "X" then cx.s.X else cx.s.Z
			if len > DIVIDIR then
				local n = math.ceil(len / PEDACO)
				local w = len / n
				for i = 0, n - 1 do
					local o = if e == "X" then cx.o + Vector3.new(i * w, 0, 0) else cx.o + Vector3.new(0, 0, i * w)
					local s = if e == "X" then Vector3.new(w, cx.s.Y, cx.s.Z) else Vector3.new(cx.s.X, cx.s.Y, w)
					parte(pai, { o = o, s = s, c = cx.c, mat = cx.mat }, base, colide, giro)
				end
				return
			end
		end
	end
	criadas += 1
	if criadas % LOTE == 0 then task.wait() end
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(math.max(cx.s.X, 0.05), math.max(cx.s.Y, 0.05), math.max(cx.s.Z, 0.05))
	p.CFrame = if giro then giro * CFrame.new(base + cx.o + cx.s / 2) else CFrame.new(base + cx.o + cx.s / 2)
	p.Color = cx.c
	p.Material = cx.mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if cx.letra then p.Name = "Letra" elseif cx.fixa then p.Name = "Fixa" elseif cx.carro then p.Name = "Carro" end -- o cliente lê o nome (MiudezasMundo, TexturasMundo)
	p.CanCollide = colide
	p.CanTouch = false
	if not colide then
		p.CastShadow = cx.s.X * cx.s.Y * cx.s.Z > 4 -- enfeite pequeno não faz sombra (mais leve)
		p.CanQuery = cx.s.Y > 0.3 -- caquinho no chão não atrapalha os raios
	end
	p.Parent = pai
end

-- Para que lado a WedgePart sobe? Em vez de supor, mede uma vez: uma cunha de teste lá no alto e dois raios de cima,
-- um de cada lado em Z. As rampas (favela, estrada, elevado) giram 180° se ela subir para -Z.
local sentidoCunha: number? = nil
local function cunhaSobeParaMaisZ(): number
	local s = sentidoCunha
	if s then return s end
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = Vector3.new(4, 4, 4)
	w.CFrame = CFrame.new(0, 900, 0)
	w.Transparency = 1
	w.Parent = workspace
	local filtro = RaycastParams.new()
	filtro.IgnoreWater = true
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { w }
	local mais = workspace:Raycast(Vector3.new(0, 910, 1.5), Vector3.new(0, -20, 0), filtro)
	local menos = workspace:Raycast(Vector3.new(0, 910, -1.5), Vector3.new(0, -20, 0), filtro)
	w:Destroy()
	local medido = if mais and menos and menos.Position.Y > mais.Position.Y + 0.5 then -1 else 1
	if not (mais and menos) then warn("[Predios] não deu para medir a WedgePart; supondo que ela sobe para +Z") end
	sentidoCunha = medido
	return medido
end

local function montar(tipo: string, pos: Vector3, giro: number?)
	local quadro = CFrame.new(pos) * CFrame.Angles(0, giro or 0, 0)
	local mod = PredioModelo.montar(tipo)
	-- carros abandonados (estrada, elevado): passam para o mapa (o sistema Carros põe o vasculhar)
	local cs = mod.carros
	if cs then
		for _, v in cs do
			table.insert(carros, {
				centro = quadro * v.centro, bau = quadro * v.bau, frente = quadro * v.frente, tras = quadro * v.tras, largura = v.largura,
				eixoX = v.eixoX, sentido = v.sentido, tipo = v.tipo, estado = v.estado, cor = v.cor, giro = giro,
			})
		end
	end
	local m = Instance.new("Model")
	m.Name = PredioModelo.TIPOS[tipo].nome
	for _, cx in mod.solido do parte(m, cx, Vector3.zero, true, quadro) end
	for _, cx in mod.visual do parte(m, cx, Vector3.zero, false, quadro) end
	for _, cx in mod.escadas do
		local t = Instance.new("TrussPart")
		t.Anchored = true
		t.Size = cx.s
		t.CFrame = quadro * CFrame.new(cx.o + cx.s / 2)
		t.Color = cx.c
		t.Material = cx.mat or Enum.Material.Metal
		t.Style = Enum.Style.AlternatingSupports
		t.Parent = m
	end
	if mod.movel then Quartel.mobiliar(m, mod.movel, quadro) end
	Portas.montar(m, mod.abrir, quadro)
	-- rampas (WedgePart): gira a cunha para subir para `sobe` (o lado em que ela sobe é medido, não suposto)
	local cunhas = mod.cunhas
	if cunhas then for _, cu in cunhas do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		local ladoX = cu.sobe == "+X" or cu.sobe == "-X"
		w.Size = if ladoX then Vector3.new(cu.s.Z, cu.s.Y, cu.s.X) else cu.s
		local vira = if cu.sobe == "+Z" then 0 elseif cu.sobe == "-Z" then math.pi elseif cu.sobe == "+X" then math.pi / 2 else -math.pi / 2
		if cunhaSobeParaMaisZ() < 0 then vira += math.pi end
		w.CFrame = quadro * CFrame.new(cu.o + cu.s / 2) * CFrame.Angles(0, vira, 0)
		w.Color = cu.c
		w.Material = cu.mat or Enum.Material.Asphalt
		w.TopSurface = Enum.SurfaceType.Smooth
		w.Parent = m
	end end
	m.Parent = pasta
	-- itens: remédios na farmácia, qualquer coisa no telhado
	local sorteio = if tipo == "farmacia" then sortearFarmacia else sortearQualquer
	for _, l in mod.loot do
		if RUINAS_GRANDES[tipo] then table.insert(ninhos, { pos = quadro * l, grande = true }) end
		Inventario.pilhaFixa(quadro * l, sorteio, Config.LOOT_VOLTA)
	end
end

function Predios.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Predios"
	pasta.Parent = workspace
end

-- escada de mão (dá para subir)
local function escadaDeMao(m: Instance, cx: { o: Vector3, s: Vector3, c: Color3, mat: Enum.Material? }, pos: Vector3, giro: CFrame?)
	local t = Instance.new("TrussPart")
	t.Anchored = true
	t.Size = cx.s
	t.CFrame = (giro or CFrame.identity) * CFrame.new(pos + cx.o + cx.s / 2)
	t.Color = cx.c
	t.Material = cx.mat or Enum.Material.Metal
	t.Style = Enum.Style.AlternatingSupports
	t.Parent = m
end

-- mapa novo: a escola murada no centro, a avenida em volta e as 6 ruas (Shared/EscolaModelo e RuasModelo)
local postes: { PointLight } = {}
local postesAcesos = false
local function luzDePoste(pai: Instance, onde: Vector3)
	local p = Instance.new("Part")
	p.Name = "Luz"
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Position = onde
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 214, 150)
	l.Brightness = 1.2
	l.Range = 30
	l.Enabled = false
	l.Parent = p
	p.Parent = pai
	table.insert(postes, l)
end

local function montarEscola()
	local e = EscolaModelo.montar()
	local m = Instance.new("Model")
	m.Name = "Escola"
	for _, cx in e.solido do parte(m, cx, Vector3.zero, true) end
	for _, cx in e.visual do parte(m, cx, Vector3.zero, false) end
	for _, cx in e.escadas do escadaDeMao(m, cx, Vector3.zero) end
	Quartel.mobiliar(m, e.movel, CFrame.identity)
	Portas.montar(m, e.abrir, CFrame.identity)
	m.Parent = pasta
	for _, l in e.remedios do Inventario.pilhaFixa(l, sortearFarmacia, Config.LOOT_VOLTA) end
	for _, l in e.loot do Inventario.pilhaFixa(l, sortearQualquer, Config.LOOT_VOLTA) end
	local trechos, vagas = RuasModelo.montar()
	for _, t in trechos do
		local mr = Instance.new("Model")
		mr.Name = t.nome
		local giro = CFrame.Angles(0, t.giro, 0)
		for _, cx in t.solido do parte(mr, cx, Vector3.zero, true, giro) end
		for _, cx in t.visual do parte(mr, cx, Vector3.zero, false, giro) end
		if t.luzes then for _, l in t.luzes do luzDePoste(mr, giro * l) end end
		mr.Parent = pasta
		for _, l in t.loot do -- a ruína no fim de cada rua é um ninho grande
			local p = giro * l
			table.insert(ninhos, { pos = p, grande = true })
			Inventario.pilhaFixa(p, sortearQualquer, Config.LOOT_VOLTA)
		end
	end
	for _, v in vagas do table.insert(carros, v) end
	-- as ruas prontas: lotes e os prédios grandes
	for _, t in BairrosModelo.montar() do
		local mr = Instance.new("Model")
		mr.Name = t.nome
		local giro = CFrame.Angles(0, t.giro, 0)
		for _, cx in t.solido do parte(mr, cx, Vector3.zero, true, giro) end
		for _, cx in t.visual do parte(mr, cx, Vector3.zero, false, giro) end
		if t.movel then Quartel.mobiliar(mr, t.movel, giro) end
		Portas.montar(mr, t.abrir, giro)
		if t.luzes then for _, l in t.luzes do luzDePoste(mr, giro * l) end end
		mr.Parent = pasta
		for _, l in t.loot do
			Inventario.pilhaFixa(giro * l, sortearQualquer, Config.LOOT_VOLTA)
			table.insert(ninhos, { pos = giro * l, grande = false })
		end
		-- ruas menores, becos e vielas: escada de mão, achados sem ninho e carros largados
		if t.escadas then for _, cx in t.escadas do escadaDeMao(mr, cx, Vector3.zero, giro) end end
		if t.achados then for _, l in t.achados do Inventario.pilhaFixa(giro * l, sortearQualquer, Config.LOOT_VOLTA) end end
		if t.vagas then for _, v in t.vagas do
			local c = table.clone(v)
			c.centro, c.bau, c.frente, c.tras, c.giro = giro * v.centro, giro * v.bau, giro * v.frente, giro * v.tras, t.giro
			table.insert(carros, c)
		end end
	end
	for _, g in BairrosModelo.predios() do montar(g.tipo, g.pos, g.giro) end
	local doQuartel, largados = Quartel.montar(pasta, parte, escadaDeMao)
	for _, n in doQuartel do table.insert(ninhos, { pos = n.pos, grande = n.grande }) end
	for _, v in largados do table.insert(carros, v) end
	local doHospital, naPorta = Hospital.montar(pasta, parte, escadaDeMao)
	for _, n in doHospital do table.insert(ninhos, { pos = n.pos, grande = n.grande }) end
	for _, v in naPorta do table.insert(carros, v) end
	local daFabrica, sucateados = Fabrica.montar(pasta, parte, escadaDeMao)
	for _, n in daFabrica do table.insert(ninhos, { pos = n.pos, grande = n.grande }) end
	for _, v in sucateados do table.insert(carros, v) end
	local daAvenida, noPosto = Avenida.montar(pasta, parte, escadaDeMao)
	for _, n in daAvenida do table.insert(ninhos, { pos = n.pos, grande = n.grande }) end
	for _, v in noPosto do table.insert(carros, v) end
	local daVila, naVila = Vila.montar(pasta, parte, escadaDeMao)
	for _, n in daVila do table.insert(ninhos, { pos = n.pos, grande = n.grande }) end
	for _, v in naVila do table.insert(carros, v) end
	local doCentro, noCentro = Centro.montar(pasta, parte, escadaDeMao)
	for _, n in doCentro do table.insert(ninhos, { pos = n.pos, grande = n.grande }) end
	for _, v in noCentro do table.insert(carros, v) end
	local doMercado, noMercado = Supermercado.montar(pasta, parte, escadaDeMao)
	for _, n in doMercado do table.insert(ninhos, n) end
	for _, v in noMercado do table.insert(carros, v) end
	Hospital.erguerLugares(pasta, ParqueModelo, function() return "agua", 1 end, parte, escadaDeMao) -- parque: só brinquedo, sem item nem zumbi
	-- o esgoto embaixo das ruas
	for _, t in EsgotoModelo.montar() do
		local mr = Instance.new("Model")
		mr.Name = t.nome
		local giro = CFrame.Angles(0, t.giro, 0)
		for _, cx in t.solido do parte(mr, cx, Vector3.zero, true, giro) end
		for _, cx in t.visual do parte(mr, cx, Vector3.zero, false, giro) end
		for _, cx in t.escadas do escadaDeMao(mr, cx, Vector3.zero, giro) end
		for _, a in t.agua do
			local p = Instance.new("Part")
			p.Name = "Agua"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Size = a.s
			p.CFrame = giro * CFrame.new(a.o + a.s / 2)
			p.Color = a.c
			p.Material = Enum.Material.Glass
			p.Transparency = 0.3
			p.Parent = mr
		end
		for _, l in t.luzes do
			local p = Instance.new("Part")
			p.Name = "Luz"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = 1
			p.Size = Vector3.one * 0.2
			p.CFrame = giro * CFrame.new(l)
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 205, 130)
			pl.Brightness = 1.1
			pl.Range = 28
			pl.Parent = p
			p.Parent = mr
		end
		mr.Parent = pasta
		for _, l in t.loot do Inventario.pilhaFixa(giro * l, sortearQualquer, Config.LOOT_VOLTA) end
		for _, l in t.ninhos do table.insert(ninhos, { pos = giro * l, grande = false }) end
	end
end

function Predios.start()
	if Config.MAPA_ESTILO == "escola" then
		montarEscola()
		pronto = true
		task.spawn(function() -- os postes acendem de noite
			while true do
				local acesa = Ciclo.estado().escuro > 0.3
				if acesa ~= postesAcesos then
					postesAcesos = acesa
					for _, l in postes do l.Enabled = acesa end
				end
				task.wait(2)
			end
		end)
		return
	end
	for _, l in PredioModelo.LUGARES do montar(l.tipo, l.pos) end
	-- ruas e quarteirões da cidade (Shared/CidadeModelo); loot nas ruínas, nos terrenos baldios e no posto
	local cid = CidadeModelo.montar(PredioModelo.cidade())
	local m = Instance.new("Model")
	m.Name = "Cidade"
	for _, cx in cid.solido do parte(m, cx, Vector3.zero, true) end
	for _, cx in cid.visual do parte(m, cx, Vector3.zero, false) end
	if cid.movel then Quartel.mobiliar(m, cid.movel, CFrame.identity) end
	Portas.montar(m, cid.abrir, CFrame.identity)
	m.Parent = pasta
	for _, v in cid.carros do table.insert(carros, v) end
	pronto = true
	for _, l in cid.loot do
		Inventario.pilhaFixa(l, sortearQualquer, Config.LOOT_VOLTA)
		table.insert(ninhos, { pos = l, grande = false })
	end
end

return Predios
