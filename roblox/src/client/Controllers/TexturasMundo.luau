--!strict
-- Texturas "Poeira Pintada" (IDENTIDADE_VISUAL.md) nas peças de PRÉDIOS, RUAS, CARROS, VEÍCULOS, EQUIPAMENTOS e ARMAS.
-- Em personagem, só as pastas de equipamento vestido (Colete, Capacete, Cinto, Mochila); corpo e roupa: TexturasPessoa; zumbis: TexturasZumbi.
--   * Só no cliente e só perto: a cada TEXTURA_PASSO s, as peças a até TEXTURA_RAIO studs (no máximo TEXTURA_MAX)
--     ganham uma Texture local por face visível (menos a de baixo); as que ficaram longe perdem — a memória fica
--     limitada (textura Pixelated não comprime) e nada disso replica pela rede.
--   * Qual textura: Shared/TexturasRegra, pelo material, cor e tamanho. As neutras ("_tinta") são tingidas com a cor da
--     peça; as coloridas ficam mais transparentes quanto mais a cor da peça foge da delas. Nenhuma cor do mapa muda.
--   * Peça pequena só ganha textura de perto (TexturasRegra.alcance): sobra cota para parede e chão.
--   * Adesivos sorteados pela posição (sempre os mesmos lugares): pichações inventadas em paredes grandes, trinca em
--     alguns vidros, ferrugem subindo da borda de baixo da lataria. A lona das barracas desliza (balança).
--   * Pixel nítido: ResampleMode = Pixelated (se a versão do Roblox tiver; senão fica no modo normal).
--   * Imagens: se a textura tem id em Shared/Texturas.luau (subida no Roblox), usa o id; senão MONTA A IMAGEM NA HORA
--     com EditableImage a partir dos pixels de Shared/TexturasPixels.luau (uma por textura, compartilhada por todas as
--     peças). Precisa de "Allow Mesh / Image APIs" ligado (Studio: Game Settings > Security); desligado e sem ids,
--     avisa no Output e o jogo fica sem texturas, como antes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Texturas = require(Shared:WaitForChild("Texturas") :: ModuleScript) :: any
local TexturasPixels = require(Shared:WaitForChild("TexturasPixels") :: ModuleScript) :: any
local TexturasCartoon = require(Shared:WaitForChild("TexturasCartoon") :: ModuleScript) :: any
local TexturasRegra = require(Shared:WaitForChild("TexturasRegra") :: ModuleScript) :: any
local TexturasIds = require(Shared:WaitForChild("TexturasIds") :: ModuleScript) :: any
local LanternaModelo = require(Shared:WaitForChild("LanternaModelo") :: ModuleScript) :: any
local CARTOON = Config.TEXTURA_ESTILO == "cartoon"
local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
-- celular: menos peças com textura ao mesmo tempo
local MAXIMO = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then Config.TEXTURA_MAX_CELULAR else Config.TEXTURA_MAX

local TexturasMundo = {}

local jogador = Players.LocalPlayer
local M = Enum.Material
local hex = Color3.fromHex

type Aplicada = { texturas: { Instance }, extras: { Instance } }
local aplicadas: { [BasePart]: Aplicada } = {}
local quantas = 0
local lonas: { Texture } = {}
local pastaLocal: Folder

-- ===================== as imagens (id subido ou montada na hora) =====================
-- uma imagem é o texto "rbxassetid://..." ou um Content de EditableImage
type Imagem = any
local paletas: { [string]: { number } } = {} -- cores já no formato do buffer (u32: r, g, b, a em bytes)
local montadas: { [string]: Imagem | false } = {}
local editavelFalhou = false

-- as neutras só existem no módulo cartoon e valem nos dois estilos
local function ehCartoon(nome: string): boolean
	return TexturasCartoon.TEXTURAS[nome] ~= nil and (CARTOON or TexturasRegra.NEUTRAS[nome] ~= nil or TexturasRegra.VEICULO[nome] ~= nil)
end
-- de onde vêm os pixels: estilo cartoon (se tiver essa textura) ou Poeira Pintada
local function fonte(nome: string): (any, string, string)
	if ehCartoon(nome) then return TexturasCartoon.TEXTURAS[nome], TexturasCartoon.PALETA, "cartoon" end
	return TexturasPixels.TEXTURAS[nome], TexturasPixels.PALETA, "poeira"
end
-- cor média da textura em uso (para a transparência pela cor da peça)
local function corDe(nome: string): Color3
	return hex(if ehCartoon(nome) then TexturasCartoon.TEXTURAS[nome].cor else Texturas[nome].cor)
end
type Info = { largura: number, altura: number, studs: number, quadros: number }
local function infoDe(nome: string): Info?
	local studs = TexturasRegra.NEUTRAS[nome] or TexturasRegra.VEICULO[nome]
	if not studs then return Texturas[nome] end
	local d = TexturasCartoon.TEXTURAS[nome]
	return if d then { largura = d.largura, altura = d.altura, studs = studs, quadros = 1 } else nil
end

