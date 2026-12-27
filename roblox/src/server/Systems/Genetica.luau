--!strict
-- Genética (decidida NO SERVIDOR): guarda os genes e as rolagens de cada jogador, sorteia, salva e aplica os bônus.
-- As definições, as chances e as contas são de Shared/Genetica.
--   Cliente -> "Genetica" ("rolar", travas): o cliente só diz quais espaços quer manter.
--   Servidor -> "Genetica" ("resultado", genes, rolagens) ou ("erro", texto).
--   Atributo "Genetica" no jogador (JSON): genes, rolagens e temporaria (não carregou: vale só nesta partida).
--   Atributos "Gene_<efeito>" no personagem: multiplicadores, refeitos do zero a cada nascimento e a cada troca; os
--   sistemas (Vida, Sobrevivencia, Infeccao, Coletes, Armas, Roupas, Rolamento, Zumbis) leem com Genetica.fator.
-- Se o DataStore falhar ao carregar, o jogador usa uma genética temporária e NADA dele é salvo (o que está lá fica).
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regra = require(ReplicatedStorage.Shared.Genetica)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)

local Genetica = {}

local CHAVE_STORE = "FimDoMundo_Genetica_v1"

type Dados = { estado: Regra.Estado, temporaria: boolean, mudou: number, salvo: number } -- mudou/salvo: contadores de mudança
local dados: { [Player]: Dados } = {}
local vidaBase: { [Model]: number } = {}
local entrouEm: { [Player]: number } = {} -- primeira vez que nasceu nesta partida
local rng = Random.new()
local function acaso(): number return rng:NextNumber() end

local store: DataStore? = nil
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(CHAVE_STORE)
	end)
	if ok then store = res else warn("[Genetica] DataStore indisponível: " .. tostring(res)) end
end

local function semApi(erro: any): boolean -- no Studio sem "API Services" ligado não adianta repetir
	local t = tostring(erro)
	return string.find(t, "API", 1, true) ~= nil or string.find(t, "Studio", 1, true) ~= nil
end

-- ===================== salvamento =====================
-- nil = falhou (ou o formato é de uma versão mais nova): genética temporária
local function carregar(j: Player): Regra.Estado?
	local s = store
	if not s then return nil end
	for tentativa = 1, 3 do
		local ok, res = pcall(function()
			return s:GetAsync("u_" .. j.UserId)
		end)
		if ok then
			local e = Regra.lerSalvo(res)
			if not e then warn(`[Genetica] {j.Name}: formato salvo desconhecido, não vou mexer nele`) end
			return e
		end
		warn(`[Genetica] carregar {j.Name} (tentativa {tentativa}): {res}`)
		if semApi(res) then break end
		task.wait(2 ^ tentativa)
	end
	return nil
end

local function salvar(j: Player)
	local s, d = store, dados[j]
	if not s or not d or d.temporaria or d.salvo == d.mudou then return end
	for tentativa = 1, 3 do
		local versao, copia = d.mudou, Regra.paraSalvar(d.estado)
		local ok, err = pcall(function()
			s:SetAsync("u_" .. j.UserId, copia, { j.UserId })
		end)
		if ok then
			d.salvo = versao -- mudou de novo durante a gravação: continua marcado para salvar
			return
		end
		warn(`[Genetica] salvar {j.Name} (tentativa {tentativa}): {err}`)
		if semApi(err) then return end
		task.wait(2 ^ tentativa)
	end
end

-- ===================== efeitos =====================
local function aplicar(j: Player, char: Model)
	local d = dados[j]
	local fatores: { [string]: number } = Regra.fatores(if d then d.estado.genes else {})
	for nome in Regra.EFEITOS do char:SetAttribute("Gene_" .. nome, fatores[nome]) end -- nil apaga o do gene antigo
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local base = vidaBase[char] or hum.MaxHealth
	vidaBase[char] = base
	local nova = base * (fatores.vida or 1)
	if nova == hum.MaxHealth then return end
	local cheia = hum.Health >= hum.MaxHealth - 0.5
	hum.MaxHealth = nova
	hum.Health = if cheia then nova else math.min(hum.Health, nova) -- machucado continua machucado
