--!strict
-- Carros abandonados da cidade (os blocos vêm de Shared/CarroModelo, montados com a cidade pelo Predios).
-- Cada carro tem um "Vasculhar" (segurar E): porta-luvas e porta-malas.
--   * acha alguma coisa (CARRO_ACHAR) do lado do porta-malas — cada modelo tem o seu: polícia guarda munição e
--     bandagem, táxi água e lanche, picape sucata e lenha, kombi a mudança de alguém (pano, comida, água);
--     carcaça queimada só tem sucata e pano, e menos;
--   * às vezes dispara o ALARME (CARRO_ALARME, nunca no queimado): os faróis e as lanternas piscam e o barulho chama
--     os zumbis num raio grande (CARRO_ALARME_RAIO) enquanto toca;
--   * depois de vasculhado, o carro fica vazio por CARRO_VOLTA s.
-- Animação: ao começar a segurar E, a porta do lado de quem vasculha abre (kombi: a de correr desliza) e o
-- personagem se debruça para dentro (atributo "Vasculhando"; a pose é do cliente, em AnimCorpo). Soltou antes do
-- fim: a porta fecha. Terminou: abrem também o porta-malas e o capô; tudo fecha sozinho CARRO_FECHA s depois.
-- As peças que mexem só existem enquanto estão abertas (são criadas na hora e somem ao fechar).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Itens = require(ReplicatedStorage.Shared.Itens)
local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Inventario = require(script.Parent.Inventario)
local Predios = require(script.Parent.Predios)

local Carros = {}

type Achado = { id: string, peso: number, min: number, max: number }
local ACHADOS: { [string]: { Achado } } = {
	seda = {
		{ id = "agua", peso = 3, min = 1, max = 1 }, { id = "barra", peso = 3, min = 1, max = 2 }, { id = "remedio", peso = 2, min = 1, max = 1 },
		{ id = "bandagem", peso = 2, min = 1, max = 1 }, { id = "m9", peso = 2, min = 4, max = 10 }, { id = "pano", peso = 2, min = 1, max = 2 },
	},
	hatch = {
		{ id = "barra", peso = 3, min = 1, max = 2 }, { id = "bolacha", peso = 2, min = 1, max = 1 }, { id = "agua", peso = 2, min = 1, max = 1 },
		{ id = "remedio", peso = 2, min = 1, max = 1 }, { id = "pano", peso = 2, min = 1, max = 2 },
	},
	picape = {
		{ id = "sucata", peso = 4, min = 2, max = 5 }, { id = "lenha", peso = 3, min = 1, max = 3 }, { id = "reparo", peso = 1, min = 1, max = 1 },
		{ id = "m12", peso = 2, min = 3, max = 6 }, { id = "agua", peso = 2, min = 1, max = 2 },
	},
	kombi = {
		{ id = "pano", peso = 3, min = 2, max = 4 }, { id = "comida", peso = 3, min = 1, max = 2 }, { id = "agua", peso = 3, min = 1, max = 2 },
		{ id = "maca", peso = 2, min = 1, max = 3 }, { id = "kit", peso = 1, min = 1, max = 1 },
	},
	taxi = {
		{ id = "agua", peso = 3, min = 1, max = 2 }, { id = "barra", peso = 3, min = 1, max = 2 }, { id = "bolacha", peso = 2, min = 1, max = 1 },
		{ id = "remedio", peso = 1, min = 1, max = 1 },
	},
	policia = {
		{ id = "m40", peso = 3, min = 6, max = 14 }, { id = "m9", peso = 3, min = 8, max = 16 }, { id = "bandagem", peso = 3, min = 1, max = 2 },
		{ id = "m12", peso = 2, min = 4, max = 8 }, { id = "kit", peso = 1, min = 1, max = 1 }, { id = "granada", peso = 1, min = 1, max = 1 },
	},
	queimado = { { id = "sucata", peso = 4, min = 1, max = 4 }, { id = "pano", peso = 1, min = 1, max = 1 } },
}

local rng = Random.new()
local pasta: Folder

