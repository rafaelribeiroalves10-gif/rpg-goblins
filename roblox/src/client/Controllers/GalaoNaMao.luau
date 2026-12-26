--!strict
-- O que aparece enquanto alguém enche um galão: o galão (vazio, depois cheio), o bico e a mangueira, só neste cliente.
-- As posições vêm prontas do AnimCorpo (conta em Shared/AnimGalao), no mundo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimGalao = require(Shared:WaitForChild("AnimGalao") :: ModuleScript) :: any
local BombaModelo = require(Shared:WaitForChild("BombaModelo") :: ModuleScript) :: any
local GalaoModelo = require(Shared:WaitForChild("GalaoModelo") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any

local GalaoNaMao = {}

type Coisa = { pasta: Model, galao: BasePart, cheio: boolean, bico: BasePart?, chiado: Sound?, gota: number }
local coisas: { [Model]: Coisa } = {}
local GASOLINA = { Color3.fromHex("#d8a62a"), Color3.fromHex("#e8c25a"), Color3.fromHex("#b8862a") }

local function peca(tam: Vector3, cor: Color3, mat: Enum.Material?, cf: CFrame, pai: Instance): Part
	local p = Instance.new("Part")
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.Size, p.Color, p.Material, p.CFrame = tam, cor, mat or Enum.Material.SmoothPlastic, cf
	p.Parent = pai
	return p
end

-- âncora invisível: só ela se move, o resto vai soldado
local function ancora(nome: string, pai: Instance): Part
	local p = peca(Vector3.one * 0.1, GASOLINA[1], nil, CFrame.identity, pai)
	p.Name, p.Anchored, p.Transparency = nome, true, 1
	return p
end
local function soldar(base: BasePart, p: BasePart, c0: CFrame)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = base, p, c0
	w.Parent = p
end

local function montarGalao(pasta: Instance, cheio: boolean): BasePart
	local base = ancora("Galao", pasta)
	for _, c in GalaoModelo.montar(cheio) do
		local cf = CFrame.new((c.o + c.s / 2) * 0.1)
		soldar(base, peca(c.s * 0.1, c.c, c.mat, cf, base), cf)
	end
	return base
end

local function montarBico(pasta: Instance, saida: Vector3): BasePart
	local base = ancora("Bico", pasta)
	for _, x in BombaModelo.bico() do
		local p = peca(x.s, x.c, x.mat, x.cf, base)
		if x.cil then p.Shape = Enum.PartType.Cylinder end
		soldar(base, p, x.cf)
	end
	local de, ate = Instance.new("Attachment"), Instance.new("Attachment")
	de.CFrame = CFrame.new(saida) * CFrame.Angles(0, 0, math.rad(90))
	de.Parent = workspace.Terrain
	ate.CFrame = CFrame.new(0, 0.02, 0.9) * CFrame.Angles(0, math.rad(90), 0) -- a mangueira sai por trás do bico
	ate.Parent = base
	base.Destroying:Once(function() de:Destroy() end)
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1 = de, ate
	m.CurveSize0, m.CurveSize1 = -2.2, 1.4
	m.Width0, m.Width1, m.Segments, m.FaceCamera, m.LightInfluence = 0.2, 0.2, 14, true, 1
	m.Color = ColorSequence.new(Color3.fromHex("#1c1d1f"))
	m.Transparency = NumberSequence.new(0)
	m.Parent = base
	return base
end

function GalaoNaMao.mostrar(char: Model, galao: CFrame, cheio: boolean, bico: CFrame?, enchendo: number, saida: Vector3)
	local c = coisas[char]
	if not c then
		local pasta = Instance.new("Model")
		pasta.Name = "GalaoNaMao"
		pasta.Parent = workspace:FindFirstChild("Itens") or workspace -- junto dos itens do chão: ganha as mesmas texturas
		c = { pasta = pasta, galao = montarGalao(pasta, cheio), cheio = cheio, bico = nil, chiado = nil, gota = 0 }
		coisas[char] = c
	elseif c.cheio ~= cheio then
		c.galao:Destroy()
		c.galao, c.cheio = montarGalao(c.pasta, cheio), cheio
		c.chiado = nil -- estava no galão antigo
	end
	c.galao.CFrame = galao
	if bico then
		local b = c.bico or montarBico(c.pasta, saida)
		c.bico = b
		b.CFrame = bico
	elseif c.bico then
		c.bico:Destroy()
		c.bico = nil
	end
	-- gasolina correndo: chiado que afina conforme enche, e uns pingos no gargalo
	if enchendo > 0 then
		local som = c.chiado or Audio.loop("chuva", c.galao)
		c.chiado = som
		if som then Audio.ajustar(som, 0.35, 1.1 + enchendo * 0.9) end
		local agora = os.clock()
		if agora - c.gota > 0.28 then
			c.gota = agora
			Particulas.emitir((galao * CFrame.new(AnimGalao.GARGALO)).Position, 1, {
				cores = GASOLINA, tam = { 0.05, 0.09 }, vel = Vector3.new(0, 0.8, 0), espalha = 1.1, gravidade = 35, vida = { 0.4, 0.7 },
				transp = 0.15, chao = true, quica = 0, ignorar = char,
			})
		end
	elseif c.chiado then
		c.chiado:Destroy()
		c.chiado = nil
	end
end

function GalaoNaMao.tirar(char: Model)
	local c = coisas[char]
	if not c then return end
	coisas[char] = nil
	if c.bico then c.bico:Destroy() end -- leva junto a ponta da mangueira
	c.pasta:Destroy()
end

-- quem saiu do jogo (ou renasceu) no meio não deixa galão flutuando
function GalaoNaMao.limpar(vivos: { [Model]: boolean })
	for char in coisas do
		if not vivos[char] then GalaoNaMao.tirar(char) end
	end
end

return GalaoNaMao
