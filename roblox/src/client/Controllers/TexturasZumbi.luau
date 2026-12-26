--!strict
-- Texturas dos zumbis: pele podre, roupa rasgada, cabelo e carne (desenhos em ferramentas/texturas_cartoon.py), tingidas
-- com a cor de cada peça. Qual peça leva qual textura: TexturasRegra.zumbi.
--   * Só neste cliente e só nos mais perto da câmera: até ZUMBI_TEXTURA_RAIO studs e ZUMBI_TEXTURA_MAX zumbis. Quem já está
--     vestido tem preferência, para não ficar trocando na divisa.
--   * Economia: parte do corpo toda coberta por roupa, lado de dentro de peça fina e face miúda não ganham textura.
--   * Perdeu um membro: a peça fica transparente e a textura sai na hora. O pedaço que cai no chão ganha a dele.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Corpo = require(Shared:WaitForChild("Corpo") :: ModuleScript) :: any
local TexturasRegra = require(Shared:WaitForChild("TexturasRegra") :: ModuleScript) :: any
local TexturasMundo = require(script.Parent:WaitForChild("TexturasMundo") :: ModuleScript) :: any

local TexturasZumbi = {}

local CELULAR = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local RAIO: number = Config.ZUMBI_TEXTURA_RAIO * (if CELULAR then 0.7 else 1)
local MAXIMO: number = if CELULAR then Config.ZUMBI_TEXTURA_MAX_CELULAR else Config.ZUMBI_TEXTURA_MAX
local PASSO, POR_PASSO = 0.3, 2 -- segundos entre conferidas; zumbis novos vestidos em cada uma
local FACE_MIN, FACES_MAX, FACES_CHEFE, FINA = 0.3, 120, 170, 0.15 -- studs (no zumbi de tamanho normal); faces por zumbi e por chefe; peça mais fina que isso só leva textura por fora

-- (tamanho sem a escala, cor, material, parte do corpo) -> textura
export type Escolha = (Vector3, Color3, Enum.Material, string) -> string?
export type Vestido = { escala: number, maximo: number, texturas: { Instance }, sinais: { RBXScriptConnection } }
local vestidos: { [Instance]: Vestido } = {}

local LADOS: { { n: Enum.NormalId, v: Vector3 } } = {
	{ n = Enum.NormalId.Front, v = Vector3.new(0, 0, -1) }, { n = Enum.NormalId.Back, v = Vector3.new(0, 0, 1) },
	{ n = Enum.NormalId.Left, v = Vector3.new(-1, 0, 0) }, { n = Enum.NormalId.Right, v = Vector3.new(1, 0, 0) },
	{ n = Enum.NormalId.Top, v = Vector3.new(0, 1, 0) },
}

-- largura e altura da face, e a grossura da peça nesse sentido
local function medidas(s: Vector3, v: Vector3): (number, number, number)
	if v.X ~= 0 then return s.Z, s.Y, s.X end
	if v.Y ~= 0 then return s.X, s.Z, s.Y end
	return s.X, s.Y, s.Z
end

local function vestirPeca(reg: Vestido, p: BasePart, base: BasePart?, escolha: Escolha)
	if p.Transparency > 0.5 then return end
	local membro = if base then base.Name else p.Name
	local tam = p.Size / reg.escala -- chefe é grande: o desenho cresce junto com ele
	local nome: string? = escolha(tam, p.Color, p.Material, membro)
	local img = nome and TexturasMundo.imagem(nome)
	if not nome or not img then return end
	local fora = if base then p.CFrame:VectorToObjectSpace(p.Position - base.Position) else Vector3.zero
	local cor, studs = TexturasMundo.tinta(nome, p.Color), TexturasRegra.ZUMBI[nome] * reg.escala
	local minhas: { Instance } = {}
	for _, l in LADOS do
		if #reg.texturas >= reg.maximo then break end
		local larg, alt, grossa = medidas(tam, l.v)
		if larg < FACE_MIN or alt < FACE_MIN then continue end
		if base and grossa < FINA and l.v:Dot(fora) < 0 then continue end -- virada para dentro do corpo
		local t = TexturasMundo.textura(p, l.n, img, studs, studs, 0)
		t.Color3 = cor
		table.insert(reg.texturas, t)
		table.insert(minhas, t)
	end
	if #minhas == 0 then return end
	table.insert(reg.sinais, p:GetPropertyChangedSignal("Transparency"):Connect(function()
		if p.Transparency > 0.5 then
			for _, t in minhas do t:Destroy() end
		end
	end))