local function sortear(lista: { Achado }): (string, number)
	local total = 0
	for _, a in lista do total += a.peso end
	local x = rng:NextNumber(0, total)
	for _, a in lista do
		x -= a.peso
		if x <= 0 then return a.id, rng:NextInteger(a.min, a.max) end
	end
	local u = lista[#lista]
	return u.id, u.min
end

local function avisarPerto(pos: Vector3, raio: number, texto: string)
	for _, p in Players:GetPlayers() do
		local raiz = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if raiz and raiz:IsA("BasePart") and (raiz.Position - pos).Magnitude <= raio then Inventario.aviso(p, texto) end
	end
end

-- luz piscando numa ponta do carro (faróis na frente, lanternas atrás)
local function pisca(v: CarroModelo.Vaga, ponto: Vector3, cor: Color3): Part
	local p = Instance.new("Part")
	p.Name = "Alarme"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = cor
	local w = v.largura - 0.6
	p.Size = if v.eixoX then Vector3.new(0.3, 0.45, w) else Vector3.new(w, 0.45, 0.3)
	p.CFrame = CFrame.new(ponto + Vector3.new(0, 1.45, 0))
	local luz = Instance.new("PointLight")
	luz.Color = cor
	luz.Range = 14
	luz.Brightness = 2.5
	luz.Parent = p
	p.Parent = pasta
	return p
end

local function alarme(v: CarroModelo.Vaga)
	local f = pisca(v, v.frente, Color3.fromRGB(255, 196, 90))
	local t = pisca(v, v.tras, Color3.fromRGB(230, 40, 30))
	avisarPerto(v.centro, 60, "O ALARME DISPAROU! OS ZUMBIS VÃO OUVIR")
	task.spawn(function()
		local fim = os.clock() + Config.CARRO_ALARME_TEMPO
		local aceso = true
		local proxBarulho = 0
		while os.clock() < fim do
			aceso = not aceso
			for _, p in { f, t } do
				p.Transparency = if aceso then 0 else 1
				local l = p:FindFirstChildOfClass("PointLight")
				if l then l.Enabled = aceso end
			end
			if os.clock() > proxBarulho then -- o barulho continua enquanto toca: quem chega depois também ouve
				proxBarulho = os.clock() + 3
				Barulho.fazer(v.centro, Config.CARRO_ALARME_RAIO)
			end
			task.wait(0.35)
		end
		f:Destroy()
		t:Destroy()
	end)
end

-- ===================== portas que abrem =====================
type Aberta = { dobradica: BasePart, fechado: CFrame, aberto: CFrame, vao: { BasePart }, pasta: Model }
type Mexe = { pecas: { [string]: CarroModelo.Peca }, abertas: { [string]: Aberta }, segurando: number, fecharEm: number }

local ABRE = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local FECHA = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function abrir(v: CarroModelo.Vaga, mx: Mexe, nome: string)
	local pc = mx.pecas[nome]
	if not pc or mx.abertas[nome] then return end
	local q = CarroModelo.quadro(v)
	local fechado = q * CFrame.new(pc.dobradica)
	local aberto = if pc.desliza then fechado * CFrame.new(pc.desliza)
		elseif pc.eixo == "Y" then fechado * CFrame.Angles(0, pc.angulo, 0) else fechado * CFrame.Angles(0, 0, pc.angulo)
	local m = Instance.new("Model")
	m.Name = "Abrindo_" .. nome
	local dob = Instance.new("Part")
	dob.Name = "Dobradica"
	dob.Anchored = true
	dob.CanCollide = false
	dob.CanQuery = false
	dob.CanTouch = false
	dob.Transparency = 1
	dob.Size = Vector3.one * 0.2
	dob.CFrame = fechado
	dob.Parent = m
	for _, cx in pc.caixas do Caixas.criar(cx, fechado, Vector3.one, dob, m) end
	-- o vão escuro (aparece conforme abre)
	local vao: { BasePart } = {}
	for _, cx in pc.vao do
		local b = Instance.new("Part")
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.CanTouch = false
		b.CastShadow = false
		b.Size = cx.s
		b.CFrame = q * CFrame.new(cx.o + cx.s / 2)
		b.Color = cx.c
		b.Material = cx.mat or Enum.Material.SmoothPlastic
		b.Transparency = 1
		b.Parent = m
		table.insert(vao, b)
	end
	m.Parent = pasta
	mx.abertas[nome] = { dobradica = dob, fechado = fechado, aberto = aberto, vao = vao, pasta = m }
	TweenService:Create(dob, ABRE, { CFrame = aberto }):Play()
	for _, b in vao do TweenService:Create(b, TweenInfo.new(0.15), { Transparency = 0 }):Play() end
end

local function fechar(mx: Mexe, nome: string)
	local a = mx.abertas[nome]
	if not a then return end
	mx.abertas[nome] = nil
	TweenService:Create(a.dobradica, FECHA, { CFrame = a.fechado }):Play()
	task.delay(FECHA.Time, function()
		a.pasta:Destroy() -- fechada, volta a ser só a lataria do carro
	end)
end

local function fecharTudo(mx: Mexe)
	for nome in mx.abertas do fechar(mx, nome) end
end

-- de que lado do carro o jogador está (-1 esquerdo, 1 direito, no referencial do carro)
local function ladoDe(v: CarroModelo.Vaga, pos: Vector3): number
	local local_ = CarroModelo.quadro(v):PointToObjectSpace(pos)
	return if local_.Z < 0 then -1 else 1
end

local function prepararCarro(v: CarroModelo.Vaga)
	local queimado = v.estado == "queimado"
	local base = Instance.new("Part")
	base.Name = "Carro_" .. v.tipo
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.Transparency = 1
	base.Size = Vector3.one
	base.CFrame = CFrame.new(v.centro + Vector3.new(0, 1.6, 0))
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Vasculhar"
	prompt.ObjectText = if queimado then "Carcaça queimada" elseif v.tipo == "policia" then "Viatura abandonada" else "Carro abandonado"
	prompt.HoldDuration = Config.CARRO_VASCULHAR
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	local mx: Mexe = { pecas = {}, abertas = {}, segurando = 0, fecharEm = 0 }
	for _, pc in CarroModelo.portas(v.tipo, v.estado, v.cor) do mx.pecas[pc.nome] = pc end
	local function portaDoLado(j: Player): string
		if mx.pecas.correr then return "correr" end
		local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
		local lado = if raiz and raiz:IsA("BasePart") then ladoDe(v, raiz.Position) else -1
		return if lado < 0 then "portaE" else "portaD"
	end
	prompt.PromptButtonHoldBegan:Connect(function(j: Player)
		local char = j.Character
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if not char or not raiz or not raiz:IsA("BasePart") then return end
		mx.segurando += 1
		abrir(v, mx, portaDoLado(j))
		-- vira para o carro e se debruça (a pose é feita nos clientes)
		local alvo = Vector3.new(v.centro.X, raiz.Position.Y, v.centro.Z)
		if (alvo - raiz.Position).Magnitude > 0.5 then raiz.CFrame = CFrame.lookAt(raiz.Position, alvo) end
		char:SetAttribute("Vasculhando", workspace:GetServerTimeNow())
	end)
	prompt.PromptButtonHoldEnded:Connect(function(j: Player)
		local char = j.Character
		if char then char:SetAttribute("Vasculhando", nil) end
		mx.segurando = math.max(0, mx.segurando - 1)
		task.delay(0.25, function()
			-- desistiu no meio (não terminou de vasculhar): fecha a porta
			if mx.segurando == 0 and os.clock() > mx.fecharEm then fecharTudo(mx) end
		end)
	end)
	local vazioAte = 0
	prompt.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		local agora = os.clock()
		if agora < vazioAte then
			Inventario.aviso(j, "JÁ VASCULHARAM ESSE CARRO")
			return
		end
		vazioAte = agora + Config.CARRO_VOLTA
		-- terminou: abre o porta-malas e o capô também, e fecha tudo depois de um tempo
		abrir(v, mx, portaDoLado(j))
		abrir(v, mx, "portaMalas")
		abrir(v, mx, "capo")
		mx.fecharEm = agora + Config.CARRO_FECHA
		task.delay(Config.CARRO_FECHA, function()
			if mx.segurando == 0 and os.clock() >= mx.fecharEm - 0.1 then fecharTudo(mx) end
		end)
		local chance = if queimado then Config.CARRO_ACHAR * 0.5 else Config.CARRO_ACHAR
		if rng:NextNumber() < chance then
			local lista = ACHADOS[if queimado then "queimado" else v.tipo] or ACHADOS.seda
			local n = if not queimado and rng:NextNumber() < 0.3 then 2 else 1 -- às vezes porta-luvas e porta-malas
			for k = 1, n do
				local id, qtd = sortear(lista)
				if Itens.POR_ID[id] then
					local lado = if v.eixoX then Vector3.new(0, 0, (k - 1.5) * 1.6) else Vector3.new((k - 1.5) * 1.6, 0, 0)
					Inventario.pilhaAqui(v.bau + lado, id, qtd)
				end
			end
			Inventario.aviso(j, if n > 1 then "ACHOU COISAS NO CARRO (ATRÁS DELE)" else "ACHOU ALGUMA COISA (ATRÁS DO CARRO)")
		else
			Inventario.aviso(j, if queimado then "SÓ CINZA E FERRO RETORCIDO" else "NADA ÚTIL NESSE CARRO")
		end
		if not queimado and rng:NextNumber() < Config.CARRO_ALARME then alarme(v) end
	end)
	base.Parent = pasta
