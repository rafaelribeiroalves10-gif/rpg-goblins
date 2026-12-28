--!strict
-- Partículas em pixel (cubinhos, no estilo do Fumaca), só no cliente, com física simples (gravidade, quique no
-- chão) e peças reaproveitadas (nada de criar/destruir Part a cada faísca). Tudo limitado a Config.PARTICULAS_MAX
-- vivas e só nasce a menos de Config.PARTICULAS_RAIO da câmera. Também liga sozinho:
--   * faíscas de impacto em METAL (tiro que bate em metal, chapa, carro) com som de ricochete;
--   * poeira de impacto em terra/concreto e o som de cada impacto;
--   * sangue estilizado discreto (poucos cubinhos escuros que caem e quicam) quando a bala ou o golpe pega carne.
-- API (outros controllers): faiscas, poeira, migalhas, gotas, sangue, serragem, fiapos, brasa.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Particulas = {}

local rgb = Color3.fromRGB
local UIS = game:GetService("UserInputService")
local MAX: number = if UIS.TouchEnabled and not UIS.KeyboardEnabled then Config.PARTICULAS_MAX_CELULAR else Config.PARTICULAS_MAX
local RAIO: number = Config.PARTICULAS_RAIO or 90
local LONGE = CFrame.new(0, -1e4, 0)

type P = {
	parte: Part, pos: Vector3, vel: Vector3, g: number, vida: number, dur: number,
	tam: number, cresce: number, transp: number, chao: number?, quica: number, giro: number,
}
local vivas: { P } = {}
local livres: { Part } = {}
local pasta: Folder? = nil

local function pastaDe(): Folder
	if pasta and pasta.Parent then return pasta end
	local f = Instance.new("Folder")
	f.Name = "ParticulasLocal"
	f.Parent = workspace
	pasta = f
	return f
end

local function pegarParte(): Part
	local p = table.remove(livres)
	if p and p.Parent then return p end
	local n = Instance.new("Part")
	n.Anchored, n.CanCollide, n.CanQuery, n.CanTouch, n.CastShadow = true, false, false, false, false
	n.Material = Enum.Material.SmoothPlastic
	n.CFrame = LONGE
	n.Parent = pastaDe()
	return n
end

-- perto da câmera?
function Particulas.perto(pos: Vector3, raio: number?): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude <= (raio or RAIO)
end

-- tem folga para enfeite? (tiro, golpe e explosão não perguntam)
function Particulas.sobra(): boolean return #vivas < MAX * Config.PARTICULAS_FUNDO end

local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
local function chaoEm(pos: Vector3, ignorar: Instance?): number?
	filtro.FilterDescendantsInstances = if ignorar then { pastaDe(), ignorar } else { pastaDe() }
	local r = workspace:Raycast(pos + Vector3.new(0, 0.3, 0), Vector3.new(0, -10, 0), filtro)
	return if r then r.Position.Y else nil
end

export type Def = {
	cores: { Color3 }, tam: { number }, vel: Vector3, espalha: number, gravidade: number, vida: { number },
	neon: boolean?, cresce: number?, transp: number?, chao: boolean?, quica: number?, ignorar: Instance?,
}

