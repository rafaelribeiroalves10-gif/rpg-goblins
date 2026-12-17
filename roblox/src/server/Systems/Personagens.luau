--!strict
-- Personagem R6 quadrado (cabeça em cubo) + visual de sobrevivente, salvo no DataStore.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Aparencia = require(Shared.Aparencia)
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)

type Aparencia = Types.Aparencia

local Personagens = {}

local GIRO = CFrame.Angles(0, math.pi, 0) -- frente +Z (modelo) -> frente -Z (Roblox)
local CHAVE_STORE = "FimDoMundo_Aparencia_v1"

local dados: { [Player]: Aparencia } = {}
local alterado: { [Player]: boolean } = {}
local ouvintesMudou: { (Player, Aparencia) -> () } = {}
local ouvintesNasceu: { (Player, Model) -> () } = {}

local store: DataStore? = nil
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(CHAVE_STORE)
	end)
	if ok then store = res else warn("[Personagens] DataStore indisponível: " .. tostring(res)) end
end

function Personagens.obter(j: Player): Aparencia
	return dados[j] or Aparencia.validar(nil)
end
function Personagens.aoMudar(f: (Player, Aparencia) -> ())
	table.insert(ouvintesMudou, f)
end
function Personagens.aoNascer(f: (Player, Model) -> ())
	table.insert(ouvintesNasceu, f)
end

-- ===================== salvamento =====================
local function carregar(j: Player): Aparencia
	local s = store
	if not s then return Aparencia.validar(nil) end
	for tentativa = 1, 3 do
		local ok, res = pcall(function()
			return s:GetAsync("u_" .. j.UserId)
		end)
		if ok then return Aparencia.validar(res) end
		warn(`[Personagens] carregar {j.Name} (tentativa {tentativa}): {res}`)
		-- no Studio sem "API Services" ligado não adianta repetir
		if string.find(tostring(res), "API", 1, true) or string.find(tostring(res), "Studio", 1, true) then break end
		task.wait(2 ^ tentativa)
	end
	return Aparencia.validar(nil)
end

local function salvar(j: Player)
	local s, c = store, dados[j]
	if not s or not c or not alterado[j] then return end
	for tentativa = 1, 3 do
		local ok, err = pcall(function()
			s:SetAsync("u_" .. j.UserId, c, { j.UserId })
		end)
		if ok then
			alterado[j] = nil
			return
		end
		warn(`[Personagens] salvar {j.Name} (tentativa {tentativa}): {err}`)
		if string.find(tostring(err), "API", 1, true) or string.find(tostring(err), "Studio", 1, true) then return end
		task.wait(2 ^ tentativa)
	end
end

-- ===================== visual =====================
local function limites(nome: string, larguraBraco: number): (Vector3, Vector3)
	local L = Aparencia.LIMITES
	if nome == "cabeca" then return L.cabeca.min, L.cabeca.max end
	if nome == "tronco" then return L.tronco.min, L.tronco.max end
	if nome == "pernaE" or nome == "pernaD" then return L.perna.min, L.perna.max end
	local h = larguraBraco / 2
	return Vector3.new(-h, L.braco.min.Y, L.braco.min.Z), Vector3.new(h, L.braco.max.Y, L.braco.max.Z)
end

local function aplicar(char: Model, c: Aparencia)
	local vis = Aparencia.montar(c)
	local bc = char:FindFirstChildOfClass("BodyColors")
	if not bc then
		local novo = Instance.new("BodyColors")
		novo.Parent = char
		bc = novo
	end
	assert(bc)
	bc.HeadColor3 = vis.pele
	bc.LeftArmColor3 = vis.pele
	bc.RightArmColor3 = vis.pele
	bc.TorsoColor3 = vis.camisa
	bc.LeftLegColor3 = vis.calca
	bc.RightLegColor3 = vis.calca

	local antigo = char:FindFirstChild("Visual")
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Visual"
	for nome, lista in vis.partes do
		local parte = char:FindFirstChild(Aparencia.PARTE_R6[nome])
		if parte and parte:IsA("BasePart") then
			local mn, mx = limites(nome, vis.larguraBraco)
			local esc = parte.Size / (mx - mn)
			local centro = (mn + mx) / 2
			local quadro = parte.CFrame * GIRO * CFrame.new(-centro * esc)
			for _, cx in lista do
				Caixas.criar(cx, quadro, esc, parte, pasta)
			end
		end
	end
	pasta.Parent = char
end

-- ===================== modelo base R6 com cabeça em cubo =====================
local function criarStarterCharacter()
	local velho = StarterPlayer:FindFirstChild("StarterCharacter")
	if velho then velho:Destroy() end
	local desc = Instance.new("HumanoidDescription")
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
	m.Name = "StarterCharacter"
	for _, d in m:GetDescendants() do
		if d:IsA("Accessory") or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("Decal") then
			d:Destroy()
		end
	end
	local cabeca = m:FindFirstChild("Head")
	local tronco = m:FindFirstChild("Torso")
	if cabeca and cabeca:IsA("BasePart") then
		for _, f in cabeca:GetChildren() do
			if f:IsA("SpecialMesh") or f:IsA("Decal") then f:Destroy() end
		end
		cabeca.Size = Vector3.one * Config.CABECA_STUDS
	end
	if tronco then
		local pescoco = tronco:FindFirstChild("Neck")
		if pescoco and pescoco:IsA("Motor6D") then
			pescoco.C1 = CFrame.new(0, -Config.CABECA_STUDS / 2, 0) * pescoco.C1.Rotation
		end
	end
	m.Parent = StarterPlayer
end

local function nascer(j: Player)
	if j.Parent then
		j:LoadCharacter()
	end
end

local function aoEntrar(j: Player)
	dados[j] = carregar(j)
	j:SetAttribute("Aparencia", HttpService:JSONEncode(dados[j]))
	j.CharacterAdded:Connect(function(char)
		aplicar(char, Personagens.obter(j))
		local hum = char:WaitForChild("Humanoid") :: Humanoid
		hum.Died:Connect(function()
			task.delay(Config.RESPAWN_SEGUNDOS, nascer, j)
		end)
		for _, f in ouvintesNasceu do task.spawn(f, j, char) end
	end)
	nascer(j)
end

function Personagens.init()
	Rede.on("AtualizarAparencia", Config.INTERVALO_APARENCIA, function(j: Player, bruto: any)
		local c = Aparencia.validar(bruto)
		dados[j] = c
		alterado[j] = true
		j:SetAttribute("Aparencia", HttpService:JSONEncode(c))
		local char = j.Character
		if char then aplicar(char, c) end
		for _, f in ouvintesMudou do task.spawn(f, j, c) end
	end)
end

function Personagens.start()
	criarStarterCharacter()
	Players.PlayerAdded:Connect(aoEntrar)
	for _, j in Players:GetPlayers() do task.spawn(aoEntrar, j) end
	Players.PlayerRemoving:Connect(function(j)
		salvar(j)
		dados[j] = nil
		alterado[j] = nil
	end)
	game:BindToClose(function()
		for _, j in Players:GetPlayers() do task.spawn(salvar, j) end
		task.wait(3)
	end)
	-- salvamento periódico de quem mudou o visual
	while true do
		task.wait(30)
		for j in alterado do task.spawn(salvar, j) end
	end
end

return Personagens