end

-- painel de teste: dispara o alarme do carro mais perto
function Carros.alarmePerto(pos: Vector3): boolean
	local melhor: CarroModelo.Vaga? = nil
	local d = math.huge
	for _, v in Predios.carros() do
		local dv = (v.centro - pos).Magnitude
		if v.estado ~= "queimado" and dv < d then melhor, d = v, dv end
	end
	if melhor and d < 80 then
		alarme(melhor)
		return true
	end
	return false
end

-- painel de teste: o carro (não queimado) mais perto de `pos`, para teleportar do lado dele
function Carros.maisPerto(pos: Vector3): CarroModelo.Vaga?
	local melhor: CarroModelo.Vaga? = nil
	local d = math.huge
	for _, v in Predios.carros() do
		local dv = (v.centro - pos).Magnitude
		if v.estado ~= "queimado" and dv < d then melhor, d = v, dv end
	end
	return melhor
end

function Carros.init()
	pasta = Instance.new("Folder")
	pasta.Name = "Carros"
	pasta.Parent = workspace
end

function Carros.start()
	-- a cidade é montada aos poucos pelo Predios: espera a lista de carros aparecer
	local feitos = 0
	for _ = 1, 600 do
		local lista = Predios.carros()
		for i = feitos + 1, #lista do prepararCarro(lista[i]) end
		feitos = #lista
		if feitos > 0 then
			task.wait(2)
			if #Predios.carros() == feitos then break end
		else
			task.wait(0.5)
		end
	end
end

return Carros
