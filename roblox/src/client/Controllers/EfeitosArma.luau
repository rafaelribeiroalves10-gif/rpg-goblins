--!strict
-- Efeitos e animação das armas para TODOS os jogadores, em blocos:
--   deitado: arma na altura do rosto; recarregando, vira de lado, traz a arma para baixo do rosto e a mão esquerda
--             busca a munição no bolso do peito (posarDeitado);
--   escopeta: clarão, fumaça, coice, bomba indo e voltando, cartucho vermelho, arma de lado na recarga;
--   pistola: fumaça em pixels saindo do cano e da janela, ferrolho recuando, cápsula dourada, ferrolho travado aberto
--            sem munição e a troca de carregador (o velho cai no chão, a mão esquerda busca outro no cinto, encaixa
--            e puxa o ferrolho), sincronizada pelo atributo "RecargaInicio" que o servidor marca.
--   granada: puxa o pino (a argola cai), arma o braço e joga; a colher salta e a explosão é em cubos de fogo e fumaça.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local EscopetaModelo = require(Shared:WaitForChild("EscopetaModelo") :: ModuleScript) :: any
local PistolaModelo = require(Shared:WaitForChild("PistolaModelo") :: ModuleScript) :: any
local Pistola1911Modelo = require(Shared:WaitForChild("Pistola1911Modelo") :: ModuleScript) :: any
local PistolaSucataModelo = require(Shared:WaitForChild("PistolaSucataModelo") :: ModuleScript) :: any
local RevolverModelo = require(Shared:WaitForChild("RevolverModelo") :: ModuleScript) :: any
local FuzilModelo = require(Shared:WaitForChild("FuzilModelo") :: ModuleScript) :: any
local GuiadaModelo = require(Shared:WaitForChild("GuiadaModelo") :: ModuleScript) :: any
local Travamento = require(script.Parent:WaitForChild("Travamento") :: ModuleScript) :: any
local BazucaModelo = require(Shared:WaitForChild("BazucaModelo") :: ModuleScript) :: any
local SniperModelo = require(Shared:WaitForChild("SniperModelo") :: ModuleScript) :: any
local DuplaModelo = require(Shared:WaitForChild("DuplaModelo") :: ModuleScript) :: any
local GiratoriaModelo = require(Shared:WaitForChild("GiratoriaModelo") :: ModuleScript) :: any
local FacaModelo = require(Shared:WaitForChild("FacaModelo") :: ModuleScript) :: any
local MachadoModelo = require(Shared:WaitForChild("MachadoModelo") :: ModuleScript) :: any
local GranadaModelo = require(Shared:WaitForChild("GranadaModelo") :: ModuleScript) :: any
local PorteModelo = require(Shared:WaitForChild("PorteModelo") :: ModuleScript) :: any
local Corpo = require(Shared:WaitForChild("Corpo") :: ModuleScript) :: any -- R15 (e R6) por peças inteiras
local AnimCorpo = require(script.Parent:WaitForChild("AnimCorpo") :: ModuleScript) :: any
local Locomocao = require(script.Parent:WaitForChild("Locomocao") :: ModuleScript) :: any -- velocidade, giro, molas do coice
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any -- quem joga está mirando?
local Acessorios = require(Shared:WaitForChild("Acessorios") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local Players = game:GetService("Players")
local PosesArma = require(Shared:WaitForChild("PosesArma") :: ModuleScript) :: any
local MovimentoArma = require(Shared:WaitForChild("MovimentoArma") :: ModuleScript) :: any -- mira no olho, golpes, recarga da escopeta, pés
local evEfeito = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoTiro") :: RemoteEvent
local evGolpe = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoGolpe") :: RemoteEvent
local evExplosao = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoExplosao") :: RemoteEvent

local EfeitosArma = {}

local rgb = Color3.fromRGB
local GIRO = CFrame.Angles(0, math.pi, 0)
local TAM: { [string]: Vector3 } = Config.ARMA_TAMANHO -- studs por px de cada arma
type Estado = {
	tiro: number, inclina: number, cartucho: number, ultMun: number, ejetou: boolean,
	recarga: number, caiu: boolean, vazia: boolean, pecasMag: { BasePart }?,
	disparos: number, giro: number, rapido: Model?,
	calor: number, contados: number, brasa: boolean, etapa: number, pontas: { BasePart }?, pecasFita: { BasePart }?, -- giratória: brasa nos canos, etapa da recarga
	olha: number, -- 0..1 cabeça virada para a arma na recarga
	mira: number, etapaTiro: number, -- sniper: 0..1 arma no rosto; sons do ferrolho já tocados neste tiro
	capD: boolean, capE: boolean, -- cano duplo: cápsula vazia esperando em cada câmara
	embalo: number, motorSom: Sound?, -- giratória: quanto os canos já embalaram (0..1) e o som do motor
	golpe: number, combo: number, pino: boolean, colher: boolean,
	naMao: boolean, saque: number, mostrou: boolean, -- saque: quando a arma entrou na mão; mostrou: já apareceu nela -- granada: pino já puxado / colher já voou nesse arremesso
	-- faca: quando começou o golpe e qual do combo -- revólver: tiros dados (tambor), ângulo mostrado, carregador rápido na mão
}
local estados: { [Tool]: Estado } = {}

local function efeito(tam: Vector3, cf: CFrame, cor: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = tam
	p.CFrame = cf
	p.Color = cor
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = workspace
	return p
end

local function sumir(p: Part, tempo: number, extra: { [string]: any }?)
	local alvo: { [string]: any } = { Transparency = 1 }
	for k, v in (extra or {}) :: { [string]: any } do alvo[k] = v end
	TweenService:Create(p, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), alvo):Play()
	Debris:AddItem(p, tempo + 0.05)
end

-- sons: Controllers/Audio (catálogo em Shared/Sons). Tiro, golpe e explosão soam no SonsMundo (mesmos remotes);
-- aqui só o que depende do tempo da animação (a bomba da escopeta)
local function som(nome: string, idProprio: string?, onde: BasePart)
	if idProprio and idProprio ~= "" then Audio.tocarId(idProprio, onde.Position, 0.8) else Audio.tocar(nome, onde) end
end

-- esconde/mostra uma peça só neste cliente, junto com as texturas coladas nela (elas não somem com a peça)
local function ocultar(p: BasePart, v: number)
	if p.LocalTransparencyModifier == v then return end
	p.LocalTransparencyModifier = v
	for _, d in p:GetChildren() do
		if d:IsA("Decal") then d.LocalTransparencyModifier = v end -- Texture também é Decal
	end
end

local function estadoDe(t: Tool): Estado
	local e = estados[t]
	if not e then
		e = {
			tiro = -9, inclina = 0, cartucho = -9, ultMun = t:GetAttribute("Municao") :: number? or 0, ejetou = true,
			recarga = -1, caiu = true, vazia = false, pecasMag = nil, disparos = 0, giro = 0, embalo = 0, motorSom = nil, calor = 0, contados = 0, brasa = false, etapa = 0, pontas = nil, pecasFita = nil, capD = false, capE = false, olha = 0, mira = 0, etapaTiro = 9, rapido = nil, golpe = -9, combo = 1, pino = true, colher = true,
			naMao = false, saque = -9, mostrou = true,
		}
		estados[t] = e
	end
	return e
end

-- fumaça em pixels: cubinhos cinza que sobem devagar, se espalham e somem
local function fumacaPixel(pos: Vector3, n: number, tam: number, subida: number)
	for _ = 1, n do
		local s = tam * (0.6 + math.random() * 0.8)
		local f = efeito(Vector3.one * s, CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * tam * 2), rgb(185 + math.random(0, 30), 180, 172))
		f.Transparency = 0.25
		local deriva = Vector3.new((math.random() - 0.5) * 0.8, subida * (0.6 + math.random() * 0.8), (math.random() - 0.5) * 0.8)
		sumir(f, 1 + math.random() * 0.8, { Size = Vector3.one * s * 1.8, CFrame = f.CFrame + deriva })
	end
end

-- coice no corpo de quem atirou (braços levantam a arma, tronco joga para trás e torce): proporcional à arma e
-- menor com empunhadura/silenciador, como o coice da câmera
local function coiceCorpo(tool: Tool)
	local char = tool.Parent
	if not char or not char:IsA("Model") then return end
	local base = Config.COICE_CORPO[tool:GetAttribute("Tipo") :: string] or 0
	Locomocao.coice(char, base * Acessorios.efeitos(tool).coice)
end

local function aoTiro(_atirador: Player, tool: Tool?, origem: Vector3, pontos: { Vector3 }, carne: { any })
	if typeof(origem) ~= "Vector3" or typeof(pontos) ~= "table" then return end
	local tipo = if tool then tool:GetAttribute("Tipo") else nil
	if (tipo == "bazuca" or tipo == "teleguiada") and tool and tool:IsA("Tool") then
		local LM = if tipo == "bazuca" then BazucaModelo else GuiadaModelo
		-- lançamento: clarão curto na frente e a labareda com um nuvem de fumaça e poeira na boca de trás
		local corpoB = tool:FindFirstChild("Corpo")
		local olha = if corpoB and corpoB:IsA("BasePart") then corpoB.CFrame.LookVector else Vector3.zAxis
		local tras = origem - olha * ((LM.CANO.Z - LM.TRAS.Z) * (TAM[tipo] :: Vector3).Z)
		local f = efeito(Vector3.one * 0.8, CFrame.new(origem) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), rgb(255, 200, 100), true)
		local luzB = Instance.new("PointLight")
		luzB.Color, luzB.Brightness, luzB.Range = rgb(255, 170, 80), 8, 26
		luzB.Parent = f
		sumir(f, 0.12, { Size = Vector3.one * 1.6 })
		for i = 1, 14 do
			local cor = if i % 3 == 0 then rgb(255, 235, 150) elseif i % 3 == 1 then rgb(255, 160, 50) else rgb(230, 90, 25)
			local c = efeito(Vector3.one * (0.35 + math.random() * 0.4), CFrame.new(tras) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), cor, true)
			local abre = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2
			sumir(c, 0.15 + math.random() * 0.15, { CFrame = c.CFrame + (-olha * (2 + math.random() * 4) + abre), Size = Vector3.one * 0.15 })
		end
		for _ = 1, 16 do
			local cinza = math.random(140, 200)
			local c = efeito(Vector3.one * (0.6 + math.random() * 0.6), CFrame.new(tras) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), rgb(cinza, cinza - 6, cinza - 14))
			c.Transparency = 0.2
			local abre = Vector3.new(math.random() - 0.5, math.random() * 0.8 - 0.1, math.random() - 0.5) * 5
			sumir(c, 1.2 + math.random(), { CFrame = c.CFrame + (-olha * (2 + math.random() * 7) + abre), Size = Vector3.one * (1.6 + math.random()) })
		end
		fumacaPixel(origem, 6, 0.3, 1.5)
		local e = estadoDe(tool)
		e.tiro = os.clock()
		e.ejetou = true
		coiceCorpo(tool)
		return
	end
	local revolver = tipo == "revolver"
	local giratoria = tipo == "giratoria"
	local fuzil = tipo == "fuzil" or tipo == "ia2" or giratoria or tipo == "sniper"
	local pistola = tipo == "pistola" or tipo == "pistola40" or tipo == "sucata" or revolver or fuzil -- clarão/fumaça de arma de bala (não de chumbo)
	if tool and tool:GetAttribute("Acc_cano") == "silenciador" then
		-- silenciado: sem clarão nem luz, só um fiapo de fumaça na ponta do silenciador
		fumacaPixel(origem, 2, 0.08, 0.8)
		for i, ponto in pontos do
			if typeof(ponto) ~= "Vector3" then continue end
			local d = (ponto - origem).Magnitude
			if d > 0.5 then
				local r = efeito(Vector3.new(0.03, 0.03, d), CFrame.lookAt(origem, ponto) * CFrame.new(0, 0, -d / 2), rgb(220, 220, 210), true)
				r.Transparency = 0.6
				sumir(r, 0.05)
			end
			local cor = if carne[i] == true then rgb(150, 24, 20) elseif carne[i] == "colete" then rgb(80, 86, 54) else rgb(150, 130, 100)
			for _ = 1, 3 do
				local c = efeito(Vector3.one * (0.12 + math.random() * 0.12), CFrame.new(ponto), cor)
				sumir(c, 0.45, { CFrame = CFrame.new(ponto + Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 1.6) })
			end
		end
		if tool:IsA("Tool") then
			local e = estadoDe(tool)
			e.tiro = os.clock()
			e.ejetou = revolver
			if revolver then e.disparos += 1 end
			coiceCorpo(tool)
		end
		return
	end
	-- giratória: quem atira é o cano que está em cima
	local corpoG = if giratoria and tool then tool:FindFirstChild("Corpo") else nil
	if corpoG and corpoG:IsA("BasePart") then origem += corpoG.CFrame.UpVector * (GiratoriaModelo.RAIO_CANOS * TAM.giratoria.Y) end
	-- cano duplo: o primeiro tiro é do cano direito, o segundo do esquerdo
	local corpoD = if tipo == "dupla" and tool then tool:FindFirstChild("Corpo") else nil
	if tool and corpoD and corpoD:IsA("BasePart") then
		local ladoD = if (tool:GetAttribute("Municao") :: number? or 0) >= 1 then 1 else -1
		origem += corpoD.CFrame.RightVector * (ladoD * DuplaModelo.LADO_CANO * TAM.dupla.X)
	end
	-- clarão do cano
	local tamFlash = if tipo == "sniper" then 0.6 elseif pistola then 0.35 else 0.7
	local flash = efeito(Vector3.one * tamFlash, CFrame.new(origem) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), rgb(255, 190, 80), true)
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 180, 90)
	luz.Brightness = if pistola then 4 else 6
	luz.Range = if pistola then 10 else 16
	luz.Parent = flash
	sumir(flash, if pistola then 0.05 else 0.07, { Size = Vector3.one * tamFlash * 1.6 })
	if revolver and tool then
		fumacaPixel(origem, 8, 0.15, 1.4)
		-- o revólver também cospe fumaça pelo vão entre o tambor e o cano
		local corpo = tool:FindFirstChild("Corpo")
		if corpo and corpo:IsA("BasePart") then
			local escR = TAM.revolver
			local q = GIRO * CFrame.new(-RevolverModelo.PEGA * escR)
			local fresta = (corpo.CFrame * q * CFrame.new(RevolverModelo.FRESTA * escR)).Position
			fumacaPixel(fresta + corpo.CFrame.RightVector * 0.15, 3, 0.09, 0.9)
			fumacaPixel(fresta - corpo.CFrame.RightVector * 0.15, 3, 0.09, 0.9)
		end
	elseif fuzil then
		fumacaPixel(origem, if giratoria then 1 else 4, 0.13, 1.5) -- giratória: ~16 tiros por segundo, pouca fumaça em cada
	elseif pistola then
		fumacaPixel(origem, 6, 0.12, 1.3)
	else
		fumacaPixel(origem, 5, 0.35, 2)
	end
	-- rastros e impactos
	for i, ponto in pontos do
		if typeof(ponto) ~= "Vector3" then continue end
		local d = (ponto - origem).Magnitude
		if d > 0.5 then
			local grossura = if pistola then 0.04 else 0.06
			local r = efeito(Vector3.new(grossura, grossura, d), CFrame.lookAt(origem, ponto) * CFrame.new(0, 0, -d / 2), rgb(255, 225, 150), true)
			r.Transparency = 0.25
			sumir(r, 0.08)
		end
		if carne[i] == "colete" then -- bala parou no colete: faíscas e fiapos de tecido
			for _ = 1, 4 do
				local c = efeito(Vector3.one * (0.06 + math.random() * 0.06), CFrame.new(ponto), rgb(255, 220, 140), true)
				sumir(c, 0.2, { CFrame = CFrame.new(ponto + Vector3.new(math.random() - 0.5, math.random() * 0.6, math.random() - 0.5) * 1.4) })
			end
		end
		local cor = if carne[i] == true then rgb(150, 24, 20) elseif carne[i] == "colete" then rgb(80, 86, 54) else rgb(150, 130, 100)
		for _ = 1, 3 do
			local c = efeito(Vector3.one * (0.12 + math.random() * 0.12), CFrame.new(ponto), cor)
			sumir(c, 0.45, { CFrame = CFrame.new(ponto + Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5) * 1.6) })
		end
	end
	if tool and tool:IsA("Tool") then
		local e = estadoDe(tool)
		e.tiro = os.clock()
		e.ejetou = revolver -- revólver não cospe cápsula no tiro
		if revolver or giratoria then e.disparos += 1 end
		coiceCorpo(tool)
	end
