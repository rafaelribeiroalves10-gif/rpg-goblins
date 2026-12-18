--!strict
-- Monta os prédios abandonados e a farmácia (Shared/PredioModelo) nos lugares de PredioModelo.LUGARES.
--   Paredes, lajes e entulho grande colidem; enfeites não. A escada de mão do prédio comercial é um TrussPart (dá
--   para subir até o telhado). Itens nascem dentro da farmácia (remédios) e no telhado do comercial (qualquer coisa),
--   sempre nos mesmos pontos, voltando um tempo depois de pegos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Itens = require(ReplicatedStorage.Shared.Itens)
local PredioModelo = require(ReplicatedStorage.Shared.PredioModelo)
local CidadeModelo = require(ReplicatedStorage.Shared.CidadeModelo)
local Inventario = require(script.Parent.Inventario)

local Predios = {}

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

local function parte(pai: Instance, cx: { o: Vector3, s: Vector3, c: Color3, mat: Enum.Material? }, base: Vector3, colide: boolean)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(math.max(cx.s.X, 0.05), math.max(cx.s.Y, 0.05), math.max(cx.s.Z, 0.05))
	p.CFrame = CFrame.new(base + cx.o + cx.s / 2)
	p.Color = cx.c
	p.Material = cx.mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = colide
	p.CanTouch = false
	if not colide then
		p.CastShadow = cx.s.X * cx.s.Y * cx.s.Z > 4 -- enfeite pequeno não faz sombra (mais leve)
		p.CanQuery = cx.s.Y > 0.3 -- caquinho no chão não atrapalha os raios
	end
	p.Parent = pai
end

local function montar(tipo: string, pos: Vector3)
	local mod = PredioModelo.montar(tipo)
	local m = Instance.new("Model")
	m.Name = PredioModelo.TIPOS[tipo].nome
	for _, cx in mod.solido do parte(m, cx, pos, true) end
	for _, cx in mod.visual do parte(m, cx, pos, false) end
	for _, cx in mod.escadas do
		local t = Instance.new("TrussPart")
		t.Anchored = true
		t.Size = cx.s
		t.CFrame = CFrame.new(pos + cx.o + cx.s / 2)
		t.Color = cx.c
		t.Material = cx.mat or Enum.Material.Metal
		t.Style = Enum.Style.AlternatingSupports
		t.Parent = m
	end
	-- rampas (WedgePart): a cunha sobe para o lado +Z dela (a face inclinada é a da frente, -Z); gira para `sobe`
	local cunhas = mod.cunhas
	if cunhas then for _, cu in cunhas do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		local ladoX = cu.sobe == "+X" or cu.sobe == "-X"
		w.Size = if ladoX then Vector3.new(cu.s.Z, cu.s.Y, cu.s.X) else cu.s
		local giro = if cu.sobe == "+Z" then 0 elseif cu.sobe == "-Z" then math.pi elseif cu.sobe == "+X" then math.pi / 2 else -math.pi / 2
		w.CFrame = CFrame.new(pos + cu.o + cu.s / 2) * CFrame.Angles(0, giro, 0)
		w.Color = cu.c
		w.Material = cu.mat or Enum.Material.Asphalt
		w.TopSurface = Enum.SurfaceType.Smooth
		w.Parent = m
	end end
	m.Parent = pasta
	-- itens: remédios na farmácia, qualquer coisa no telhado
	local sorteio = if tipo == "farmacia" then sortearFarmacia else sortearQualquer
	for _, l in mod.loot do
		Inventario.pilhaFixa(pos + l, sorteio, Config.LOOT_VOLTA)
	end
end

function Predios.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Predios"
	pasta.Parent = workspace
end

function Predios.start()
	for _, l in PredioModelo.LUGARES do montar(l.tipo, l.pos) end
	-- ruas e quarteirões da cidade (Shared/CidadeModelo); loot nas ruínas, nos terrenos baldios e no posto
	local cid = CidadeModelo.montar(PredioModelo.cidade())
	local m = Instance.new("Model")
	m.Name = "Cidade"
	for _, cx in cid.solido do parte(m, cx, Vector3.zero, true) end
	for _, cx in cid.visual do parte(m, cx, Vector3.zero, false) end
	m.Parent = pasta
	for _, l in cid.loot do Inventario.pilhaFixa(l, sortearQualquer, Config.LOOT_VOLTA) end
end

return Predios
