--!strict
-- As ondas: cada noite é uma onda (Ciclo diz quando), o dia é a preparação. A onda tem um número certo de zumbis
-- (Shared/OndasRegra), que chegam em 3 levas, de lados diferentes. Matou todos: a onda está limpa e o resto da noite passa
-- depressa. Amanheceu: quem sobrou foge (Systems/Zumbis). De manhã cai uma caixa de suprimentos no pátio da escola, melhor
-- a cada onda e melhor ainda se a onda foi limpa. A tela dos jogadores lê os atributos do workspace:
--   Onda (número), OndaRestam, OndaTotal, OndaLimpa, OndaAviso ("tipo|texto": Controllers/HudCiclo mostra bem grande).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local LootRaro = require(Shared.LootRaro)
local OndasRegra = require(Shared.OndasRegra)
local ChefesModelo = require(Shared.ChefesModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Ciclo = require(script.Parent.Ciclo)
local Inventario = require(script.Parent.Inventario)
local Tempo = require(script.Parent.Tempo)
local Chefes = require(script.Parent.Chefes)
local Terno = require(script.Parent.Terno)
local Zumbis = require(script.Parent.Zumbis)
local Personagens = require(script.Parent.Personagens)
local Genetica = require(script.Parent.Genetica)

local Ondas = {}

type Onda = {
	n: number, plano: OndasRegra.Plano,
	leva: number, nascidos: number, mortos: number,
	vivos: { [Model]: boolean },
	lados: { number }, -- de que direção vem a leva (radianos)
	proxNascer: number, vazioEm: number?, chefe: ChefesModelo.Chefe?, faltaChefe: number, limpa: boolean,
}
local rng = Random.new()
local onda: Onda? = nil

local function avisar(tipo: string, texto: string)
	workspace:SetAttribute("OndaAviso", nil) -- o mesmo texto de novo também avisa
	workspace:SetAttribute("OndaAviso", tipo .. "|" .. texto)
end

local function publicar(o: Onda)
	local restam = math.max(0, o.plano.total - o.mortos)
	if workspace:GetAttribute("OndaRestam") ~= restam then workspace:SetAttribute("OndaRestam", restam) end
end

-- ===== caixa de suprimentos: desce de paraquedas e vira um esconderijo destrancado =====
local PANO, PANO2, CORDA = Color3.fromHex("#c9442e"), Color3.fromHex("#e9e2d0"), Color3.fromHex("#3a3226")
local function cairCaixa(pos: Vector3, n: number, limpa: boolean)
	local m = Instance.new("Model")
	m.Name = "CaixaCaindo"
	local raiz = Instance.new("Part")
	raiz.Name = "Base"
	raiz.Anchored = true
	raiz.CanCollide, raiz.CanQuery, raiz.CanTouch = false, false, false
	raiz.Transparency = 1
	raiz.Size = Vector3.one
	local giro = rng:NextNumber(0, math.pi * 2)
	local alto = CFrame.new(pos + Vector3.new(0, 70, 0)) * CFrame.Angles(0, giro, 0)
	raiz.CFrame = alto
	raiz.Parent = m
	m.PrimaryPart = raiz
	local function bloco(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3)
		Caixas.criar({ o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = Enum.Material.Fabric }, alto, Vector3.one, raiz, m)
	end
	for _, cx in LootRaro.fechado() do Caixas.criar(cx, alto, Vector3.one, raiz, m) end
	for i = -2, 2 do -- o paraquedas em gomos, mais alto no meio
		bloco(i * 2.2 - 1.1, 9 - math.abs(i) * 0.9, -4, 2.2, 0.7, 8, if i % 2 == 0 then PANO else PANO2)
	end
	for _, x in { -4.6, -1.6, 1.5, 4.5 } do
		for _, z in { -3, 2.9 } do bloco(x * 0.62, 1.6, z * 0.62, 0.1, 6.6, 0.1, CORDA) end
	end
	local luz = Instance.new("PointLight")
	luz.Color, luz.Range, luz.Brightness = Color3.fromRGB(255, 80, 50), 30, 2
	luz.Parent = raiz
	m.Parent = workspace
	local t0, tempo = os.clock(), Config.ONDA_CAIXA_QUEDA
	while os.clock() - t0 < tempo and m.Parent do
		local k = (os.clock() - t0) / tempo
		local balanco = math.sin(k * 14) * 0.12 * (1 - k)
		raiz.CFrame = alto * CFrame.new(balanco * 12, -70 * k, 0) * CFrame.Angles(0, 0, balanco)
		RunService.Heartbeat:Wait()
	end
	m:Destroy()
	local epico = math.min(0.08 + 0.04 * n, 0.6) + (if limpa then 0.15 else 0)
	Inventario.esconderijo(pos, false, {
		nome = `Suprimentos da onda {n}`, premios = math.min(2 + math.floor(n / 3), 5) + (if limpa then 1 else 0),
		epico = epico, garantido = n % 5 == 0,
	})
end

-- um canto livre no meio do pátio (longe do ponto de nascer), no chão de verdade
local function lugarDaCaixa(): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	local p = Vector3.new(math.cos(a) * 14, 0, math.sin(a) * 14)
	local res = workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -40, 0))
	return if res and res.Position.Y < 3 then res.Position else p
