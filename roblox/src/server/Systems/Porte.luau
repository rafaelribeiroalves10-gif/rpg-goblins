--!strict
-- Porte das armas: nenhuma arma vai no inventário; elas ficam presas no corpo — mas só se o personagem tiver onde
-- prender (PorteModelo.ANCORAS): cinto com suspensório, colete ou mochila. A faca é o item inicial e vai sempre
-- na bainha da perna. As outras armas se acham pelo mapa:
--   * tem onde prender: vai para o corpo (e para a barra de armas, com saque animado);
--   * não tem: fica PRESA NA MÃO DIREITA (não dá para guardar nem trocar de arma) até achar onde prender;
--     com a mão já ocupada por uma arma presa, não dá para pegar outra que também não tenha onde prender.
--   * o lugar dela já tem outra arma (PorteModelo.lugar): não pega. Dá para largar uma na aba ARMAS.
--   * perdeu o equipamento (o colete quebrou, morreu…): o que não tem mais onde ficar vai para a mão (se estiver
--     livre) ou cai no chão.
-- Também monta os blocos das armas guardadas (pasta "Porte": "Coldres" + uma subpasta por arma + "Granadas");
-- cada cliente esconde localmente a arma que está na mão no momento em que a mão pega nela (saque).
-- Atributo na ferramenta: Presa (true = não tem onde guardar). Ferramentas guardadas enquanto a mão está presa
-- ficam na pasta "ArmasGuardadas" do Player (fora da barra de armas).
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Corpo = require(ReplicatedStorage.Shared.Corpo)
local Config = require(Shared.Config)
local PredioModelo = require(Shared.PredioModelo)
local PorteModelo = require(Shared.PorteModelo)
local GranadaModelo = require(Shared.GranadaModelo)
local Acessorios = require(Shared.Acessorios)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Brilho = require(ServerScriptService.Server.Util.Brilho)
local LootRaro = require(Shared.LootRaro)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Armas = require(script.Parent.Armas)

local Porte = {}

local L = Aparencia.LIMITES.tronco
local rng = Random.new()
local assinaturas: { [Model]: string } = {}
local pastaChao: Folder
-- centro de cada arma (pixels do modelo) para deitar no chão
local CENTRO: { [string]: Vector3 } = {
	pistola = Vector3.new(0, 2, 5), pistola40 = Vector3.new(0, 2, 5), sucata = Vector3.new(0, 2, 5), revolver = Vector3.new(0, 2, 6),
	fuzil = Vector3.new(0, 0, 6), ia2 = Vector3.new(0, 0, 6), escopeta = Vector3.new(0, 0, 5), machado = Vector3.new(0, 0, 17),
	faca = Vector3.new(0, 0, 2), granada = Vector3.new(0, 1.5, 0), giratoria = Vector3.new(0, 0, 10), dupla = Vector3.new(0, 0, 4), sniper = Vector3.new(0, 0, 8), teleguiada = Vector3.new(0, 0, 2), bazuca = Vector3.new(0, 0, 3),
}

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end
local function nome(tipo: string): string
	local d = Armas.DEFS[tipo]
	return string.upper(if d then d.nome else tipo)
end

local function guardadas(j: Player): Folder
	local f = j:FindFirstChild("ArmasGuardadas")
	if f and f:IsA("Folder") then return f end
	local novo = Instance.new("Folder")
	novo.Name = "ArmasGuardadas"
	novo.Parent = j
	return novo
end

-- todas as armas que o jogador tem (na mão, na barra ou guardadas enquanto a mão está presa)
local function ferramentas(j: Player, char: Model): { Tool }
	local r: { Tool } = {}
	local lugares: { Instance } = { char }
	local barra, guard = j:FindFirstChildOfClass("Backpack"), j:FindFirstChild("ArmasGuardadas")
	if barra then table.insert(lugares, barra) end
	if guard then table.insert(lugares, guard) end
	for _, lugar in lugares do
		for _, t in lugar:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Tipo") then table.insert(r, t) end
		end
	end
	return r
end