local function lerPaleta(s: string, chave: string): { number }
	local ja = paletas[chave]
	if ja then return ja end
	local p: { number } = {}
	for i = 1, #s, 8 do
		local rr, gg, bb, aa = tonumber(string.sub(s, i, i + 1), 16) :: number, tonumber(string.sub(s, i + 2, i + 3), 16) :: number,
			tonumber(string.sub(s, i + 4, i + 5), 16) :: number, tonumber(string.sub(s, i + 6, i + 7), 16) :: number
		table.insert(p, rr + gg * 256 + bb * 65536 + aa * 16777216)
	end
	paletas[chave] = p
	return p
end

-- monta a textura em pixels (EditableImage) uma vez só; todas as peças usam a mesma
local function montar(nome: string): Imagem?
	local ja = montadas[nome]
	if ja ~= nil then return if ja then ja else nil end
	local dados, pal, chave = fonte(nome)
	if editavelFalhou or not dados then
		montadas[nome] = false
		return nil
	end
	local ok, res = pcall(function()
		local w, h = dados.largura :: number, dados.altura :: number
		local cores = lerPaleta(pal, chave)
		local px: string = dados.px
		local b = buffer.create(w * h * 4)
		for i = 0, w * h - 1 do
			local idx = tonumber(string.sub(px, i * 2 + 1, i * 2 + 2), 16) :: number
			buffer.writeu32(b, i * 4, cores[idx + 1])
		end
		local img = (AssetService :: any):CreateEditableImage({ Size = Vector2.new(w, h) })
		if not img then error("sem memória para EditableImage") end
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), b)
		return (Content :: any).fromObject(img)
	end)
	if not ok then
		editavelFalhou = true
		warn("[TexturasMundo] não deu para montar as texturas na hora (" .. tostring(res) .. "). Ligue Game Settings > "
			.. "Security > Allow Mesh / Image APIs, ou suba as imagens e preencha os ids em Shared/Texturas.luau.")
		montadas[nome] = false
		return nil
	end
	montadas[nome] = res
	return res
end

local function idDe(nome: string): Imagem?
	local t = Texturas[nome]
	if ehCartoon(nome) then -- estilo cartoon: id subido dela (TexturasIds) ou monta na hora
		local idc = TexturasIds[nome]
		if idc and idc ~= "" then return "rbxassetid://" .. idc end
		return montar(nome)
	end
	if t and t.id ~= "" then return "rbxassetid://" .. t.id end
	return montar(nome)
end

-- põe a imagem num Decal/Texture (id em Texture; montada em TextureContent)
local function porImagem(d: Decal, img: Imagem)
	if typeof(img) == "string" then
		d.Texture = img
	else
		(d :: any).TextureContent = img
	end
end

local function algumId(): boolean
	for _, t in Texturas do
		if t.id ~= "" then return true end
	end
	for _, id in TexturasIds do
		if id ~= "" then return true end
	end
	return false
end

-- ===================== qual textura =====================
local EQUIPAMENTO: { [string]: string } = {
	Colete = "tecido_tatico", Cinto = "tecido_tatico", Mochila = "lona_mochila", Capacete = "capacete_fosco", MochilaNoChao = "lona_mochila",
	ColeteQuebrado = "tecido_tatico", CapaceteQuebrado = "capacete_fosco",
}
local MIUDO_VESTIDO: { [string]: boolean } = { Carregadores = true, Coldres = true } -- presos no corpo, peças pequenas: desenho miúdo
local SOLTOS: { [string]: boolean } = { Poco = true, Bancada = true, CaixaSuprimentos = true, TesteObstaculos = true } -- direto no workspace, parados
local CAINDO: { [string]: boolean } = { CaixaCaindo = true, ColeteQuebrado = true, CapaceteQuebrado = true } -- e os que se mexem
local caindo: { [Instance]: true } = {}

local dist = TexturasRegra.dist

-- a pasta de equipamento vestido em que a peça está (ou nil); e se está dentro de um personagem/zumbi
local function contexto(p: BasePart): (string?, boolean)
	local a: Instance? = p.Parent
	while a and a ~= workspace do
		if MIUDO_VESTIDO[a.Name] then return "miudo", false end
		local eq = EQUIPAMENTO[a.Name]
		if eq then return eq, false end
		if a:IsA("Model") and a.Name ~= "BonecoDeTreino" and a:FindFirstChildOfClass("Humanoid") then return nil, true end
		a = a.Parent
	end
	return nil, false
end

-- "moto", "viatura" ou "carro" (os abandonados, que vêm no meio do mapa com o nome "Carro", e as portas deles)
local function veiculoDe(p: BasePart): string?
	if p.Name == "Carro" then return "carro" end
	local a: Instance? = p.Parent
	while a and a ~= workspace do
		if a:IsA("Model") then
			if CollectionService:HasTag(a, "Moto") then return "moto" end
			if CollectionService:HasTag(a, "Viatura") then return "viatura" end
		elseif a.Name == "Carros" and a.Parent == workspace then
			return "carro"
		end
		a = a.Parent
	end
	return nil
end

-- "objeto" (item no chão, na prateleira, dentro do móvel) ou "movel": as peças do kit de móveis e das folhas que abrem têm
-- nome; do resto do mapa, a madeira e o pano de tamanho de móvel (carteira, sofá, balcão)
local function objetoDe(p: BasePart, maior: number): string?
	local n, pai = p.Name, p.Parent
	if n == "Movel" or n == "Folha" then return "movel" end
	if n == "Bloco" and pai then
		return if string.sub(pai.Name, 1, 5) == "Item_" or pai.Name == "Itens" then "objeto" else "movel"
	end
	return if maior < 8 and (p.Material == M.Wood or p.Material == M.Fabric) then "movel" else nil