end

-- cápsula/cartucho cuspido pela janela (direita de quem segura)
local function ejetar(tool: Tool, pistola: boolean)
	local corpo = tool:FindFirstChild("Corpo")
	if not corpo or not corpo:IsA("BasePart") then return end
	local c = Instance.new("Part")
	c.Size = if pistola then Vector3.new(0.08, 0.08, 0.18) else Vector3.new(0.18, 0.18, 0.45)
	c.CFrame = corpo.CFrame * (if pistola then CFrame.new(0.12, 0.5, -0.5) else CFrame.new(0.2, 0.15, -0.1))
	c.Color = if pistola then rgb(214, 170, 60) else rgb(176, 40, 32)
	c.Material = if pistola then Enum.Material.Metal else Enum.Material.SmoothPlastic
	c.CanQuery = false
	c.CanTouch = false
	c.Parent = workspace
	c.AssemblyLinearVelocity = corpo.CFrame.RightVector * (if pistola then 7 else 9) + Vector3.new(0, if pistola then 7 else 9, 0)
	c.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(-20, 20), 0)
	Debris:AddItem(c, 4)
	if pistola then
		fumacaPixel(c.Position, 2, 0.08, 0.8) -- fumacinha saindo da janela
	else
		som("bomba_escopeta", Config.SOM_BOMBA, corpo)
	end
end

-- carregador vazio cai no chão (cópia física das peças do carregador)
local function soltarCarregador(tool: Tool, pecas: { BasePart })
	local corpo = tool:FindFirstChild("Corpo")
	if not corpo or not corpo:IsA("BasePart") or #pecas == 0 then return end
	local m = Instance.new("Model")
	m.Name = "CarregadorVazio"
	local primeira: BasePart? = nil
	for _, p in pecas do
		local c = p:Clone()
		for _, f in c:GetChildren() do f:Destroy() end
		c.CFrame = p.CFrame
		c.Anchored = false
		c.Massless = false
		c.CanCollide = primeira == nil
		c.LocalTransparencyModifier = 0
		c.Parent = m
		if primeira then
			local w = Instance.new("WeldConstraint")
			w.Part0 = primeira
			w.Part1 = c
			w.Parent = c
		else
			primeira = c
		end
	end
	m.Parent = workspace
	if primeira then
		primeira.AssemblyLinearVelocity = -corpo.CFrame.UpVector * 6 + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2
		primeira.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
	end
	Debris:AddItem(m, 10)
end

-- ===================== poses (aplicadas em todo personagem com arma na mão) =====================
local posados: { [Model]: boolean } = {}
local function juntasDe(char: Model): (any, any, any, any)
	return Corpo.junta(char, "raiz"), Corpo.junta(char, "pescoco"), Corpo.junta(char, "ombroD"), Corpo.junta(char, "ombroE")
end
-- extraTronco (espaço da raiz) vem antes do tronco da pose; extraBracos (espaço do tronco) move os DOIS braços
-- juntos (giro em volta da linha dos ombros: as mãos continuam na arma). A cabeça desfaz só o giro do tronco
-- (continua olhando para a frente) e acompanha a inclinação.
local function posar(char: Model, pose: any, bracoEsquerdo: CFrame?, bracoDireito: CFrame?, extraTronco: CFrame?, extraBracos: CFrame?, cabeca: CFrame)
	local raiz, pescoco, ombroD, ombroE = juntasDe(char)
	if not raiz or not pescoco or not ombroD or not ombroE then return end
	local tronco = if extraTronco then extraTronco * pose.tronco else pose.tronco
	local b = extraBracos or CFrame.identity
	raiz.Transform = PosesArma.transform(raiz, tronco)
	if extraTronco then
		local _, y, _ = tronco:ToEulerAnglesYXZ()
		pescoco.Transform = PosesArma.transform(pescoco, CFrame.new(0, 1, 0) * CFrame.Angles(0, -y, 0) * cabeca * CFrame.new(0, Config.CABECA_STUDS / 2, 0))
	else
		pescoco.Transform = PosesArma.transform(pescoco, pose.tronco:Inverse() * CFrame.new(0, 1, 0) * cabeca * CFrame.new(0, Config.CABECA_STUDS / 2, 0))
	end
	ombroD.Transform = PosesArma.transform(ombroD, b * (bracoDireito or pose.bracoDireito))
	ombroE.Transform = PosesArma.transform(ombroE, b * (bracoEsquerdo or pose.bracoEsquerdo))
end
local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- deitado com a arma (f: 0 em pé .. 1 deitado; k: 0..1 no meio da recarga). Mirando: arma reta para a frente na
-- altura do rosto, a cabeça levantada atrás dela. Recarregando: o corpo vira de lado (apoia no ombro direito e
-- levanta o esquerdo), a arma vem para baixo do rosto deitada no eixo e com o cano um pouco para cima (o carregador
-- não bate no chão), a cabeça abaixa olhando a arma e a mão esquerda vai ao bolso do peito buscar o carregador
-- (quando a recarga em pé levaria a mão longe da arma) e volta encaixando junto com a arma.
local BOLSO_DEITADO = Vector3.new(-0.45, -0.3, -0.8) -- na barriga, lado esquerdo (espaço do tronco)
local function posarDeitado(char: Model, pose: any, bracoEsquerdo: CFrame?, bracoDireito: CFrame?, f: number, k: number, extraBracos: CFrame?)
	local raiz, pescoco, ombroD, ombroE = juntasDe(char)
	if not raiz or not pescoco or not ombroD or not ombroE then return end
	local bD = bracoDireito or pose.bracoDireito
	local bE = bracoEsquerdo or pose.bracoEsquerdo
	local rad = math.rad
	local corpo = PosesArma.troncoDeitado(rad(28) * k + math.sin(os.clock() * 2) * rad(1))
	local tronco = pose.tronco:Lerp(corpo, f)
	local puxa = Vector3.new(rad(8) * k, rad(10) * k, -rad(40) * k) * f
	-- quanto a mão esquerda (em pé) se afasta do lugar de apoio: longe = foi buscar carregador/cartucho
	local longe = (PosesArma.pontaEsquerda(pose, bE) - pose.maoEsquerda).Magnitude
	local peso = suave((longe - 0.55) / 0.5) * k * f
	local relD, relE = PosesArma.deitar(pose, bD, bE, tronco, puxa, corpo * BOLSO_DEITADO, peso)
	local h = 1 + Config.CABECA_STUDS / 2
	local cab = PosesArma.cabecaDeitado(1.35 - 0.5 * k, rad(6) * k, rad(12) * k, h)
	raiz.Transform = PosesArma.transform(raiz, tronco)
	pescoco.Transform = PosesArma.transform(pescoco, PosesArma.cabeca(pose, h):Lerp(cab, f))
	local b = extraBracos or CFrame.identity
	ombroD.Transform = PosesArma.transform(ombroD, b * relD)
	ombroE.Transform = PosesArma.transform(ombroE, b * relE)
end

-- ===================== sensação: coice no corpo, balanço, atraso no giro e arma baixa correndo =====================
-- Tudo em cima da pose (não muda onde o servidor acha que a arma está: só o desenho).
local corridaF: { [Model]: number } = {} -- 0 mirando .. 1 arma baixa de corrida
local jogadorL = Players.LocalPlayer
-- giro rígido dos dois braços em volta da linha dos ombros (y = 0,5 no tronco), + levanta o cano; recua: para trás
local function bracosJuntos(pitch: number, recua: number): CFrame
	return CFrame.new(0, 0.5, recua) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, -0.5, 0)
end
-- só o coice (deitado)
local function extrasCoice(L: any, escala: number): CFrame
	return bracosJuntos(math.clamp(L.braco.x, -0.1, 0.45) * escala, math.clamp(L.recua.x, -0.05, 0.2) * escala)
end
-- em pé: devolve (extraTronco, extraBracos). `ocupado`: saque, golpe ou arremesso mexendo nos braços
local function extrasEmPe(t: Tool, e: Estado, char: Model, hum: Humanoid, pose: any, ocupado: boolean, agora: number, dt: number): (CFrame?, CFrame?)
	local L = Locomocao.de(char)
	if not L then return nil, nil end
	local movendo = hum.MoveDirection.Magnitude > 0.1 or L.vel.Magnitude > 4 -- (de outros jogadores o MoveDirection não vem)
	local eu = char == jogadorL.Character
	local mirando = eu and CameraOmbro.estaMirando()
	local ultTiro = if eu then math.max(e.tiro, Locomocao.tiroLocal) else e.tiro
	local quer = char:GetAttribute("Correndo") == true and movendo and not ocupado and not mirando
		and agora - ultTiro > Config.ARMA_CORRIDA_TIRO and t:GetAttribute("Recarregando") ~= true
	local c = corridaF[char] or 0
	c = if quer then math.min(1, c + dt / Config.ARMA_CORRIDA_SOBE) else math.max(0, c - dt / Config.ARMA_CORRIDA_VOLTA)
	corridaF[char] = c
	local k = suave(c)
	-- balanço da arma com o passo (2 batidas por passada no levantar, 1 no giro) e respiração parado
	local anda = math.clamp(L.vel.Magnitude / Config.ANDAR_VEL, 0, 1.5)
	local amp = Config.ARMA_BALANCO * anda * (1 + 0.8 * k) * (if mirando then 0.3 else 1)
	local balP = math.sin(L.fase * 2) * amp + math.sin(agora * 1.7) * 0.006 * (if mirando then 0.4 else 1)
	local balY = math.sin(L.fase) * amp * 0.8
	-- atraso do tronco ao virar (peso), coice (molas) e, correndo, desfaz parte da torção de tiro
	local atraso = math.clamp(-L.giro * Config.ARMA_ATRASO_GIRO, -0.15, 0.15) * (if mirando then 0.4 else 1)
	local yaw = atraso + balY + math.clamp(L.torce.x, -0.08, 0.08) + pose.giro * Config.ARMA_CORRIDA_DESTORCE * k
	local pitchT = math.clamp(L.tronco.x, -0.04, 0.15)
	local exT = CFrame.Angles(0, yaw, 0) * CFrame.new(0, -1, 0) * CFrame.Angles(pitchT, 0, 0) * CFrame.new(0, 1, 0) -- tronco joga para trás em volta do quadril
	local pitchB = math.clamp(L.braco.x, -0.1, 0.45) + balP - Config.ARMA_CORRIDA_BAIXA * k
	return exT, bracosJuntos(pitchB, math.clamp(L.recua.x, -0.05, 0.2))
