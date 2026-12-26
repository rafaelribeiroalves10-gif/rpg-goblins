--!strict
-- Desmembramento (o membro sai inteiro, com os três pedaços do R15): membros que saem voando com sangue.
--   * ZUMBI VIVO: cada membro tem uma "vida" própria (fração da vida máxima: DESMEMBRAR_CABECA/BRACO/PERNA). Bala ou
--     golpe NAQUELE membro tira dessa vida (corte de faca/machado tira DESMEMBRAR_CORTE vezes mais); zerou, o membro
--     sai. Granada arranca membros ao acaso conforme a força. Consequências (atributos lidos pelo Zumbis/AnimZumbi):
--       sem perna -> "Rastejando" (cai e rasteja, FatorVel baixo, não escala carro);
--       sem braço -> FatorDano menor na mordida (sem os dois: não soca vidro nem escala);
--       sem cabeça -> morre na hora.
--   * JOGADOR: só no golpe que mata (DESMEMBRAR_JOGADOR): tiro na cabeça leva a cabeça, granada leva 2-3 membros,
--     mordida fatal leva um braço, corte/bala leva o membro acertado.
-- O membro original fica no corpo, invisível e sem colisão (a junta continua: o Humanoid não desaba); uma CÓPIA dele
-- (com a roupa/enfeites soldados nele) cai no chão em workspace.Pedacos e some depois. Os clientes fazem o jato de
-- sangue e o som (remote "Desmembrou", Controllers/Desmembramento).
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Corpo = require(ReplicatedStorage.Shared.Corpo)
local Config = require(ReplicatedStorage.Shared.Config)
local Rede = require(script.Parent.Rede)

local Desmembramento = {}