end

-- a regra de cada peça, guardada: material e cor não mudam (nil = fica lisa)
type Regra = { nome: string, tingir: boolean, maior: number, meia: number, studs: number?, inteiro: boolean?, veiculo: string?, objeto: string? } -- maior lado; metade da diagonal
local regras: { [BasePart]: Regra } = setmetatable({}, { __mode = "k" }) :: any
local LISA: Regra = { nome = "", tingir = false, maior = 0, meia = 0 }
local function regraDe(p: BasePart): Regra?
	local ja = regras[p]
	if ja then return if ja ~= LISA then ja else nil end
	local r: Regra? = nil
	local forma = if p:IsA("Part") then p.Shape else nil
	if (forma == Enum.PartType.Block or forma == Enum.PartType.Cylinder or p:IsA("WedgePart")) and p.Name ~= "Traco" and p.Name ~= "Caco" then
		local s = p.Size
		local maior = math.max(s.X, s.Y, s.Z)
		local eq, personagem = contexto(p)
		local miudo = eq == "miudo"
		if miudo then eq = nil end
		local nome: string?, tingir = nil, false
		local veiculo = if eq or personagem or miudo then nil else veiculoDe(p)
		local v = if veiculo then TexturasRegra.veiculo(s, p.Color, p.Material, forma == Enum.PartType.Cylinder, veiculo) else nil
		local objeto = if miudo then "objeto" elseif eq or personagem or veiculo then nil else objetoDe(p, maior)
		if objeto then
			local cil = forma == Enum.PartType.Cylinder
			v = TexturasRegra.movel(s, p.Color, p.Material, cil, objeto)
			local dono = p.Parent and p.Parent.Parent
			if not v and dono and SOLTOS[dono.Name] then -- ferramenta da bancada, balde do poço
				objeto = "objeto"
				v = TexturasRegra.movel(s, p.Color, p.Material, cil, "objeto")
			end
		end
		if eq then
			if maior >= 0.4 and p.Material ~= M.Metal then nome = eq end
		elseif veiculo or objeto then
			if v then nome, tingir = v.nome, v.tingir end
		elseif not personagem then -- corpo, roupa e rosto: não é aqui
			nome, tingir = TexturasRegra.qual(s, p.Color, p.Material, forma == Enum.PartType.Cylinder)
		end
		if nome then r = { nome = nome, tingir = tingir, maior = maior, meia = s.Magnitude / 2, studs = v and v.studs, inteiro = v and v.inteiro, veiculo = veiculo, objeto = objeto } end
	end
	regras[p] = r or LISA
	return r
end

-- sorteio fixo pela posição (o mesmo vidro trincado, a mesma pichação, para todo mundo e sempre)
local function sorte(p: BasePart, sal: number): number
	local q = p.Position
	local h = math.sin(q.X * 12.9898 + q.Y * 78.233 + q.Z * 37.719 + sal) * 43758.5453
	return h - math.floor(h)
end

-- ===================== aplicar =====================
local FACES: { { n: Enum.NormalId, u: string, v: string } } = {
	{ n = Enum.NormalId.Top, u = "X", v = "Z" }, { n = Enum.NormalId.Front, u = "X", v = "Y" },
	{ n = Enum.NormalId.Back, u = "X", v = "Y" }, { n = Enum.NormalId.Left, u = "Z", v = "Y" },
	{ n = Enum.NormalId.Right, u = "Z", v = "Y" },
}

local BAIXO = { n = Enum.NormalId.Bottom, u = "X", v = "Z" }

local temResample: boolean? = nil -- a propriedade existe nesta versão? (testa uma vez só)
local function pixelado(d: Decal)
	if temResample == false then return end
	local ok = pcall(function() (d :: any).ResampleMode = (Enum :: any).ResamplerMode.Pixelated end)
	if temResample == nil then temResample = ok end
end

local function eixo(s: Vector3, e: string): number
	return if e == "X" then s.X elseif e == "Y" then s.Y else s.Z
end

local function textura(p: BasePart, face: Enum.NormalId, img: Imagem, tileU: number, tileV: number, transp: number): Texture
	local t = Instance.new("Texture")
	porImagem(t, img)
	t.Face = face
	t.StudsPerTileU = tileU
	t.StudsPerTileV = tileV
	t.Transparency = transp
	t.LocalTransparencyModifier = p.LocalTransparencyModifier -- peça escondida agora (recarga, saque): a textura também
	pixelado(t)
	t.Parent = p
	return t
end

