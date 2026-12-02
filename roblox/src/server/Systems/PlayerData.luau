--!strict
-- Salvamento do progresso (DataStore com novas tentativas, salvamento automático e ao fechar o servidor)
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)

type Dados = Types.Dados

local PlayerData = {}
local cache: {[Player]: Dados} = {}
local carregado: {[Player]: boolean} = {}
local loja: DataStore? = nil
local aoCarregar: {(Player, Dados) -> ()} = {}

local VERSAO = 1
local function padrao(): Dados
	return {versao = VERSAO, nivel = 1, xp = 0, ouro = 0, kills = 0}
end
-- migra dados velhos para o formato atual (campos novos ganham valor padrão)
local function migrar(d: any): Dados
	local base = padrao()
	if typeof(d) ~= "table" then return base end
	for k, v in base :: any do
		if typeof(d[k]) == typeof(v) then (base :: any)[k] = d[k] end
	end
	base.versao = VERSAO
	return base
end

local function tentar<T>(f: () -> T, tentativas: number): (boolean, T?)
	local espera = 1
	for i = 1, tentativas do
		local ok, r = pcall(f)
		if ok then return true, r end
		warn(("[PlayerData] tentativa %d falhou: %s"):format(i, tostring(r)))
		task.wait(espera)
		espera *= 2
	end
	return false, nil
end

local function chave(p: Player): string
	return "u_" .. p.UserId
end

local function carregar(p: Player)
	local d = padrao()
	if loja then
		local ok, r = tentar(function()
			return (loja :: DataStore):GetAsync(chave(p))
		end, 4)
		if not ok then
			-- não deixa salvar por cima de dados que não conseguimos ler
			p:Kick("Não foi possível carregar seu progresso agora. Tente entrar de novo.")
			return
		end
		d = migrar(r)
	end
	if not p.Parent then return end
	cache[p] = d
	carregado[p] = true
	for _, f in aoCarregar do task.spawn(f, p, d) end
end

local function salvar(p: Player)
	local d = cache[p]
	if not d or not carregado[p] or not loja then return end
	tentar(function()
		return (loja :: DataStore):UpdateAsync(chave(p), function()
			return d
		end)
	end, 3)
end

function PlayerData.get(p: Player): Dados?
	return cache[p]
end

function PlayerData.aoCarregar(f: (Player, Dados) -> ())
	table.insert(aoCarregar, f)
	for p, d in cache do task.spawn(f, p, d) end
end

function PlayerData.init()
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(Config.Salvar.chave)
	end)
	if ok then loja = ds else warn("[PlayerData] DataStore indisponível (no Studio, ligue 'Enable Studio Access to API Services'): o progresso não será salvo.") end
end

function PlayerData.start()
	Players.PlayerAdded:Connect(carregar)
	for _, p in Players:GetPlayers() do task.spawn(carregar, p) end
	Players.PlayerRemoving:Connect(function(p)
		salvar(p)
		cache[p] = nil
		carregado[p] = nil
	end)
	game:BindToClose(function()
		if RunService:IsStudio() and not loja then return end
		local pendentes = 0
		for _, p in Players:GetPlayers() do
			pendentes += 1
			task.spawn(function()
				salvar(p)
				pendentes -= 1
			end)
		end
		local t0 = os.clock()
		while pendentes > 0 and os.clock() - t0 < 25 do task.wait(0.1) end
	end)
	while true do
		task.wait(Config.Salvar.intervalo)
		for _, p in Players:GetPlayers() do task.spawn(salvar, p) end
	end
end

return PlayerData
