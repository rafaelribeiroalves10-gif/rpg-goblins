--!strict
-- O caminhão-tanque do posto (Shared/TanqueModelo; quem põe no mapa e cuida de dirigir é o sistema Viaturas).
--   * Leva TANQUE_CABE litros de carga (atributos "TanqueCarga" e "TanqueCabe"), fora o tanque do próprio motor. Enche nas
--     bombas do posto (Combustivel: primeiro o tanque do motor, depois a carga).
--   * B na caixa de válvulas liga a mangueira no veículo mais perto de quem apertou; sem nenhum, abastece o próprio
--     caminhão. N enche um galão. Funciona em qualquer lugar do mapa.
--   * Tiro ou explosão: pega fogo e explode TANQUE_PAVIO segundos depois (dá para pular e deixar ele ir); com muito dano,
--     na hora. Quanto mais carga, maior o estouro. Sobra a carcaça queimando; TANQUE_VOLTA s depois nasce outro no posto.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local TanqueModelo = require(Shared.TanqueModelo)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Impacto = require(ServerScriptService.Server.Util.Impacto)
local Pecas = require(ServerScriptService.Server.Util.Pecas)
local Armas = require(script.Parent.Armas)
local Combustivel = require(script.Parent.Combustivel)
local EncherGalao = require(script.Parent.EncherGalao)
local Inventario = require(script.Parent.Inventario)
local Quartel = require(script.Parent.Quartel)

local Tanque = {}

type Coisa = {
	modelo: Model, raiz: BasePart, base: BasePart, prompts: { ProximityPrompt }, abastecer: { ProximityPrompt }, saidas: { Attachment },
	visores: { TextLabel }, estado: string, vida: number, litros: number, -- estado: "bom", "fogo" ou "quebrado"
	galao: Player?, veiculo: Model?, quem: Player?, ponta: BasePart?, mangueira: Beam?,
}
local tanques: { Coisa } = {}
local GIRO = CFrame.Angles(0, math.pi, 0)

local function webDe(raiz: BasePart): CFrame
	return raiz.CFrame * CFrame.new(0, -TanqueModelo.PISO / 2, TanqueModelo.CENTRO_Z) * GIRO
end

-- ===================== carga =====================
function Tanque.carga(modelo: Model): number
	return modelo:GetAttribute("TanqueCarga") :: number? or 0
end

local function mostrar(t: Coisa)
	local carga = Tanque.carga(t.modelo)
	local texto = if t.estado ~= "bom" then "PERIGO\nFOGO" elseif t.veiculo or t.galao then string.format("%05.1f L\nRESTA %d", t.litros, math.ceil(carga)) else `CARGA\n{math.ceil(carga)} L`
	for _, v in t.visores do
		if v.Text ~= texto then v.Text = texto end
	end
end

local function tirar(t: Coisa, l: number)
	t.modelo:SetAttribute("TanqueCarga", math.max(0, Tanque.carga(t.modelo) - l))
end

-- distância no plano entre as caixas dos dois veículos
local function entre(a: BasePart, b: BasePart): number
	local _, d = Combustivel.encosto(b, a.CFrame * Combustivel.encosto(a, b.Position))
	return d
end

local function soltar(t: Coisa)
	t.veiculo, t.quem = nil, nil
	if t.mangueira then t.mangueira:Destroy() end
	if t.ponta then t.ponta:Destroy() end
	t.mangueira, t.ponta = nil, nil
	for _, p in t.abastecer do p.ActionText = "Abastecer com a carga" end
	t.base:SetAttribute("Ligada", nil)
	mostrar(t)
end

local function ligar(t: Coisa, j: Player)
	local char = j.Character
	if t.estado ~= "bom" or not char or t.galao then return end
	if Tanque.carga(t.modelo) <= 0 then
		Inventario.aviso(j, "CARGA VAZIA: ENCHA NAS BOMBAS DO POSTO")
		return
	end
	local m, cheio = Combustivel.maisPerto(char:GetPivot().Position, Config.TANQUE_ALCANCE, t.modelo)
	local alvo = m and m.PrimaryPart
	if m and alvo then
		local perto, dist = t.saidas[1], math.huge -- sai pelo lado em que o veículo está
		for _, s in t.saidas do
			local d = (s.WorldPosition - alvo.Position).Magnitude
			if d < dist then perto, dist = s, d end
		end
		t.ponta, t.mangueira = Combustivel.prender(alvo, perto.WorldPosition, perto, t.base)
		t.veiculo = m
	else
		local tem, tanque = Combustivel.litros(t.modelo)
		if tem >= tanque - 0.05 then
			Inventario.aviso(j, if cheio then "O TANQUE JÁ ESTÁ CHEIO" else "ENCOSTE UM VEÍCULO NO CAMINHÃO-TANQUE")
			return
		end
		Inventario.aviso(j, "ABASTECENDO O PRÓPRIO CAMINHÃO")
		t.veiculo = t.modelo
	end
	t.quem, t.litros = j, 0
	for _, p in t.abastecer do p.ActionText = "Parar" end
	t.base:SetAttribute("Ligada", true)
	mostrar(t)
