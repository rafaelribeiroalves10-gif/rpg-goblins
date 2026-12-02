--!strict
-- Monta um mundo inicial por código (provisório): gramado, praça de Pedravale com casas, muralha,
-- floresta ao norte e o acampamento hobgoblin a leste. A cidade completa vem depois.
local Workspace = game:GetService("Workspace")

local Mundo = {}
local pasta: Folder

local function peca(nome: string, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material, pai: Instance?): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = mat
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = pai or pasta
	return p
end

-- casa de enxaimel: térreo de pedra, andar de madeira e reboco, telhado de duas águas e porta
local function casa(pos: Vector3, rot: number, larg: number, fundo: number, corTelhado: Color3)
	local m = Instance.new("Model")
	m.Name = "Casa"
	local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(rot), 0)
	local h1, h2 = 10, 8
	peca("Terreo", Vector3.new(larg, h1, fundo), base * CFrame.new(0, h1 / 2, 0), Color3.fromRGB(122, 116, 110), Enum.Material.Cobblestone, m)
	peca("Andar", Vector3.new(larg + 1, h2, fundo + 1), base * CFrame.new(0, h1 + h2 / 2, 0), Color3.fromRGB(232, 220, 192), Enum.Material.Plaster, m)
	for _, x in {-larg / 2 - 0.4, larg / 2 + 0.4} do
		peca("Viga", Vector3.new(0.6, h2, 0.6), base * CFrame.new(x, h1 + h2 / 2, fundo / 2 + 0.6), Color3.fromRGB(62, 38, 22), Enum.Material.Wood, m)
	end
	peca("VigaH", Vector3.new(larg + 1.4, 0.6, 0.6), base * CFrame.new(0, h1 + 0.3, fundo / 2 + 0.6), Color3.fromRGB(62, 38, 22), Enum.Material.Wood, m)
	peca("Porta", Vector3.new(4, 7, 0.4), base * CFrame.new(0, 3.5, fundo / 2 + 0.1), Color3.fromRGB(58, 36, 20), Enum.Material.WoodPlanks, m)
	for _, x in {-larg / 4 - 1, larg / 4 + 1} do
		local j = peca("Janela", Vector3.new(2.6, 2.6, 0.3), base * CFrame.new(x, h1 + h2 / 2, fundo / 2 + 0.55), Color3.fromRGB(255, 216, 144), Enum.Material.Neon, m)
		j.CastShadow = false
	end
	local alt = larg * 0.4
	local inc = math.atan(alt / (larg / 2))
	local comp = math.sqrt(alt * alt + (larg / 2) ^ 2) + 1.2
	for _, lado in {-1, 1} do
		peca("Telhado", Vector3.new(comp, 0.8, fundo + 2.4), base * CFrame.new(lado * larg / 4, h1 + h2 + alt / 2, 0) * CFrame.Angles(0, 0, -lado * inc), corTelhado, Enum.Material.Slate, m)
	end
	peca("Cumeeira", Vector3.new(0.8, 0.8, fundo + 2.6), base * CFrame.new(0, h1 + h2 + alt, 0), Color3.fromRGB(62, 38, 22), Enum.Material.Wood, m)
	peca("Frontao", Vector3.new(larg * 0.55, alt * 0.75, fundo), base * CFrame.new(0, h1 + h2 + alt * 0.35, 0), Color3.fromRGB(232, 220, 192), Enum.Material.Plaster, m)
	m.Parent = pasta
end

local function arvore(x: number, z: number, s: number)
	peca("Tronco", Vector3.new(1.6 * s, 10 * s, 1.6 * s), CFrame.new(x, 5 * s, z), Color3.fromRGB(90, 58, 32), Enum.Material.Wood)
	for i = 0, 2 do
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Size = Vector3.new(9 - i * 2, 9 - i * 2, 9 - i * 2) * s
		b.CFrame = CFrame.new(x, (10 + i * 3) * s, z)
		b.Color = Color3.fromRGB(46, 90 + i * 12, 38)
		b.Material = Enum.Material.Grass
		b.Anchored = true
		b.Parent = pasta
	end