local function naMao(char: Model): Tool?
	local t = char:FindFirstChildOfClass("Tool")
	return if t and t:GetAttribute("Tipo") then t else nil
end

local function tipoDe(t: Tool): string return t:GetAttribute("Tipo") :: string end

-- onde `tipo` prende agora: a âncora, ou nil e a arma que já ocupa o lugar ("limite" = já tem ARMAS_COSTAS grandes;
-- nil, nil = não tem equipamento)
local function vagaLivre(j: Player, char: Model, tipo: string, e: PorteModelo.Equip, menos: Tool?): (string?, string?)
	local a = PorteModelo.ancora(tipo, e)
	if not a then return nil, nil end
	local grandes = 0
	for _, t in ferramentas(j, char) do
		local outra = tipoDe(t)
		if t == menos or outra == tipo or t:GetAttribute("Presa") then continue end
		local b = PorteModelo.ancora(outra, e)
		if b and PorteModelo.lugar(outra, b) == PorteModelo.lugar(tipo, a) then return nil, outra end
		if b and PorteModelo.GRANDES[outra] then grandes += 1 end
	end
	if PorteModelo.GRANDES[tipo] and grandes >= Config.ARMAS_COSTAS then return nil, "limite" end
	return a, nil
end

-- ===================== armas no chão =====================
local function chaoEm(pos: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar: { Instance } = { pastaChao }
	for _, n in { "Zumbis", "Motos", "Granadas", "Itens" } do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ignorar, f) end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(ignorar, p.Character) end
	end
	rp.FilterDescendantsInstances = ignorar
	local res = workspace:Raycast(pos + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), rp)
	return if res then res.Position else Vector3.new(pos.X, 0, pos.Z)
end

-- armas no chão agora: o que são e como tirar dali (Systems/Terno também pega)
local noChao: { [BasePart]: { tipo: string, acc: { [string]: string }, mun: number?, tirar: () -> () } } = {}

type Acc = { [string]: string } -- encaixe -> acessório (os que vão junto com a arma)
local pegarArma: (j: Player, tipo: string, qtd: number, acc: Acc?, mun: number?) -> number
local armaNoChao: (pos: Vector3, tipo: string, qtd: number, volta: boolean, acc: Acc?, mun: number?, exato: boolean?, nivel: string?, aoPegar: (() -> ())?) -> ()

-- acessórios instalados numa ferramenta
local function accDe(t: Tool): Acc
	local r: Acc = {}
	for _, slot in Acessorios.SLOTS do
		local id = t:GetAttribute("Acc_" .. slot) :: string?
		if id then r[slot] = id end
	end
	return r
end

-- blocos dos acessórios em cima da arma desenhada em `quadroArma` (pixels do modelo com escala `esc`)
local function blocosAcessorios(tipo: string, acc: Acc, quadroArma: CFrame, esc: Vector3, ancora: BasePart, pai: Instance, ancorado: boolean)
	local encaixes = Acessorios.ENCAIXES[tipo]
	if not encaixes then return end
	for slot, id in acc do
		local e = encaixes[slot]
		if not e then continue end
		local q = quadroArma * CFrame.new(e.pos * esc)
		for _, cx in Acessorios.caixas(id, e) do
			local p = Caixas.criar(cx, q, Vector3.one * Acessorios.ESC, ancora, pai)
			if ancorado then p.Anchored = true end
		end
	end
end

local function armaAleatoria(tipo: string, perto: boolean)
	local p = Vector3.zero
	for _ = 1, 10 do -- fora dos prédios
		local ang = rng:NextNumber(0, math.pi * 2)
		local dist = if perto then rng:NextNumber(10, 26) else rng:NextNumber(40, Config.LOOT_RAIO)
		p = Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
		if not PredioModelo.dentro(p, 3) then break end
	end
	armaNoChao(p, tipo, if tipo == "granada" then rng:NextInteger(1, 2) else 1, true)
end

