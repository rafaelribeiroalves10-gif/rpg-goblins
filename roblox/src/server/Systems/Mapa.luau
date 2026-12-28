--!strict
-- Gera a terra arrasada: chão, entulho, ruínas, barris, ponto de nascimento e a luz empoeirada.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local BairrosModelo = require(ReplicatedStorage.Shared.BairrosModelo)
local EsgotoModelo = require(ReplicatedStorage.Shared.EsgotoModelo)
local RioModelo = require(ReplicatedStorage.Shared.RioModelo)
local FechoModelo = require(ReplicatedStorage.Shared.FechoModelo)
local RuasModelo = require(ReplicatedStorage.Shared.RuasModelo)
local PredioModelo = require(ReplicatedStorage.Shared.PredioModelo)

local Mapa = {}

local rgb = Color3.fromRGB
local CONCRETO = { rgb(109, 106, 102), rgb(125, 119, 111), rgb(92, 87, 82) }
local FERRUGEM = rgb(110, 74, 50)
local ESCURO = rgb(74, 68, 64)

local function bloco(pai: Instance, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material, colide: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = colide ~= false
	p.Parent = pai
	return p
end

local GRAMADO = rgb(96, 112, 58) -- o chão é gramado; as folhinhas em pé são do cliente (Controllers/GramaMundo)

local function luz()
	Lighting.ClockTime = 17.4
	Lighting.Brightness = 2
	Lighting.Ambient = rgb(70, 55, 45)
	Lighting.OutdoorAmbient = rgb(150, 115, 85)
	Lighting.EnvironmentDiffuseScale = 0.4
	local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atm.Density = 0.42
	atm.Offset = 0.15
	atm.Color = rgb(199, 150, 105)
	atm.Decay = rgb(110, 80, 60)
	atm.Glare = 0.3
	atm.Haze = 2.5
	atm.Parent = Lighting
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	cc.Saturation = -0.2
	cc.TintColor = rgb(255, 236, 214)
	cc.Parent = Lighting
end

local function barril(pai: Instance, pos: Vector3, giro: number)
	local cf = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, giro, 0)
	bloco(pai, Vector3.new(2.2, 3, 2.2), cf, rgb(122, 62, 31), Enum.Material.CorrodedMetal)
	for _, y in { -0.8, 0.8 } do
		bloco(pai, Vector3.new(2.35, 0.3, 2.35), cf * CFrame.new(0, y, 0), rgb(78, 42, 22), Enum.Material.Metal)
	end
end