-- nome da parte R6 -> sufixo do atributo "Sem..."
local MEMBROS: { [string]: string } = {
	Head = "Cabeca", ["Left Arm"] = "BracoE", ["Right Arm"] = "BracoD", ["Left Leg"] = "PernaE", ["Right Leg"] = "PernaD",
}
local LISTA = { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local vidaMembro: { [Model]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any
local rng = Random.new()
local pasta: Folder? = nil

local function pastaPedacos(): Folder
	if pasta and pasta.Parent then return pasta end
	local f = Instance.new("Folder")
	f.Name = "Pedacos"
	f.Parent = workspace
	pasta = f
	return f
end

function Desmembramento.semMembro(char: Model, nome: string): boolean
	local suf = MEMBROS[nome]
	return suf ~= nil and char:GetAttribute("Sem" .. suf) == true
end

-- peças presas no membro (roupa em blocos, capacete, enfeites): tudo que tem junta/solda com ele, menos o resto do
-- corpo e o que é de uma ferramenta na mão
local function pecasPresas(char: Model, membro: BasePart): { BasePart }
	local r: { BasePart } = {}
	for _, j in char:GetDescendants() do
		if j:IsA("JointInstance") or j:IsA("WeldConstraint") then
			local a, b = (j :: any).Part0, (j :: any).Part1
			local outra = if a == membro then b elseif b == membro then a else nil
			if outra and outra:IsA("BasePart") and outra ~= membro and not Corpo.nome6(outra.Name) and outra.Name ~= "HumanoidRootPart" and not outra:FindFirstAncestorOfClass("Tool") then
				table.insert(r, outra)
			end
		end
	end
	return r
end

local function limparJuntas(p: Instance)
	for _, d in p:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("BaseScript") then d:Destroy() end
	end
end

local function esconder(p: BasePart)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	for _, d in p:GetDescendants() do
		if d:IsA("Decal") or d:IsA("Texture") then (d :: any).Transparency = 1 end
	end
end

-- zumbi: recalcula o que a falta de membros muda (lido pelo Zumbis.luau e pelo AnimZumbi)
local function atualizarFatores(char: Model)
	local pernas = (if char:GetAttribute("SemPernaE") then 1 else 0) + (if char:GetAttribute("SemPernaD") then 1 else 0)
	local bracos = (if char:GetAttribute("SemBracoE") then 1 else 0) + (if char:GetAttribute("SemBracoD") then 1 else 0)
	char:SetAttribute("Rastejando", if pernas > 0 then true else nil)
	char:SetAttribute("FatorVel", if pernas == 0 then nil elseif pernas == 1 then Config.DESMEMBRAR_VEL_UMA_PERNA else Config.DESMEMBRAR_VEL_SEM_PERNAS)
	char:SetAttribute("FatorDano", if bracos == 0 then nil else 1 - Config.DESMEMBRAR_DANO_POR_BRACO * bracos)
end

-- arranca o membro `nome` (cópia voando para `dir`); devolve true se arrancou
local function arrancar(char: Model, nome: string, dir: Vector3, forca: number): boolean
	local pedacos = Corpo.pedacos(char, nome)
	local membro = pedacos[1]
	if not membro or Desmembramento.semMembro(char, nome) then return false end
	char:SetAttribute("Sem" .. MEMBROS[nome], true)
	local presas: { BasePart } = {}
	for i, p in pedacos do
		if i > 1 then table.insert(presas, p) end
		table.move(pecasPresas(char, p), 1, 1000, #presas + 1, presas)
	end
	-- a cópia que cai (membro + o que está soldado nele)
	local pedaco = Instance.new("Model")
	pedaco.Name = "Pedaco"
	local copia = membro:Clone()
	limparJuntas(copia)
	copia.Anchored = false
	copia.CanCollide = true
	copia.CanQuery = false
	copia.CanTouch = false
	copia.Massless = false
	copia.CollisionGroup = "Default"
	copia.Parent = pedaco
	for _, p in presas do
		if p.Transparency >= 1 then continue end
		local c = p:Clone()
		limparJuntas(c)
		c.Anchored = false
		c.CanCollide = Corpo.nome6(c.Name) ~= nil -- antebraço e canela também batem no chão
		c.CanQuery = false
		c.CanTouch = false
		c.Massless = true
		c.CollisionGroup = "Default"
		c.Parent = pedaco
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = copia, c
		w.Parent = c
	end
	pedaco.PrimaryPart = copia
	local cabeca, tronco = char:FindFirstChild("Head"), Corpo.tronco(char)
	if cabeca and cabeca:IsA("BasePart") and tronco then -- para a textura do pedaço (cliente)
		pedaco:SetAttribute("Pele", cabeca.Color)
		pedaco:SetAttribute("Camisa", tronco.Color)
		if not CollectionService:HasTag(char, "Zumbi") then pedaco:SetAttribute("Pessoa", true) end
		pedaco:SetAttribute("Escala", char:GetScale())
		if char:GetAttribute("Terno") or char:GetAttribute("Tipo") == "terno" then pedaco:SetAttribute("Terno", true) end
	end
	local pp = pastaPedacos()
	pedaco.Parent = pp
	-- o original some (a junta fica: o Humanoid continua de pé)
	esconder(membro)
	for _, p in presas do esconder(p) end
	-- voa para longe de quem acertou, girando
	local d = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
	local imp = d * forca + Vector3.new(rng:NextNumber(-3, 3), forca * 0.5 + 6, rng:NextNumber(-3, 3))
	pcall(copia.SetNetworkOwner, copia, nil)
	copia:ApplyImpulse(imp * copia.AssemblyMass)
	copia:ApplyAngularImpulse(Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * 6 * copia.AssemblyMass)
	Debris:AddItem(pedaco, Config.DESMEMBRAR_PEDACO_DURA)
	-- no máximo DESMEMBRAR_PEDACOS_MAX no chão: o mais velho some
	local todos = pp:GetChildren()
	if #todos > Config.DESMEMBRAR_PEDACOS_MAX then todos[1]:Destroy() end
	Rede.todos("Desmembrou", char, nome, membro.Position, d)
	if CollectionService:HasTag(char, "Zumbi") then
		atualizarFatores(char)
		if nome == "Head" then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then hum.Health = 0 end -- sem cabeça não anda
		end
	end
	return true
end

local function vidasDe(char: Model, hum: Humanoid): { [string]: number }
	local ja = vidaMembro[char]
	if ja then return ja end
	local mx = hum.MaxHealth
	local v: { [string]: number } = {
		Head = mx * Config.DESMEMBRAR_CABECA,
		["Left Arm"] = mx * Config.DESMEMBRAR_BRACO, ["Right Arm"] = mx * Config.DESMEMBRAR_BRACO,
		["Left Leg"] = mx * Config.DESMEMBRAR_PERNA, ["Right Leg"] = mx * Config.DESMEMBRAR_PERNA,
	}
	vidaMembro[char] = v
	return v
end

local function sortearMembros(char: Model, n: number): { string }
	local livres: { string } = {}
	for _, nome in LISTA do
		if not Desmembramento.semMembro(char, nome) then table.insert(livres, nome) end
	end
	local r: { string } = {}
	for _ = 1, math.min(n, #livres) do
		table.insert(r, table.remove(livres, rng:NextInteger(1, #livres)) :: string)
	end
	return r
end

-- chamado pelo Coletes.dano depois de aplicar o dano (dano = o que passou de verdade; origem = de onde veio)
function Desmembramento.ferir(hum: Humanoid, dano: number, tipo: string, parte: BasePart?, origem: Vector3?)
	if not Config.DESMEMBRAR or dano <= 0 then return end
	local char = hum.Parent
	if not char or not char:IsA("Model") then return end
	local torso = Corpo.tronco(char)
	if not torso then return end
	local zumbi = CollectionService:HasTag(char, "Zumbi")
	local jogador = Players:GetPlayerFromCharacter(char) ~= nil
	if not zumbi and not jogador then return end
	local morreu = hum.Health <= 0
	local alvoPos = if parte then parte.Position else torso.Position
	local dir = if origem then alvoPos - origem else Vector3.zero
	local nome = if parte then Corpo.nome6(parte.Name) else nil -- acertou a mão ou o pé: conta o membro todo
	if nome and not MEMBROS[nome] then nome = nil end
	local forca = if tipo == "explosao" then 45 elseif tipo == "corte" then 22 else 16

	if jogador then -- jogador: só no golpe que mata
		if not Config.DESMEMBRAR_JOGADOR or not morreu then return end
		if tipo == "explosao" then
			for _, n in sortearMembros(char, rng:NextInteger(2, 3)) do arrancar(char, n, dir, forca) end
		elseif tipo == "mordida" then
			arrancar(char, if rng:NextNumber() < 0.5 then "Left Arm" else "Right Arm", dir, 10)
		elseif nome then
			arrancar(char, nome, dir, forca)
		end
		return
	end

	-- zumbi
	if not morreu and (char:GetAttribute("Chefe") or char:GetAttribute("Terno")) then return end -- esses não perdem pedaço vivos
	if tipo == "explosao" then
		if morreu then return end -- morreu: já se desmonta inteiro voando
		local chance = math.clamp(dano / hum.MaxHealth * Config.DESMEMBRAR_EXPLOSAO, 0, 0.9)
		for _, n in LISTA do
			if n ~= "Head" and rng:NextNumber() < chance then arrancar(char, n, dir, forca) end
		end
		return
	end
	if not nome then return end
	if morreu then -- golpe final na cabeça: ela voa antes do resto desmontar
		if nome == "Head" then arrancar(char, nome, dir, forca * 1.3) end
		return
	end
	local v = vidasDe(char, hum)
	v[nome] -= dano * (if tipo == "corte" then Config.DESMEMBRAR_CORTE else 1)
	if v[nome] <= 0 then arrancar(char, nome, dir, forca) end
end

function Desmembramento.init()
	pastaPedacos()
end

return Desmembramento