-- arma deitada de lado no chão, com o aviso "segure E"
-- exato: no ponto dado (dentro de ruína, em cima de outro andar); nivel: loot raro (luz e feixe da cor do nível)
armaNoChao = function(pos: Vector3, tipo: string, qtd: number, volta: boolean, acc: Acc?, mun: number?, exato: boolean?, nivel: string?, aoPegar: (() -> ())?)
	local d = Armas.DEFS[tipo]
	if not d then return end
	local chao = if exato then pos else chaoEm(pos)
	local base = Instance.new("Part")
	base.Name = "Arma_" .. tipo
	base.CanQuery = false -- tiro e mira passam pela caixa invisível do item
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.Transparency = 1
	base.Size = Vector3.new(1.6, 0.6, 1.6)
	base.CFrame = CFrame.new(chao + Vector3.new(0, 0.3, 0))
	local a = rng:NextNumber(0, math.pi * 2)
	-- deitada: a grossura do modelo (x) para cima
	local quadro = CFrame.fromMatrix(chao + Vector3.new(0, 0.18, 0), Vector3.yAxis, Vector3.new(math.cos(a), 0, math.sin(a)))
		* CFrame.new(-(CENTRO[tipo] or Vector3.zero) * d.esc)
	for _, lista in d.partes() do
		for _, cx in lista do Caixas.criar(cx, quadro, d.esc, base, base).Anchored = true end
	end
	if acc then blocosAcessorios(tipo, acc, quadro, d.esc, base, base, true) end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = `Pegar {d.nome}` .. (if qtd > 1 then ` x{qtd}` else "")
	prompt.ObjectText = if nivel then `Arma {LootRaro.NOME[nivel] or ""}` else "Arma no chão"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	local resto = qtd
	prompt.Triggered:Connect(function(j: Player)
		if resto <= 0 or not base.Parent then return end
		local pegou = pegarArma(j, tipo, resto, acc, mun)
		if pegou <= 0 then return end
		resto -= pegou
		if resto > 0 then
			prompt.ActionText = `Pegar {d.nome} x{resto}`
			return
		end
		base:Destroy()
		if aoPegar then aoPegar() elseif volta then task.delay(Config.ARMA_VOLTA, armaAleatoria, tipo, false) end
	end)
	if tipo ~= "granada" then
		noChao[base] = { tipo = tipo, acc = acc or {}, mun = mun, tirar = function()
			resto = 0
			base:Destroy()
			if aoPegar then aoPegar() elseif volta then task.delay(Config.ARMA_VOLTA, armaAleatoria, tipo, false) end
		end }
		base.Destroying:Connect(function() noChao[base] = nil end)
	end
	base.Parent = pastaChao
	if nivel then Brilho.por(base, nivel) end
	if not volta and not aoPegar then Debris:AddItem(base, if nivel then Config.RARO_SOME else Config.ITEM_LARGADO_SOME) end
end

-- arma rara (esconderijo do ninho): já com acessórios, no ponto exato, com brilho
function Porte.armaRara(pos: Vector3, tipo: string, acc: Acc?, nivel: string)
	armaNoChao(pos, tipo, 1, false, acc, nil, true, nivel)
end

-- arma que mora num lugar (quartel): no ponto exato; quando pegam, sorteia outra ali depois de `espera` segundos
function Porte.armaFixa(pos: Vector3, sortear: () -> (string, number), espera: number)
	local tipo, qtd = sortear()
	armaNoChao(pos, tipo, qtd, false, nil, nil, true, nil, function() task.delay(espera, Porte.armaFixa, pos, sortear, espera) end)
end

-- ===================== blocos das armas guardadas =====================
local function contarGranadas(t: Tool?): number
	return if t then math.min(3, t:GetAttribute("Municao") :: number? or 0) else 0
end