end
-- parado com a arma na mão: pés afastados, um à frente do outro, joelhos soltos (e fincados: o tronco gira nos golpes sem arrastar
-- as pernas). Andando ou no ar, as pernas voltam para a animação do Roblox.
local baseF: { [Model]: number } = {} -- 0 andando .. 1 parado
local JUNTAS_PERNA = { "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local function quantoBase(char: Model, hum: Humanoid, dt: number): number
	local L = Locomocao.de(char)
	local parado = L and L.vel.Magnitude < 1.5 and hum.MoveDirection.Magnitude < 0.1 and L.agacha < 0.05
		and hum.FloorMaterial ~= Enum.Material.Air and hum.Health >= Config.VIDA_MANCANDO
	local f = baseF[char] or 0
	f = if parado then math.min(1, f + dt / 0.22) else math.max(0, f - dt / 0.12)
	baseF[char] = f
	return suave(f)
end
local function firmar(char: Model, pose: any, extraTronco: CFrame, k: number)
	if k <= 0 then return end
	local antes: { [string]: CFrame } = {}
	for _, n in JUNTAS_PERNA do
		local j = Corpo.real(char, n)
		if not j then return end
		antes[n] = j.Transform
	end
	local solaD, solaE = MovimentoArma.solas(pose)
	local tronco = extraTronco * pose.tronco
	Corpo.pisar(char, "Right", tronco, solaD)
	Corpo.pisar(char, "Left", tronco, solaE)
	if k < 1 then
		for _, n in JUNTAS_PERNA do
			local j = Corpo.real(char, n)
			if j then j.Transform = antes[n]:Lerp(j.Transform, k) end
		end
	end
end
-- o que a animação do Roblox não mexe ficaria parado na pose: ao largar a arma, volta tudo ao normal
local function soltar(char: Model) Corpo.soltar(char) end

local function junta(t: Tool, parte: string, nome: string): Motor6D?
	local p = t:FindFirstChild(parte)
	local j = p and p:FindFirstChild(nome)
	return if j and j:IsA("Motor6D") then j else nil
end


-- ===================== escopeta =====================
-- modelinho que anda na mão esquerda (carregador rápido, cartucho): cada peça guarda o lugar dela em "Rel"
local function pecaNaMao(m: Model, tam: Vector3, cf: CFrame, cor: Color3, mat: Enum.Material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = tam
	p.Color = cor
	p.Material = mat
	p:SetAttribute("Rel", cf)
	p.Parent = m
end
local function moverRapido(m: Model, cf: CFrame)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then p.CFrame = cf * (p:GetAttribute("Rel") :: CFrame) end
	end
end
local function largarRapido(e: Estado)
	if e.rapido then
		e.rapido:Destroy()
		e.rapido = nil
	end
end
-- devolve (braço esquerdo, braço direito): bombeando, a mão esquerda vai junto com a bomba; recarregando, a arma deita e a esquerda
-- busca um cartucho por vez no cinto e empurra na janela de baixo
-- o corpo de quem recarrega em pé. Sentado (moto, viatura) a mão não faz a pose: a peça fica na arma em vez de flutuar
local function raizEmPe(char: Model?): Instance?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or (hum and hum.Sit) then return nil end
	return char:FindFirstChild("HumanoidRootPart")
end
local function animarEscopeta(t: Tool, e: Estado, char: Model?, dt: number, agora: number): (CFrame?, CFrame?)
	local jC, jB = junta(t, "Corpo", "JCorpo"), junta(t, "Bomba", "JBomba")
	if not jC or not jB then return nil, nil end
	local pose = PosesArma.escopeta
	local mun = t:GetAttribute("Municao") :: number? or 0
	if mun > e.ultMun then e.cartucho = agora end -- entrou um cartucho na recarga
	e.ultMun = mun
	local s = agora - e.tiro
	-- bomba: vai para trás de 0.3s a 0.45s e volta até 0.6s
	local b = if s < 0.3 then 0 elseif s < 0.45 then (s - 0.3) / 0.15 elseif s < 0.6 then 1 - (s - 0.45) / 0.15 else 0
	if s >= 0.42 and not e.ejetou then
		e.ejetou = true
		ejetar(t, false)
	end
	local curso = EscopetaModelo.CURSO_BOMBA * TAM.escopeta.Z * suave(b)
	jB.Transform = CFrame.new(0, 0, curso)
	-- tranco a cada cartucho e a cada bombada
	local recarregando = t:GetAttribute("Recarregando") == true
	local c = agora - e.cartucho
	local tr = if c < 0.12 then math.sin(c / 0.12 * math.pi) else 0
	jC.Transform = CFrame.new(0, 0.04 * tr, -0.05 * tr) * CFrame.Angles(0.03 * tr - 0.05 * b, 0, 0)

	e.inclina = if recarregando then math.min(1, e.inclina + dt / 0.2) else math.max(0, e.inclina - dt / 0.25)
	if e.inclina <= 0 then
		largarRapido(e)
		return if b > 0 then PosesArma.bracoEsquerdoPara(pose, pose.maoEsquerda + Vector3.new(0, 0, curso)) else nil, nil
	end
	local deitado = if char then AnimCorpo.deitado(char) else 0
	local arma = CFrame.new(pose.maoDireita):Lerp(MovimentoArma.quadroEscopeta(e.inclina), 1 - deitado) -- deitado a arma não desce
	-- desde o último cartucho (ou o começo da recarga)
	local inicio = agora - (workspace:GetServerTimeNow() - ((t:GetAttribute("RecargaInicio") :: number?) or -99))
	local u = math.clamp((agora - math.max(e.cartucho, inicio)) / Config.ESCOPETA_RECARGA, 0, 1)
	local alvo, comCartucho = MovimentoArma.cartucho(arma, u)
	local bracoE = PosesArma.bracoEsquerdoPara(pose, pose.maoEsquerda:Lerp(alvo, suave(e.inclina)))
	local raiz = raizEmPe(char)
	if recarregando and comCartucho and raiz and raiz:IsA("BasePart") then
		local m = e.rapido
		if not m then
			local novo = Instance.new("Model")
			novo.Name = "Cartucho"
			pecaNaMao(novo, Vector3.new(0.17, 0.17, 0.3), CFrame.new(0, 0, -0.06), rgb(176, 40, 32), Enum.Material.SmoothPlastic)
			pecaNaMao(novo, Vector3.new(0.19, 0.19, 0.1), CFrame.new(0, 0, 0.14), rgb(214, 170, 60), Enum.Material.Metal)
			novo.Parent = workspace
			e.rapido = novo
			m = novo
		end
		local mao = PosesArma.pontaEsquerda(pose, bracoE)
		moverRapido(m :: Model, raiz.CFrame * CFrame.new(mao) * arma.Rotation * CFrame.new(0, 0.12, 0))
	else
		largarRapido(e)
	end
	return bracoE, MovimentoArma.bracoComArma(pose, arma)
end

-- ===================== pistolas (Glock e 1911) =====================
local mD: Vector3 = PosesArma.pistola.maoDireita
local CINTO_P = Vector3.new(-1.15, -1.0, -0.35)
type CfgPistola = {
	esc: Vector3, pega: Vector3, centro: Vector3, curso: number, pose: any, recarga: number,
	caminho: { { t: number, p: Vector3 } },
	puxar: { number }?, -- {início, fim} do puxão do ferrolho (Glock)
	soltar: number, -- quando o ferrolho travado aberto volta para a frente
	fimInclina: number, cao: boolean,
}
local function cfgPistola(esc: Vector3, modelo: any, recarga: number, caminho: { { t: number, p: Vector3 } }, puxar: { number }?, soltar: number, cao: boolean): CfgPistola
	local quadro = GIRO * CFrame.new(-modelo.PEGA * esc)
	return {
		esc = esc, pega = modelo.PEGA, centro = (quadro * CFrame.new(modelo.CENTRO_CARREGADOR * esc)).Position,
		curso = modelo.CURSO_FERROLHO * esc.Z, pose = PosesArma.pistola, recarga = recarga, caminho = caminho,
		puxar = puxar, soltar = soltar, fimInclina = recarga - 0.2, cao = cao,
	}
end
local PISTOLAS: { [string]: CfgPistola } = {
	-- Glock: solta a arma, carregador no cinto, encaixa e PUXA o ferrolho
	pistola = cfgPistola(TAM.pistola, PistolaModelo, Config.PISTOLA_RECARGA, {
		{ t = 0, p = PosesArma.pistola.maoEsquerda },
		{ t = 0.2, p = PosesArma.pistola.maoEsquerda + Vector3.new(-0.1, -0.25, 0.15) }, -- solta a arma
		{ t = 0.55, p = CINTO_P }, -- carregador novo no cinto
		{ t = 0.65, p = CINTO_P },
		{ t = 1.05, p = mD + Vector3.new(0, -0.62, 0.05) }, -- embaixo do cabo
		{ t = 1.2, p = mD + Vector3.new(0, -0.32, 0.05) }, -- empurra para dentro
		{ t = 1.3, p = mD + Vector3.new(0, 0.88, -0.15) }, -- mão em cima do ferrolho
		{ t = 1.45, p = mD + Vector3.new(0, 0.88, 0.2) }, -- puxa para trás
		{ t = 1.55, p = mD + Vector3.new(0, 0.88, 0.2) },
		{ t = 1.8, p = PosesArma.pistola.maoEsquerda },
	}, { 1.3, 1.45 }, 1.55, false),
	-- 1911: depois de encaixar, o dedão aperta o RETÉM do ferrolho (lado esquerdo) e ele fecha sozinho
	pistola40 = cfgPistola(TAM.pistola40, Pistola1911Modelo, Config.P40_RECARGA, {
		{ t = 0, p = PosesArma.pistola.maoEsquerda },
		{ t = 0.2, p = PosesArma.pistola.maoEsquerda + Vector3.new(-0.1, -0.25, 0.15) },
		{ t = 0.5, p = CINTO_P },
		{ t = 0.6, p = CINTO_P },
		{ t = 0.98, p = mD + Vector3.new(0, -0.62, 0.05) },
		{ t = 1.12, p = mD + Vector3.new(0, -0.32, 0.05) }, -- encaixa
		{ t = 1.28, p = mD + Vector3.new(-0.25, 0.38, -0.3) }, -- dedão no retém do ferrolho
		{ t = 1.4, p = mD + Vector3.new(-0.23, 0.3, -0.3) }, -- aperta
		{ t = 1.7, p = PosesArma.pistola.maoEsquerda },
	}, nil, 1.38, true),
	-- caseira: como a Glock, mas mais lenta (carregador reaproveitado emperra: um tranco a mais antes de entrar)
	sucata = cfgPistola(TAM.sucata, PistolaSucataModelo, Config.SUCATA_RECARGA, {
		{ t = 0, p = PosesArma.pistola.maoEsquerda },
		{ t = 0.25, p = PosesArma.pistola.maoEsquerda + Vector3.new(-0.1, -0.25, 0.15) },
		{ t = 0.65, p = CINTO_P },
		{ t = 0.75, p = CINTO_P },
		{ t = 1.15, p = mD + Vector3.new(0, -0.62, 0.05) },
		{ t = 1.3, p = mD + Vector3.new(0, -0.38, 0.05) }, -- emperra
		{ t = 1.4, p = mD + Vector3.new(0, -0.48, 0.05) },
		{ t = 1.5, p = mD + Vector3.new(0, -0.29, 0.05) }, -- bate e entra
		{ t = 1.62, p = mD + Vector3.new(0, 0.88, -0.15) },
		{ t = 1.78, p = mD + Vector3.new(0, 0.88, 0.2) }, -- puxa o ferrolho
		{ t = 1.86, p = mD + Vector3.new(0, 0.88, 0.2) },
		{ t = 2.1, p = PosesArma.pistola.maoEsquerda },
	}, { 1.62, 1.78 }, 1.86, false),
}
local function noCaminho(cam: { { t: number, p: Vector3 } }, tr: number): Vector3
	for i = 2, #cam do
		local a, b = cam[i - 1], cam[i]
		if tr <= b.t then
			local k = if b.t > a.t then suave((tr - a.t) / (b.t - a.t)) else 1
			return a.p:Lerp(b.p, k)
		end
	end
	return cam[#cam].p
end

local function pecasCarregador(t: Tool, e: Estado): { BasePart }
	if e.pecasMag then return e.pecasMag end
	local lista: { BasePart } = {}
	local visual = t:FindFirstChild("Visual")
	if visual then
		for _, p in visual:GetChildren() do
			if p:IsA("BasePart") and p:GetAttribute("Grupo") == "carregador" then table.insert(lista, p) end
		end
	end
	e.pecasMag = lista
	return lista
end

-- devolve o CFrame do braço esquerdo (Torso -> Left Arm) quando a recarga está mexendo nele
local function animarPistola(t: Tool, e: Estado, char: Model?, agora: number, cfg: CfgPistola): CFrame?
	local jC, jF, jM = junta(t, "Corpo", "JCorpo"), junta(t, "Ferrolho", "JFerrolho"), junta(t, "Carregador", "JCarregador")
	local jK = if cfg.cao then junta(t, "Cao", "JCao") else nil
	local corpo = t:FindFirstChild("Corpo")
	if not jC or not jF or not jM or not corpo or not corpo:IsA("BasePart") then return nil end
	local mun = t:GetAttribute("Municao") :: number? or 0

	-- tiro: ferrolho recua e volta rápido; coice curto; na 1911 o cão cai e o ferrolho reengatilha
	local s = agora - e.tiro
	local b = if s < 0.03 then s / 0.03 elseif s < 0.1 then 1 - (s - 0.03) / 0.07 else 0
	local r = if s < 0.025 then s / 0.025 elseif s < 0.18 then 1 - (s - 0.025) / 0.155 else 0
	local cao = if s < 0.015 then -0.6 * (1 - s / 0.015) elseif s < 0.05 then -0.6 * ((s - 0.015) / 0.035) else -0.6
	if s >= 0.03 and not e.ejetou then
		e.ejetou = true
		ejetar(t, true)
	end
	if mun <= 0 and s >= 0.1 then b = 1 end -- sem munição: ferrolho travado aberto

	-- recarga (tempo sincronizado com o servidor)
	local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
	local tr = workspace:GetServerTimeNow() - inicio
	local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= cfg.recarga
	if inicio ~= e.recarga then -- começou uma recarga nova
		e.recarga = inicio
		e.pecasMag = nil -- o carregador pode ter mudado (acessório)
		e.caiu = false
		e.vazia = mun <= 0
	end
	local pecas = pecasCarregador(t, e)
	local bracoE: CFrame? = nil
	local magT = CFrame.identity
	local esconder = false
	local inclina = 0
	if recarregando then
		inclina = suave(tr / 0.2) * (1 - suave((tr - cfg.fimInclina) / 0.2))
		-- ferrolho: travado aberto até soltar (se estava vazia); a Glock ainda é puxada no fim
		if e.vazia and tr < cfg.soltar then b = 1 end
		local px = cfg.puxar
		if px then
			if tr >= px[1] and tr < px[2] then b = math.max(b, (tr - px[1]) / (px[2] - px[1])) elseif tr >= px[2] and tr < cfg.soltar then b = 1 end
		end
		if tr >= 0.2 and not e.caiu then -- carregador velho cai
			e.caiu = true
			soltarCarregador(t, pecas)
		end
		esconder = tr >= 0.2 and tr < 0.55
		bracoE = PosesArma.bracoEsquerdoPara(cfg.pose, noCaminho(cfg.caminho, tr))
		-- carregador novo na mão esquerda até encaixar
		local fimMao, encaixe = cfg.caminho[5].t, cfg.caminho[6].t
		local raiz = raizEmPe(char)
		if tr >= 0.55 and tr < encaixe and raiz and raiz:IsA("BasePart") then
			local mao = raiz.CFrame * PosesArma.pontaEsquerda(cfg.pose, bracoE)
			local naMao = corpo.CFrame:Inverse() * (CFrame.new(mao) * corpo.CFrame.Rotation * CFrame.new(-cfg.centro))
			magT = if tr < fimMao then naMao else naMao:Lerp(CFrame.identity, suave((tr - fimMao) / (encaixe - fimMao)))
		end
	end
	for _, p in pecas do ocultar(p, if esconder then 1 else 0) end

	jC.Transform = CFrame.Angles(0.06 * r + 0.25 * inclina, 0, 0.5 * inclina)
	jF.Transform = CFrame.new(0, 0, cfg.curso * b)
	jM.Transform = magT
	if jK then jK.Transform = CFrame.Angles(cao, 0, 0) end
	return bracoE
end

-- ===================== revólver =====================
local escR = TAM.revolver
local GUINDASTE = RevolverModelo.GUINDASTE * escR
local POSE_R = PosesArma.revolver
local mR: Vector3 = POSE_R.maoDireita
local CINTO = Vector3.new(-1.15, -1.0, -0.35)
-- caminho da mão esquerda (espaço da HumanoidRootPart): abre o tambor, empurra o extrator, busca o carregador rápido, fecha
local CAMINHO_R: { { t: number, p: Vector3 } } = {
	{ t = 0, p = POSE_R.maoEsquerda },
	{ t = 0.25, p = mR + Vector3.new(-0.38, 0.32, -0.38) }, -- dedão no tambor
	{ t = 0.5, p = mR + Vector3.new(-0.58, 0.19, -0.38) }, -- tambor aberto
	{ t = 0.6, p = mR + Vector3.new(-0.51, 0.51, -0.26) }, -- empurra o extrator
	{ t = 0.75, p = mR + Vector3.new(-0.51, 0.51, -0.26) },
	{ t = 1.0, p = CINTO }, -- carregador rápido no cinto
	{ t = 1.15, p = CINTO },
	{ t = 1.55, p = mR + Vector3.new(-0.7, 0.13, 0.06) }, -- atrás do tambor aberto
	{ t = 1.75, p = mR + Vector3.new(-0.64, 0.15, -0.06) }, -- encaixa as balas
	{ t = 1.95, p = mR + Vector3.new(-0.38, 0.32, -0.38) }, -- fecha o tambor
	{ t = 2.25, p = POSE_R.maoEsquerda },
	{ t = 2.6, p = POSE_R.maoEsquerda },
}
local function noCaminhoR(tr: number): Vector3
	for i = 2, #CAMINHO_R do
		local a, b = CAMINHO_R[i - 1], CAMINHO_R[i]
		if tr <= b.t then
			local k = if b.t > a.t then suave((tr - a.t) / (b.t - a.t)) else 1
			return a.p:Lerp(b.p, k)
		end
	end
	return POSE_R.maoEsquerda
end
-- sobe e desce suave entre a..b e c..d
local function janela(x: number, a: number, b: number, c: number, d: number): number
	return suave((x - a) / (b - a)) * (1 - suave((x - c) / (d - c)))
end

-- carregador rápido: anel escuro com 6 balas, segue a mão esquerda
local function criarRapido(): Model
	local m = Instance.new("Model")
	m.Name = "CarregadorRapido"
	local function peca(tam: Vector3, cf: CFrame, cor: Color3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = tam
		p.Color = cor
		p.Material = Enum.Material.Metal
		p:SetAttribute("Rel", cf)
		p.Parent = m
	end
	peca(Vector3.new(0.3, 0.3, 0.12), CFrame.new(0, 0, 0.1), rgb(30, 30, 34)) -- botão
	for i = 0, 5 do
		local a = i * math.pi / 3
		local r = RevolverModelo.RAIO_CAMARAS * TAM.revolver.X
		peca(Vector3.new(0.06, 0.06, 0.16), CFrame.new(math.cos(a) * r, math.sin(a) * r, -0.06), rgb(201, 162, 58))
	end
	m.Parent = workspace
	return m
end
-- 6 cápsulas vazias caem de trás do tambor
local function ejetarCapsulas(tambor: BasePart)
	for i = 0, 5 do
		local a = i * math.pi / 3
		local r = RevolverModelo.RAIO_CAMARAS * TAM.revolver.X
		local c = Instance.new("Part")
		c.Size = Vector3.new(0.07, 0.07, 0.15)
		c.CFrame = tambor.CFrame * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.new(0, 0, (RevolverModelo.TRAS_TAMBOR.Z - RevolverModelo.EIXO_TAMBOR.Z) * TAM.revolver.Z) -- atrás (o +Z do pivô é a frente)
		c.Color = rgb(214, 170, 60)
		c.Material = Enum.Material.Metal
		c.CanQuery = false
		c.CanTouch = false
		c.Parent = workspace
		c.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 3, -2 - math.random() * 2, (math.random() - 0.5) * 3)
		c.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), 0)
		Debris:AddItem(c, 5)
	end
end

local function pecasGrupo(t: Tool, grupo: string): { BasePart }
	local lista: { BasePart } = {}
	local visual = t:FindFirstChild("Visual")
	if visual then
		for _, p in visual:GetChildren() do
			if p:IsA("BasePart") and p:GetAttribute("Grupo") == grupo then table.insert(lista, p) end
		end
	end
	return lista
end

local function animarRevolver(t: Tool, e: Estado, char: Model?, agora: number): CFrame?
	local jC, jT, jK = junta(t, "Corpo", "JCorpo"), junta(t, "Tambor", "JTambor"), junta(t, "Cao", "JCao")
	local corpo, tambor = t:FindFirstChild("Corpo"), t:FindFirstChild("Tambor")
	if not jC or not jT or not jK or not corpo or not corpo:IsA("BasePart") or not tambor or not tambor:IsA("BasePart") then return nil end

	-- tiro (ação dupla): cão cai na hora, depois engatilha de novo enquanto o tambor gira 60°
	local s = agora - e.tiro
	local r = if s < 0.03 then s / 0.03 elseif s < 0.25 then 1 - (s - 0.03) / 0.22 else 0
	local cao = if s < 0.04 then 0 else -0.6 * suave((s - 0.15) / 0.25) -- 0 = abaixado, -0.6 = engatilhado
	local alvoGiro = e.disparos * math.pi / 3
	local girando = if s < 0.15 then 0 else suave((s - 0.15) / 0.25)
	e.giro = (alvoGiro - math.pi / 3) + math.pi / 3 * girando
	if e.disparos == 0 then e.giro = 0 end

	-- recarga sincronizada com o servidor
	local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
	local tr = workspace:GetServerTimeNow() - inicio
	local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.REVOLVER_RECARGA
	if inicio ~= e.recarga then
		e.recarga = inicio
		e.caiu = false
	end
	local bracoE: CFrame? = nil
	local aberto, inclina, ponta, giroExtra = 0, 0, 0, 0
	local esconderBalas = false
	if recarregando then
		inclina = janela(tr, 0, 0.25, 2.15, 2.5)
		aberto = janela(tr, 0.25, 0.5, 1.8, 2.0)
		ponta = janela(tr, 0.45, 0.6, 0.75, 0.9) * 0.95 - janela(tr, 0.9, 1.1, 1.75, 1.95) * 0.35 -- cano para cima ao ejetar, para baixo ao carregar
		giroExtra = suave((tr - 1.95) / 0.3) * math.pi * 2 / 3 -- fecha girando
		cao = -0.6 * (1 - janela(tr, 0.05, 0.2, 2.2, 2.45)) -- desengatilha para abrir
		esconderBalas = tr >= 0.62 and tr < 1.72
		if tr >= 0.62 and not e.caiu then
			e.caiu = true
			ejetarCapsulas(tambor)
		end
		bracoE = PosesArma.bracoEsquerdoPara(POSE_R, noCaminhoR(tr))
		-- carregador rápido na mão de 1.0s até encaixar
		local raiz = raizEmPe(char)
		if tr >= 1.0 and tr < 1.75 and raiz and raiz:IsA("BasePart") then
			if not e.rapido then e.rapido = criarRapido() end
			local mao = raiz.CFrame * PosesArma.pontaEsquerda(POSE_R, bracoE)
			local naMao = CFrame.new(mao) * tambor.CFrame.Rotation
			local atras = tambor.CFrame * CFrame.new(0, 0, (RevolverModelo.TRAS_TAMBOR.Z - RevolverModelo.EIXO_TAMBOR.Z - 1.2) * TAM.revolver.Z)
			local cf = if tr < 1.55 then naMao else naMao:Lerp(atras, suave((tr - 1.55) / 0.2))
			moverRapido(e.rapido :: Model, cf)
		elseif e.rapido then
			e.rapido:Destroy()
			e.rapido = nil
		end
	elseif e.rapido then
		e.rapido:Destroy()
		e.rapido = nil
	end
	for _, p in pecasGrupo(t, "balas") do ocultar(p, if esconderBalas then 1 else 0) end

	jC.Transform = CFrame.Angles(0.08 * r + 0.2 * inclina + ponta, 0, -0.55 * inclina)
	-- tambor: abre girando no guindaste (para a esquerda) e gira no próprio eixo
	jT.Transform = CFrame.new(GUINDASTE) * CFrame.Angles(0, 0, -1.45 * aberto) * CFrame.new(-GUINDASTE) * CFrame.Angles(0, 0, e.giro + giroExtra)
	jK.Transform = CFrame.Angles(cao, 0, 0)
	return bracoE
end

-- ===================== fuzil =====================
local escF = TAM.fuzil
local quadroF = GIRO * CFrame.new(-FuzilModelo.PEGA * escF)
local CENTRO_MAG_F = (quadroF * CFrame.new(FuzilModelo.CENTRO_CARREGADOR * escF)).Position
local CURSO_F = FuzilModelo.CURSO_FERROLHO * TAM.fuzil.Z
local POSE_F = PosesArma.fuzil
local mF: Vector3 = POSE_F.maoDireita
local CINTO_F = Vector3.new(-0.75, -1, -0.55) -- cinto, com o tronco virado de lado
local NO_CARREGADOR = mF + Vector3.new(0, -0.22, -0.4)
local NA_ALAVANCA = mF + Vector3.new(0.26, 0.77, -0.7)
-- mão esquerda: puxa o carregador e solta, busca outro no cinto, encaixa e puxa a alavanca de manejo
local CAMINHO_F: { { t: number, p: Vector3 } } = {
	{ t = 0, p = POSE_F.maoEsquerda },
	{ t = 0.25, p = NO_CARREGADOR },
	{ t = 0.45, p = NO_CARREGADOR + Vector3.new(0, -0.35, 0.1) },
	{ t = 0.8, p = CINTO_F },
	{ t = 0.95, p = CINTO_F },
	{ t = 1.35, p = NO_CARREGADOR + Vector3.new(0, -0.3, 0.05) },
	{ t = 1.5, p = NO_CARREGADOR },
	{ t = 1.7, p = NA_ALAVANCA },
	{ t = 1.85, p = NA_ALAVANCA + Vector3.new(0, 0, 0.4) },
	{ t = 1.95, p = NA_ALAVANCA + Vector3.new(0, 0, 0.4) },
	{ t = 2.2, p = POSE_F.maoEsquerda },
}
local function percorrer(cam: { { t: number, p: Vector3 } }, tr: number): Vector3
	for i = 2, #cam do
		local a, b = cam[i - 1], cam[i]
		if tr <= b.t then
			local k = if b.t > a.t then suave((tr - a.t) / (b.t - a.t)) else 1
			return a.p:Lerp(b.p, k)
		end
	end
	return cam[#cam].p
end

local function animarFuzil(t: Tool, e: Estado, char: Model?, agora: number): CFrame?
	local jC, jF, jM = junta(t, "Corpo", "JCorpo"), junta(t, "Ferrolho", "JFerrolho"), junta(t, "Carregador", "JCarregador")
	local corpo = t:FindFirstChild("Corpo")
	if not jC or not jF or not jM or not corpo or not corpo:IsA("BasePart") then return nil end

	-- cada tiro: alavanca bate para trás, coice curto, cápsula para a direita
	local s = agora - e.tiro
	local b = if s < 0.02 then s / 0.02 elseif s < 0.07 then 1 - (s - 0.02) / 0.05 else 0
	local r = if s < 0.02 then s / 0.02 elseif s < 0.1 then 1 - (s - 0.02) / 0.08 else 0
	if s >= 0.02 and not e.ejetou then
		e.ejetou = true
		ejetar(t, true)
	end

	local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
	local tr = workspace:GetServerTimeNow() - inicio
	local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.FUZIL_RECARGA
	if inicio ~= e.recarga then
		e.recarga = inicio
		e.pecasMag = nil -- o carregador pode ter mudado (acessório)
		e.caiu = false
	end
	local pecas = pecasCarregador(t, e)
	local bracoE: CFrame? = nil
	local magT = CFrame.identity
	local esconder, inclina = false, 0
	if recarregando then
		inclina = janela(tr, 0, 0.2, 2.0, 2.2)
		if tr >= 1.7 and tr < 1.85 then b = (tr - 1.7) / 0.15 elseif tr >= 1.85 and tr < 1.95 then b = 1 end
		bracoE = PosesArma.bracoEsquerdoPara(POSE_F, percorrer(CAMINHO_F, tr))
		local raiz = raizEmPe(char)
		local naMao: CFrame? = nil
		if raiz and raiz:IsA("BasePart") then
			local mao = raiz.CFrame * PosesArma.pontaEsquerda(POSE_F, bracoE)
			naMao = corpo.CFrame:Inverse() * (CFrame.new(mao) * corpo.CFrame.Rotation * CFrame.new(-CENTRO_MAG_F))
		end
		if naMao and tr >= 0.25 and tr < 0.45 then
			magT = CFrame.identity:Lerp(naMao, suave((tr - 0.25) / 0.05)) -- puxa o carregador velho
		elseif tr >= 0.45 and not e.caiu then
			e.caiu = true
			soltarCarregador(t, pecas) -- e solta no chão
		end
		esconder = tr >= 0.45 and tr < 0.95
		if naMao and tr >= 0.95 and tr < 1.5 then
			magT = if tr < 1.35 then naMao else naMao:Lerp(CFrame.identity, suave((tr - 1.35) / 0.15)) -- novo, encaixando
		end
	end
	for _, p in pecas do ocultar(p, if esconder then 1 else 0) end

	jC.Transform = CFrame.new(0, 0, 0.02 * r) * CFrame.Angles(0.02 * r + 0.1 * inclina, 0, 0.4 * inclina)
	jF.Transform = CFrame.new(0, 0, CURSO_F * b)
	jM.Transform = magT
	return bracoE
end

-- ===================== metralhadora giratória =====================
local POSE_GI = PosesArma.giratoria
local ESC_G = TAM.giratoria
local QUADRO_G = GIRO * CFrame.new(-GiratoriaModelo.PEGA * ESC_G)
local function noCorpo(px: Vector3): Vector3 return (QUADRO_G * CFrame.new(px * ESC_G)).Position end -- pixel do modelo -> espaço do Corpo
local FUNDO_CAIXA_G = noCorpo(GiratoriaModelo.FUNDO_CAIXA)
-- na recarga a arma desce e deita de lado (a caixa e a tampa ficam para cima, à vista); a mão direita vai junto
local ARMA_RECARGA = CFrame.new(0.95, -0.7, -0.1) * CFrame.Angles(0.1, 0, math.rad(-45)) * CFrame.new(0, -0.22, 0) -- o Corpo, no espaço da HumanoidRootPart
local MAO_NA_ARMA = (POSE_GI.tronco * POSE_GI.bracoDireito):Inverse() * CFrame.new(POSE_GI.maoDireita) -- braço direito -> Corpo (na pose de tiro)
local NA_CAIXA = (ARMA_RECARGA * CFrame.new(FUNDO_CAIXA_G)).Position -- mão por baixo da caixa
local NA_TAMPA = (ARMA_RECARGA * CFrame.new(noCorpo(Vector3.new(4.5, 2.5, -4.5)))).Position -- mão por cima da tampa da fita
local CINTO_G = Vector3.new(-0.7, -0.95, -0.9)
-- recarga: abre a tampa, puxa a fita velha, solta a caixa, pega outra no cinto, encaixa, passa a fita, fecha a tampa
-- com um tapa e dá um giro de teste nos canos
local CAMINHO_G = {
	{ t = 0, p = POSE_GI.maoEsquerda },
	{ t = 0.45, p = NA_TAMPA },
	{ t = 0.75, p = NA_TAMPA + Vector3.new(0, 0.35, 0.1) },
	{ t = 0.9, p = NA_TAMPA + Vector3.new(0, -0.05, 0) },
	{ t = 1.15, p = NA_TAMPA + Vector3.new(-0.35, 0.25, 0) },
	{ t = 1.4, p = NA_CAIXA },
	{ t = 1.55, p = NA_CAIXA + Vector3.new(0, -0.3, 0) },
	{ t = 2.0, p = CINTO_G },
	{ t = 2.2, p = CINTO_G },
	{ t = 2.75, p = NA_CAIXA + Vector3.new(0, -0.3, 0) },
	{ t = 2.95, p = NA_CAIXA },
	{ t = 3.2, p = NA_TAMPA + Vector3.new(-0.35, 0.2, 0) },
	{ t = 3.45, p = NA_TAMPA + Vector3.new(0, -0.05, 0) },
	{ t = 3.65, p = NA_TAMPA + Vector3.new(0, 0.55, 0.1) },
	{ t = 3.75, p = NA_TAMPA },
	{ t = 3.9, p = NA_TAMPA },
	{ t = Config.GIRATORIA_RECARGA, p = POSE_GI.maoEsquerda },
}
-- som de cada etapa: abre a tampa, caixa sai, caixa entra, tampa fecha
local SONS_G = {
	{ t = 0.55, nome = "recarga_fuzil" }, { t = 1.5, nome = "carregador" }, { t = 2.95, nome = "carregador" }, { t = 3.75, nome = "recarga_fuzil_fim" },
}
local BRASA_1, BRASA_2 = Color3.fromRGB(13, 13, 14), Color3.fromRGB(255, 96, 28)
local function tranco(tr: number, em: number): number -- batida curta (0..1..0) no momento `em`
	return math.max(0, 1 - math.abs(tr - em) / 0.1)
end
local function pararMotor(e: Estado)
	if e.motorSom then
		e.motorSom:Destroy()
		e.motorSom = nil
	end
	e.embalo = 0
end
local function animarGiratoria(t: Tool, e: Estado, char: Model?, agora: number, dt: number): (CFrame?, CFrame?)
	local jC, jK, jX, jF = junta(t, "Corpo", "JCorpo"), junta(t, "Canos", "JCanos"), junta(t, "Caixa", "JCaixa"), junta(t, "Fita", "JFita")
	local jT = junta(t, "Tampa", "JTampa")
	local corpo = t:FindFirstChild("Corpo")
	if not jC or not jK or not jX or not jF or not jT or not corpo or not corpo:IsA("BasePart") then return nil, nil end

	-- canos: embalam enquanto segura o gatilho e param devagar depois de soltar; o som do motor sobe junto
	local gira = t:GetAttribute("Girando") == true or t:GetAttribute("GirandoLocal") == true
	e.embalo = if gira then math.min(1, e.embalo + dt / Config.GIRATORIA_GIRO) else math.max(0, e.embalo - dt / Config.GIRATORIA_PARA)
	e.giro = (e.giro + 26 * e.embalo * e.embalo * dt) % (2 * math.pi)
	if e.embalo > 0 then
		if not e.motorSom then e.motorSom = Audio.loop("motor_giratoria", corpo) end
		if e.motorSom then Audio.ajustar(e.motorSom, e.embalo, 0.5 + 0.5 * e.embalo) end
	elseif e.motorSom then
		pararMotor(e)
	end

	-- cada tiro: tranco curto (um para cada lado), a fita anda um cartucho e sai uma cápsula (um tiro sim, um não)
	local s = agora - e.tiro
	local r = if s < 0.02 then s / 0.02 elseif s < 0.09 then 1 - (s - 0.02) / 0.07 else 0
	local lado = if e.disparos % 2 == 0 then 1 else -1
	if s >= 0.02 and not e.ejetou then
		e.ejetou = true
		if e.disparos % 2 == 0 then ejetar(t, true) end
	end
	-- pontas dos canos: ficam em brasa atirando sem parar e esfriam depois
	if e.disparos ~= e.contados then
		e.calor = math.min(1, e.calor + (e.disparos - e.contados) / 80)
		e.contados = e.disparos
	else
		e.calor = math.max(0, e.calor - dt * 0.14)
	end
	local brasa = suave((e.calor - 0.3) / 0.7)
	if brasa > 0 or e.brasa then
		e.brasa = brasa > 0
		if not e.pontas then e.pontas = pecasGrupo(t, "pontas") end
		for _, p in e.pontas :: { BasePart } do
			p.Color = BRASA_1:Lerp(BRASA_2, brasa)
			p.Material = if brasa > 0 then Enum.Material.Neon else Enum.Material.Metal
		end
	end

	local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
	local tr = workspace:GetServerTimeNow() - inicio
	local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.GIRATORIA_RECARGA
	if inicio ~= e.recarga then
		e.recarga = inicio
		e.caiu = false
		e.etapa = 0
	end
	if not e.pecasMag then e.pecasMag = pecasGrupo(t, "caixa") end
	if not e.pecasFita then e.pecasFita = pecasGrupo(t, "fita") end
	local pecas = e.pecasMag :: { BasePart }
	local bracoE: CFrame? = nil
	local bracoD: CFrame? = nil
	local desceT = CFrame.identity
	local caixaT = CFrame.identity
	-- fita: um passo por tiro para dentro da carcaça (+X do Corpo); no fim do passo volta e parece contínua
	local anda = GiratoriaModelo.PASSO_FITA * TAM.giratoria.X
	local fitaX = if s < Config.GIRATORIA_CADENCIA then anda * s / Config.GIRATORIA_CADENCIA else 0
	local semCaixa, semFita = false, (t:GetAttribute("Municao") :: number? or 0) <= 0
	local tampa, bate = 0, 0
	if recarregando then
		-- a arma vai para a posição de recarga: o braço direito acompanha e o Corpo compensa o giro do braço
		-- (deitado a arma não desce: bateria no chão; quem vira de lado é o corpo)
		local k = janela(tr, 0, 0.45, 3.85, 4.4)
		local naPose = CFrame.new(POSE_GI.maoDireita)
		local parada = ARMA_RECARGA:Lerp(naPose, if char then AnimCorpo.deitado(char) else 0)
		local alvo = naPose:Lerp(parada, k)
		local bD = MovimentoArma.bracoComArma(POSE_GI, alvo)
		bracoD = bD
		desceT = (POSE_GI.tronco * bD * MAO_NA_ARMA):Inverse() * alvo
		tampa = if tr < 3.65 then suave((tr - 0.5) / 0.25) else 1 - math.clamp((tr - 3.65) / 0.1, 0, 1) -- abre macio, fecha no tapa
		bate = tranco(tr, 1.5) + tranco(tr, 2.95) + 1.3 * tranco(tr, 3.77)
		-- fita velha puxada para fora; a nova vem da caixa até a entrada
		if tr < 1.15 then
			fitaX = -0.3 * suave((tr - 0.9) / 0.25)
		else
			fitaX = -0.3 * (1 - suave((tr - 3.2) / 0.25))
			semFita = tr < 3.2
		end
		local alvoE = percorrer(CAMINHO_G, tr)
		bracoE = PosesArma.bracoEsquerdoPara(POSE_GI, alvoE:Lerp(parada * ARMA_RECARGA:Inverse() * alvoE, k))
		while SONS_G[e.etapa + 1] and tr >= SONS_G[e.etapa + 1].t do
			e.etapa += 1
			if tr - SONS_G[e.etapa].t < 0.3 then som(SONS_G[e.etapa].nome, nil, corpo) end -- quem chegou no meio não ouve o que passou
		end
		if tr >= 1.55 and not e.caiu then
			e.caiu = true
			if tr < 2 then soltarCarregador(t, pecas) end -- a caixa vazia cai no chão
		end
		semCaixa = tr >= 1.55 and tr < 2.2
		local raiz = raizEmPe(char)
		if tr >= 2.2 and tr < 2.95 and raiz and raiz:IsA("BasePart") then -- caixa nova na mão esquerda, encaixando no fim
			local mao = raiz.CFrame * PosesArma.pontaEsquerda(POSE_GI, bracoE :: CFrame)
			local naMao = corpo.CFrame:Inverse() * (CFrame.new(mao) * corpo.CFrame.Rotation * CFrame.new(-FUNDO_CAIXA_G))
			caixaT = naMao:Lerp(CFrame.identity, suave((tr - 2.7) / 0.25))
		end
		-- giro de teste antes de voltar a atirar
		if tr > 3.9 then e.giro = (e.giro + 14 * janela(tr, 3.9, 4.1, 4.2, 4.5) * dt) % (2 * math.pi) end
	end
	for _, p in pecas do ocultar(p, if semCaixa then 1 else 0) end
	for _, p in e.pecasFita :: { BasePart } do ocultar(p, if semFita then 1 else 0) end

	-- motor girando faz a arma tremer de leve
	local treme = e.embalo * 0.008
	jC.Transform = desceT * CFrame.new((math.random() - 0.5) * treme, (math.random() - 0.5) * treme - 0.05 * bate, 0.07 * r)
		* CFrame.Angles(0.035 * r - 0.03 * bate, 0.012 * r * lado, 0.015 * r * lado)
	jK.Transform = CFrame.Angles(0, 0, e.giro)
	jX.Transform = caixaT
	jF.Transform = CFrame.new(fitaX, 0, 0)
	jT.Transform = CFrame.Angles(0, 0, 1.9 * tampa)
	return bracoE, bracoD
end

-- ===================== faca =====================
local escK = TAM.faca
local PONTA_K = (GIRO * CFrame.new(-FacaModelo.PEGA * escK) * CFrame.new(FacaModelo.PONTA * escK)).Position
-- rastro da lâmina: cubinhos claros na ponta que somem rápido
local function rastro(pos: Vector3)
	local p = efeito(Vector3.one * 0.12, CFrame.new(pos), rgb(235, 235, 230))
	p.Transparency = 0.3
	sumir(p, 0.16, { Size = Vector3.one * 0.04 })
end

-- ===================== machado (duas mãos) =====================
local escM = TAM.machado
local PONTA_M = (GIRO * CFrame.new(-MachadoModelo.PEGA * escM) * CFrame.new(MachadoModelo.PONTA * escM)).Position
local PONTA_MELEE: { [string]: Vector3 } = { faca = PONTA_K, machado = PONTA_M }

-- golpe corpo a corpo (os caminhos estão em Shared/MovimentoArma): devolve (braço direito, braço esquerdo, tronco) ou nil
local function animarMelee(t: Tool, e: Estado, tipo: string, agora: number): (CFrame?, CFrame?, CFrame?)
	local s = agora - e.golpe
	local bracoD, bracoE, tronco = MovimentoArma.golpe(tipo, e.combo, s)
	local fim = MovimentoArma.fimGolpe(tipo, e.combo)
	if bracoD and s > fim * 0.25 and s < fim * 0.7 then -- rastro na ponta enquanto corta
		local corpo = t:FindFirstChild("Corpo")
		if corpo and corpo:IsA("BasePart") then rastro((corpo.CFrame * CFrame.new(PONTA_MELEE[tipo])).Position) end
	end
	return bracoD, bracoE, tronco
end

-- golpe: começo da animação (pontos = nil) ou acerto (pontos = onde o sangue espirra)
local function aoGolpe(_atacante: Player, tool: Tool?, combo: number, pontos: { Vector3 }?)
	if typeof(pontos) == "table" then
		for _, ponto in pontos do
			if typeof(ponto) ~= "Vector3" then continue end
			for _ = 1, 6 do
				local c = efeito(Vector3.one * (0.1 + math.random() * 0.12), CFrame.new(ponto), rgb(140 + math.random(0, 30), 22, 18))
				sumir(c, 0.5, { CFrame = CFrame.new(ponto + Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5) * 1.8) })
			end
		end
		return
	end
	if tool and tool:IsA("Tool") and typeof(combo) == "number" then
		local e = estadoDe(tool)
		e.golpe = os.clock()
		e.pino, e.colher = false, false
		e.combo = math.clamp(math.floor(combo), 1, 3) -- o caminho de cada arma cai no primeiro se não existir
	end
end

-- ===================== granada =====================
local POSE_G = PosesArma.granada
local SOLTA = Config.GRANADA_SOLTA
local FIM_G = 1.05
-- mão direita: segura no peito, arma o braço para trás da cabeça, joga por cima e acompanha
local ARREMESSO_D: { { t: number, p: Vector3 } } = {
	{ t = 0, p = POSE_G.maoDireita }, { t = 0.15, p = POSE_G.maoDireita }, { t = 0.32, p = Vector3.new(1.15, 1.75, 0.85) },
	{ t = 0.42, p = Vector3.new(1.15, 1.8, 0.9) }, { t = SOLTA, p = GranadaModelo.SOLTURA }, { t = 0.62, p = Vector3.new(-0.1, -0.2, -1.2) },
	{ t = FIM_G, p = POSE_G.maoDireita },
}
-- mão esquerda: arranca o pino para o lado, aponta para o alvo e desce no arremesso
local ARREMESSO_E: { { t: number, p: Vector3 } } = {
	{ t = 0, p = POSE_G.maoEsquerda }, { t = 0.07, p = POSE_G.maoEsquerda }, { t = 0.17, p = Vector3.new(-0.75, 0.35, -1.05) },
	{ t = 0.35, p = Vector3.new(-0.4, 0.8, -1.5) }, { t = SOLTA, p = Vector3.new(-0.45, 0.7, -1.45) },
	{ t = 0.62, p = Vector3.new(-1, -0.4, -0.5) }, { t = FIM_G, p = POSE_G.maoEsquerda },
}

-- cópia física de peças da ferramenta (argola que cai, colher que voa)
local function soltarCopia(pecas: { BasePart }, vel: Vector3, giro: Vector3)
	if #pecas == 0 then return end
	local m = Instance.new("Model")
	m.Name = "PecaGranada"
	local primeira: BasePart? = nil
	for _, p in pecas do
		local c = p:Clone()
		for _, f in c:GetChildren() do f:Destroy() end
		c.CFrame = p.CFrame
		c.Anchored = false
		c.Massless = false
		c.CanCollide = primeira == nil
		c.LocalTransparencyModifier = 0
		c.Parent = m
		if primeira then
			local w = Instance.new("WeldConstraint")
			w.Part0 = primeira
			w.Part1 = c
			w.Parent = c
		else
			primeira = c
		end
	end
	m.Parent = workspace
	if primeira then
		primeira.AssemblyLinearVelocity = vel
		primeira.AssemblyAngularVelocity = giro
	end
	Debris:AddItem(m, 8)
end

-- As armas daqui em diante ficam cada uma no seu bloco (do ... end): o Luau só aceita 200 locais por função.
type Animar = (t: Tool, e: Estado, char: Model?, agora: number, dt: number) -> (CFrame?, CFrame?)
local ESC_D = TAM.dupla

-- ===================== escopeta de cano duplo =====================
local animarDupla: Animar
do
	local POSE_D = PosesArma.dupla
	local QUADRO_D = GIRO * CFrame.new(-DuplaModelo.PEGA * ESC_D) -- pixels do modelo -> espaço do Corpo
	local CANOS_C0 = QUADRO_D * CFrame.new(DuplaModelo.DOBRADICA * ESC_D) -- pivô dos canos
	local ABERTO = 0.62 -- rad que os canos descem
	-- na recarga a arma desce para o quadril, com a boca um pouco para cima e a culatra virada para quem olha
	local ARMA_ABERTA = CFrame.new(0.7, -0.24, -0.36) * CFrame.Angles(0.25, 0, -0.35) * CFrame.new(0, -0.345, 0)
	local MAO_NA_ARMA_D = (POSE_D.tronco * POSE_D.bracoDireito):Inverse() * CFrame.new(POSE_D.maoDireita)
	-- ponto dos canos (pixels) no espaço da HumanoidRootPart, com a arma na posição de recarga e os canos abertos `a`
	local function nosCanos(px: Vector3, a: number): Vector3
		return (ARMA_ABERTA * CANOS_C0 * CFrame.Angles(ABERTO * a, 0, 0) * CFrame.new((px - DuplaModelo.DOBRADICA) * ESC_D)).Position
	end
	local NA_CULATRA = nosCanos(Vector3.new(0, 1.9, -1.4), 1)
	local CINTO_D = Vector3.new(-0.7, -0.95, -0.95)
	-- abre empurrando a telha, joga as cápsulas fora, pega dois cartuchos no cinto, põe nas câmaras e fecha
	local CAMINHO_D = {
		{ t = 0, p = POSE_D.maoEsquerda },
		{ t = 0.2, p = nosCanos(DuplaModelo.TELHA, 0) },
		{ t = 0.4, p = nosCanos(DuplaModelo.TELHA, 1) },
		{ t = 0.55, p = nosCanos(DuplaModelo.TELHA, 1) },
		{ t = 0.85, p = CINTO_D },
		{ t = 0.95, p = CINTO_D },
		{ t = 1.3, p = NA_CULATRA },
		{ t = 1.5, p = nosCanos(Vector3.new(0, 1.9, 0), 1) },
		{ t = 1.6, p = nosCanos(Vector3.new(0, 1.9, 0), 1) },
		{ t = 1.82, p = nosCanos(DuplaModelo.TELHA, 1) },
		{ t = 1.95, p = nosCanos(DuplaModelo.TELHA, 0) },
		{ t = Config.DUPLA_RECARGA, p = POSE_D.maoEsquerda },
	}
	local SONS_D = { { t = 0.22, nome = "carregador" }, { t = 1.36, nome = "cartucho_escopeta" }, { t = 1.48, nome = "cartucho_escopeta" }, { t = 1.93, nome = "bomba_escopeta" } }
	function animarDupla(t: Tool, e: Estado, char: Model?, agora: number): (CFrame?, CFrame?)
		local jC, jK = junta(t, "Corpo", "JCorpo"), junta(t, "Canos", "JCanos")
		local jD, jE = junta(t, "CartD", "JCartD"), junta(t, "CartE", "JCartE")
		local jcD, jcE = junta(t, "CaoD", "JCaoD"), junta(t, "CaoE", "JCaoE")
		local corpo = t:FindFirstChild("Corpo")
		if not jC or not jK or not jD or not jE or not jcD or not jcE or not corpo or not corpo:IsA("BasePart") then return nil, nil end

		-- a munição caiu: ficou cápsula vazia no cano que atirou (2 -> 1: direito; 1 -> 0: esquerdo)
		local mun = t:GetAttribute("Municao") :: number? or 0
		if mun < e.ultMun then
			if e.ultMun >= 2 and mun < 2 then e.capD = true end
			if mun < 1 then e.capE = true end
		end
		e.ultMun = mun

		-- tiro: coice forte, sobe e torce para o lado do cano que atirou, volta devagar
		local s = agora - e.tiro
		local r = if s < 0.035 then s / 0.035 elseif s < 0.38 then (1 - (s - 0.035) / 0.345) ^ 2 else 0
		local lado = if mun >= 1 then -1 else 1

		local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
		local tr = workspace:GetServerTimeNow() - inicio
		local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.DUPLA_RECARGA
		if inicio ~= e.recarga then
			e.recarga = inicio
			e.caiu = false
			e.etapa = 0
		end
		if not e.pecasMag then e.pecasMag = pecasGrupo(t, "cart_d") end
		if not e.pecasFita then e.pecasFita = pecasGrupo(t, "cart_e") end
		local pD, pE = e.pecasMag :: { BasePart }, e.pecasFita :: { BasePart }

		local bracoE: CFrame? = nil
		local bracoD: CFrame? = nil
		local desceT = CFrame.identity
		local abre, bate = 0, 0
		-- cartucho à mostra: bala boa ou cápsula vazia na câmara
		local temD, temE = mun >= 2 or e.capD, mun >= 1 or e.capE
		local armadoD, armadoE = mun >= 2, mun >= 1 -- cães
		local tD, tE = CFrame.identity, CFrame.identity
		if recarregando then
			local k = janela(tr, 0, 0.25, 1.98, 2.35)
			local naPose = CFrame.new(POSE_D.maoDireita)
			local parada = ARMA_ABERTA:Lerp(naPose, if char then AnimCorpo.deitado(char) else 0) -- deitado a arma não desce
			local alvo = naPose:Lerp(parada, k)
			local bD = MovimentoArma.bracoComArma(POSE_D, alvo)
			bracoD = bD
			desceT = (POSE_D.tronco * bD * MAO_NA_ARMA_D):Inverse() * alvo
			abre = if tr < 1.82 then suave((tr - 0.2) / 0.2) else 1 - math.clamp((tr - 1.82) / 0.13, 0, 1) -- fecha de uma vez
			bate = 0.7 * tranco(tr, 0.4) + 1.2 * tranco(tr, 1.96)
			local mao = percorrer(CAMINHO_D, tr)
			local alvoE = mao:Lerp(parada * ARMA_ABERTA:Inverse() * mao, k)
			bracoE = PosesArma.bracoEsquerdoPara(POSE_D, alvoE)
			while SONS_D[e.etapa + 1] and tr >= SONS_D[e.etapa + 1].t do
				e.etapa += 1
				if tr - SONS_D[e.etapa].t < 0.3 then som(SONS_D[e.etapa].nome, nil, corpo) end
			end
			-- as cápsulas vazias pulam para trás e para cima (a bala boa, se sobrou uma, fica)
			if tr >= 0.4 and not e.caiu then
				e.caiu = true
				if tr < 0.8 then
					local cf = corpo.CFrame
					for _, c in { { tem = e.capD, p = pD, l = 1 }, { tem = e.capE, p = pE, l = 0.4 } } do
						if c.tem then
							soltarCopia(c.p, -cf.LookVector * 5 + cf.UpVector * (11 + math.random() * 3) + cf.RightVector * (c.l * 4), Vector3.new(math.random(10, 20), math.random(-6, 6), 0))
						end
					end
					fumacaPixel((cf * CANOS_C0).Position, 5, 0.1, 1.2) -- fumaça presa nas câmaras
				end
				e.capD, e.capE = false, false
				temD, temE = mun >= 2, mun >= 1
			end
			-- cartuchos novos: na mão esquerda, até a câmara, e deslizam para dentro (o direito primeiro)
			local fica = mun + (t:GetAttribute("RecargaQtd") :: number? or 2)
			local raiz = raizEmPe(char)
			local giro = CFrame.Angles(ABERTO * abre, 0, 0)
			local function novo(j: Motor6D, x: number, atraso: number): CFrame
				local fora = giro * CFrame.new(0, 0, -DuplaModelo.CURSO_CARTUCHO * ESC_D.Z)
				if tr >= 1.3 + atraso then return fora:Lerp(giro, suave((tr - 1.3 - atraso) / 0.15)) end
				if not raiz or not raiz:IsA("BasePart") then return fora end
				local ponta = (raiz.CFrame * CFrame.new(PosesArma.pontaEsquerda(POSE_D, bracoE :: CFrame))).Position
				-- o meio do cartucho (com um lado para cada um) vai para a ponta da mão, alinhado com os canos
				local meio = (Vector3.new(x, DuplaModelo.CARTUCHO.Y, DuplaModelo.CARTUCHO.Z) - DuplaModelo.DOBRADICA) * ESC_D
				local eixo = corpo.CFrame * j.C0 * giro
				local la = CFrame.new(ponta + eixo.RightVector * (x * ESC_D.X)) * eixo.Rotation * CFrame.new(-meio)
				return ((corpo.CFrame * j.C0):Inverse() * la):Lerp(fora, suave((tr - 1.1) / 0.2))
			end
			if tr >= 0.4 then
				if mun < 2 then
					temD = fica >= 2 and tr >= 0.95
					tD = novo(jD, -DuplaModelo.LADO_CANO, 0)
				end
				if mun < 1 then
					temE = fica >= 1 and tr >= 0.95
					tE = novo(jE, DuplaModelo.LADO_CANO, 0.12)
				end
			end
			if tr >= 0.4 then armadoD, armadoE = true, true end -- abrir arma os cães
		end
		local gira = CFrame.Angles(ABERTO * abre, 0, 0)
		jK.Transform = gira
		jD.Transform = if tD == CFrame.identity then gira else tD
		jE.Transform = if tE == CFrame.identity then gira else tE
		jcD.Transform = CFrame.Angles(if armadoD then -0.7 else 0, 0, 0)
		jcE.Transform = CFrame.Angles(if armadoE then -0.7 else 0, 0, 0)
		for _, p in pD do ocultar(p, if temD then 0 else 1) end
		for _, p in pE do ocultar(p, if temE then 0 else 1) end
		jC.Transform = desceT * CFrame.new(0, -0.05 * bate, 0.04 * r) * CFrame.Angles(0.05 * r - 0.06 * bate, 0, 0.1 * r * lado)
		return bracoE, bracoD
	end
end

-- ===================== sniper de ferrolho =====================
local animarSniper: Animar
do
	local POSE_S = PosesArma.sniper
	local QUADRO_S = GIRO * CFrame.new(-SniperModelo.PEGA * TAM.sniper)
	local FERR_C0 = QUADRO_S * CFrame.new(SniperModelo.FERROLHO * TAM.sniper)
	local BOLA_S = (SniperModelo.BOLA - SniperModelo.FERROLHO) * TAM.sniper
	local CENTRO_MAG_S = (QUADRO_S * CFrame.new(SniperModelo.CENTRO_CARREGADOR * TAM.sniper)).Position
	local ARMA_NO_ROSTO = CFrame.new(0.2, 0.343, -0.85) -- a ocular fica na altura do olho
	local MAO_NA_ARMA_S = (POSE_S.tronco * POSE_S.bracoDireito):Inverse() * CFrame.new(POSE_S.maoDireita)
	local NO_PENTE = POSE_S.maoDireita + CENTRO_MAG_S + Vector3.new(0, -0.3, 0)
	local CINTO_S = Vector3.new(-0.7, -0.95, -0.95)
	-- troca do carregador com a mão esquerda; depois a direita puxa o ferrolho (FERROLHO_RECARGA)
	local CAMINHO_S = {
		{ t = 0, p = POSE_S.maoEsquerda },
		{ t = 0.3, p = NO_PENTE },
		{ t = 0.55, p = NO_PENTE + Vector3.new(0, -0.45, 0.05) },
		{ t = 0.95, p = CINTO_S },
		{ t = 1.1, p = CINTO_S },
		{ t = 1.5, p = NO_PENTE + Vector3.new(0, -0.35, 0.05) },
		{ t = 1.7, p = NO_PENTE },
		{ t = 1.8, p = NO_PENTE + Vector3.new(0, -0.08, 0) },
		{ t = 2.1, p = POSE_S.maoEsquerda },
		{ t = Config.SNIPER_RECARGA, p = POSE_S.maoEsquerda },
	}
	local FERROLHO_RECARGA = 1.95 -- s em que a mão direita começa o ferrolho na recarga
	local FERROLHO_TIRO = 0.28 -- depois do tiro
	local SONS_S = { { t = 0.3, nome = "recarga_fuzil" }, { t = 1.68, nome = "carregador" }, { t = 2.2, nome = "carregador" }, { t = 2.48, nome = "recarga_fuzil_fim" } }
	local SONS_FERR = { { t = 0.5, nome = "carregador" }, { t = 0.8, nome = "recarga_fuzil_fim" } }
	-- ciclo do ferrolho (0,85 s): `x` desde o começo -> giro da alavanca (0..1), recuo (0..1), mão direita nela (0..1)
	local function cicloFerrolho(x: number): (number, number, number)
		if x <= 0 or x >= 0.85 then return 0, 0, 0 end
		return janela(x, 0.14, 0.24, 0.52, 0.62), janela(x, 0.24, 0.36, 0.4, 0.52), janela(x, 0, 0.13, 0.64, 0.84)
	end
	function animarSniper(t: Tool, e: Estado, char: Model?, agora: number, dt: number): (CFrame?, CFrame?)
		local jC, jF, jM = junta(t, "Corpo", "JCorpo"), junta(t, "Ferrolho", "JFerrolho"), junta(t, "Carregador", "JCarregador")
		local corpo = t:FindFirstChild("Corpo")
		if not jC or not jF or not jM or not corpo or not corpo:IsA("BasePart") then return nil, nil end

		local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
		local tr = workspace:GetServerTimeNow() - inicio
		local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.SNIPER_RECARGA
		if inicio ~= e.recarga then
			e.recarga = inicio
			e.pecasMag = nil -- o carregador pode ter mudado (acessório)
			e.caiu = false
			e.etapa = 0
		end

		-- mirando: a arma sobe ao rosto (quem joga não espera a rede)
		local eu = char ~= nil and char == jogadorL.Character
		local quer = not recarregando and (if eu then CameraOmbro.estaMirando() else t:GetAttribute("Mirando") == true)
		e.mira = if quer then math.min(1, e.mira + dt / Config.SNIPER_MIRA_TEMPO) else math.max(0, e.mira - dt / 0.22)
		local kMira = suave(e.mira)

		-- tiro: coice seco; depois a mão direita solta o punho e puxa o ferrolho, que joga a cápsula fora
		local s = agora - e.tiro
		if s < 0.1 and not e.ejetou then e.etapaTiro = 0 end
		local r = if s < 0.03 then s / 0.03 elseif s < 0.42 then (1 - (s - 0.03) / 0.39) ^ 2 else 0
		local gira, recua, naBola = cicloFerrolho(if recarregando then tr - FERROLHO_RECARGA else s - FERROLHO_TIRO)
		if not e.ejetou and s >= FERROLHO_TIRO + 0.34 then
			e.ejetou = true
			ejetar(t, true)
		end
		while SONS_FERR[e.etapaTiro + 1] and s >= SONS_FERR[e.etapaTiro + 1].t do
			e.etapaTiro += 1
			if s - SONS_FERR[e.etapaTiro].t < 0.3 and not recarregando then som(SONS_FERR[e.etapaTiro].nome, nil, corpo) end
		end

		-- onde a arma fica: pose normal, no rosto (deitado não sobe: já está na altura) ou inclinada na recarga
		local naPose = CFrame.new(POSE_S.maoDireita)
		local deitado = if char then AnimCorpo.deitado(char) else 0
		local alvo = naPose:Lerp(ARMA_NO_ROSTO, kMira * (1 - deitado))
		-- puxando o ferrolho a arma balança: levanta a boca um pouco e deita para a esquerda
		alvo *= CFrame.Angles(0.05 * naBola, 0, 0.1 * naBola + 0.08 * recua)

		local ferrT = CFrame.new(0, 0, -SniperModelo.CURSO_FERROLHO * TAM.sniper.Z * recua) * CFrame.Angles(0, 0, -1.1 * gira)
		local esconder = false
		local magT = CFrame.identity
		local leva = alvo * naPose:Inverse()
		local maoE = leva * POSE_S.maoEsquerda
		if recarregando then
			alvo *= CFrame.Angles(0.12 * janela(tr, 0, 0.25, 1.8, 2.05), 0, 0.3 * janela(tr, 0, 0.25, 1.8, 2.05))
			maoE = percorrer(CAMINHO_S, tr)
			while SONS_S[e.etapa + 1] and tr >= SONS_S[e.etapa + 1].t do
				e.etapa += 1
				if tr - SONS_S[e.etapa].t < 0.3 then som(SONS_S[e.etapa].nome, nil, corpo) end
			end
		end
		local movendo = kMira > 0 or naBola > 0 or recarregando
		local bracoE: CFrame? = if movendo then PosesArma.bracoEsquerdoPara(POSE_S, maoE) else nil
		if recarregando then
			local pecas = pecasCarregador(t, e)
			local raiz = raizEmPe(char)
			local naMao: CFrame? = nil
			if raiz and raiz:IsA("BasePart") then
				local mao = (raiz.CFrame * CFrame.new(PosesArma.pontaEsquerda(POSE_S, bracoE :: CFrame))).Position + corpo.CFrame.UpVector * 0.3
				naMao = corpo.CFrame:Inverse() * (CFrame.new(mao) * corpo.CFrame.Rotation * CFrame.new(-CENTRO_MAG_S))
			end
			if naMao and tr >= 0.3 and tr < 0.6 then
				magT = CFrame.identity:Lerp(naMao, suave((tr - 0.3) / 0.12))
			elseif tr >= 0.6 and not e.caiu then
				e.caiu = true
				if tr < 1 then soltarCarregador(t, pecas) end
			end
			esconder = tr >= 0.6 and tr < 1.1
			if naMao and tr >= 1.1 and tr < 1.7 then magT = naMao:Lerp(CFrame.identity, suave((tr - 1.5) / 0.2)) end
			alvo *= CFrame.new(0, 0.05 * tranco(tr, 1.72), 0)
		end
		for _, p in pecasCarregador(t, e) do ocultar(p, if esconder then 1 else 0) end

		-- mão direita: no punho ou na bola do ferrolho; o Corpo compensa para a arma não ir junto com o braço
		local compensa = CFrame.identity
		local bracoD: CFrame? = nil
		if movendo then
			local bola = (alvo * FERR_C0 * ferrT * CFrame.new(BOLA_S)).Position
			local bD = MovimentoArma.bracoComArma(POSE_S, alvo)
			if naBola > 0 then bD = bD:Lerp(PosesArma.bracoDireitoPara(POSE_S, bola), naBola) end
			bracoD = bD
			compensa = (POSE_S.tronco * bD * MAO_NA_ARMA_S):Inverse() * alvo
		end
		jC.Transform = compensa * CFrame.new(0, 0.07 * r, 0.4 * r) * CFrame.Angles((0.4 - 0.22 * kMira) * r, 0, -0.03 * r)
		jF.Transform = ferrT
		jM.Transform = magT
		return bracoE, bracoD
	end
end

-- ===================== bazuca =====================
local animarBazuca: Animar
do
	local POSE_B = PosesArma.bazuca
	local QUADRO_B = GIRO * CFrame.new(-BazucaModelo.PEGA * TAM.bazuca)
	local BASE_FOG = (QUADRO_B * CFrame.new(BazucaModelo.BASE_FOGUETE * TAM.bazuca)).Position -- no Corpo
	local FORA_FOG = CFrame.new(0, 0, -BazucaModelo.CURSO_FOGUETE * TAM.bazuca.Z) -- foguete ainda na frente da boca
	local MAO_NA_ARMA_B = (POSE_B.tronco * POSE_B.bracoDireito):Inverse() * CFrame.new(POSE_B.maoDireita)
	local MIRA_B = CFrame.new(1.02, 0.6, -0.86) -- mirando: tubo mais alto e mais perto do rosto
	local ARMA_RECARGA_B = CFrame.new(0.75, -0.25, -0.3) * CFrame.Angles(0.55, 0.15, 0) * CFrame.new(0, -0.26, 0) -- sai do ombro, boca para cima e perto
	local NA_BOCA = (ARMA_RECARGA_B * CFrame.new(BASE_FOG)).Position
	local NA_FRENTE = (ARMA_RECARGA_B * FORA_FOG * CFrame.new(BASE_FOG)).Position
	local CINTO_B = Vector3.new(-0.8, -0.9, -0.8)
	local CAMINHO_B = {
		{ t = 0, p = POSE_B.maoEsquerda },
		{ t = 0.75, p = CINTO_B },
		{ t = 1.0, p = CINTO_B },
		{ t = 1.65, p = NA_FRENTE },
		{ t = 1.8, p = NA_FRENTE },
		{ t = 2.15, p = NA_BOCA },
		{ t = 2.45, p = NA_BOCA },
		{ t = 3.1, p = POSE_B.maoEsquerda },
		{ t = Config.BAZUCA_RECARGA, p = POSE_B.maoEsquerda },
	}
	-- encosta na boca, entra até o fim, trava girando, arma o cão
	local SONS_B = { { t = 1.8, nome = "cartucho_escopeta" }, { t = 2.13, nome = "carregador" }, { t = 2.38, nome = "recarga_fuzil" }, { t = 2.95, nome = "recarga_fuzil_fim" } }
	function animarBazuca(t: Tool, e: Estado, char: Model?, agora: number, dt: number): (CFrame?, CFrame?)
		local jC, jF, jK = junta(t, "Corpo", "JCorpo"), junta(t, "Foguete", "JFoguete"), junta(t, "Cao", "JCao")
		local corpo = t:FindFirstChild("Corpo")
		if not jC or not jF or not jK or not corpo or not corpo:IsA("BasePart") then return nil, nil end
		local mun = t:GetAttribute("Municao") :: number? or 0

		local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
		local tr = workspace:GetServerTimeNow() - inicio
		local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.BAZUCA_RECARGA
		if inicio ~= e.recarga then
			e.recarga = inicio
			e.etapa = 0
		end
		local eu = char ~= nil and char == jogadorL.Character
		local quer = not recarregando and (if eu then CameraOmbro.estaMirando() else t:GetAttribute("Mirando") == true)
		e.mira = if quer then math.min(1, e.mira + dt / 0.25) else math.max(0, e.mira - dt / 0.2)

		-- lançamento: empurrão para trás e o tubo empina, com um tremor curto
		local s = agora - e.tiro
		local r = if s < 0.05 then s / 0.05 elseif s < 0.6 then (1 - (s - 0.05) / 0.55) ^ 2 else 0
		local treme = if s < 0.35 then math.sin(s * 90) * 0.02 * (1 - s / 0.35) else 0

		local naPose = CFrame.new(POSE_B.maoDireita)
		local deitado = if char then AnimCorpo.deitado(char) else 0
		local alvo = naPose:Lerp(MIRA_B, suave(e.mira) * (1 - deitado))
		local maoE = alvo * naPose:Inverse() * POSE_B.maoEsquerda
		local tem = mun >= 1
		local fogT = CFrame.identity
		local bracoE: CFrame? = nil
		if recarregando then
			local k = janela(tr, 0, 0.6, 2.65, 3.2)
			local parada = ARMA_RECARGA_B:Lerp(naPose, deitado) -- deitado o tubo não sai do ombro
			alvo = naPose:Lerp(parada, k)
			local caminho = percorrer(CAMINHO_B, tr)
			maoE = caminho:Lerp(parada * ARMA_RECARGA_B:Inverse() * caminho, k)
			alvo *= CFrame.new(0, 0.05 * tranco(tr, 2.15), 0.06 * tranco(tr, 2.15))
			while SONS_B[e.etapa + 1] and tr >= SONS_B[e.etapa + 1].t do
				e.etapa += 1
				if tr - SONS_B[e.etapa].t < 0.3 then som(SONS_B[e.etapa].nome, nil, corpo) end
			end
		end
		local movendo = recarregando or e.mira > 0
		if movendo then bracoE = PosesArma.bracoEsquerdoPara(POSE_B, maoE) end
		if recarregando then
			tem = tr >= 0.85 -- aparece na mão quando ela sai do cinto
			local gira = CFrame.new(0, BASE_FOG.Y, 0) * CFrame.Angles(0, 0, -0.8 * (1 - suave((tr - 2.2) / 0.2))) * CFrame.new(0, -BASE_FOG.Y, 0)
			local raiz = raizEmPe(char)
			local fora = FORA_FOG * gira
			if tr >= 1.8 then
				fogT = CFrame.identity:Lerp(FORA_FOG, 1 - suave((tr - 1.8) / 0.35)) * gira
			elseif raiz and raiz:IsA("BasePart") then
				local mao = (raiz.CFrame * CFrame.new(PosesArma.pontaEsquerda(POSE_B, bracoE :: CFrame))).Position
				-- na mão ele vem em pé e deita na direção do tubo
				local vira = CFrame.Angles(1.1 * (1 - suave((tr - 1.0) / 0.6)), 0, 0)
				local naMao = corpo.CFrame:Inverse() * (CFrame.new(mao) * corpo.CFrame.Rotation * vira * CFrame.new(-BASE_FOG))
				fogT = naMao:Lerp(fora, suave((tr - 1.45) / 0.3))
			end
		end
		if not e.pecasFita then e.pecasFita = pecasGrupo(t, "foguete") end
		for _, p in e.pecasFita :: { BasePart } do ocultar(p, if tem then 0 else 1) end

		local compensa = CFrame.identity
		local bracoD: CFrame? = nil
		if movendo then
			local bD = MovimentoArma.bracoComArma(POSE_B, alvo)
			bracoD = bD
			compensa = (POSE_B.tronco * bD * MAO_NA_ARMA_B):Inverse() * alvo
		end
		jC.Transform = compensa * CFrame.new(treme, 0.05 * r, 0.3 * r) * CFrame.Angles(0.16 * r + treme, 0, 0)
		jF.Transform = fogT
		local armado = if recarregando then suave((tr - 2.85) / 0.12) elseif mun >= 1 then 1 else 0
		jK.Transform = CFrame.Angles(0.7 * armado, 0, 0)
		return bracoE, bracoD
	end
end

-- ===================== lançador teleguiado =====================
local animarGuiada: Animar
do
	local POSE_T = PosesArma.teleguiada
	local QUADRO_T = GIRO * CFrame.new(-GuiadaModelo.PEGA * TAM.teleguiada)
	local FUNDO_T = (QUADRO_T * CFrame.new(GuiadaModelo.FUNDO_TUBO * TAM.teleguiada)).Position
	local MAO_NA_ARMA_T = (POSE_T.tronco * POSE_T.bracoDireito):Inverse() * CFrame.new(POSE_T.maoDireita)
	local MIRA_T = CFrame.new(1.02, 0.5, -0.82)
	local ARMA_RECARGA_T = CFrame.new(0.75, -0.18, -0.42) * CFrame.Angles(0.15, 0.2, -0.15) * CFrame.new(0, -0.32, 0) -- desce para a cintura
	local FORA_T = CFrame.new(-0.55, 0.45, 0.35) -- tubo novo um pouco acima e à esquerda do berço
	local NO_TUBO = (ARMA_RECARGA_T * CFrame.new(FUNDO_T)).Position
	local NO_TUBO_FORA = (ARMA_RECARGA_T * FORA_T * CFrame.new(FUNDO_T)).Position
	local ATRAS_T = Vector3.new(-1.3, 1, 0.9) -- por cima do ombro esquerdo
	local NO_VISOR = (ARMA_RECARGA_T * QUADRO_T * CFrame.new(Vector3.new(6, 7.4, 5) * TAM.teleguiada)).Position
	-- solta a trava, joga o tubo vazio fora, puxa outro das costas, encaixa com um tapa e liga o visor
	local CAMINHO_T = {
		{ t = 0, p = POSE_T.maoEsquerda },
		{ t = 0.45, p = NO_TUBO },
		{ t = 0.6, p = NO_TUBO },
		{ t = 0.75, p = NO_TUBO + Vector3.new(-0.4, 0.2, 0) },
		{ t = 1.2, p = ATRAS_T },
		{ t = 1.35, p = ATRAS_T },
		{ t = 2.0, p = NO_TUBO_FORA },
		{ t = 2.35, p = NO_TUBO },
		{ t = 2.5, p = NO_TUBO + Vector3.new(0, -0.2, 0) },
		{ t = 2.6, p = NO_TUBO },
		{ t = 2.95, p = NO_VISOR },
		{ t = 3.2, p = NO_VISOR },
		{ t = 3.75, p = POSE_T.maoEsquerda },
		{ t = Config.GUIADA_RECARGA, p = POSE_T.maoEsquerda },
	}
	local SONS_T = {
		{ t = 0.5, nome = "recarga_fuzil" }, { t = 2.32, nome = "carregador" }, { t = 2.6, nome = "recarga_fuzil_fim" },
		{ t = 3.0, nome = "bipe_visor" }, { t = 3.15, nome = "bipe_visor" }, { t = 3.3, nome = "bipe_visor" },
	}
	local LED_VERDE, LED_AMARELO, LED_VERMELHO, LED_APAGADO = rgb(80, 220, 110), rgb(240, 200, 70), rgb(255, 60, 40), rgb(35, 38, 36)
	function animarGuiada(t: Tool, e: Estado, char: Model?, agora: number, dt: number): (CFrame?, CFrame?)
		local jC, jT = junta(t, "Corpo", "JCorpo"), junta(t, "Tubo", "JTubo")
		local corpo = t:FindFirstChild("Corpo")
		if not jC or not jT or not corpo or not corpo:IsA("BasePart") then return nil, nil end
		local mun = t:GetAttribute("Municao") :: number? or 0

		local inicio = (t:GetAttribute("RecargaInicio") :: number?) or -99
		local tr = workspace:GetServerTimeNow() - inicio
		local recarregando = t:GetAttribute("Recarregando") == true and tr >= 0 and tr <= Config.GUIADA_RECARGA
		if inicio ~= e.recarga then
			e.recarga = inicio
			e.etapa = 0
			e.caiu = false
		end
		local eu = char ~= nil and char == jogadorL.Character
		local quer = not recarregando and (if eu then CameraOmbro.estaMirando() else t:GetAttribute("Mirando") == true)
		e.mira = if quer then math.min(1, e.mira + dt / 0.3) else math.max(0, e.mira - dt / 0.22)

		-- lançamento macio: um tranco só para trás e o tubo assenta
		local s = agora - e.tiro
		local r = if s < 0.06 then s / 0.06 elseif s < 0.5 then (1 - (s - 0.06) / 0.44) ^ 2 else 0

		local naPose = CFrame.new(POSE_T.maoDireita)
		local deitado = if char then AnimCorpo.deitado(char) else 0
		local alvo = naPose:Lerp(MIRA_T, suave(e.mira) * (1 - deitado))
		local maoE = alvo * naPose:Inverse() * POSE_T.maoEsquerda
		local movendo = recarregando or e.mira > 0
		if recarregando then
			local k = janela(tr, 0, 0.5, 3.3, 3.85)
			local parada = ARMA_RECARGA_T:Lerp(naPose, deitado)
			alvo = naPose:Lerp(parada, k)
			local caminho = percorrer(CAMINHO_T, tr)
			maoE = caminho:Lerp(parada * ARMA_RECARGA_T:Inverse() * caminho, k)
			alvo *= CFrame.new(0, -0.06 * tranco(tr, 2.35) + 0.08 * tranco(tr, 2.6), 0)
			while SONS_T[e.etapa + 1] and tr >= SONS_T[e.etapa + 1].t do
				e.etapa += 1
				if tr - SONS_T[e.etapa].t < 0.3 then som(SONS_T[e.etapa].nome, nil, corpo) end
			end
		end
		local bracoE: CFrame? = if movendo then PosesArma.bracoEsquerdoPara(POSE_T, maoE) else nil

		if not e.pecasMag then e.pecasMag = pecasGrupo(t, "tubo") end
		if not e.pecasFita then e.pecasFita = pecasGrupo(t, "tampa") end
		if not e.pontas then e.pontas = pecasGrupo(t, "led") end
		local temTubo, lacrado = true, mun >= 1
		local tuboT = CFrame.identity
		if recarregando then
			if tr >= 0.6 and tr < 0.75 then
				tuboT = CFrame.new(-0.5 * suave((tr - 0.6) / 0.15), 0.15, 0)
			elseif tr >= 0.75 and not e.caiu then
				e.caiu = true
				if tr < 1.2 then soltarCarregador(t, e.pecasMag :: { BasePart }) end -- o tubo vazio cai
			end
			temTubo = tr < 0.75 or tr >= 1.3
			lacrado = tr >= 1.3
			local raiz = raizEmPe(char)
			if tr >= 1.3 and tr < 2.35 and raiz and raiz:IsA("BasePart") then
				local mao = (raiz.CFrame * CFrame.new(PosesArma.pontaEsquerda(POSE_T, bracoE :: CFrame))).Position
				local vira = CFrame.Angles(0.9 * (1 - suave((tr - 1.35) / 0.6)), 0, 0) -- vem das costas em pé e deita
				local naMao = corpo.CFrame:Inverse() * (CFrame.new(mao) * corpo.CFrame.Rotation * vira * CFrame.new(-FUNDO_T))
				tuboT = if tr < 2.0 then naMao:Lerp(FORA_T, suave((tr - 1.7) / 0.3)) else FORA_T:Lerp(CFrame.identity, suave((tr - 2.0) / 0.35))
			end
		end
		for _, p in e.pecasMag :: { BasePart } do ocultar(p, if temTubo then 0 else 1) end
		for _, p in e.pecasFita :: { BasePart } do ocultar(p, if temTubo and lacrado then 0 else 1) end

		-- luzes do visor
		local cor = if recarregando then (if tr < 3 then LED_APAGADO elseif agora % 0.2 < 0.1 then LED_AMARELO else LED_VERDE)
			elseif mun < 1 then LED_VERMELHO else LED_VERDE
		if eu and mun >= 1 and Travamento.estado() > 0 then cor = if Travamento.estado() == 2 then LED_VERMELHO elseif agora % 0.3 < 0.15 then LED_AMARELO else LED_APAGADO end
		for _, p in e.pontas :: { BasePart } do
			if p.Color ~= cor then p.Color = cor end
		end

		local compensa = CFrame.identity
		local bracoD: CFrame? = nil
		if movendo then
			local bD = MovimentoArma.bracoComArma(POSE_T, alvo)
			bracoD = bD
			compensa = (POSE_T.tronco * bD * MAO_NA_ARMA_T):Inverse() * alvo
		end
		jC.Transform = compensa * CFrame.new(0, 0.03 * r, 0.22 * r) * CFrame.Angles(0.09 * r, 0, 0)
		jT.Transform = tuboT
		return bracoE, bracoD
	end
end

local function animarGranada(t: Tool, e: Estado, char: Model?, agora: number): (CFrame?, CFrame?)
	local s = agora - e.golpe
	local mun = t:GetAttribute("Municao") :: number? or 0
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local frente = if raiz and raiz:IsA("BasePart") then raiz.CFrame else CFrame.identity
	if s >= 0.15 and not e.pino then -- pino arrancado: a argola cai do lado esquerdo
		e.pino = true
		soltarCopia(pecasGrupo(t, "argola"), -frente.RightVector * 4 + Vector3.new(0, 3, 0), Vector3.new(math.random(-9, 9), math.random(-9, 9), 0))
	end
	if s >= SOLTA and not e.colher then -- a colher salta quando a granada sai da mão
		e.colher = true
		soltarCopia(pecasGrupo(t, "colher"), frente.RightVector * 6 + frente.LookVector * 4 + Vector3.new(0, 7, 0), Vector3.new(math.random(-25, 25), math.random(-25, 25), math.random(-25, 25)))
	end
	-- some da mão do arremesso até pegar a próxima (e fica vazia sem granada no bolso)
	local esconder = s >= SOLTA and (s < FIM_G or mun <= 0)
	local semPino = esconder or (s >= 0.15 and s < FIM_G)
	local visual = t:FindFirstChild("Visual")
	if visual then
		for _, p in visual:GetChildren() do
			if p:IsA("BasePart") then
				local oculto = if p:GetAttribute("Grupo") == "argola" then semPino else esconder
				ocultar(p, if oculto then 1 else 0)
			end
		end
	end
	if s < 0 or s > FIM_G then return nil, nil end
	return PosesArma.bracoDireitoPara(POSE_G, percorrer(ARREMESSO_D, s)), PosesArma.bracoEsquerdoPara(POSE_G, percorrer(ARREMESSO_E, s))
end

-- explosão em pixels: clarão, bola de fogo em cubos, anel de poeira, fumaça preta subindo, terra voando e marca no chão
local jogadorLocal = game:GetService("Players").LocalPlayer
local function tremer(forca: number)
	local t0 = os.clock()
	local nome = "TremorExplosao"
	RunService:UnbindFromRenderStep(nome)
	RunService:BindToRenderStep(nome, Enum.RenderPriority.Camera.Value + 2, function()
		local e = os.clock() - t0
		if e > 0.6 then
			RunService:UnbindFromRenderStep(nome)
			return
		end
		local f = forca * (1 - e / 0.6)
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * 0.05 * f, (math.random() - 0.5) * 0.05 * f, (math.random() - 0.5) * 0.03 * f)
	end)
