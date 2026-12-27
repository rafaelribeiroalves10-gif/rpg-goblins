--!strict
-- Personagem R15 quadrado (cabeça em cubo) + visual de sobrevivente, salvo no DataStore.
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
local VisualR6 = require(ServerScriptService.Server.Util.VisualR6)
local Rede = require(script.Parent.Rede)

type Aparencia = Types.Aparencia

local Personagens = {}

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
local function aplicar(char: Model, c: Aparencia)
	local vis = Aparencia.montar(c)
	VisualR6.aplicar(char, vis.partes, { cabeca = vis.pele, bracos = vis.pele, tronco = vis.camisa, pernas = vis.calca }, vis.larguraBraco)
end

-- ===================== modelo base R15 em blocos com cabeça em cubo =====================
local function criarStarterCharacter()
	local velho = StarterPlayer:FindFirstChild("StarterCharacter")
	if velho then velho:Destroy() end
	local m = VisualR6.criarRigR15()
	m.Name = "StarterCharacter"
	m.Parent = StarterPlayer
end

local function nascer(j: Player)
	if j.Parent then
		j:LoadCharacter()
	end
end

-- Tela de entrada (Controllers/Entrada): quem chega só nasce quando aperta JOGAR. Sem personagem ninguém ataca nem tira
-- vida; passado ENTRADA_SEGUNDOS nasce sozinho. Atributo "NaEntrada" no jogador = hora do servidor em que isso acontece.
local naEntrada: { [Player]: boolean } = {}
local function entrar(j: Player)
	if not naEntrada[j] then return end -- já entrou (quem morre renasce direto)
	naEntrada[j] = nil
	-- uns segundos sem levar dano enquanto a tela fecha e o mapa em volta carrega
	j.CharacterAdded:Once(function(char)
		local ff = Instance.new("ForceField")
		ff.Name = "Chegada"
		ff.Visible = false
		ff.Parent = char
		task.delay(Config.ENTRADA_PROTEGE, function() ff:Destroy() end)
	end)
	task.spawn(nascer, j)
	j:SetAttribute("NaEntrada", nil)
end

-- quantos já apertaram JOGAR (a força das ondas não conta quem ainda está na tela de entrada)
function Personagens.emJogo(): number
	local n = 0
	for _, j in Players:GetPlayers() do
		if dados[j] and not naEntrada[j] then n += 1 end
	end
	return n
end

local function aoEntrar(j: Player)
	dados[j] = carregar(j)
	j:SetAttribute("Aparencia", HttpService:JSONEncode(dados[j]))
	j.CharacterAdded:Connect(function(char)
		aplicar(char, Personagens.obter(j))
		local hum = char:WaitForChild("Humanoid") :: Humanoid
		-- sentar: o boneco tem a altura do R6 (a solda do banco para R15 deixaria ele flutuando ou afundado)
		hum.Seated:Connect(function(sentou: boolean, banco: BasePart?)
			local w = if sentou and banco then banco:FindFirstChild("SeatWeld") else nil
			if w and w:IsA("Weld") then w.C1 = CFrame.new(0, -1.5, 0) * w.C1.Rotation end
		end)
		hum.Died:Connect(function()
			task.delay(Config.RESPAWN_SEGUNDOS, nascer, j)
		end)
		for _, f in ouvintesNasceu do task.spawn(f, j, char) end
	end)
	if not j.Parent then return end -- saiu enquanto carregava
	naEntrada[j] = true
	j:SetAttribute("NaEntrada", workspace:GetServerTimeNow() + Config.ENTRADA_SEGUNDOS)
	task.delay(Config.ENTRADA_SEGUNDOS, entrar, j)
end

function Personagens.init()
	Rede.on("Jogar", 0.5, entrar)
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
		naEntrada[j] = nil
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