-- solta `n` cubinhos em `pos` conforme a definição (respeita o limite e a distância da câmera)
function Particulas.emitir(pos: Vector3, n: number, d: Def)
	if not Particulas.perto(pos) then return end
	local chao = if d.chao then chaoEm(pos, d.ignorar) else nil
	for _ = 1, n do
		if #vivas >= MAX then return end
		local p = pegarParte()
		local tam = d.tam[1] + math.random() * (d.tam[2] - d.tam[1])
		p.Size = Vector3.one * tam
		p.Color = d.cores[math.random(1, #d.cores)]
		p.Material = if d.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Transparency = d.transp or 0
		local e = d.espalha
		local vel = d.vel + Vector3.new((math.random() - 0.5) * 2 * e, (math.random() - 0.5) * e, (math.random() - 0.5) * 2 * e)
		table.insert(vivas, {
			parte = p, pos = pos, vel = vel, g = d.gravidade, vida = 0, dur = d.vida[1] + math.random() * (d.vida[2] - d.vida[1]),
			tam = tam, cresce = d.cresce or 1, transp = d.transp or 0, chao = chao, quica = d.quica or 0.25, giro = math.random() * 6,
		})
	end
end

local function passo(dt: number)
	if #vivas == 0 then return end
	local partes: { BasePart } = table.create(#vivas)
	local quadros: { CFrame } = table.create(#vivas)
	for i = #vivas, 1, -1 do
		local v = vivas[i]
		v.vida += dt
		if v.vida >= v.dur then
			v.parte.CFrame = LONGE
			v.parte.Transparency = 1
			table.insert(livres, v.parte)
			table.remove(vivas, i)
			continue
		end
		v.vel -= Vector3.new(0, v.g * dt, 0)
		v.pos += v.vel * dt
		local chao = v.chao
		if chao and v.pos.Y < chao + v.tam / 2 then -- bate no chão: quica um pouco e para
			v.pos = Vector3.new(v.pos.X, chao + v.tam / 2, v.pos.Z)
			v.vel = Vector3.new(v.vel.X * 0.4, math.abs(v.vel.Y) * v.quica, v.vel.Z * 0.4)
			if v.vel.Y < 0.4 then v.vel = Vector3.new(v.vel.X * 0.5, 0, v.vel.Z * 0.5) end
		end
		local t = v.vida / v.dur
		if v.cresce ~= 1 then v.parte.Size = Vector3.one * v.tam * (1 + (v.cresce - 1) * t) end
		if t > 0.55 then v.parte.Transparency = v.transp + (1 - v.transp) * (t - 0.55) / 0.45 end
		table.insert(partes, v.parte)
		table.insert(quadros, CFrame.new(v.pos) * CFrame.Angles(v.giro * v.vida, v.giro * 0.7 * v.vida, 0))
	end
	if #partes > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
end

-- ===================== atalhos =====================
local FAISCA = { rgb(255, 236, 160), rgb(255, 196, 90), rgb(255, 150, 60) }
function Particulas.faiscas(pos: Vector3, normal: Vector3?, n: number?)
	local nrm = normal or Vector3.yAxis
	Particulas.emitir(pos + nrm * 0.05, n or 6, {
		cores = FAISCA, tam = { 0.05, 0.1 }, vel = nrm * 9 + Vector3.new(0, 3, 0), espalha = 7, gravidade = 40,
		vida = { 0.18, 0.4 }, neon = true, chao = true, quica = 0.35,
	})
end

local POEIRA = { rgb(150, 132, 108), rgb(128, 114, 96), rgb(170, 156, 134) }
-- poeira: forca 0..1 (passo leve .. queda/impacto)
function Particulas.poeira(pos: Vector3, n: number?, forca: number?, cores: { Color3 }?)
	local f = forca or 0.5
	Particulas.emitir(pos, n or 4, {
		cores = cores or POEIRA, tam = { 0.12 + 0.1 * f, 0.22 + 0.2 * f }, vel = Vector3.new(0, 1 + 2 * f, 0), espalha = 1.5 + 3 * f,
		gravidade = 1.5, vida = { 0.5, 0.9 + 0.6 * f }, cresce = 2.2, transp = 0.35,
	})
end

function Particulas.migalhas(pos: Vector3, cor: Color3, n: number?, ignorar: Instance?)
	Particulas.emitir(pos, n or 4, {
		cores = { cor, cor:Lerp(rgb(255, 255, 255), 0.15), cor:Lerp(rgb(0, 0, 0), 0.2) }, tam = { 0.05, 0.09 },
		vel = Vector3.new(0, 0.5, 0), espalha = 1.6, gravidade = 30, vida = { 0.9, 1.4 }, chao = true, quica = 0.3, ignorar = ignorar,
	})
end

local AGUA = { rgb(170, 205, 230), rgb(140, 185, 220), rgb(205, 228, 240) }
function Particulas.gotas(pos: Vector3, n: number?, ignorar: Instance?)
	Particulas.emitir(pos, n or 3, {
		cores = AGUA, tam = { 0.05, 0.08 }, vel = Vector3.new(0, 0.6, 0), espalha = 1.2, gravidade = 35, vida = { 0.5, 0.8 },
		transp = 0.25, chao = true, quica = 0, ignorar = ignorar,
	})
end

local SANGUE = { rgb(120, 14, 14), rgb(96, 10, 10), rgb(140, 24, 20) }
function Particulas.sangue(pos: Vector3, dir: Vector3?, n: number?)
	local d = if dir and dir.Magnitude > 0.01 then dir.Unit else Vector3.zero
	Particulas.emitir(pos, n or 4, {
		cores = SANGUE, tam = { 0.07, 0.13 }, vel = d * 4 + Vector3.new(0, 2.5, 0), espalha = 2.5, gravidade = 35,
		vida = { 0.5, 0.9 }, chao = true, quica = 0.1,
	})
end

local SERRAGEM = { rgb(196, 160, 110), rgb(170, 132, 86), rgb(222, 196, 150) }
function Particulas.serragem(pos: Vector3, n: number?)
	Particulas.emitir(pos, n or 5, {
		cores = SERRAGEM, tam = { 0.05, 0.1 }, vel = Vector3.new(0, 1.5, 0), espalha = 2.5, gravidade = 18, vida = { 0.7, 1.2 },
		chao = true, quica = 0.2,
	})
end

-- fiapos de pano (rasgando, enfaixando, costurando)
function Particulas.fiapos(pos: Vector3, cor: Color3, n: number?)
	Particulas.emitir(pos, n or 3, {
		cores = { cor, cor:Lerp(rgb(255, 255, 255), 0.25) }, tam = { 0.04, 0.07 }, vel = Vector3.new(0, 0.8, 0), espalha = 1.2,
		gravidade = 6, vida = { 0.8, 1.3 }, chao = true, quica = 0,
	})
end

local BRASA = { rgb(255, 170, 60), rgb(255, 120, 40), rgb(230, 80, 30) }
-- brasa que estala da fogueira: pula para o lado, cai e apaga no chão
function Particulas.brasa(pos: Vector3)
	local a = math.random() * math.pi * 2
	Particulas.emitir(pos, 1, {
		cores = BRASA, tam = { 0.08, 0.13 }, vel = Vector3.new(math.cos(a) * 2.5, 4.5, math.sin(a) * 2.5), espalha = 1, gravidade = 22,
		vida = { 1.2, 2 }, neon = true, chao = true, quica = 0.25,
	})
end

-- caco de vidro, lasca de madeira, pedaço de tijolo: salta para fora da parede, cai e quica
function Particulas.lascas(pos: Vector3, normal: Vector3?, cor: Color3, n: number?, transp: number?)
	local nrm = normal or Vector3.yAxis
	Particulas.emitir(pos + nrm * 0.08, n or 4, {
		cores = { cor, cor:Lerp(rgb(255, 255, 255), 0.2), cor:Lerp(rgb(0, 0, 0), 0.25) }, tam = { 0.06, 0.15 }, vel = nrm * 5 + Vector3.new(0, 2.5, 0),
		espalha = 3.5, gravidade = 34, vida = { 0.6, 1.1 }, transp = transp or 0, chao = true, quica = 0.3,
	})
end

-- vapor claro que sobe e abre (bueiro de noite)
function Particulas.vapor(pos: Vector3, n: number?)
	Particulas.emitir(pos, n or 1, {
		cores = { rgb(214, 218, 220), rgb(190, 196, 200) }, tam = { 0.3, 0.55 }, vel = Vector3.new(0, 1.8, 0), espalha = 0.5, gravidade = -0.4,
		vida = { 1.4, 2.4 }, cresce = 2.6, transp = 0.6,
	})
end

-- ===================== impactos de tiro e golpe =====================
local PEDRA: { [Enum.Material]: boolean } = {
	[Enum.Material.Brick] = true, [Enum.Material.Concrete] = true, [Enum.Material.Plaster] = true, [Enum.Material.Slate] = true, [Enum.Material.Asphalt] = true,
	[Enum.Material.Marble] = true, [Enum.Material.Granite] = true, [Enum.Material.Cobblestone] = true,
}
local METAIS: { [Enum.Material]: boolean } = {
	[Enum.Material.Metal] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.Foil] = true,
}
local TERRA: { [Enum.Material]: boolean } = {
	[Enum.Material.Ground] = true, [Enum.Material.Sand] = true, [Enum.Material.Mud] = true, [Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true, [Enum.Material.Sandstone] = true,
}
local filtroTiro = RaycastParams.new()
filtroTiro.FilterType = Enum.RaycastFilterType.Exclude

local function aoTiro(atirador: any, tool: any, origem: any, pontos: any, carne: any)
	if typeof(origem) ~= "Vector3" or typeof(pontos) ~= "table" then return end
	if typeof(carne) ~= "table" then carne = {} end
	local ignora: { Instance } = { pastaDe() }
	if typeof(atirador) == "Instance" and atirador:IsA("Player") and atirador.Character then table.insert(ignora, atirador.Character) end
	filtroTiro.FilterDescendantsInstances = ignora
	local somFeito = 0
	for i, ponto in pontos do
		if typeof(ponto) ~= "Vector3" or not Particulas.perto(ponto, 120) then continue end
		local c = carne[i]
		if c == true then
			Particulas.sangue(ponto, (ponto - origem), 4)
			if somFeito < 2 then Audio.tocar("impacto_carne", ponto) end
			somFeito += 1
			continue
		elseif c == "colete" then
			if somFeito < 2 then Audio.tocar("impacto_colete", ponto) end
			Particulas.fiapos(ponto, rgb(86, 92, 60), 3)
			somFeito += 1
			continue
		end
		-- o que a bala acertou: um raio curto até o ponto (material e normal)
		local dir = ponto - origem
		if dir.Magnitude < 0.1 then continue end
		local r = workspace:Raycast(origem, dir.Unit * (dir.Magnitude + 0.6), filtroTiro)
		if not r then continue end
		if METAIS[r.Material] then
			Particulas.faiscas(r.Position, r.Normal, 7)
			if somFeito < 2 then Audio.tocar(if math.random() < 0.35 then "ricochete" else "impacto_metal", r.Position) end
		else
			local m, cor = r.Material, if r.Instance:IsA("BasePart") then r.Instance.Color else rgb(150, 132, 108)
			if m == Enum.Material.Wood or m == Enum.Material.WoodPlanks then
				Particulas.lascas(r.Position, r.Normal, cor, 4)
				Particulas.serragem(r.Position, 2)
			elseif m == Enum.Material.Glass then
				Particulas.lascas(r.Position, r.Normal, rgb(200, 226, 232), 6, 0.25)
			elseif m == Enum.Material.Fabric or m == Enum.Material.Cardboard then
				Particulas.fiapos(r.Position, cor, 3)
				Particulas.lascas(r.Position, r.Normal, cor, 3)
			elseif m == Enum.Material.Grass or m == Enum.Material.LeafyGrass then
				Particulas.lascas(r.Position, r.Normal, cor, 4)
				Particulas.poeira(r.Position + r.Normal * 0.1, 2, 0.6)
			elseif PEDRA[m] then
				Particulas.lascas(r.Position, r.Normal, cor, 3)
				Particulas.poeira(r.Position + r.Normal * 0.1, 2, 0.4, { cor:Lerp(rgb(170, 156, 134), 0.5) })
			else
				Particulas.poeira(r.Position + r.Normal * 0.1, 3, if TERRA[m] then 0.7 else 0.4)
			end
			if somFeito < 2 then Audio.tocar("impacto_terra", r.Position) end
		end
		somFeito += 1
	end
end

local function aoGolpe(_atacante: any, tool: any, _combo: any, pontos: any)
	if typeof(pontos) ~= "table" then return end
	local tipo = if typeof(tool) == "Instance" then tool:GetAttribute("Tipo") else nil
	for _, ponto in pontos do
		if typeof(ponto) ~= "Vector3" then continue end
		Particulas.sangue(ponto, nil, 5)
		Audio.tocar(if tipo == "machado" then "golpe_machado" else "golpe_faca", ponto)
	end
end

function Particulas.init()
	pastaDe()
end

function Particulas.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local evTiro = remotes:WaitForChild("EfeitoTiro") :: RemoteEvent
	local evGolpe = remotes:WaitForChild("EfeitoGolpe") :: RemoteEvent
	evTiro.OnClientEvent:Connect(aoTiro)
	evGolpe.OnClientEvent:Connect(aoGolpe)
	RunService.Heartbeat:Connect(passo)
end

return Particulas