end

local function abastecer(t: Coisa, dt: number)
	local m, j = t.veiculo, t.quem
	if not m or not j then return end
	local alvo = m.PrimaryPart
	local proprio = m == t.modelo
	if not alvo or not m:IsDescendantOf(workspace) or (not proprio and (not t.ponta or not t.ponta.Parent)) then
		soltar(t)
		return
	end
	local char = j.Character
	local perto = char and (char:GetPivot().Position - t.raiz.Position).Magnitude < 45
	if not perto or (not proprio and entre(t.raiz, alvo) > Config.TANQUE_ALCANCE + 2) then
		if j.Parent then Inventario.aviso(j, "A MANGUEIRA SOLTOU") end
		soltar(t)
		return
	end
	local tem, tanque = Combustivel.litros(m)
	local entra = math.min(Config.TANQUE_VAZAO * dt, tanque - tem, Tanque.carga(t.modelo))
	Combustivel.por(m, tem + entra)
	tirar(t, entra)
	t.litros += entra
	local cheio = tem + entra >= tanque - 0.01
	if cheio or Tanque.carga(t.modelo) <= 0.01 then
		if not cheio then t.modelo:SetAttribute("TanqueCarga", 0) end
		Inventario.aviso(j, if cheio then "TANQUE CHEIO" else "A CARGA ACABOU")
		soltar(t)
	else
		mostrar(t)
	end
end

local function encherGalao(t: Coisa, j: Player)
	if t.estado ~= "bom" then return end
	if Inventario.contar(j, "galao") < 1 then
		Inventario.aviso(j, "SEM GALÃO VAZIO NO INVENTÁRIO")
		return
	end
	if Tanque.carga(t.modelo) < Config.GALAO_LITROS then
		Inventario.aviso(j, "CARGA VAZIA: ENCHA NAS BOMBAS DO POSTO")
		return
	end
	local char = j.Character
	if not char or t.galao then return end
	if t.veiculo then
		Inventario.aviso(j, "MANGUEIRA OCUPADA: PARE DE ABASTECER ANTES")
		return
	end
	-- na frente da caixa de válvulas do lado em que ele está, com o caminhão parado
	local web = webDe(t.raiz)
	local v = TanqueModelo.VALVULA
	local l = if (web:Inverse() * char:GetPivot().Position).X >= 0 then 1 else -1
	local caixa = web * CFrame.new(v.X * l, 0, v.Z) * CFrame.Angles(0, l * math.pi / 2, 0) -- no chão, +Z = para fora
	local raizJ = caixa * CFrame.new(-0.55, 3, 1.95)
	if not EncherGalao.livre(raizJ, char) then
		Inventario.aviso(j, "SEM ESPAÇO NA FRENTE DAS VÁLVULAS")
		return
	end
	local function abrir(pode: boolean)
		for _, p in t.prompts do p.Enabled = pode end
	end
	t.galao = j
	abrir(false)
	t.litros = 0
	local comecou = EncherGalao.comecar(j, {
		raiz = raizJ, lado = 1,
		galao = caixa * CFrame.new(0.2, 0, 0.75) * CFrame.Angles(0, math.pi / 2, 0),
		berco = caixa * CFrame.new(0, v.Y, 0.75), giro = Vector3.zero,
		saida = t.saidas[if l > 0 then 1 else 2].WorldPosition,
		vale = function()
			return t.estado == "bom" and t.modelo.Parent ~= nil and Tanque.carga(t.modelo) >= Config.GALAO_LITROS and (webDe(t.raiz).Position - web.Position).Magnitude < 0.6
		end,
		bico = function(fora: boolean) t.base:SetAttribute("Ligada", if fora then true else nil) end,
		conta = function(n: number)
			t.litros = n
			mostrar(t)
		end,
		fim = function(deu: boolean)
			t.galao = nil
			if deu then tirar(t, Config.GALAO_LITROS) end
			if t.estado == "bom" and t.modelo.Parent then abrir(true) end
			mostrar(t)
		end,
	})
	if not comecou then
		t.galao = nil
		abrir(true)
	end