local function montarGranadas(char: Model, t: Tool?)
	local tronco, q = Corpo.ancora(char, "Torso", PorteModelo.vagaGranada(1).pos.Y)
	local pasta = char:FindFirstChild("Porte")
	if not tronco or not pasta then return end
	local antigo = pasta:FindFirstChild("Granadas")
	if antigo then antigo:Destroy() end
	local g = Instance.new("Folder")
	g.Name = "Granadas"
	local esc = Config.ARMA_TAMANHO.granada
	local partes = GranadaModelo.montar()
	for i = 1, contarGranadas(t) do
		local sub = Instance.new("Folder")
		sub.Name = tostring(i)
		local quadro = tronco.CFrame * q * PorteModelo.quadro(PorteModelo.vagaGranada(i), esc)
		for _, cx in partes.corpo do Caixas.criar(cx, quadro, esc, tronco, sub) end
		for _, cx in partes.colher do Caixas.criar(cx, quadro, esc, tronco, sub) end
		sub.Parent = g
	end
	g.Parent = pasta
end

-- monta coldres e armas presas (só refaz se mudou o que tem e onde está preso)
local function montar(j: Player, char: Model)
	if not Corpo.tronco(char) then return end
	local e = PorteModelo.equip(char)
	local presas: { [string]: string } = {}
	local granada: Tool? = nil
	local partesAss: { string } = { if e.colete then "c" else "-", if e.mochila then "m" else "-" }
	for _, t in ferramentas(j, char) do
		local tipo = tipoDe(t)
		local a = PorteModelo.ancora(tipo, e)
		if a and not t:GetAttribute("Presa") then
			presas[tipo] = a
			if tipo == "granada" then granada = t end
		end
	end
	local ferrDe: { [string]: Tool } = {}
	for _, t in ferramentas(j, char) do ferrDe[tipoDe(t)] = t end
	for tipo, a in presas do
		local accTxt = {}
		for slot, id in accDe(ferrDe[tipo]) do table.insert(accTxt, slot .. "=" .. id) end
		table.sort(accTxt)
		table.insert(partesAss, tipo .. "@" .. a .. "[" .. table.concat(accTxt, ";") .. "]")
	end
	table.sort(partesAss)
	local ass = table.concat(partesAss, ",") .. "#" .. contarGranadas(granada)
	if assinaturas[char] == ass and char:FindFirstChild("Porte") then return end
	assinaturas[char] = ass
	local antigo = char:FindFirstChild("Porte")
	if antigo then antigo:Destroy() end
	local pasta = Instance.new("Folder")
	pasta.Name = "Porte"
	local coldres = Instance.new("Folder")
	coldres.Name = "Coldres"
	Corpo.vestir(char, "Torso", PorteModelo.montar(presas, e.colete).porte, L.min, L.max, coldres, Caixas.criar)
	coldres.Parent = pasta
	for tipo, a in presas do
		local d = Armas.DEFS[tipo]
		local v = PorteModelo.vaga(tipo, a, e.colete)
		if not d or not v or tipo == "granada" then continue end
		local tronco, q = Corpo.ancora(char, "Torso", v.pos.Y) -- no quadril ou nas costas
		if not tronco then continue end
		local sub = Instance.new("Folder")
		sub.Name = tipo
		local quadro = tronco.CFrame * q * PorteModelo.quadro(v, d.esc)
		for _, lista in d.partes() do
			for _, cx in lista do Caixas.criar(cx, quadro, d.esc, tronco, sub) end
		end
		if ferrDe[tipo] then blocosAcessorios(tipo, accDe(ferrDe[tipo]), quadro, d.esc, tronco, sub, false) end
		sub.Parent = pasta
	end
	pasta.Parent = char
	montarGranadas(char, granada)
end

-- ===================== mão presa =====================
-- com a mão presa, as outras armas saem da barra (não dá para trocar); sem, voltam
local function arrumarBarra(j: Player, char: Model, presa: Tool?)
	local barra = j:FindFirstChildOfClass("Backpack")
	if not barra then return end
	local guard = guardadas(j)
	if presa then
		for _, t in barra:GetChildren() do
			if t:IsA("Tool") and t ~= presa then t.Parent = guard end
		end
	else
		for _, t in guard:GetChildren() do t.Parent = barra end
	end
end

local function prender(j: Player, char: Model, t: Tool)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	t:SetAttribute("Presa", true)
	if t.Parent ~= char then
		if t.Parent ~= j:FindFirstChildOfClass("Backpack") then t.Parent = j:FindFirstChildOfClass("Backpack") end
		hum:EquipTool(t)
	end
	arrumarBarra(j, char, t)