-- adesivo numa peça fina local grudada na face (Decal estica na face inteira: a peça tem o tamanho do adesivo)
local function adesivo(p: BasePart, face: Enum.NormalId, img: Imagem, larg: number, alt: number, ondeU: number, ondeV: number): BasePart
	local normal = Vector3.fromNormalId(face)
	local s = p.Size
	local a = Instance.new("Part")
	a.Name = "Adesivo"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.CastShadow = false
	a.Transparency = 1
	-- no plano da face: X/Z dela conforme a normal
	local cf = p.CFrame * CFrame.new(normal * (Vector3.new(s.X, s.Y, s.Z) / 2 + Vector3.one * 0.03))
	if face == Enum.NormalId.Front or face == Enum.NormalId.Back then
		a.Size = Vector3.new(larg, alt, 0.05)
		cf *= CFrame.new(ondeU, ondeV, 0)
	else
		a.Size = Vector3.new(0.05, alt, larg)
		cf *= CFrame.new(0, ondeV, ondeU)
	end
	a.CFrame = cf
	local d = Instance.new("Decal")
	porImagem(d, img)
	d.Face = face
	pixelado(d)
	d.Parent = a
	a.Parent = pastaLocal
	return a
end

local function aplicar(p: BasePart)
	local regra = regraDe(p)
	if not regra then return end
	local nome = regra.nome
	local info = infoDe(nome)
	local img = idDe(nome)
	if not info or not img then return end
	local reg: Aplicada = { texturas = {}, extras = {} }
	-- quanto mais a cor da peça foge da cor da textura, mais transparente (a cor da peça aparece por baixo)
	local transp = if regra.tingir then 0 else math.clamp((dist(p.Color, corDe(nome)) - 0.08) * 1.6, 0, 0.6)
	if p.Transparency > 0 then transp = math.max(transp, math.min(0.8, p.Transparency + 0.2)) end -- vidro: dá para ver através
	-- neutra: a imagem multiplica pela cor da peça (dividida pela média dela, para o tom final ser o mesmo)
	local tinta: Color3? = nil
	if regra.tingir then
		local c, m = p.Color, corDe(nome)
		tinta = Color3.new(math.min(1, c.R / m.R), math.min(1, c.G / m.G), math.min(1, c.B / m.B))
	end
	local tileU = regra.studs or (if info.studs > 0 then info.studs else 8)
	local tileV = tileU * info.altura / info.largura
	if info.quadros > 1 then tileU *= info.quadros end -- folha com N quadros lado a lado: desliza (ver passo)
	local s = p.Size
	-- a face de baixo só quando aparece: teto alto, cilindro (o lado redondo usa as quatro) ou peça virada
	local cf = p.CFrame
	local baixo = (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) or cf.UpVector.Y < 0.9 or (math.min(s.X, s.Z) > 4 and cf.Position.Y - s.Y / 2 > 5)
		or (regra.veiculo ~= nil and regra.veiculo ~= "carro" and nome == "pneu") -- roda que gira mostra todos os lados
	local menorFace = if string.sub(nome, 1, 5) == "lobo_" then 0.14 elseif regra.objeto == "objeto" then 0.18 elseif regra.veiculo == "moto" then 0.24 elseif regra.veiculo or regra.objeto then 0.3 else 0.4
	for k = 1, if baixo then #FACES + 1 else #FACES do
		local f = FACES[k] or BAIXO
		local fu, fv = eixo(s, f.u), eixo(s, f.v)
		if fu >= menorFace and fv >= menorFace then
			local t = textura(p, f.n, img, if regra.inteiro then fu else tileU, if regra.inteiro then fv else tileV, transp)
			if tinta then t.Color3 = tinta end
			table.insert(reg.texturas, t)
			if info.quadros > 1 then table.insert(lonas, t) end
		end
	end
	-- ferrugem subindo da borda de baixo da lataria (só nas laterais, faixa da altura da peça)
	local fer = idDe("ferrugem_borda")
	if fer and string.sub(nome, 1, 7) == "lataria" and regra.veiculo ~= "moto" and regra.veiculo ~= "viatura" and s.Y > 1 and s.Y < 3.5
		and (regra.veiculo ~= "carro" or (regra.maior > 8 and s.Y < 2.6)) then -- no carro, só na lataria de baixo (cabine não)
		for _, f in FACES do
			if f.n ~= Enum.NormalId.Top then
				table.insert(reg.texturas, textura(p, f.n, fer, 8, s.Y, 0))
			end
		end
	end
	-- trinca em ~12% dos vidros
	local tri = idDe("trinca")
	local carrosF = workspace:FindFirstChild("Carros")
	if tri and nome == "vidro_sujo" and sorte(p, 3) < 0.12 and not (carrosF and p:IsDescendantOf(carrosF)) then
		local face = if s.X >= s.Z then Enum.NormalId.Front else Enum.NormalId.Right
		local lado = math.min(math.max(s.X, s.Z), s.Y) * 0.9
		table.insert(reg.extras, adesivo(p, face, tri, lado, lado, 0, 0))
	end
	-- pichação em ~7% das paredes grandes (reboco, concreto, tijolo)
	local parede = string.gsub(nome, "_tinta$", "")
	if (parede == "reboco" or parede == "concreto" or parede == "tijolo") and s.Y >= 5 and math.max(s.X, s.Z) >= 9
		and math.min(s.X, s.Z) < 3 and sorte(p, 7) < 0.07 then
		local tags = { "pichacao_zumbis", "pichacao_socorro", "pichacao_fuga" }
		local tag = tags[math.floor(sorte(p, 11) * #tags) + 1]
		local timg, tinfo = idDe(tag), Texturas[tag]
		if timg and tinfo then
			local larg = math.min(math.max(s.X, s.Z) * 0.6, 12)
			local alt = larg * tinfo.altura / tinfo.largura
			local face = if s.X >= s.Z then (if sorte(p, 13) < 0.5 then Enum.NormalId.Front else Enum.NormalId.Back)
				else (if sorte(p, 13) < 0.5 then Enum.NormalId.Left else Enum.NormalId.Right)
			local v = -s.Y / 2 + alt / 2 + 2.2 -- na altura de quem picha (de pé no chão)
			table.insert(reg.extras, adesivo(p, face, timg, larg, alt, (sorte(p, 17) - 0.5) * (math.max(s.X, s.Z) - larg), v))
		end
	end
	-- reboco quebrado (só no estilo cartoon): em ~60% das peças de reboco grandes (parede ou prédio maciço), 1 a 4
	-- pedaços caídos (5 a 12 studs) mostrando o tijolo, em faces e lugares sorteados pela posição (sempre iguais para todo mundo)
	local qinfo = TexturasCartoon.TEXTURAS.reboco_quebrado
	if CARTOON and qinfo and parede == "reboco" and s.Y >= 4 and math.max(s.X, s.Z) >= 6 and sorte(p, 19) < 0.6 then
		local qimg = idDe("reboco_quebrado")
		if qimg then
			local LADOS = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
			local n = math.min(4, 1 + math.floor(math.max(s.X, s.Z) * s.Y / 120))
			for k = 1, n do
				local face = LADOS[math.floor(sorte(p, 31 + k) * 4) + 1]
				local comp = if face == Enum.NormalId.Front or face == Enum.NormalId.Back then s.X else s.Z
				if comp < 5 then continue end
				local larg = math.min(5 + sorte(p, 29 + k) * 7, comp * 0.6, s.Y * 0.8 * qinfo.largura / qinfo.altura)
				local alt = larg * qinfo.altura / qinfo.largura
				local u = (sorte(p, 37 + k) - 0.5) * (comp - larg)
				local v = (sorte(p, 41 + k) - 0.5) * (s.Y - alt)
				table.insert(reg.extras, adesivo(p, face, qimg, larg, alt, u, v))
			end
		end
	end
	if #reg.texturas == 0 and #reg.extras == 0 then return end
	aplicadas[p] = reg
	quantas += 1
end

local function tirar(p: BasePart)
	local reg = aplicadas[p]
	if not reg then return end
	for _, t in reg.texturas do
		local i = table.find(lonas, t :: any)
		if i then table.remove(lonas, i) end
		t:Destroy()
	end
	for _, e in reg.extras do e:Destroy() end
	aplicadas[p] = nil
	quantas -= 1
end

-- ===================== o que está perto =====================
-- O mapa fica numa grade de quadrados de CELA studs, só com as peças que levam textura. A consulta espacial do Roblox não
-- serve: pula as miudezas sem CanQuery (metade dos móveis) e traz as que ficam lisas.
local CELA = 32
local MEIA_MAX = 40 -- peça maior que isto entra em todo quadrado que ela cobre
local grade: { [number]: { [BasePart]: true } } = {}
local celasDe: { [BasePart]: { number } } = {}
local fila: { BasePart } = {} -- chegaram (streaming) e ainda não foram para a grade

local function chave(x: number, z: number): number
	return (x + 4096) * 8192 + z + 4096
end

local function guardar(p: BasePart)
	local r = regraDe(p)
	if not r or celasDe[p] then return end
	local q, m = p.Position, if r.meia > MEIA_MAX then r.meia else 0
	local celas = {}
	for x = math.floor((q.X - m) / CELA), math.floor((q.X + m) / CELA) do
		for z = math.floor((q.Z - m) / CELA), math.floor((q.Z + m) / CELA) do
			local k = chave(x, z)
			local c = grade[k]
			if not c then
				c = {}
				grade[k] = c
			end
			c[p] = true
			table.insert(celas, k)
		end
	end
	celasDe[p] = celas
end

local function esquecer(d: Instance)
	local celas = celasDe[d :: any]
	if not celas then return end
	for _, k in celas do
		local c = grade[k]
		if c then
			c[d :: any] = nil
			if next(c) == nil then grade[k] = nil end
		end
	end
	celasDe[d :: any] = nil
end

local function vigiar(f: Instance)
	f.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then table.insert(fila, d) end end)
	f.DescendantRemoving:Connect(esquecer)
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") then table.insert(fila, d) end
	end
end

local function passoFila() -- aos poucos: o mapa tem dezenas de milhares de peças
	for _ = 1, math.min(#fila, 600) do
		local p = table.remove(fila) :: BasePart
		if p:IsDescendantOf(workspace) then guardar(p) end
	end
end

local function candidatas(foco: Vector3): { BasePart }
	local lista: { { p: BasePart, d: number } } = {}
	local vistos: { [BasePart]: boolean } = {}
	local raio = Config.TEXTURA_RAIO
	local function por(p: BasePart)
		if vistos[p] then return end
		vistos[p] = true
		local r = regraDe(p)
		if not r or p.Transparency > 0.5 then return end
		-- distância até a caixa da peça (piso e parede compridos contam do pedaço mais perto)
		local l, m = p.CFrame:PointToObjectSpace(foco), p.Size / 2
		local d = Vector3.new(math.max(0, math.abs(l.X) - m.X), math.max(0, math.abs(l.Y) - m.Y), math.max(0, math.abs(l.Z) - m.Z)).Magnitude
		if d <= TexturasRegra.alcance(r.maior, raio) then table.insert(lista, { p = p, d = d }) end
	end
	local n = math.ceil((raio + MEIA_MAX) / CELA)
	local cx, cz = math.floor(foco.X / CELA), math.floor(foco.Z / CELA)
	for x = cx - n, cx + n do
		for z = cz - n, cz + n do
			local c = grade[chave(x, z)]
			if c then
				for p in c do por(p) end
			end
		end
	end
	-- o que anda: veículos, carros empurrados, equipamento vestido
	local function modelo(m: Instance)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then por(d) end
		end
	end
	for _, tag in { "Moto", "Viatura" } do
		for _, m in CollectionService:GetTagged(tag) do
			local pp = if m:IsA("Model") then m.PrimaryPart else nil
			if pp and (pp.Position - foco).Magnitude < raio + 20 then modelo(m) end
		end
	end
	local carros = workspace:FindFirstChild("Carros")
	if carros then
		for _, m in carros:GetChildren() do
			if m:IsA("Model") and (m:GetPivot().Position - foco).Magnitude < raio + 20 then modelo(m) end
		end
	end
	for m in caindo do modelo(m) end
	for _, pl in Players:GetPlayers() do
		local c = pl.Character
		if c then
			for _, nome in { "Colete", "Capacete", "Cinto", "Mochila", "Carregadores", "Coldres" } do
				local f = c:FindFirstChild(nome, true)
				if f then modelo(f) end
			end
		end
	end
	table.sort(lista, function(a, b) return a.d < b.d end)
	local r: { BasePart } = {}
	for i = 1, math.min(MAXIMO, #lista) do r[i] = lista[i].p end
	return r
end

-- ===================== armas na mão =====================
-- Texturas de arma (pesquisa: aço oxidado azulado, polímero granulado, madeira escura, fitas, oliva da granada):
-- escolhidas pelo material + cor de cada peça; o ladrilho encolhe com a escala da arma (pistola tem ~0,9 stud).
-- Só nas armas (Tools com a tag "Arma") a até ARMA_RAIO studs da câmera; cada arma é feita uma vez (as peças que
-- se mexem — ferrolho, carregador, tambor — levam a textura junto). Nada de mira, boca do cano, munição, sangue,
-- neon ou peça menor que 0,15 stud.
local ARMA_RAIO = 60
local ESCALA_ARMA: { [string]: number } = {}
for tipo, e in Config.ARMA_TAMANHO do ESCALA_ARMA[tipo] = e.Z end
local NAO_TEXTURIZAR = { hex("#f2f2e8"), hex("#050505"), hex("#0d0d0e"), hex("#0c0c0e"), hex("#c9a23a"), hex("#8a6a2a"),
	hex("#b08a3a"), hex("#5a1712"), hex("#e4e8ec"), hex("#dfe3e8") }
local armasFeitas: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any -- quantas peças tinha quando fez

local function texturaDeArma(p: BasePart, tipo: string, cano: Vector3?): string?
	if p.Material == M.Neon or p.Transparency > 0.5 then return nil end
	local s, c, mat = p.Size, p.Color, p.Material
	if math.max(s.X, s.Y, s.Z) < 0.15 then return nil end
	for _, x in NAO_TEXTURIZAR do
		if dist(c, x) < 0.05 then return nil end
	end
	if tipo == "granada" and (dist(c, hex("#4d5a2c")) < 0.12 or dist(c, hex("#64733a")) < 0.12) then return "oliva_granada" end
	-- giratória: os 6 canos compridos levam a fuligem inteira
	if tipo == "giratoria" and p:GetAttribute("Grupo") == "canos" and s.Z > 1.5 then return "cano_fuligem" end
	if mat == M.CorrodedMetal then return "ferrugem_arma" end
	if mat == M.Leather then return "couro_cabo" end
	if mat == M.Rubber then return "borracha_soleira" end
	if mat == M.Fabric then
		if dist(c, hex("#8d8d88")) < 0.15 then return "fita_prata" end
		if dist(c, hex("#4d5a2c")) < 0.15 then return "fita_oliva" end
		if dist(c, hex("#1c1c1e")) < 0.1 then return "fita_isolante" end
		return nil
	end
	if mat == M.Wood or mat == M.WoodPlanks then
		return if dist(c, hex("#3a2418")) < 0.1 then "tala_quadriculada" else "madeira_coronha"
	end
	local lum = (c.R + c.G + c.B) / 3
	if mat == M.Metal or mat == M.DiamondPlate then
		if dist(c, hex("#8d9198")) < 0.15 then return "aco_escovado" end
		if dist(c, hex("#566038")) < 0.12 or dist(c, hex("#4d5a2c")) < 0.05 or dist(c, hex("#38421f")) < 0.05 then return "oliva_granada" end
		if lum < 0.36 then
			-- a peça onde fica a boca do cano ganha a fuligem
			if cano then
				local l = p.CFrame:PointToObjectSpace(cano)
				local m = s / 2 + Vector3.one * 0.08
				if math.abs(l.X) <= m.X and math.abs(l.Y) <= m.Y and math.abs(l.Z) <= m.Z then return "cano_fuligem" end
			end
			return "aco_oxidado"
		end
		return nil
	end
	if (mat == M.SmoothPlastic or mat == M.Plastic) and lum < 0.2 then
		-- cabo: a peça mais alta que comprida (no espaço dela) vira pontilhado; o resto, polímero
		return if s.Y > s.Z * 0.9 and s.Y > s.X then "grip_pontilhado" else "polimero_gasto"
	end
	return nil
end

local function texturizarArma(t: Instance, tipoForcado: string?, escalaForcada: number?)
	armasFeitas[t :: any] = #t:GetDescendants()
	local tipo = tipoForcado or t:GetAttribute("Tipo") :: string? or ""
	local escala = escalaForcada or ESCALA_ARMA[tipo] or 0.1
	local corpo = t:FindFirstChild("Corpo")
	local canoA = corpo and corpo:FindFirstChild("Cano")
	local cano = if canoA and canoA:IsA("Attachment") then canoA.WorldPosition else nil
	local n = 0
	for _, d in t:GetDescendants() do
		if not d:IsA("BasePart") or n >= 100 or d:FindFirstChildOfClass("Texture") then continue end
		local nome = texturaDeArma(d, tipo, cano)
		local info = nome and Texturas[nome]
		local img = nome and idDe(nome)
		if not nome or not info or not img then continue end
		local adesivoUnico = info.studs == 0
		local tile = info.studs * escala / 0.12 -- arma de escala 0,12 = 1 stud por ladrilho
		local transp = math.clamp((dist(d.Color, corDe(nome)) - 0.1) * 1.6, 0, 0.5)
		local s = d.Size
		for _, f in FACES do
			local fu, fv = eixo(s, f.u), eixo(s, f.v)
			if fu >= 0.1 and fv >= 0.1 then
				local tu = if adesivoUnico then fu else tile
				local tv = if adesivoUnico then fv else tile * info.altura / info.largura
				textura(d, f.n, img, tu, tv, if adesivoUnico then 0 else transp)
				-- canos que giram ou basculam mostram o lado de baixo
				if f.n == Enum.NormalId.Top and d:GetAttribute("Grupo") == "canos" then textura(d, Enum.NormalId.Bottom, img, tu, tv, transp) end
			end
		end
		n += 1
	end
end

local function armasPerto()
	local olho = workspace.CurrentCamera.CFrame.Position
	for _, t in CollectionService:GetTagged("Arma") do
		if not t:IsA("Tool") or not t:IsDescendantOf(workspace) then continue end
		local feitas = armasFeitas[t]
		if feitas and feitas == #t:GetDescendants() then continue end -- já feita e sem peça nova (acessório)
		local corpo = t:FindFirstChild("Corpo")
		if corpo and corpo:IsA("BasePart") and (corpo.Position - olho).Magnitude < ARMA_RAIO then texturizarArma(t) end
	end
	-- penduradas nos cabides, no chão e guardadas no corpo
	local function guardada(m: Instance?, tipo: any, pos: Vector3)
		if not m or typeof(tipo) ~= "string" or not ESCALA_ARMA[tipo] or (pos - olho).Magnitude > ARMA_RAIO / 2 then return end
		if armasFeitas[m :: any] ~= #m:GetDescendants() then
			texturizarArma(m, tipo)
			armasFeitas[m :: any] = #m:GetDescendants() -- já com as texturas contadas
		end
	end
	local granadas = workspace:FindFirstChild("Granadas")
	if granadas then
		for _, g in granadas:GetChildren() do
			if g:IsA("BasePart") then guardada(g, "granada", g.Position) end
		end
	end
	local suportes, noChao = workspace:FindFirstChild("Suportes"), workspace:FindFirstChild("ArmasNoChao")
	for _, d in if suportes then suportes:GetDescendants() else {} :: { Instance } do
		if d.Name == "Arma" and d:IsA("Folder") and d.Parent and d.Parent:IsA("BasePart") then guardada(d, d.Parent:GetAttribute("Arma"), d.Parent.Position) end
	end
	for _, d in if noChao then noChao:GetDescendants() else {} :: { Instance } do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 5) == "Arma_" then guardada(d, string.sub(d.Name, 6), d.Position) end
	end
	for _, pl in Players:GetPlayers() do
		local porte = pl.Character and pl.Character:FindFirstChild("Porte")
		if porte and pl.Character then
			for _, d in porte:GetChildren() do guardada(d, d.Name, pl.Character:GetPivot().Position) end
		end
	end
	-- lanterna presa no peito (Systems/LanternaPeito): mesmas texturas de arma (alumínio, borracha, paracord)
	for _, pl in Players:GetPlayers() do
		local c = pl.Character
		local lt = c and c:FindFirstChild("LanternaPeito")
		if lt and not armasFeitas[lt :: any] then
			local p = lt:FindFirstChildWhichIsA("BasePart")
			if p and (p.Position - olho).Magnitude < ARMA_RAIO then texturizarArma(lt, "lanterna", LanternaModelo.ESCALA) end
		end
	end
end

local ultimoFoco: Vector3? = nil
local ultimaConta = 0
local pendentes = false -- ainda faltou aplicar alguma (limite por passo)
local function atualizar()
	local cam = workspace.CurrentCamera
	local char = jogador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local foco = if raiz and raiz:IsA("BasePart") then raiz.Position else cam.Focus.Position
	-- parado no mesmo lugar: não refaz a busca (só a cada 3 s, para pegar vidro quebrado/porta nova)
	if ultimoFoco and (foco - ultimoFoco).Magnitude < 8 and os.clock() - ultimaConta < 3 and not pendentes then return end
	ultimoFoco = foco
	ultimaConta = os.clock()
	local querem = candidatas(foco)
	local fica: { [BasePart]: boolean } = {}
	for _, p in querem do fica[p] = true end
	for p in aplicadas do
		if not fica[p] or not p.Parent or p.Transparency > 0.5 then tirar(p) end -- vidro quebrado fica invisível
	end
	local novas = 0
	for _, p in querem do
		if not aplicadas[p] then
			aplicar(p)
			if aplicadas[p] then novas += 1 end
			if novas >= Config.TEXTURA_NOVAS then break end -- aos poucos, sem engasgar andando
		end
	end
	pendentes = novas >= Config.TEXTURA_NOVAS
end

-- para os zumbis (Controllers/TexturasZumbi): a imagem, a cor que tinge uma neutra e a face com textura
TexturasMundo.imagem = idDe
TexturasMundo.textura = textura
function TexturasMundo.tinta(nome: string, c: Color3): Color3
	local m = corDe(nome)
	return Color3.new(math.min(1, c.R / m.R), math.min(1, c.G / m.G), math.min(1, c.B / m.B))
end

-- objeto que o cliente põe na mão (comida, remédio, martelo): desenho miúdo, de uma vez (some junto com ele)
function TexturasMundo.objeto(raiz: Instance)
	local pecas = raiz:GetDescendants()
	table.insert(pecas, raiz)
	for _, p in pecas do
		if not p:IsA("Part") or p.Transparency > 0.5 or p.Shape == Enum.PartType.Ball then continue end
		local v = TexturasRegra.movel(p.Size, p.Color, p.Material, p.Shape == Enum.PartType.Cylinder, "objeto")
		local info, img = v and infoDe(v.nome), v and idDe(v.nome)
		if not v or not info or not img then continue end
		local tile = (v.studs or 1) * 0.6
		for k = 1, #FACES + 1 do -- na mão aparece por todos os lados
			local f = FACES[k] or BAIXO
			if eixo(p.Size, f.u) < 0.12 or eixo(p.Size, f.v) < 0.12 then continue end
			local t = textura(p, f.n, img, tile, tile * info.altura / info.largura, 0)
			if v.tingir then t.Color3 = TexturasMundo.tinta(v.nome, p.Color) end
		end
	end
end
-- foguete no ar: as mesmas texturas da arma
function TexturasMundo.arma(m: Instance, tipo: string) texturizarArma(m, tipo) end

function TexturasMundo.init()
	pastaLocal = Instance.new("Folder")
	pastaLocal.Name = "AdesivosLocais"
	pastaLocal.Parent = workspace
end

function TexturasMundo.start()
	-- sem ids e sem conseguir montar na hora (API de imagem desligada): o jogo fica como está
	if not algumId() and not montar("asfalto") then return end
	-- a lona das barracas e toldos balança: a folha desliza um quadro a cada 0,25 s
	local t0 = os.clock()
	local quadroLona, lonasAntes = -1, -1
	RunService.Heartbeat:Connect(function()
		if #lonas == 0 then return end
		local q = math.floor((os.clock() - t0) / 0.25) % 4
		if q == quadroLona and #lonas == lonasAntes then return end
		quadroLona, lonasAntes = q, #lonas
		for _, t in lonas do
			if t.Parent then t.OffsetStudsU = q * t.StudsPerTileU / 4 end
		end
	end)
	for _, nome in { "Predios", "Mapa", "Bueiros", "Fogueiras", "Portao", "PortaoQuartel", "Itens", "Suportes", "Mochilas" } do
		task.spawn(function()
			local f = workspace:WaitForChild(nome, 120)
			if f then vigiar(f) end
		end)
	end
	local function solto(f: Instance)
		if SOLTOS[f.Name] then vigiar(f) elseif CAINDO[f.Name] then caindo[f] = true end
	end
	workspace.ChildAdded:Connect(solto)
	workspace.ChildRemoved:Connect(function(f)
		caindo[f] = nil
		if SOLTOS[f.Name] then
			for _, d in f:GetDescendants() do esquecer(d) end
		end
	end)
	for _, f in workspace:GetChildren() do solto(f) end
	RunService.Heartbeat:Connect(passoFila)
	task.spawn(function()
		while true do
			local ok, erro = pcall(atualizar :: any)
			if not ok then warn("[TexturasMundo] " .. tostring(erro)) end
			local ok2, erro2 = pcall(armasPerto :: any)
			if not ok2 then warn("[TexturasMundo] armas: " .. tostring(erro2)) end
			task.wait(Config.TEXTURA_PASSO)
		end
	end)
end

return TexturasMundo