end

-- ===================== tiro, fogo e explosão =====================
local function explodir(t: Coisa)
	if t.estado == "quebrado" or not t.modelo.Parent then return end
	t.estado = "quebrado" -- antes do estouro: ele avisa este tanque também
	local modelo, raiz = t.modelo, t.raiz
	local f = math.clamp(Tanque.carga(modelo) / Config.TANQUE_CABE, 0, 1)
	soltar(t)
	for _, p in t.prompts do p.Enabled = false end
	local web = webDe(raiz)
	local centro = (web * CFrame.new(TanqueModelo.MEIO)).Position
	local R, D = Config.TANQUE_RAIO, Config.TANQUE_DANO
	Barulho.fazer(centro, Config.TANQUE_BARULHO)
	Armas.explodir(centro, R[1] + (R[2] - R[1]) * f, D[1] + (D[2] - D[1]) * f, Config.TANQUE_EMPURRAO)
	modelo:SetAttribute("VoltaEm", os.clock() + Config.TANQUE_VOLTA) -- o sistema Viaturas põe outro no posto nessa hora
	-- quem sobrou na cabine cai do banco antes de o caminhão sumir
	for _, s in modelo:GetChildren() do
		if s:IsA("Seat") or s:IsA("VehicleSeat") then
			local solda = s:FindFirstChild("SeatWeld")
			if solda then solda:Destroy() end
		end
	end
	local look = web.LookVector
	local chao = CFrame.new(web.Position) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
	local pai: Instance = workspace:FindFirstChild("Predios") or workspace
	task.delay(0.1, function()
		modelo:Destroy()
		local resto = Instance.new("Model")
		resto.Name = "TanqueQueimado"
		Quartel.mobiliar(resto, TanqueModelo.queimado(), chao)
		resto.Parent = pai
		Combustivel.chapas(centro, 12, pai)
		local fogos = {
			Combustivel.incendio(chao * CFrame.new(0, 1.6, -4), 4.4, 8, pai),
			Combustivel.incendio(chao * CFrame.new(1, 1.6, 6.5), 2.8, 5, pai),
		}
		task.delay(Config.TANQUE_QUEIMA, function()
			for _, x in fogos do x:Destroy() end
		end)
		task.delay(Config.TANQUE_VOLTA, function() resto:Destroy() end)
	end)
end

local function ferir(t: Coisa, dano: number)
	if t.estado == "quebrado" or dano <= 0 then return end
	t.vida -= dano
	if t.vida <= 0 then
		explodir(t)
	elseif t.estado == "bom" and Config.TANQUE_VIDA - t.vida >= Config.TANQUE_FOGO then
		t.estado = "fogo"
		soltar(t)
		for _, p in t.prompts do p.Enabled = false end
		-- o fogo anda junto com ele
		local fogo = Combustivel.incendio(webDe(t.raiz) * CFrame.new(0, 8.8, -4), 2, 4, t.modelo)
		local base = fogo.PrimaryPart
		if base then
			local solda = Instance.new("WeldConstraint")
			solda.Part0, solda.Part1 = t.raiz, base
			solda.Parent = base
			base.Massless = true
			base.Anchored = false
		end
		for _, j in Players:GetPlayers() do
			local char = j.Character
			if char and (char:GetPivot().Position - t.raiz.Position).Magnitude < 90 then Inventario.aviso(j, "O CAMINHÃO-TANQUE PEGOU FOGO: CORRE!") end
		end
		task.delay(Config.TANQUE_PAVIO, explodir, t) -- se já explodiu, não faz nada
	end
end