-- muro quebrado: colunas de 2 studs com alturas irregulares, às vezes com um vão de janela
local function ruina(pai: Instance, rng: Random, cf: CFrame, comprimento: number, alturaBase: number)
	local n = math.floor(comprimento / 2)
	for k = 0, n - 1 do
		local h = alturaBase * (0.35 + 0.65 * rng:NextNumber())
		if rng:NextNumber() < 0.12 then
			h = rng:NextNumber(0.5, 2)
		end
		local x = (k - n / 2) * 2 + 1
		local cor = CONCRETO[rng:NextInteger(1, #CONCRETO)]
		local janela = h > 7 and rng:NextNumber() < 0.25
		if janela then
			bloco(pai, Vector3.new(2, 3, 1.5), cf * CFrame.new(x, 1.5, 0), cor, Enum.Material.Concrete)
			bloco(pai, Vector3.new(2, h - 6, 1.5), cf * CFrame.new(x, 6 + (h - 6) / 2, 0), cor, Enum.Material.Concrete)
		else
			bloco(pai, Vector3.new(2, h, 1.5), cf * CFrame.new(x, h / 2, 0), cor, Enum.Material.Concrete)
		end
	end
	-- pedaços caídos do lado
	for _ = 1, rng:NextInteger(2, 5) do
		local s = rng:NextNumber(0.8, 2.2)
		bloco(pai, Vector3.new(s, s * 0.6, s), cf * CFrame.new(rng:NextNumber(-comprimento / 2, comprimento / 2), s * 0.3, rng:NextNumber(1.5, 4)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), CONCRETO[1], Enum.Material.Concrete, false)
	end
end

-- no mapa da escola nada do entulho cai nas ruas, na avenida nem na escola
local ESCOLA = Config.MAPA_ESTILO == "escola"
local function ocupado(p: Vector3, m: number): boolean
	if ESCOLA then return RuasModelo.naRua(p, m) or BairrosModelo.dentro(p, m) or not FechoModelo.dentro(p, m) end
	return PredioModelo.dentro(p, m)
end

function Mapa.init()
	luz()
	local pasta = Instance.new("Folder")
	pasta.Name = "Mapa"
	local rng = Random.new(Config.MAPA_SEMENTE)
	local R = Config.MAPA_RAIO

	if ESCOLA then
		-- o chão com um buraco de 8 x 8 em cada bueiro (a borda do EsgotoModelo fecha o que sobra): corta o retângulo em
		-- volta do buraco do meio e repete nos pedaços
		local furos: { Vector3 } = {}
		for _, b in EsgotoModelo.bueiros() do table.insert(furos, b.pos) end
		local function cobrir(x0: number, z0: number, x1: number, z1: number, lista: { Vector3 })
			if x1 - x0 < 0.05 or z1 - z0 < 0.05 then return end
			if #lista == 0 then
				local c = bloco(pasta, Vector3.new(x1 - x0, 4, z1 - z0), CFrame.new((x0 + x1) / 2, -2, (z0 + z1) / 2), GRAMADO, Enum.Material.Grass)
				c.Name = "Chao"
				return
			end
			table.sort(lista, function(a, b) return a.X < b.X end)
			local f = lista[math.ceil(#lista / 2)]
			local fx0, fx1 = math.max(x0, f.X - 4), math.min(x1, f.X + 4)
			local fz0, fz1 = math.max(z0, f.Z - 4), math.min(z1, f.Z + 4)
			-- quem toca cada pedaço (um furo pode ficar na divisa: entra nos dois)
			local function em(a0: number, b0: number, a1: number, b1: number): { Vector3 }
				local r: { Vector3 } = {}
				for _, g in lista do
					if g ~= f and g.X + 4 > a0 and g.X - 4 < a1 and g.Z + 4 > b0 and g.Z - 4 < b1 then table.insert(r, g) end
				end
				return r
			end
			cobrir(x0, z0, fx0, z1, em(x0, z0, fx0, z1))
			cobrir(fx1, z0, x1, z1, em(fx1, z0, x1, z1))
			cobrir(fx0, z0, fx1, fz0, em(fx0, z0, fx1, fz0))
			cobrir(fx0, fz1, fx1, z1, em(fx0, fz1, fx1, z1))
		end
		-- o rio corta o mapa de lado a lado (a rua dele aponta para -Z): chão antes e depois, e a água no meio
		local r0, r1 = -RioModelo.Z1, -RioModelo.Z0
		cobrir(-1024, -1024, 1024, r0, {})
		cobrir(-1024, r1, 1024, 1024, furos)
		local T = workspace.Terrain
		T.WaterColor, T.WaterTransparency, T.WaterReflectance = rgb(62, 60, 38), 0.12, 0.08
		T.WaterWaveSize, T.WaterWaveSpeed = 0.06, 5
		local prof = RioModelo.NIVEL - RioModelo.FUNDO
		T:FillBlock(CFrame.new(0, RioModelo.FUNDO + prof / 2, (r0 + r1) / 2), Vector3.new(2048, prof, r1 - r0), Enum.Material.Water)
	else
		local chao = bloco(pasta, Vector3.new(2048, 4, 2048), CFrame.new(0, -2, 0), GRAMADO, Enum.Material.Grass)
		chao.Name = "Chao"
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(0, 0.5, 0)
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = pasta
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end

	-- entulho espalhado
	local criados = 0
	while criados < Config.MAPA_ENTULHO do
		local x, z = rng:NextNumber(-R, R), rng:NextNumber(-R, R)
		if ESCOLA and not FechoModelo.dentro(Vector3.new(x, 0, z), 0) then criados += 1; continue end -- fora do mapa fechado: ninguém vê
		local livre = true -- nada em cima de onde as viaturas ficam paradas
		for _, l in Config.VIATURAS_NO_MAPA do
			if Vector2.new(x - l.pos.X, z - l.pos.Z).Magnitude < 17 then livre = false end
		end
		if livre and Vector2.new(x, z).Magnitude > 30 and not ocupado(Vector3.new(x, 0, z), 8) then
			criados += 1
			local tipo = rng:NextNumber()
			local alto = tipo < 0.2
			local sx, sz = rng:NextNumber(2, 9), rng:NextNumber(2, 9)
			local sy = if alto then rng:NextNumber(3, 14) else rng:NextNumber(0.5, 3)
			local cor, mat = CONCRETO[rng:NextInteger(1, 3)], Enum.Material.Concrete
			if tipo > 0.75 then
				cor, mat = ESCURO, Enum.Material.Slate
			elseif tipo > 0.5 then
				cor, mat = FERRUGEM, Enum.Material.CorrodedMetal
			end
			-- entulho baixo não tem colisão: dá pra passar por cima de moto
			bloco(pasta, Vector3.new(sx, sy, sz), CFrame.new(x, sy / 2, z) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), cor, mat, sy > 1.6)
		end
	end

	-- ruínas de prédios
	for _ = 1, Config.MAPA_RUINAS do
		local ang, dist = rng:NextNumber(0, math.pi * 2), rng:NextNumber(60, R)
		local cf = CFrame.new(math.cos(ang) * dist, 0, math.sin(ang) * dist) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
		local comp, alt = rng:NextNumber(12, 36), rng:NextNumber(6, 16)
		if ocupado(cf.Position, 30) then continue end -- longe dos prédios
		ruina(pasta, rng, cf, comp, alt)
		if rng:NextNumber() < 0.5 then
			ruina(pasta, rng, cf * CFrame.new(comp / 2, 0, -comp / 3) * CFrame.Angles(0, math.pi / 2, 0), comp * 0.66, alt)
		end
	end

	-- barris
	for _ = 1, Config.MAPA_BARRIS do
		local p = Vector3.new(rng:NextNumber(-R, R), 0, rng:NextNumber(-R, R))
		if not ocupado(p, 3) then barril(pasta, p, rng:NextNumber(0, 3)) end
	end

	-- cenário do começo: muro quebrado e barril perto do nascimento
	if not ESCOLA then
		ruina(pasta, rng, CFrame.new(-10, 0, 16), 18, 9)
		barril(pasta, Vector3.new(14, 0, 10), 0.3)
	end

	pasta.Parent = workspace
	local motos = Instance.new("Folder")
	motos.Name = "Motos"
	motos.Parent = workspace
end

return Mapa