end

-- ===== a onda =====
local function novaLeva(o: Onda)
	o.leva += 1
	o.vazioEm = nil
	-- 2 lados por leva (3 da onda 6 em diante); na especial, um só a noite toda
	if o.plano.especial == "lado" and #o.lados > 0 then return end
	local quantos = if o.plano.especial == "lado" then 1 elseif o.n >= 6 then 3 else 2
	local a = rng:NextNumber(0, math.pi * 2)
	o.lados = {}
	for i = 1, quantos do table.insert(o.lados, a + (i - 1) * math.pi * 2 / quantos + rng:NextNumber(-0.4, 0.4)) end
	if o.plano.especial == "neblina" then Tempo.forcar("neblina") end
	if o.leva > 1 then
		avisar(if o.chefe and o.leva == 2 then "chefe" else "leva", if o.chefe and o.leva == 2 then o.chefe.nome elseif o.leva == #OndasRegra.LEVAS then "ÚLTIMA LEVA" else "MAIS ZUMBIS CHEGANDO")
	end
end

local function comecar(n: number)
	local plano = OndasRegra.plano(n, math.max(1, Personagens.emJogo()))
	local chefe = if plano.chefe then ChefesModelo.daOnda(n) else nil
	local o: Onda = {
		n = n, plano = plano, leva = 0, nascidos = 0, mortos = 0, vivos = {}, lados = {}, proxNascer = 0, vazioEm = nil,
		chefe = chefe, faltaChefe = if chefe then chefe.quantos or 1 else 0, limpa = false,
	}
	onda = o
	workspace:SetAttribute("Onda", n)
	workspace:SetAttribute("OndaTotal", plano.total)
	workspace:SetAttribute("OndaLimpa", nil)
	publicar(o)
	avisar("comeca", `ONDA {n}\n` .. (if n == OndasRegra.ULTIMA then "A ÚLTIMA" elseif chefe then "CHEFE: " .. chefe.nome elseif plano.especial then OndasRegra.NOME[plano.especial] else "ELES ESTÃO VINDO"))
	novaLeva(o)
end

local function nascer(o: Onda, tipo: string, perto: Vector3?)
	local p = o.plano
	local chefe = o.chefe ~= nil and tipo == ChefesModelo.id(o.n)
	local op: Zumbis.Opcoes = {
		vida = if chefe then 1 + 0.45 * math.max(0, Personagens.emJogo() - 1) else p.vida, velocidade = if chefe then 1 else p.velocidade,
		dano = if chefe then 1 else p.dano, blindado = not chefe and tipo ~= "brutamontes" and rng:NextNumber() < p.blindado,
	}
	local m = if perto then Zumbis.criar(tipo, perto, true, op) else Zumbis.nascerDaOnda(tipo, o.lados[rng:NextInteger(1, #o.lados)], if p.especial == "lado" then 0.5 else 0.7, op)
	if not m then return false end -- não achou lugar: tenta na próxima
	o.nascidos += 1
	o.vivos[m] = true
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.Died:Once(function()
		if not o.vivos[m] then return end
		o.vivos[m] = nil
		o.mortos += 1
		if onda == o then publicar(o) end
	end)
	return true
end

local function passo(o: Onda, agora: number)
	if o.limpa then return end
	local vivos = 0
	for m in o.vivos do
		if m.Parent then
			vivos += 1
		else -- sumiu sem morrer (ficou longe demais): volta para a fila
			o.vivos[m] = nil
			o.nascidos -= 1
			if m:GetAttribute("Chefe") then o.faltaChefe += 1 end
		end
	end
	local total = o.plano.total
	if o.mortos >= total then
		o.limpa = true
		workspace:SetAttribute("OndaLimpa", true)
		avisar("limpa", `ONDA {o.n} LIMPA!\nDESCANSE ATÉ O SOL NASCER`)
		Ciclo.acelerar(Config.ONDA_LIMPA_RAPIDO)
		Terno.sair()
		return
	end
	local pode = OndasRegra.ateLeva(total, o.leva)
	if o.leva < #OndasRegra.LEVAS then
		local parte = ((Lighting.ClockTime - 18.5) % 24) / 12
		if o.nascidos >= pode and vivos == 0 then -- mataram a leva: a próxima vem antes da hora, depois de um respiro
			o.vazioEm = o.vazioEm or agora
		else
			o.vazioEm = nil
		end
		if parte >= OndasRegra.LEVAS[o.leva + 1] or (o.vazioEm and agora - (o.vazioEm :: number) > Config.ONDA_RESPIRO) then
			novaLeva(o)
			pode = OndasRegra.ateLeva(total, o.leva)
		end
	end
	if o.nascidos >= math.min(4, total) then Terno.cuidar(o.n, o.lados[1]) end -- o Paciente Zero vem atrás dos primeiros, em toda onda
	if agora < o.proxNascer or o.nascidos >= pode or vivos >= o.plano.juntos then return end
	o.proxNascer = agora + Config.ONDA_INTERVALO
	if o.faltaChefe > 0 and o.leva >= 2 then
		if nascer(o, ChefesModelo.id(o.n)) then o.faltaChefe -= 1 end
	else
		nascer(o, OndasRegra.sortear(o.plano.tipos, rng:NextNumber()))
	end
end

local function terminar(o: Onda)
	onda = nil
	workspace:SetAttribute("OndaRestam", nil)
	workspace:SetAttribute("OndaLimpa", nil)
	if o.n >= OndasRegra.ULTIMA then
		-- a 100 limpa: ganharam, e a próxima noite recomeça da 1; se só sobreviveram, a 100 vem de novo
		avisar("sobreviveu", if o.limpa then "VOCÊS VENCERAM\nAS 100 ONDAS" else "AMANHECEU\nMAS A ONDA 100 VAI VOLTAR")
		Ciclo.proximaOnda(if o.limpa then 1 else OndasRegra.ULTIMA)
		Terno.novaPartida()
	else
		avisar("sobreviveu", `AMANHECEU\nONDA {o.n} SOBREVIVIDA`)
	end
	Genetica.premiarOnda(o.n, o.limpa) -- quem está vivo ganha rolagem
	if #Players:GetPlayers() == 0 then return end
	task.delay(4, function()
		for _, j in Players:GetPlayers() do Inventario.aviso(j, "SUPRIMENTOS CAINDO NO PÁTIO DA ESCOLA") end
		cairCaixa(lugarDaCaixa(), o.n, o.limpa)
	end)
end

-- chefe chamando ajuda: entram na conta da onda
local function reforcar(pos: Vector3): boolean
	local o = onda
	if not o or o.limpa then return false end
	local vivos = 0
	for m in o.vivos do
		if m.Parent then vivos += 1 end
	end
	if vivos >= o.plano.juntos then return true end -- já tem gente demais
	if nascer(o, OndasRegra.sortear(o.plano.tipos, rng:NextNumber()), pos) then
		o.plano.total += 1
		workspace:SetAttribute("OndaTotal", o.plano.total)
		publicar(o)
	end
	return true
end

function Ondas.init()
	Chefes.definirReforco(reforcar)
end

function Ondas.start()
	workspace:SetAttribute("Onda", 0)
	local alerta = false
	while true do
		task.wait(0.2)
		local ciclo = Ciclo.estado()
		local o = onda
		if ciclo.noite then
			alerta = false
			if not o then
				comecar(ciclo.horda)
			else
				passo(o, os.clock())
			end
		else
			if o then terminar(o) end
			-- alarme pouco antes de anoitecer
			local falta = (18.5 - Lighting.ClockTime) / 12 * Config.DIA_SEGUNDOS
			if falta > Config.ONDA_ALERTA then
				alerta = false
			elseif falta > 0 and not alerta then
				alerta = true
				avisar("alerta", `ONDA {ciclo.horda + 1} CHEGANDO\nVOLTE PARA A ESCOLA`)
			end
		end
	end
end

return Ondas