-- ===================== montagem =====================
-- mangueiras, visores e avisos num caminhão recém-montado; web = sistema do modelo; carga = litros (nil = a do começo)
function Tanque.montar(modelo: Model, raiz: BasePart, web: CFrame, carga: number?)
	modelo:SetAttribute("TanqueCabe", Config.TANQUE_CABE)
	modelo:SetAttribute("TanqueCarga", carga or Config.TANQUE_COMECA)
	-- o que as balas acertam (elas atravessam os outros veículos): só o cilindro grande
	local visual = modelo:FindFirstChild("Visual") or modelo
	for _, p in visual:GetChildren() do
		if p:IsA("BasePart") and p.CanCollide and p.Size.X > 12 then CollectionService:AddTag(p, "AlvoMovel") end
	end
	local base = Instance.new("Part") -- som da bomba e mangueira
	base.Name = "Valvulas"
	base.Size = Vector3.one * 0.2
	base.Transparency = 1
	base.CanCollide, base.CanQuery, base.CanTouch, base.Massless = false, false, false, true
	base.CFrame = web * CFrame.new(0, 3, -1.4)
	local solda = Instance.new("WeldConstraint")
	solda.Part0, solda.Part1 = raiz, base
	solda.Parent = base
	base.Parent = modelo
	CollectionService:AddTag(base, "BombaPosto")

	local t: Coisa = {
		modelo = modelo, raiz = raiz, base = base, prompts = {}, abastecer = {}, saidas = {}, visores = {},
		estado = "bom", vida = Config.TANQUE_VIDA, litros = 0,
	}
	local function ponto(cf: CFrame): Attachment
		local a = Instance.new("Attachment")
		a.CFrame = raiz.CFrame:ToObjectSpace(cf)
		a.Parent = raiz
		return a
	end
	for _, l in { 1, -1 } do
		local function em(p: Vector3): CFrame return web * CFrame.new(p.X * l, p.Y, p.Z) * CFrame.Angles(0, l * math.pi / 2, 0) end
		table.insert(t.saidas, ponto(em(TanqueModelo.SAIDA) * CFrame.Angles(0, -math.pi / 2, 0)))
		local onde = ponto(em(TanqueModelo.VALVULA))
		local function aviso(texto: string, tecla: Enum.KeyCode, pad: Enum.KeyCode, segura: number, y: number): ProximityPrompt
			local p = Instance.new("ProximityPrompt")
			p.ObjectText = "Caminhão-tanque"
			p.ActionText = texto
			p.KeyboardKeyCode, p.GamepadKeyCode = tecla, pad
			p.HoldDuration = segura
			p.MaxActivationDistance = 8
			p.RequiresLineOfSight = false
			p.UIOffset = Vector2.new(0, y)
			p.Parent = onde
			table.insert(t.prompts, p)
			return p
		end
		local abast = aviso("Abastecer com a carga", Enum.KeyCode.B, Enum.KeyCode.DPadRight, 0, 0)
		table.insert(t.abastecer, abast)
		abast.Triggered:Connect(function(j: Player)
			if t.veiculo then soltar(t) else ligar(t, j) end
		end)
		aviso("Encher galão", Enum.KeyCode.N, Enum.KeyCode.DPadLeft, 0.3, 60).Triggered:Connect(function(j: Player) encherGalao(t, j) end)
		local visor = Pecas.soldar({ { cf = CFrame.identity, s = TanqueModelo.VISOR_TAM, c = Color3.fromHex("#1c1d1f"), solido = false } }, em(TanqueModelo.VISOR), raiz, modelo)[1]
		table.insert(t.visores, Combustivel.tela(visor))
	end
	table.insert(tanques, t)
	modelo:GetAttributeChangedSignal("TanqueCarga"):Connect(function() mostrar(t) end)
	modelo.Destroying:Connect(function()
		t.estado = "quebrado"
		local i = table.find(tanques, t)
		if i then table.remove(tanques, i) end
	end)
	mostrar(t)
end

function Tanque.init()
	Impacto.aoTiro(function(p: BasePart, dano: number)
		for _, t in table.clone(tanques) do
			if p:IsDescendantOf(t.modelo) then ferir(t, dano) end
		end
	end)
	Impacto.aoExplodir(function(pos: Vector3, raio: number, dano: number)
		for _, t in tanques do
			local perto = t.raiz.CFrame * Combustivel.encosto(t.raiz, pos)
			local f = 1 - (perto - pos).Magnitude / raio
			if f > 0 then task.delay(0.3 + math.random() * 0.5, ferir, t, dano * f) end
		end
	end)
	Players.PlayerRemoving:Connect(function(j: Player)
		for _, t in tanques do
			if t.quem == j then soltar(t) end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.25 then return end
		local passou = acc
		acc = 0
		for _, t in tanques do abastecer(t, passou) end
	end)
end

return Tanque