end

-- a parte do corpo está toda dentro de uma peça de roupa?
local function coberta(p: BasePart, roupas: { BasePart }?): boolean
	if not roupas then return false end
	for _, r in roupas do
		local a, b = r.Size, p.Size
		if a.X >= b.X and a.Y >= b.Y * 0.98 and a.Z >= b.Z and r.Transparency < 0.5 then return true end
	end
	return false
end

-- a peça está toda dentro de outra (camiseta por baixo da jaqueta)?
local function escondida(p: BasePart, lista: { BasePart }): boolean
	for _, r in lista do
		if r == p or r.Transparency > 0.5 or not r:IsA("Part") or r.Shape ~= Enum.PartType.Block then continue end
		local a, b = r.Size, p.Size
		if a.X < b.X or a.Y < b.Y or a.Z < b.Z or a == b then continue end
		local d, folga = r.CFrame:PointToObjectSpace(p.Position), (a - b) / 2
		if math.abs(d.X) <= folga.X + 0.002 and math.abs(d.Y) <= folga.Y + 0.002 and math.abs(d.Z) <= folga.Z + 0.002 then return true end
	end
	return false
end

local function vestir(corpo: { BasePart }, roupas: { [BasePart]: { BasePart } }, escolha: Escolha, escala: number, maximo: number): Vestido
	local reg: Vestido = { escala = escala, maximo = maximo, texturas = {}, sinais = {} }
	for _, p in corpo do
		if not coberta(p, roupas[p]) then vestirPeca(reg, p, nil, escolha) end
	end
	-- as maiores do corpo todo primeiro: se bater no limite, falta nas miúdas
	local fila: { { p: BasePart, base: BasePart } } = {}
	for base, lista in roupas do
		for _, p in lista do
			if not escondida(p, lista) then table.insert(fila, { p = p, base = base }) end
		end
	end
	table.sort(fila, function(a, b) return a.p.Size.Magnitude > b.p.Size.Magnitude end)
	for _, f in fila do vestirPeca(reg, f.p, f.base, escolha) end
	return reg
end

local function deZumbi(pele: Color3, camisa: Color3, terno: boolean): Escolha
	return function(s, c, mat, membro) return TexturasRegra.zumbi(s, c, mat, pele, camisa, membro == "Head", terno) end
end