end

local function aoExplosao(pos: Vector3, raio: number)
	if typeof(pos) ~= "Vector3" or typeof(raio) ~= "number" then return end
	raio = math.clamp(raio, 2, 40)
	-- chão embaixo (para a poeira e a marca)
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local granadas = workspace:FindFirstChild("Granadas")
	rp.FilterDescendantsInstances = if granadas then { granadas } else {}
	local chao = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -6, 0), rp)
	local base = if chao then chao.Position else pos
	-- clarão
	local flash = efeito(Vector3.one * 3, CFrame.new(pos + Vector3.new(0, 1, 0)), rgb(255, 245, 200), true)
	local luz = Instance.new("PointLight")
	luz.Color = rgb(255, 170, 80)
	luz.Brightness = 12
	luz.Range = raio * 3
	luz.Parent = flash
	sumir(flash, 0.25, { Size = Vector3.one * raio * 0.5 })
	-- bola de fogo
	for _ = 1, 28 do
		local tam = 0.6 + math.random() * 1.4
		local cor = ({ rgb(255, 230, 120), rgb(255, 160, 40), rgb(230, 80, 20), rgb(180, 40, 15) })[math.random(1, 4)]
		local c = efeito(Vector3.one * tam, CFrame.new(pos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), cor, true)
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.9 + 0.1, math.random() - 0.5).Unit
		sumir(c, 0.35 + math.random() * 0.35, { CFrame = c.CFrame + dir * raio * (0.15 + math.random() * 0.25), Size = Vector3.one * tam * 0.3 })
	end
	-- fumaça preta subindo
	for _ = 1, 22 do
		local tam = 1 + math.random() * 1.5
		local cinza = math.random(25, 70)
		local c = efeito(Vector3.one * tam, CFrame.new(pos + Vector3.new((math.random() - 0.5) * 3, 1 + math.random() * 2, (math.random() - 0.5) * 3)), rgb(cinza, cinza - 5, cinza - 10))
		c.Transparency = 0.15
		local subida = Vector3.new((math.random() - 0.5) * 5, 5 + math.random() * 7, (math.random() - 0.5) * 5)
		sumir(c, 2.4 + math.random() * 1.6, { CFrame = c.CFrame + subida, Size = Vector3.one * tam * 2.4 })
	end
	-- anel de poeira correndo pelo chão
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local c = efeito(Vector3.one * (0.7 + math.random() * 0.5), CFrame.new(base + dir * 1.2 + Vector3.new(0, 0.4, 0)), rgb(150, 128, 98))
		c.Transparency = 0.2
		sumir(c, 0.7, { CFrame = CFrame.new(base + dir * raio * 0.85 + Vector3.new(0, 0.8, 0)), Size = Vector3.one * 1.8 })
	end
	-- terra e pedrinhas voando (físicas)
	for _ = 1, 12 do
		local c = Instance.new("Part")
		c.Size = Vector3.one * (0.2 + math.random() * 0.3)
		c.CFrame = CFrame.new(base + Vector3.new(0, 0.6, 0))
		c.Color = ({ rgb(92, 74, 54), rgb(120, 116, 108), rgb(60, 50, 40) })[math.random(1, 3)]
		c.CanQuery = false
		c.CanTouch = false
		c.Parent = workspace
		c.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 40, 25 + math.random() * 25, (math.random() - 0.5) * 40)
		c.AssemblyAngularVelocity = Vector3.new(math.random(-15, 15), math.random(-15, 15), math.random(-15, 15))
		Debris:AddItem(c, 4)
	end
	-- marca queimada no chão (blocos escuros que somem devagar)
	if chao then
		local cf = CFrame.lookAt(base, base + chao.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
		for i = 1, 3 do
			local m = efeito(Vector3.new(raio * (0.25 + i * 0.08), 0.05, raio * (0.4 - i * 0.06)), cf * CFrame.new(0, 0.03 * i, 0) * CFrame.Angles(0, i * 0.7, 0), rgb(22 + i * 6, 20 + i * 4, 18))
			m.Transparency = 0.1
			task.delay(8, function() sumir(m, 4) end)
		end
	end
	-- tremor de câmera para quem está perto
	local char = jogadorLocal.Character
	local cabeca = char and char:FindFirstChild("Head")
	if cabeca and cabeca:IsA("BasePart") then
		local d = (cabeca.Position - pos).Magnitude
		if d < raio * 4 then tremer(math.clamp(1 - d / (raio * 4), 0, 1) * 2.2) end
	end
end

-- espoleta queimando: fiapinho de fumaça saindo da granada no ar
local ultimaFumaca = 0
local function fumacaGranadas(agora: number)
	if agora - ultimaFumaca < 0.08 then return end
	ultimaFumaca = agora
	local pasta = workspace:FindFirstChild("Granadas")
	if not pasta then return end
	for _, g in pasta:GetChildren() do
		if g:IsA("BasePart") then fumacaPixel(g.Position, 1, 0.1, 0.6) end
	end
end

-- ===================== saque e armas guardadas no corpo =====================
local SAQUE, PEGA = Config.SAQUE_TEMPO, Config.SAQUE_PEGA
local DESCANSO_D, DESCANSO_E = Vector3.new(1.5, -1, 0), Vector3.new(-1.5, -1, 0) -- mãos com os braços caídos

-- saque: a mão direita vai do lado do corpo até onde a arma está guardada (coldre, bainha, costas, mochila), pega
-- e traz até a posição de uso; a esquerda sobe para a empunhadura depois que a arma sai. Devolve (direito, esquerdo).
local function animarSaque(e: Estado, char: Model, tipo: string, pose: any, agora: number): (CFrame?, CFrame?)
	local s = agora - e.saque
	if s < 0 or s > SAQUE then return nil, nil end
	local eq = PorteModelo.equip(char)
	local ancora = PorteModelo.ancora(tipo, eq)
	if not ancora then return nil, nil end
	local alvo = PorteModelo.saque(tipo, ancora, eq.colete)
	local maoD = if s < PEGA then DESCANSO_D:Lerp(alvo, suave(s / PEGA))
		elseif s < PEGA + 0.05 then alvo
		else alvo:Lerp(pose.maoDireita, suave((s - PEGA - 0.05) / (SAQUE - PEGA - 0.05)))
	local maoE = DESCANSO_E:Lerp(pose.maoEsquerda, suave((s - PEGA) / (SAQUE - PEGA)))
	local bD = PosesArma.bracoDireitoPara(pose, maoD):Lerp(pose.bracoDireito, suave((s - PEGA - 0.05) / (SAQUE - PEGA - 0.05))) -- o punho vai virando para a pose
	return bD, PosesArma.bracoEsquerdoPara(pose, maoE)
end

-- antes da mão chegar, a arma ainda não está nela (fica escondida); quando pega, aparece de uma vez
local function visualSaque(t: Tool, e: Estado, agora: number)
	local antes = agora - e.saque < PEGA
	if antes or not e.mostrou then
		local visual = t:FindFirstChild("Visual")
		if visual then
			for _, p in visual:GetChildren() do
				if p:IsA("BasePart") then ocultar(p, if antes then 1 else 0) end
			end
		end
		e.mostrou = not antes
	end
end

-- esconde (só neste cliente) a arma guardada que está na mão de `char`, a partir do momento em que a mão pega nela
local escondidas: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function mostrarGuardadas(char: Model, tipoNaMao: string?, pegou: boolean)
	local porte = char:FindFirstChild("Porte")
	if not porte then return end
	for _, sub in porte:GetChildren() do
		local esconder = pegou and sub.Name == tipoNaMao
		if sub.Name == "Granadas" then
			-- granada na mão: some a primeira do quadril
			for _, g in sub:GetChildren() do
				local esc = pegou and tipoNaMao == "granada" and g.Name == "1"
				if escondidas[g] ~= esc then
					escondidas[g] = esc
					for _, p in g:GetChildren() do if p:IsA("BasePart") then ocultar(p, if esc then 1 else 0) end end
				end
			end
		elseif escondidas[sub] ~= esconder then
			escondidas[sub] = esconder
			for _, p in sub:GetChildren() do if p:IsA("BasePart") then ocultar(p, if esconder then 1 else 0) end end
		end
	end
end

function EfeitosArma.start()
	evGolpe.OnClientEvent:Connect(aoGolpe)
	evExplosao.OnClientEvent:Connect(aoExplosao)
	evEfeito.OnClientEvent:Connect(aoTiro)
	CollectionService:GetInstanceRemovedSignal("Arma"):Connect(function(t)
		if t:IsA("Tool") then
			if estados[t] then largarRapido(estados[t]) end
			estados[t] = nil
		end
	end)
	RunService.PreSimulation:Connect(function(dt: number)
		local agoraPosados: { [Model]: boolean } = {}
		local agora = os.clock()
		Locomocao.passo(dt) -- velocidade/giro/pouso/molas de todos, antes das poses
		fumacaGranadas(agora)
		local armados: { [Model]: boolean } = {}
		for _, t in CollectionService:GetTagged("Arma") do
			if not t:IsA("Tool") then continue end
			if not t:IsDescendantOf(workspace) then
				local eFora = estados[t]
				if eFora then
					eFora.naMao = false
					if eFora.motorSom then pararMotor(eFora) end
					largarRapido(eFora)
				end
				continue
			end
			local tipo = t:GetAttribute("Tipo")
			local e = estadoDe(t)
			if not e.naMao then -- acabou de sacar (arma presa na mão não tem de onde sacar)
				e.naMao = true
				if t:GetAttribute("Presa") then
					e.saque = -9
					e.mostrou = false
				else
					e.saque = agora
					e.mostrou = false
				end
			end
			local char = t.Parent
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local modelo = if char and char:IsA("Model") then char else nil
			local bracoE: CFrame? = nil
			local bracoD: CFrame? = nil
			local troncoGolpe: CFrame? = nil
			if tipo == "pistola" or tipo == "pistola40" or tipo == "sucata" then
				bracoE = animarPistola(t, e, modelo, agora, PISTOLAS[tipo :: string])
			elseif tipo == "revolver" then
				bracoE = animarRevolver(t, e, modelo, agora)
			elseif tipo == "fuzil" or tipo == "ia2" then
				bracoE = animarFuzil(t, e, modelo, agora)
			elseif tipo == "teleguiada" then
				bracoE, bracoD = animarGuiada(t, e, modelo, agora, dt)
			elseif tipo == "bazuca" then
				bracoE, bracoD = animarBazuca(t, e, modelo, agora, dt)
			elseif tipo == "sniper" then
				bracoE, bracoD = animarSniper(t, e, modelo, agora, dt)
			elseif tipo == "dupla" then
				bracoE, bracoD = animarDupla(t, e, modelo, agora, dt)
			elseif tipo == "giratoria" then
				bracoE, bracoD = animarGiratoria(t, e, modelo, agora, dt)
			elseif tipo == "granada" then
				bracoD, bracoE = animarGranada(t, e, modelo, agora)
				troncoGolpe = MovimentoArma.arremesso(agora - e.golpe)
			elseif tipo == "faca" or tipo == "machado" then
				bracoD, bracoE, troncoGolpe = animarMelee(t, e, tipo :: string, agora)
			else
				bracoE, bracoD = animarEscopeta(t, e, modelo, dt, agora)
			end
			if modelo and hum and hum.Health > 0 and not hum.Sit then
				local pose = if tipo == "escopeta" then PosesArma.escopeta else PosesArma[tipo :: string] or PosesArma.pistola
				local recarrega = t:GetAttribute("Recarregando") == true
				e.olha = if recarrega then math.min(1, e.olha + dt / 0.25) else math.max(0, e.olha - dt / 0.25)
				-- mirando (e no coice) as duas mãos levam a arma até o olho; sniper, bazuca e teleguiada já fazem isso sozinhas
				if MovimentoArma.MIRA[tipo :: string] then
					local eu = modelo == jogadorL.Character
					local quer = not recarrega and AnimCorpo.deitado(modelo) == 0 and (if eu then CameraOmbro.estaMirando() else t:GetAttribute("NoOlho") == true)
					e.mira = if quer then math.min(1, e.mira + dt / MovimentoArma.MIRA_TEMPO) else math.max(0, e.mira - dt / MovimentoArma.MIRA_TEMPO)
					if not bracoD and (e.mira > 0 or agora - e.tiro < 0.5) then
						local arma = MovimentoArma.quadro(tipo, pose, e.mira, agora - e.tiro)
						local maoE = if bracoE then PosesArma.pontaEsquerda(pose, bracoE) else pose.maoEsquerda
						bracoE = PosesArma.bracoEsquerdoPara(pose, arma * (maoE - pose.maoDireita))
						bracoD = MovimentoArma.bracoComArma(pose, arma)
					end
				end
				local ocupado = bracoD ~= nil and (troncoGolpe ~= nil or tipo == "granada")
				local sD, sE = animarSaque(e, modelo, tipo :: string, pose, agora)
				if sD then bracoD, bracoE, ocupado = sD, sE, true end
				local fD = AnimCorpo.deitado(modelo)
				if fD > 0 then
					corridaF[modelo] = 0
					local L = Locomocao.de(modelo)
					posarDeitado(modelo, pose, bracoE, bracoD, fD, AnimCorpo.recargaDeitado(modelo, t:GetAttribute("Recarregando") == true), if L then extrasCoice(L, 0.5) else nil)
				else
					local exT, exB = extrasEmPe(t, e, modelo, hum, pose, ocupado, agora, dt)
					local k = quantoBase(modelo, hum, dt)
					local tronco = CFrame.new(0, -MovimentoArma.BASE_DESCE * k, 0) * (exT or CFrame.identity)
					if troncoGolpe then tronco *= CFrame.identity:Lerp(troncoGolpe, 0.45 + 0.55 * k) end -- andando, o corpo gira menos
					posar(modelo, pose, bracoE, bracoD, tronco, exB, MovimentoArma.cabeca(tipo, e.mira, e.olha))
					firmar(modelo, pose, tronco, k)
				end
				agoraPosados[modelo] = true
			end
			visualSaque(t, e, agora)
			if modelo then
				armados[modelo] = true
				mostrarGuardadas(modelo, tipo :: string?, agora - e.saque >= PEGA)
			end
		end
		for _, j in Players:GetPlayers() do
			local c = j.Character
			if c and not armados[c] then mostrarGuardadas(c, nil, false) end
		end
		for char in posados do
			if not agoraPosados[char] then
				soltar(char)
				corridaF[char] = nil
				baseF[char] = nil
			end
		end
		posados = agoraPosados
		AnimCorpo.aplicar(agoraPosados) -- beber, cansaço e corrida por cima das poses
	end)
end

return EfeitosArma
