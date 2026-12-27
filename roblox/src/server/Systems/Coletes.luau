--!strict
-- Equipamento de proteção: colete balístico (tronco) e capacete (cabeça), pegos na caixa de suprimentos perto do
-- nascimento (segurar E = colete, segurar F = capacete).
-- Todo dano em jogador passa por Coletes.dano: bala no tronco vai no colete, bala na cabeça no capacete (e faz
-- TIRO_CABECA vezes o dano); mordida e facada só o colete; explosão os dois. Cada peça ganha furos/amassados e,
-- quando a durabilidade acaba, solta e cai no chão.
-- Atributos no personagem: Colete/ColeteMax/ColeteEspera e Capacete/CapaceteMax/CapaceteEspera (HUD dos clientes).
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Corpo = require(ReplicatedStorage.Shared.Corpo)
local Config = require(Shared.Config)
local Genetica = require(Shared.Genetica) -- bônus dos genes (sem gene: 1)
local Types = require(Shared.Types)
local ColeteModelo = require(Shared.ColeteModelo)
local CapaceteModelo = require(Shared.CapaceteModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Vida = require(script.Parent.Vida)
local Rede = require(script.Parent.Rede)
local Desmembramento = require(script.Parent.Desmembramento)

local Coletes = {}

export type TipoDano = "bala" | "explosao" | "corte" | "mordida" | "outro"

local GIRO = CFrame.Angles(0, math.pi, 0)
local rng = Random.new()
local hex = Color3.fromHex

type Equip = {
	nome: string, -- nome da pasta no personagem e dos atributos
	parte: string, -- parte R6 onde é soldado
	limites: { min: Vector3, max: Vector3 },
	caixas: () -> { Types.Caixa },
	max: number,
	espera: number,
	absorve: { [string]: number },
	desgaste: { [string]: number },
	marcar: (quadro: CFrame, esc: Vector3, parte: BasePart, pasta: Instance) -> (),
}

-- furo de bala no tecido do colete: miolo escuro com fiapos claros em volta
local function furoColete(quadro: CFrame, esc: Vector3, parte: BasePart, pasta: Instance)
	local f = ColeteModelo.FUROS[rng:NextInteger(1, #ColeteModelo.FUROS)]
	local x, y = rng:NextNumber(f[1], f[2]), rng:NextNumber(f[3], f[4])
	local z = f[5] + (if f[6] > 0 then 0 else -0.08)
	Caixas.criar({ o = Vector3.new(x - 0.15, y - 0.15, z), s = Vector3.new(0.9, 0.9, 0.08), c = hex("#9a9277"), mat = Enum.Material.Fabric }, quadro, esc, parte, pasta)
	Caixas.criar({ o = Vector3.new(x, y, z + 0.02 * f[6]), s = Vector3.new(0.6, 0.6, 0.08), c = hex("#141412"), mat = Enum.Material.Fabric }, quadro, esc, parte, pasta)
end

-- marca de bala no capacete: raspão claro com o amassado escuro no meio
local function marcaCapacete(quadro: CFrame, esc: Vector3, parte: BasePart, pasta: Instance)
	local m = CapaceteModelo.MARCAS[rng:NextInteger(1, #CapaceteModelo.MARCAS)]
	local eixo, v, fora = m.eixo, m.v, m.fora
	local h, y = rng:NextNumber(m.h0, m.h1), rng:NextNumber(m.y0, m.y1)
	local function caixa(tam: number, esp: number, avanco: number, cor: string, mat: Enum.Material)
		local base = v + (if fora > 0 then avanco else -avanco - esp)
		local o = if eixo == "x" then Vector3.new(base, y - tam / 2, h - tam / 2) else Vector3.new(h - tam / 2, y - tam / 2, base)
		local s = if eixo == "x" then Vector3.new(esp, tam, tam) else Vector3.new(tam, tam, esp)
		Caixas.criar({ o = o, s = s, c = hex(cor), mat = mat }, quadro, esc, parte, pasta)
	end
	caixa(1.1, 0.06, 0, "#8d8f80", Enum.Material.Metal)
	caixa(0.55, 0.06, 0.02, "#26281f", Enum.Material.Metal)
end

local EQUIPS: { [string]: Equip } = {
	colete = {
		nome = "Colete", parte = "Torso", limites = Aparencia.LIMITES.tronco,
		caixas = function() return ColeteModelo.montar().colete end,
		max = Config.COLETE_DURABILIDADE, espera = Config.COLETE_ESPERA,
		absorve = Config.COLETE_ABSORVE :: any, desgaste = Config.COLETE_DESGASTE :: any,
		marcar = furoColete,
	},
	capacete = {
		nome = "Capacete", parte = "Head", limites = Aparencia.LIMITES.cabeca,
		caixas = function() return CapaceteModelo.montar().capacete end,
		max = Config.CAPACETE_DURABILIDADE, espera = Config.CAPACETE_ESPERA,
		absorve = Config.CAPACETE_ABSORVE :: any, desgaste = Config.CAPACETE_DESGASTE :: any,
		marcar = marcaCapacete,
	},
}
local ultimaPegada: { [string]: { [Player]: number } } = { colete = {}, capacete = {} }

-- quadro do espaço de pixels da parte (o mesmo das roupas em VisualR6)
local function quadroDe(e: Equip, char: Model): (BasePart?, CFrame, Vector3)
	return Corpo.quadro(char, e.parte, e.limites.min, e.limites.max)
end

local function vestir(char: Model, e: Equip)
	local parte, quadro, esc = quadroDe(e, char)
	if not parte then return end
	local antigo = char:FindFirstChild(e.nome)
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = e.nome
	for _, cx in e.caixas() do Caixas.criar(cx, quadro, esc, parte, pasta) end
	pasta.Parent = char
	char:SetAttribute(e.nome .. "Max", e.max)
	char:SetAttribute(e.nome, e.max)
end

local function marcar(char: Model, e: Equip, n: number)
	local parte, quadro, esc = quadroDe(e, char)
	local pasta = char:FindFirstChild(e.nome)
	if not parte or not pasta then return end
	if #pasta:GetChildren() > 140 then return end -- já está todo furado
	for _ = 1, n do e.marcar(quadro, esc, parte, pasta) end
end

-- acabou a durabilidade: a peça cai inteira no chão (cópia física) e some depois de um tempo
local function quebrar(char: Model, e: Equip)
	char:SetAttribute(e.nome, 0)
	local pasta = char:FindFirstChild(e.nome)
	if not pasta then return end
	local m = Instance.new("Model")
	m.Name = e.nome .. "Quebrado"
	local parte, q = Corpo.ancora(char, e.parte)
	local primeira: BasePart? = nil
	if parte then -- caixa invisível do tamanho da parte para a peça cair e deitar no chão
		local base = Instance.new("Part")
		base.Size = (if parte.Name == e.parte then parte.Size else Corpo.TAMANHO[e.parte]) + Vector3.new(0.3, 0.2, 0.6)
		base.CFrame = parte.CFrame * q
		base.Transparency = 1
		base.CanQuery = false
		base.Parent = m
		primeira = base
	end
	for _, p in pasta:GetChildren() do
		if not p:IsA("BasePart") then continue end
		local c = p:Clone()
		for _, f in c:GetChildren() do f:Destroy() end
		c.CFrame = p.CFrame
		c.Massless = true
		c.CanCollide = false
		c.Parent = m
		if primeira then
			local w = Instance.new("WeldConstraint")
			w.Part0 = primeira
			w.Part1 = c
			w.Parent = c
		else
			primeira = c
			c.Massless = false
			c.CanCollide = true
		end
	end
	pasta:Destroy()
	m.Parent = workspace
	if primeira then
		local pulo = if e.parte == "Head" then 12 else 6 -- o capacete salta da cabeça
		primeira.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-4, 4), pulo, rng:NextNumber(-4, 4))
		primeira.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-6, 6), rng:NextNumber(-6, 6))
	end
	Debris:AddItem(m, 20)
end

-- a peça `e` segura parte de `dano`; devolve quanto segurou
local function segurar(char: Model, e: Equip, dano: number, tipo: TipoDano): number
	local resto = char:GetAttribute(e.nome) :: number? or 0
	local fator = e.absorve[tipo] or 0
	if resto <= 0 or fator <= 0 or dano <= 0 then return 0 end
	local desgaste = e.desgaste[tipo] or 1
	local segurado = math.min(dano * fator, resto / desgaste)
	resto -= segurado * desgaste
	if tipo == "bala" then
		marcar(char, e, 1)
	elseif tipo == "explosao" then
		marcar(char, e, if e.parte == "Head" then 1 else 3)
	end
	if resto <= 0.5 then quebrar(char, e) else char:SetAttribute(e.nome, resto) end
	return segurado
end

-- aplica `dano` no humanoide passando pelo colete e pelo capacete (se houver). `parte` = onde a bala pegou.
-- Devolve quanto o equipamento segurou.
-- quem quiser saber de cada dano se inscreve (os zumbis: cambalear, cair, ir atrás de quem atirou)
type AoFerir = (Humanoid, number, TipoDano, BasePart?, Vector3?) -> ()
local ouvintes: { AoFerir } = {}
function Coletes.aoFerir(f: AoFerir)
	table.insert(ouvintes, f)
end

function Coletes.dano(hum: Humanoid, dano: number, tipo: TipoDano, parte: BasePart?, origem: Vector3?): number
	if dano <= 0 or hum.Health <= 0 then return 0 end
	if hum.Parent and hum.Parent:FindFirstChildOfClass("ForceField") then return 0 end -- modo deus (painel de teste)
	-- roupa grossa (couro, lona, coturno) segura parte das mordidas e cortes antes do colete
	if (tipo == "mordida" or tipo == "corte") and hum.Parent then
		dano *= (1 - (hum.Parent:GetAttribute("RoupaDefesa") :: number? or 0)) * Genetica.fator(hum.Parent, "mordida")
	end
	local cabeca = tipo == "bala" and parte ~= nil and parte.Name == "Head"
	if cabeca then dano *= Config.TIRO_CABECA end
	-- zumbi de colete e capacete (ondas): a bala no peito ou na cabeça machuca menos; braço e perna, normal
	if tipo == "bala" and hum.Parent and hum.Parent:GetAttribute("Blindado") and (cabeca or not parte or Corpo.nome6(parte.Name) == "Torso" or parte.Name == "HumanoidRootPart") then
		dano *= Config.ZUMBI_BLINDADO
	end
	-- chefe de escudo: o que vem pela frente quase não passa (dê a volta, ou espere ele atacar)
	if origem and tipo ~= "corte" and hum.Parent and hum.Parent:GetAttribute("Escudo") and not hum.Parent:GetAttribute("Acao") then
		local raiz = hum.Parent:FindFirstChild("HumanoidRootPart")
		if raiz and raiz:IsA("BasePart") then
			local rel = (origem - raiz.Position) * Vector3.new(1, 0, 1)
			if rel.Magnitude > 0.1 and rel.Unit:Dot(raiz.CFrame.LookVector) > 0.35 then dano *= Config.CHEFE_ESCUDO end
		end
	end
	local char = hum.Parent
	local segurado = 0
	if char and char:IsA("Model") then
		if tipo == "bala" then
			if cabeca then
				segurado = segurar(char, EQUIPS.capacete, dano, tipo)
			elseif not parte or Corpo.nome6(parte.Name) == "Torso" or parte.Name == "HumanoidRootPart" then
				segurado = segurar(char, EQUIPS.colete, dano, tipo)
			end -- braço ou perna: passa direto
		else
			segurado = segurar(char, EQUIPS.colete, dano, tipo)
			segurado += segurar(char, EQUIPS.capacete, dano - segurado, tipo)
		end
	end
	hum:TakeDamage(dano - segurado)
	local ferido = origem and char and Players:GetPlayerFromCharacter(char :: Model)
	if ferido then Rede.para(ferido, "Dano", origem) end -- a tela mostra de que lado veio
	Vida.ferido(hum, dano - segurado, tipo) -- pode abrir uma ferida (sangramento)
	Desmembramento.ferir(hum, dano - segurado, tipo, parte, origem) -- membro pode sair voando
	for _, f in ouvintes do task.spawn(f, hum, dano - segurado, tipo, parte, origem) end
	return segurado
end

-- veste colete ou capacete novo direto (painel de teste da beta)
function Coletes.vestirTeste(char: Model, id: string)
	local e = EQUIPS[id]
	if e then vestir(char, e) end
end

-- kit de reparo: devolve durabilidade ao colete e ao capacete que o personagem está usando.
-- Devolve true se consertou alguma coisa.
function Coletes.consertar(char: Model, colete: number, capacete: number): boolean
	local feito = false
	for _, par in { { e = EQUIPS.colete, q = colete }, { e = EQUIPS.capacete, q = capacete } } do
		local e, quanto = par.e, par.q
		local v = char:GetAttribute(e.nome) :: number? or 0
		if v > 0 and v < e.max then
			char:SetAttribute(e.nome, math.min(e.max, v + quanto))
			feito = true
		end
	end
	return feito
end

-- aviso "segure E/F" da caixa para uma peça
local function oferecer(id: string, texto: string, tecla: Enum.KeyCode, pai: Instance)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = id
	prompt.ActionText = texto
	prompt.ObjectText = "Caixa de suprimentos"
	prompt.KeyboardKeyCode = tecla
	prompt.HoldDuration = 1.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = pai
	prompt.Triggered:Connect(function(j: Player)
		local e = EQUIPS[id]
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then return end
		if (char:GetAttribute(e.nome) :: number? or 0) >= e.max then return end -- já está com uma inteira
		local agora = os.clock()
		local espera = e.espera - (agora - (ultimaPegada[id][j] or -math.huge))
		if espera > 0 then
			char:SetAttribute(e.nome .. "Espera", math.ceil(espera) + rng:NextNumber(0, 0.5)) -- o HUD avisa (muda sempre)
			return
		end
		ultimaPegada[id][j] = agora
		vestir(char, e)
	end)
end

-- caixa de suprimentos com o colete dobrado e o capacete em cima
local function criarCaixa()
	local base = Instance.new("Part")
	base.Name = "CaixaSuprimentos"
	base.Anchored = true
	base.Size = Vector3.new(3.6, 1.6, 2.2)
	base.Transparency = 1
	base.CFrame = CFrame.lookAt(Config.COLETE_CAIXA + Vector3.new(0, 0.8, 0), Vector3.new(0, 0.8, 0))
	local quadro = base.CFrame * CFrame.new(0, -0.8, 0) * GIRO -- frente do modelo virada para o nascimento
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = base
	for _, cx in ColeteModelo.caixa() do
		Caixas.criar(cx, quadro, Vector3.one * 0.1, base, visual).Anchored = true
	end
	-- capacete apoiado em cima, um pouco virado (escala de uma cabeça), sem a jugular pendurada
	local escC = Vector3.one * (Config.CABECA_STUDS / 8)
	local quadroC = base.CFrame * CFrame.new(-1, 1.1 - 3.6 * escC.Y, 0.3) * CFrame.Angles(0, 0.6, 0) * GIRO
	for _, cx in CapaceteModelo.montar().capacete do
		if cx.o.Y >= 3.4 then Caixas.criar(cx, quadroC, escC, base, visual).Anchored = true end
	end
	oferecer("colete", "Vestir colete balístico", Enum.KeyCode.E, base)
	oferecer("capacete", "Pôr capacete", Enum.KeyCode.F, base)
	base.Parent = workspace
end

function Coletes.init()
	criarCaixa()
	Players.PlayerRemoving:Connect(function(j)
		for _, t in ultimaPegada do t[j] = nil end
	end)
end

return Coletes