end

-- confere tudo depois de qualquer mudança (pegou arma, ganhou/perdeu equipamento, acabaram as granadas)
local function reavaliar(j: Player, char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	local e = PorteModelo.equip(char)
	local mao = naMao(char)
	local presa: Tool? = nil
	-- granada sem nenhuma: a ferramenta some
	for _, t in ferramentas(j, char) do
		if tipoDe(t) == "granada" and (t:GetAttribute("Municao") :: number? or 0) <= 0 then
			t:Destroy()
			if t == mao then mao = nil end
		end
	end
	if mao then
		if vagaLivre(j, char, tipoDe(mao), e, mao) then
			if mao:GetAttribute("Presa") then
				mao:SetAttribute("Presa", nil)
				aviso(j, `AGORA DÁ PARA GUARDAR {nome(tipoDe(mao))}`)
			end
		else
			mao:SetAttribute("Presa", true)
			presa = mao
		end
	end
	local raiz = char:FindFirstChild("HumanoidRootPart")
	for _, t in ferramentas(j, char) do
		if t == mao or t.Parent == nil or vagaLivre(j, char, tipoDe(t), e, t) then continue end
		if not presa then
			presa = t
			prender(j, char, t)
			aviso(j, `{nome(tipoDe(t))} FOI PARA A MÃO: SEM ONDE PRENDER`)
		else
			-- não tem onde ficar nem mão livre: cai no chão
			local tipo, qtd = tipoDe(t), if tipoDe(t) == "granada" then t:GetAttribute("Municao") :: number? or 1 else 1
			local acc, mun = accDe(t), t:GetAttribute("Municao") :: number?
			t:Destroy()
			if raiz and raiz:IsA("BasePart") then armaNoChao(raiz.Position + raiz.CFrame.RightVector * 2, tipo, qtd, false, acc, mun) end
			aviso(j, `{nome(tipo)} CAIU NO CHÃO: SEM ONDE PRENDER`)
		end
	end
	arrumarBarra(j, char, presa)
	montar(j, char)
end

-- pega uma arma do chão (ou granada do loot/craft). Devolve quanto pegou.
pegarArma = function(j: Player, tipo: string, qtd: number, acc: Acc?, mun: number?): number
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 or not Armas.DEFS[tipo] then return 0 end
	local ja: Tool? = nil
	for _, t in ferramentas(j, char) do
		if tipoDe(t) == tipo then ja = t end
	end
	if ja then
		if tipo ~= "granada" then
			aviso(j, `VOCÊ JÁ TEM {nome(tipo)}`)
			return 0
		end
		local munG, cap = ja:GetAttribute("Municao") :: number? or 0, ja:GetAttribute("Capacidade") :: number? or 0
		local n = math.max(0, math.min(qtd, cap - munG))
		if n <= 0 then
			aviso(j, "BOLSO DE GRANADAS CHEIO")
			return 0
		end
		ja:SetAttribute("Municao", munG + n)
		aviso(j, `+{n} GRANADA`)
		montar(j, char)
		return n
	end
	local ancora, ocupa = vagaLivre(j, char, tipo, PorteModelo.equip(char))
	if ocupa then
		aviso(j, if ocupa == "limite" then `SEM LUGAR NAS COSTAS: SÓ {Config.ARMAS_COSTAS} ARMAS GRANDES (LARGUE UMA NO INVENTÁRIO)`
			else `SEM LUGAR NO CORPO: {nome(ocupa)} JÁ ESTÁ ONDE VAI {nome(tipo)}`)
		return 0
	end
	local mao = naMao(char)
	if not ancora and mao and mao:GetAttribute("Presa") then
		aviso(j, `MÃOS OCUPADAS: {nome(tipo)} PRECISA DE {string.upper(PorteModelo.precisa(tipo))}`)
		return 0
	end
	local t = Armas.criarFerramenta(tipo)
	if acc and next(acc) then -- arma achada com acessórios (caiu de alguém)
		for slot, id in acc do t:SetAttribute("Acc_" .. slot, id) end
		Armas.montarAcessorios(t)
	end
	if tipo ~= "granada" and (Config.MUNICAO :: any)[tipo] then
		-- arma de fogo: vem com as balas que estavam nela (caiu de alguém) ou com o carregador meio cheio (achada)
		local cap = t:GetAttribute("Capacidade") :: number? or 0
		local carga: { number } = Config.ARMA_ACHADA_CARGA
		t:SetAttribute("Municao", math.clamp(mun or math.floor(cap * rng:NextNumber(carga[1], carga[2]) + 0.5), 0, cap))
	end
	local pegou = 1
	if tipo == "granada" then
		pegou = math.min(qtd, t:GetAttribute("Capacidade") :: number? or 3)
		t:SetAttribute("Municao", pegou)
		t:GetAttributeChangedSignal("Municao"):Connect(function()
			-- acabaram: espera a última sair da mão (animação do arremesso) antes de sumir com a ferramenta
			if (t:GetAttribute("Municao") :: number? or 0) <= 0 then task.delay(1.2, reavaliar, j, char) else montar(j, char) end
		end)
	end
	-- presa na mão: se tentar guardar, volta para a mão
	t.AncestryChanged:Connect(function()
		if t:GetAttribute("Presa") and t.Parent == j:FindFirstChildOfClass("Backpack") then
			task.defer(function()
				-- bebendo, comendo ou se tratando: espera acabar para voltar para a mão
				local function ocupado(): boolean -- se tratando, comendo, bebendo ou na metralhadora
					local seat = hum.SeatPart
					return char:GetAttribute("Curando") ~= nil or char:GetAttribute("Bebendo") ~= nil
						or char:GetAttribute("Comendo") ~= nil or (seat ~= nil and seat.Name == "Atirador")
				end
				while ocupado() do
					task.wait(0.1)
					if hum.Health <= 0 or not char.Parent then return end
				end
				if t:GetAttribute("Presa") and t.Parent and t.Parent ~= char and hum.Health > 0 then hum:EquipTool(t) end
			end)
		end
	end)
	local presaAtual = mao and mao:GetAttribute("Presa")
	t.Parent = if presaAtual then guardadas(j) else j:FindFirstChildOfClass("Backpack")
	if ancora then
		aviso(j, `+{nome(tipo)} (PRESA NO {string.upper(PorteModelo.NOME_ANCORA[ancora] or ancora)})`)
	else
		prender(j, char, t)
		aviso(j, `SEM ONDE PRENDER: {nome(tipo)} FICA NA MÃO ATÉ ACHAR {string.upper(PorteModelo.precisa(tipo))}`)
	end
	reavaliar(j, char)
	return pegou
end
Porte.pegarArma = pegarArma

-- ===================== suportes de arma (sistema Suportes) =====================
export type Guardada = { tipo: string, acc: { [string]: string }, mun: number? }

-- tira da mão a arma que o jogador segura, se `aceita` tiver o tipo dela. Sem arma: nil e "vazia"; não serve: nil e "tipo"
function Porte.entregar(j: Player, aceita: { [string]: boolean }): (Guardada?, string?)
	local char = j.Character
	local t = char and naMao(char)
	if not char or not t then return nil, "vazia" end
	local tipo = tipoDe(t)
	if not aceita[tipo] then return nil, "tipo" end
	local g: Guardada = { tipo = tipo, acc = accDe(t), mun = t:GetAttribute("Municao") :: number? }
	t:Destroy()
	reavaliar(j, char) -- solta a mão presa e devolve as outras para a barra
	return g, nil
end

-- a arma no chão mais perto de `pos` que `serve` aceita
function Porte.armaPerto(pos: Vector3, raio: number, serve: (string, Vector3) -> boolean): BasePart?
	local melhor: BasePart?, d = nil, raio
	for base, a in noChao do
		local x = (base.Position - pos).Magnitude
		if x < d and base.Parent and serve(a.tipo, base.Position) then melhor, d = base, x end
	end
	return melhor
end
function Porte.tomar(base: BasePart): Guardada?
	local a = noChao[base]
	if not a or not base.Parent then return nil end
	a.tirar()
	return { tipo = a.tipo, acc = a.acc, mun = a.mun }
end
-- larga no chão com brilho (a arma que ele roubou de alguém volta para quem achar)
function Porte.largar(pos: Vector3, g: Guardada, nivel: string?) armaNoChao(pos, g.tipo, 1, false, g.acc, g.mun, false, nivel) end

-- blocos parados da arma (com os acessórios) em `quadro`
function Porte.desenhar(tipo: string, acc: { [string]: string }, quadro: CFrame, base: BasePart, pai: Instance)
	local d = Armas.DEFS[tipo]
	if not d then return end
	for _, lista in d.partes() do
		for _, cx in lista do Caixas.criar(cx, quadro, d.esc, base, pai).Anchored = true end
	end
	blocosAcessorios(tipo, acc, quadro, d.esc, base, pai, true)
end

-- larga no chão uma arma que está no corpo ou na mão (botão da aba ARMAS); a faca não sai
local function largarArma(j: Player, tipo: any)
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") then return end
	if typeof(tipo) ~= "string" or tipo == "faca" or tipo == "granada" then return end
	for _, t in ferramentas(j, char) do
		if tipoDe(t) ~= tipo then continue end
		if t:GetAttribute("Recarregando") then
			aviso(j, "TERMINE A RECARGA PARA LARGAR")
			return
		end
		local acc, mun = accDe(t), t:GetAttribute("Municao") :: number?
		t:Destroy()
		armaNoChao(raiz.Position + raiz.CFrame.LookVector * 3, tipo, 1, false, acc, mun)
		aviso(j, `LARGOU {nome(tipo)}`)
		reavaliar(j, char)
		return
	end
end

-- remonta as armas guardadas (ex.: mudou acessório)
function Porte.atualizar(j: Player)
	if j.Character then montar(j, j.Character) end
end

function Porte.init()
	pastaChao = Instance.new("Folder")
	pastaChao.Name = "ArmasNoChao"
	pastaChao.Parent = workspace
	Rede.on("LargarArma", 0.4, largarArma)
	Personagens.aoNascer(function(j: Player, char: Model)
		local antigas = j:FindFirstChild("ArmasGuardadas")
		if antigas then antigas:ClearAllChildren() end
		task.defer(montar, j, char)
		local barra = j:WaitForChild("Backpack", 10)
		if barra then -- a faca inicial chega depois: monta quando entra/sai arma da barra
			barra.ChildAdded:Connect(function() task.defer(montar, j, char) end)
			barra.ChildRemoved:Connect(function() task.defer(montar, j, char) end)
		end
		local function mudou() reavaliar(j, char) end
		for _, n in { "Mochila", "Cinto", "Colete" } do
			char:GetAttributeChangedSignal(n):Connect(mudou)
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			-- morreu: as armas (menos a faca) caem onde ele caiu
			hum.Died:Connect(function()
				local raiz = char:FindFirstChild("HumanoidRootPart")
				if not raiz or not raiz:IsA("BasePart") then return end
				for i, t in ferramentas(j, char) do
					local tipo = tipoDe(t)
					if tipo ~= "faca" then
						local qtd = if tipo == "granada" then t:GetAttribute("Municao") :: number? or 1 else 1
						if qtd > 0 then
							armaNoChao(raiz.Position + Vector3.new(math.cos(i) * 2, 0, math.sin(i) * 2), tipo, qtd, false, accDe(t), t:GetAttribute("Municao") :: number?)
						end
					end
				end
			end)
		end
		char.Destroying:Connect(function() assinaturas[char] = nil end)
	end)
end

function Porte.start()
	local perto: { string } = Config.ARMAS_PERTO
	for _, tipo in perto do armaAleatoria(tipo, true) end
	local noMapa: { [string]: number } = Config.ARMAS_NO_MAPA
	for tipo, n in noMapa do
		for _ = 1, n do armaAleatoria(tipo, false) end
	end
end

return Porte