end

local function publicar(j: Player)
	local d = dados[j]
	if not d then return end
	j:SetAttribute("Genetica", HttpService:JSONEncode({ genes = d.estado.genes, rolagens = d.estado.rolagens, temporaria = d.temporaria }))
end

local function mudou(j: Player, d: Dados)
	d.mudou += 1
	publicar(j)
	if j.Character then aplicar(j, j.Character) end
end

-- ===================== rolagens =====================
local function pedido(j: Player, acao: any, travas: any)
	if acao ~= "rolar" then return end
	local d = dados[j]
	if not d then
		Rede.para(j, "Genetica", "erro", "AINDA CARREGANDO SUA GENÉTICA")
		return
	end
	local custo, motivo = Regra.rolar(d.estado, travas, acaso)
	if not custo then
		Rede.para(j, "Genetica", "erro", motivo)
		return
	end
	mudou(j, d)
	Rede.para(j, "Genetica", "resultado", d.estado.genes, d.estado.rolagens)
end

function Genetica.darRolagens(j: Player, quantas: number, motivo: string)
	local d = dados[j]
	if not d or quantas <= 0 then return end
	local antes = d.estado.rolagens
	Regra.ganhar(d.estado, quantas)
	local ganhou = d.estado.rolagens - antes
	if ganhou <= 0 then return end
	mudou(j, d)
	Rede.para(j, "AvisoInventario", `+{ganhou} {if ganhou == 1 then "ROLAGEM" else "ROLAGENS"} DE GENÉTICA: {motivo}`)
end

-- painel de teste da beta: tira todos os genes
function Genetica.limpar(j: Player)
	local d = dados[j]
	if not d then return end
	d.estado.genes = Regra.novo().genes
	mudou(j, d)
end

-- fim de uma onda (Systems/Ondas): quem está vivo e já estava em jogo ganha rolagem
function Genetica.premiarOnda(onda: number, limpa: boolean)
	for _, j in Players:GetPlayers() do
		local hum = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
		local desde = entrouEm[j]
		if not hum or hum.Health <= 0 or not desde or os.clock() - desde < Regra.PRESENCA_MINIMA then continue end
		Genetica.darRolagens(j, Regra.ROLAGENS_ONDA + (if limpa then Regra.ROLAGENS_LIMPA else 0), `ONDA {onda} {if limpa then "LIMPA" else "SOBREVIVIDA"}`)
	end
end

local function aoEntrar(j: Player)
	local e = carregar(j)
	if not j.Parent then return end -- saiu enquanto carregava
	dados[j] = { estado = e or Regra.novo(), temporaria = e == nil, mudou = 0, salvo = 0 }
	publicar(j)
	if j.Character then aplicar(j, j.Character) end
end

function Genetica.init()
	Rede.on("Genetica", 0.8, pedido)
	Personagens.aoNascer(function(j: Player, char: Model)
		entrouEm[j] = entrouEm[j] or os.clock()
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not hum:IsA("Humanoid") then return end
		char.Destroying:Connect(function() vidaBase[char] = nil end)
		aplicar(j, char)
	end)
end

function Genetica.start()
	Players.PlayerAdded:Connect(aoEntrar)
	for _, j in Players:GetPlayers() do task.spawn(aoEntrar, j) end
	Players.PlayerRemoving:Connect(function(j)
		salvar(j)
		dados[j] = nil
		entrouEm[j] = nil
	end)
	game:BindToClose(function()
		for _, j in Players:GetPlayers() do task.spawn(salvar, j) end
		task.wait(3)
	end)
	-- salvamento periódico de quem mudou
	while true do
		task.wait(30)
		for j, d in dados do
			if d.mudou ~= d.salvo then task.spawn(salvar, j) end
		end
	end
end

return Genetica