-- as peças das pastas, separadas pela parte do corpo em que estão soldadas
local function separar(m: Model, pastas: { Instance }): ({ BasePart }, { [BasePart]: { BasePart } })
	local corpo: { BasePart }, roupas: { [BasePart]: { BasePart } } = {}, {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and Corpo.nome6(p.Name) then table.insert(corpo, p) end
	end
	for _, pasta in pastas do
		for _, p in pasta:GetDescendants() do
			if not p:IsA("BasePart") then continue end
			local solda = p:FindFirstChildOfClass("Weld")
			local base = solda and solda.Part0
			if not base then continue end
			local l = roupas[base]
			if not l then
				l = {}
				roupas[base] = l
			end
			table.insert(l, p)
		end
	end
	return corpo, roupas
end

local function vestirZumbi(m: Model)
	local cabeca, torso, visual = m:FindFirstChild("Head"), Corpo.tronco(m) :: BasePart?, m:FindFirstChild("Visual")
	if not cabeca or not cabeca:IsA("BasePart") or not torso or not visual then return end -- ainda chegando
	if not visual:FindFirstChild("Perto") or not visual:FindFirstChild("Medio") then return end -- o AnimZumbi ainda vai devolver as peças
	local corpo, roupas = separar(m, { visual })
	local terno = m:GetAttribute("Terno") == true or m:GetAttribute("Tipo") == "terno"
	vestidos[m] = vestir(corpo, roupas, deZumbi(cabeca.Color, torso.Color, terno), m:GetScale(), if m:GetAttribute("Chefe") then FACES_CHEFE else FACES_MAX)
end

local function soltar(reg: Vestido)
	for _, s in reg.sinais do s:Disconnect() end
	for _, t in reg.texturas do t:Destroy() end
end

local function despir(m: Instance)
	local reg = vestidos[m]
	if not reg then return end
	vestidos[m] = nil
	soltar(reg)
end

-- para os jogadores (Controllers/TexturasPessoa)
TexturasZumbi.vestir, TexturasZumbi.separar, TexturasZumbi.soltar = vestir, separar, soltar

-- membro arrancado (Systems/Desmembramento): as cores do dono vêm nos atributos
local function vestirPedaco(m: Instance)
	local pele, camisa = m:GetAttribute("Pele"), m:GetAttribute("Camisa")
	local base = m:IsA("Model") and m.PrimaryPart or nil
	if typeof(pele) ~= "Color3" or typeof(camisa) ~= "Color3" or not base then return end
	if (base.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > RAIO then return end
	local corpo: { BasePart }, soltas: { BasePart } = {}, {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then table.insert(if Corpo.nome6(p.Name) then corpo else soltas, p) end
	end
	local escolha: Escolha = if m:GetAttribute("Pessoa")
		then function(s, c, mat, membro) return TexturasRegra.pessoa(s, c, mat, pele, camisa, membro) end
		else deZumbi(pele, camisa, m:GetAttribute("Terno") == true)
	vestir(corpo, { [base] = soltas }, escolha, m:GetAttribute("Escala") :: number? or 1, FACES_MAX)
end

local function conferir()
	local olho = workspace.CurrentCamera.CFrame.Position
	local perto: { { m: Model, d: number } } = {} -- d: chefe e terno passam na frente dos outros
	for _, m in CollectionService:GetTagged("Zumbi") do
		local raiz = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart")
		if not raiz or not raiz:IsA("BasePart") then continue end
		local d = (raiz.Position - olho).Magnitude * (if vestidos[m] then 0.85 else 1)
		if d < RAIO then table.insert(perto, { m = m :: Model, d = if m:GetAttribute("Chefe") or m:GetAttribute("Terno") then d * 0.3 else d }) end
	end
	table.sort(perto, function(a, b) return a.d < b.d end)
	local fica: { [Instance]: boolean } = {}
	for i = 1, math.min(MAXIMO, #perto) do fica[perto[i].m] = true end
	for m in vestidos do
		if not fica[m] then despir(m) end
	end
	local novos = 0
	for i = 1, math.min(MAXIMO, #perto) do
		local m = perto[i].m
		if novos < POR_PASSO and not vestidos[m] then
			vestirZumbi(m)
			if vestidos[m] then novos += 1 end
		end
	end
end

function TexturasZumbi.start()
	if not TexturasMundo.imagem("pele_zumbi_tinta") then return end -- sem API de imagem e sem ids: fica liso
	task.spawn(function()
		local f = workspace:WaitForChild("Pedacos", 120)
		if f then f.ChildAdded:Connect(function(m) task.delay(0.05, vestirPedaco, m) end) end -- as peças chegam logo depois
	end)
	while true do
		local ok, erro = pcall(conferir :: any)
		if not ok then warn("[TexturasZumbi] " .. tostring(erro)) end
		task.wait(PASSO)
	end
end

return TexturasZumbi