end

local function fogueira(pos: Vector3)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		peca("Pedra", Vector3.new(1.4, 1, 1.4), CFrame.new(pos + Vector3.new(math.cos(a) * 2.2, 0.5, math.sin(a) * 2.2)), Color3.fromRGB(106, 102, 112), Enum.Material.Slate)
	end
	local fogo = peca("Fogo", Vector3.new(1.5, 1.5, 1.5), CFrame.new(pos + Vector3.new(0, 1, 0)), Color3.fromRGB(255, 122, 26), Enum.Material.Neon)
	fogo.CanCollide = false
	local f = Instance.new("Fire")
	f.Size = 6
	f.Parent = fogo
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 154, 64)
	l.Range = 24
	l.Brightness = 2
	l.Parent = fogo
end

function Mundo.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Mundo"
	pasta.Parent = Workspace
	local velho = Workspace:FindFirstChild("Baseplate")
	if velho then velho:Destroy() end

	peca("Grama", Vector3.new(800, 2, 800), CFrame.new(0, -1, 0), Color3.fromRGB(58, 106, 52), Enum.Material.Grass)
	-- praça de Pedravale
	local praca = peca("Praca", Vector3.new(70, 0.4, 70), CFrame.new(0, 0.2, 40), Color3.fromRGB(150, 142, 130), Enum.Material.Cobblestone)
	praca.Shape = Enum.PartType.Block
	peca("Estrada", Vector3.new(14, 0.3, 160), CFrame.new(0, 0.15, -75), Color3.fromRGB(122, 90, 58), Enum.Material.Ground)
	arvore(0, 40, 1.2)
	fogueira(Vector3.new(14, 0, 52))
	local cores = {Color3.fromRGB(122, 46, 34), Color3.fromRGB(58, 58, 68), Color3.fromRGB(106, 58, 42), Color3.fromRGB(58, 74, 90)}
	for i, def in {{-28, 16, 90}, {-28, 40, 90}, {-28, 64, 90}, {28, 16, -90}, {28, 40, -90}, {28, 64, -90}, {-12, 82, 180}, {12, 82, 180}} do
		casa(Vector3.new(def[1], 0, def[2]), def[3], 16, 14, cores[(i - 1) % #cores + 1])
	end
	-- muralha em volta da praça, com abertura para a estrada do norte
	for _, w in {{0, 96, 90, 1}, {-48, 40, 112, 0}, {48, 40, 112, 0}, {-28, -16, 34, 1}, {28, -16, 34, 1}} do
		local horiz = w[4] == 1
		peca("Muralha", horiz and Vector3.new(w[3], 16, 4) or Vector3.new(4, 16, w[3]), CFrame.new(w[1], 8, w[2]), Color3.fromRGB(138, 133, 128), Enum.Material.Cobblestone)
	end
	-- floresta ao norte (fora da estrada)
	local rnd = Random.new(7)
	for _ = 1, 140 do
		local x, z = rnd:NextNumber(-250, 250), rnd:NextNumber(-260, -30)
		if math.abs(x) > 12 then arvore(x, z, rnd:NextNumber(0.8, 1.4)) end
	end
	-- acampamento hobgoblin (paliçada)
	for i = 0, 35 do
		local a = i / 36 * math.pi * 2
		if math.abs(a - math.pi) > 0.3 then
			peca("Estaca", Vector3.new(1.2, 8, 1.2), CFrame.new(145 + math.cos(a) * 24, 4, -45 + math.sin(a) * 24), Color3.fromRGB(90, 58, 30), Enum.Material.Wood)
		end
	end
	fogueira(Vector3.new(145, 0, -45))

	local sp = Instance.new("SpawnLocation")
	sp.Name = "Chegada"
	sp.Size = Vector3.new(8, 1, 8)
	sp.CFrame = CFrame.new(0, 0.5, 60)
	sp.Anchored = true
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Neutral = true
	sp.Duration = 0
	sp.Parent = pasta
end

return Mundo
