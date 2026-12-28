--!strict
-- Roupas e clima (decididos NO SERVIDOR).
--   Vestir: USAR uma roupa do inventário (Shared/RoupaModelo) veste no lugar dela (camisa, jaqueta, calça, calçado);
--   a que estava ali volta para o inventário. Tirar: aba ROUPAS do inventário (remote "Roupa"). A roupa aparece no
--   corpo (caixas soldadas por cima do personagem). Morreu: as roupas caem no chão onde ele morreu.
--   As funções somadas viram atributos no personagem: RoupaCalor, RoupaFrio, RoupaDefesa (mordida/corte, o Coletes
--   desconta), RoupaBolsos (o Inventario soma nos espaços), RoupaVel e RoupaFolego (o Sobrevivencia usa).
--   Clima: a temperatura segue o relógio (workspace "Temperatura", em °C). Para cada jogador: calor/frio do ambiente
--   (menos ABRIGO se tiver teto em cima) menos a proteção da roupa = atributos "Calor" e "Frio" (níveis, 0 = bem).
--   Calor: sede cai mais rápido, fôlego volta devagar, a vida não volta sozinha; acima de 3,5 insolação (perde vida).
--   Frio: fome cai mais rápido, a partir de 2 treme e anda mais devagar, a vida não volta; acima de 3,5 hipotermia.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Corpo = require(ReplicatedStorage.Shared.Corpo)
local Config = require(Shared.Config)
local Genetica = require(Shared.Genetica) -- bônus dos genes (sem gene: 1)
local Aparencia = require(Shared.Aparencia)
local RoupaModelo = require(Shared.RoupaModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Inventario = require(script.Parent.Inventario)
local Sobrevivencia = require(script.Parent.Sobrevivencia)
local Fogueiras = require(script.Parent.Fogueiras)

local Roupas = {}

local LUGARES = RoupaModelo.LUGARES

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

local function vestida(char: Model, lugar: string): string?
	return char:GetAttribute("Roupa_" .. lugar) :: string?
end

-- limites de pixels de cada parte (os braços dependem da largura do braço do personagem)
local function limites(nome: string, w: number): (Vector3, Vector3)
	local L = Aparencia.LIMITES
	if nome == "tronco" then return L.tronco.min, L.tronco.max end
	if nome == "cabeca" then return L.cabeca.min, L.cabeca.max end
	if nome == "bracoE" or nome == "bracoD" then
		return Vector3.new(-w / 2, L.braco.min.Y, L.braco.min.Z), Vector3.new(w / 2, L.braco.max.Y, L.braco.max.Z)
	end
	return L.perna.min, L.perna.max
end

-- desenha (ou apaga) a roupa do `lugar` em cima do corpo
local function desenhar(j: Player, char: Model, lugar: string)
	local antiga = char:FindFirstChild("Roupa_" .. lugar)
	if antiga then antiga:Destroy() end
	local id = vestida(char, lugar)
	if not id then return end
	local w = if Personagens.obter(j).sexo == "f" then 3 else 4
	local partes = RoupaModelo.montar(id, w)
	local pasta = Instance.new("Folder")
	pasta.Name = "Roupa_" .. lugar
	for nome, lista in partes do
		local parte = (Aparencia.PARTE_R6 :: { [string]: string })[nome]
		if not parte or #lista == 0 then continue end
		local mn, mx = limites(nome, w)
		Corpo.vestir(char, parte, lista, mn, mx, pasta, Caixas.criar)
	end
	pasta.Parent = char
end

-- soma as funções das roupas vestidas
local function recalcular(j: Player, char: Model)
	local calor, frio, defesa, bolsos, vel, folego = 0, 0, 0, 0, 0, 1
	for _, lugar in LUGARES do
		local r = RoupaModelo.POR_ID[vestida(char, lugar) or ""]
		if r then
			calor += r.calor
			frio += r.frio
			defesa += r.defesa
			bolsos += r.bolsos
			vel += r.vel
			folego *= r.folego
		end
	end
	char:SetAttribute("RoupaCalor", calor)
	char:SetAttribute("RoupaFrio", frio)
	char:SetAttribute("RoupaDefesa", math.min(defesa, Config.ROUPA_DEFESA_MAX))
	char:SetAttribute("RoupaBolsos", bolsos)
	char:SetAttribute("RoupaVel", vel)
	char:SetAttribute("RoupaFolego", folego)
	Inventario.atualizarEspacos(j)
end

-- USAR uma roupa: veste; a que estava no lugar volta para o inventário (depois que este item sair dele)
local function vestir(j: Player, char: Model, id: string): boolean
	local r = RoupaModelo.POR_ID[id]
	if not r then return false end
	local antes = vestida(char, r.lugar)
	char:SetAttribute("Roupa_" .. r.lugar, id)
	desenhar(j, char, r.lugar)
	task.defer(function()
		recalcular(j, char)
		if antes then
			if Inventario.adicionar(j, antes, 1) <= 0 then
				local raiz = char:FindFirstChild("HumanoidRootPart")
				if raiz and raiz:IsA("BasePart") then Inventario.largarNoChao(raiz.Position + raiz.CFrame.LookVector * 3, antes, 1) end
			end
		end
	end)
	aviso(j, `VESTIU: {string.upper(r.nome)}`)
	return true
end

local function tirar(j: Player, lugar: any)
	local char = j.Character
	if not char or typeof(lugar) ~= "string" or not table.find(LUGARES, lugar) then return end
	local id = vestida(char, lugar)
	if not id then return end
	if Inventario.cabe(j, id) <= 0 then
		aviso(j, "INVENTÁRIO CHEIO: NÃO DÁ PARA TIRAR")
		return
	end
	char:SetAttribute("Roupa_" .. lugar, nil)
	desenhar(j, char, lugar)
	Inventario.adicionar(j, id, 1)
	recalcular(j, char) -- se perdeu bolsos, o que não couber cai no chão
end

-- ===================== clima =====================
local function temperatura(h: number): number
	local base = 18 + 14 * math.cos((h - 14) / 24 * 2 * math.pi) -- 14h ~32°C, 2h ~4°C
	-- chuva e nuvem esfriam (Systems/Tempo)
	local chuva = workspace:GetAttribute("Chuva") :: number? or 0
	local nuvem = workspace:GetAttribute("Nuvem") :: number? or 0
	return base - Config.CHUVA_TEMPERATURA * math.max(chuva, nuvem * 0.5)
end

-- quanto da chuva a roupa vestida segura (a melhor peça de cima + um pouco das outras)
local function impermeavel(char: Model): number
	local melhor, resto = 0, 0
	for _, lugar in LUGARES do
		local v = RoupaModelo.IMPERMEAVEL[vestida(char, lugar) or ""] or 0
		if v > melhor then
			resto += melhor * 0.3
			melhor = v
		else
			resto += v * 0.3
		end
	end
	return math.min(0.95, melhor + resto)
end

local filtroTeto = RaycastParams.new()
filtroTeto.IgnoreWater = true
filtroTeto.FilterType = Enum.RaycastFilterType.Exclude

local function abrigado(char: Model): boolean
	local cabeca = char:FindFirstChild("Head")
	if not cabeca or not cabeca:IsA("BasePart") then return false end
	local ignorar: { Instance } = { char }
	for _, nome in { "Motos", "Zumbis", "Itens" } do
		local f = workspace:FindFirstChild(nome)
		if f then table.insert(ignorar, f) end
	end
	filtroTeto.FilterDescendantsInstances = ignorar
	local res = workspace:Raycast(cabeca.Position, Vector3.new(0, 80, 0), filtroTeto)
	return res ~= nil and res.Instance.Anchored
end

local ultimoAviso: { [Player]: string } = {}

local function passoClima(dt: number)
	local T = temperatura(Lighting.ClockTime)
	workspace:SetAttribute("Temperatura", math.floor(T + 0.5))
	local calorAmb = math.max(0, (T - Config.CALOR_INICIO) / Config.CLIMA_PASSO)
	local frioAmb = math.max(0, (Config.FRIO_INICIO - T) / Config.CLIMA_PASSO)
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then continue end
		local teto = abrigado(char)
		local a = if teto then Config.CLIMA_ABRIGO else 0
		-- molhado: na chuva sem teto molha (menos com capa/parka); fora dela seca (mais rápido no calor e no abrigo)
		local chuva = workspace:GetAttribute("Chuva") :: number? or 0
		local molhado = char:GetAttribute("Molhado") :: number? or 0
		if chuva > 0.05 and not teto then
			molhado = math.min(100, molhado + Config.MOLHAR * chuva * (1 - impermeavel(char)) * dt)
		else
			molhado = math.max(0, molhado - Config.SECAR * (1 + calorAmb * 0.5 + (if teto then 1 else 0)) * dt)
		end

		-- fogueira perto: esquenta e seca a roupa
		local raizC = char:FindFirstChild("HumanoidRootPart")
		local aq = if raizC and raizC:IsA("BasePart") then Fogueiras.calor(raizC.Position) else 0
		if aq > 0 then molhado = math.max(0, molhado - Config.FOGUEIRA_SECA * (aq / Config.FOGUEIRA_CALOR) * dt) end
		local aquecendo = if aq > 0.6 then true else nil
		if char:GetAttribute("Aquecendo") ~= aquecendo then char:SetAttribute("Aquecendo", aquecendo) end
		local encharcado = molhado / 100
		local m = math.floor(molhado)
		if char:GetAttribute("Molhado") ~= m then char:SetAttribute("Molhado", m) end
		local calor = math.max(0, calorAmb + aq * 0.4 - a - (char:GetAttribute("RoupaCalor") :: number? or 0) - encharcado)
		local frio = math.max(0, frioAmb + encharcado * Config.MOLHADO_FRIO - aq - a - Config.FRIO_BASE - (char:GetAttribute("RoupaFrio") :: number? or 0))
		-- parado na chuva forte: bebe a água que cai
		if chuva > 0.4 and not teto and hum.MoveDirection.Magnitude < 0.1 then
			if Sobrevivencia.beberChuva(char, Config.BEBER_CHUVA * chuva * dt) and ultimoAviso[j] ~= "chuva" then
				ultimoAviso[j] = "chuva"
				aviso(j, "BEBENDO ÁGUA DA CHUVA")
			end
		end
		local gene = Genetica.fator(char, "clima")
		calor, frio = calor * gene, frio * gene
		calor = math.floor(calor * 10 + 0.5) / 10
		frio = math.floor(frio * 10 + 0.5) / 10
		if char:GetAttribute("Calor") ~= calor then char:SetAttribute("Calor", calor) end
		if char:GetAttribute("Frio") ~= frio then char:SetAttribute("Frio", frio) end
		if char:GetAttribute("Abrigado") ~= teto then char:SetAttribute("Abrigado", teto) end
		if calor > 3.5 then hum:TakeDamage(Config.CALOR_DANO * dt) end
		if frio > 3.5 then hum:TakeDamage(Config.FRIO_DANO * dt) end
		-- avisos quando muda de faixa
		local faixa = if calor > 3.5 then "INSOLAÇÃO: PROCURE SOMBRA E TIRE A JAQUETA"
			elseif calor >= 2 then "MUITO CALOR: ROUPA LEVE OU SOMBRA"
			elseif frio > 3.5 then "HIPOTERMIA: VISTA ALGO QUENTE OU ENTRE NUM PRÉDIO"
			elseif frio >= 2 then "MUITO FRIO: VISTA UMA JAQUETA"
			else ""
		if faixa ~= (ultimoAviso[j] or "") then
			ultimoAviso[j] = faixa
			if faixa ~= "" then aviso(j, faixa) end
		end
	end
end

function Roupas.init()
	for _, r in RoupaModelo.LISTA do
		Inventario.definirUso(r.id, function(j: Player, char: Model): boolean
			return vestir(j, char, r.id)
		end)
	end
	Rede.on("Roupa", 0.3, function(j: Player, acao: any, lugar: any)
		if acao == "tirar" then tirar(j, lugar) end
	end)
	Personagens.aoNascer(function(j: Player, char: Model)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum or not hum:IsA("Humanoid") then return end
		recalcular(j, char)
		hum.Died:Connect(function()
			-- as roupas ficam no chão onde morreu (outro sobrevivente pode pegar)
			local raiz = char:FindFirstChild("HumanoidRootPart")
			if not raiz or not raiz:IsA("BasePart") then return end
			for k, lugar in LUGARES do
				local id = vestida(char, lugar)
				if id then
					local a = k * math.pi / 2
					Inventario.largarNoChao(raiz.Position + Vector3.new(math.cos(a) * 2, 0, math.sin(a) * 2), id, 1)
				end
			end
		end)
	end)
	-- mudou a aparência (o braço feminino é mais fino): redesenha as roupas
	Personagens.aoMudar(function(j: Player)
		local char = j.Character
		if not char then return end
		for _, lugar in LUGARES do desenhar(j, char, lugar) end
	end)
	Players.PlayerRemoving:Connect(function(j) ultimoAviso[j] = nil end)
end

function Roupas.start()
	while true do
		local dt = task.wait(1)
		passoClima(dt)
	end
end

return Roupas
