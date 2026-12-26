--!strict
-- O homem de terno: o único zumbi que pensa. Vem atrás de cada chefe (a cada 5 ondas), anda calmo como um jogador e fica
-- longe, comandando. A cada volta ele:
--   * manda na horda: escolhe uma ordem (cercar, pinça, distrair, isolar, recuar...) e avalia depois se deu certo;
--   * usa ferramentas: revólver, granada, machado, kit médico e a tranca do portão da escola;
--   * luta de perto com estilos diferentes (boxe, capoeira, judô, caratê, machado) e desvia de tiro.
-- As escolhas saem de Shared/EstrategiaZumbi, com memória: o que funciona contra vocês volta mais vezes, e ela dura a partida
-- inteira, de uma aparição para a outra. Quase morto, ele vai embora e volta no próximo chefe; na onda 100, fica até o fim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Corpo = require(Shared.Corpo)
local EscolaModelo = require(Shared.EscolaModelo)
local EstrategiaZumbi = require(Shared.EstrategiaZumbi)
local GranadaModelo = require(Shared.GranadaModelo)
local LootRaro = require(Shared.LootRaro)
local MachadoModelo = require(Shared.MachadoModelo)
local RevolverModelo = require(Shared.RevolverModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Armas = require(script.Parent.Armas)
local Coletes = require(script.Parent.Coletes)
local Inventario = require(script.Parent.Inventario)
local Portao = require(script.Parent.Portao)
local Rede = require(script.Parent.Rede)
local Rolamento = require(script.Parent.Rolamento)
local Zumbis = require(script.Parent.Zumbis)

local Terno = {}

local Z = Zumbis.interno
local rng = Random.new()
type V3 = Vector3
type Vivo = {
	m: Model, e: any, onda: number,
	proxOrdem: number, ordem: string?, mortes0: number, vivos0: number, dano: number, -- a ordem em andamento
	proxFerramenta: number, granadas: number, kits: number,
	estilo: string?, proxLuta: number, lutaAte: number,
	proxEsquiva: number, portaoAte: number,
	saindo: number?, -- desde quando está indo embora
	mortesVistas: { number }, -- quando morreram zumbis (últimos 10 s)
	mortesTotal: number,
}
local eu: Vivo? = nil
local onde: number? = nil -- em que onda ele já veio e foi embora
-- o que ele aprendeu nesta partida
local memOrdem, memEstilo, memFerramenta = EstrategiaZumbi.nova(), EstrategiaZumbi.nova(), EstrategiaZumbi.nova()
Terno.memoria = { ordem = memOrdem, estilo = memEstilo, ferramenta = memFerramenta }

local NOME: { [string]: string } = {
	investir = "ATACAR TODOS JUNTOS", cercar = "FECHAR O CERCO", pinca = "VIR PELOS DOIS LADOS", distrair = "DISTRAIR E VIR POR TRÁS",
	isolar = "TODOS EM UM SÓ", recuar = "RECUAR E JUNTAR", proteger = "PROTEGER O CHEFE DELES",
}
local function sorte(): number return rng:NextNumber() end
local function avisar(texto: string)
	workspace:SetAttribute("OndaAviso", nil)
	workspace:SetAttribute("OndaAviso", "terno|" .. texto)
end

-- ===== o que tem na mão direita (os mesmos modelos das armas dos jogadores) =====
local MAO: { [string]: { caixas: () -> any, pega: V3, esc: V3, frente: boolean } } = {
	revolver = { caixas = RevolverModelo.montar, pega = RevolverModelo.PEGA, esc = Vector3.one * Config.REVOLVER_ESCALA, frente = true },
	granada = { caixas = GranadaModelo.montar, pega = GranadaModelo.PEGA, esc = Vector3.one * Config.GRANADA_ESCALA, frente = true },
	-- machado atravessado na mão: com o braço para a frente, a lâmina fica em cima
	machado = { caixas = MachadoModelo.montar, pega = MachadoModelo.PEGA, esc = Vector3.new(Config.MACHADO_ESCALA * Config.MACHADO_GROSSURA, Config.MACHADO_ESCALA, Config.MACHADO_ESCALA), frente = false },
}
local GIRO = CFrame.Angles(0, math.pi, 0)
local function empunhar(m: Model, qual: string?)
	if m:GetAttribute("NaMao") == qual then return end
	m:SetAttribute("NaMao", qual)
	local antiga = m:FindFirstChild("NaMao")
	if antiga then antiga:Destroy() end
	local d = if qual then MAO[qual] else nil
	local mao, q = Corpo.mao(m, "Right")
	if not d or not mao then return end
	local pasta = Instance.new("Folder")
	pasta.Name = "NaMao"
	local quadro = mao.CFrame * q * CFrame.new(0, -0.95, 0) * (if d.frente then CFrame.Angles(-math.pi / 2, 0, 0) else CFrame.identity) * GIRO * CFrame.new(-d.pega * d.esc)
	for _, lista in d.caixas() do
		for _, cx in lista do Caixas.criar(cx, quadro, d.esc, mao, pasta) end
	end
	pasta.Parent = m
end

-- ===== comandar =====
local function maisPerto(pos: V3, alvos: { BasePart }): (BasePart?, number)
	local melhor: BasePart?, d = nil, math.huge
	for _, a in alvos do
		local x = (a.Position - pos).Magnitude
		if x < d then melhor, d = a, x end
	end
	return melhor, d
end
local function vidaDe(a: BasePart): number
	local h = a.Parent and a.Parent:FindFirstChildOfClass("Humanoid")
	return if h then h.Health / math.max(1, h.MaxHealth) else 1
end

local function lerSituacao(t: Vivo, alvos: { BasePart }, dist: number, agora: number): (EstrategiaZumbi.Situacao, BasePart?)
	local vivos = 0
	for m, o in Z.vivos do
		if o.horda and m ~= t.m then vivos += 1 end
	end
	local perdas = 0
	for i = #t.mortesVistas, 1, -1 do
		if agora - t.mortesVistas[i] > 10 then table.remove(t.mortesVistas, i) else perdas += 1 end
	end
	-- quem vale a pena isolar: o mais fraco, ou o mais longe dos amigos
	local alvo: BasePart?, nota = nil, -math.huge
	local separado, fraco, dentro = false, false, 0
	for _, a in alvos do
		local amigo = math.huge
		for _, b in alvos do
			if b ~= a then amigo = math.min(amigo, (a.Position - b.Position).Magnitude) end
		end
		local v = vidaDe(a)
		if amigo < math.huge and amigo > 45 then separado = true end
		if v < 0.4 then fraco = true end
		if Config.MAPA_ESTILO == "escola" and EscolaModelo.dentro(a.Position, 0) then dentro += 1 end
		local n = (1 - v) * 2 + (if amigo < math.huge then math.min(amigo, 120) / 60 else 0)
		if n > nota then alvo, nota = a, n end
	end
	return {
		vivos = vivos, jogadores = #alvos, separado = separado, dentro = dentro * 2 > #alvos, perdas = perdas,
		vida = t.e.hum.Health / t.e.hum.MaxHealth, fraco = fraco, perto = dist,
	}, alvo
end

-- a ordem que passou: bom = machucou vocês; ruim = só perdeu zumbi
local function avaliar(t: Vivo)
	local o = t.ordem
	if not o then return end
	local perdeu = t.mortesTotal - t.mortes0
	EstrategiaZumbi.aprender(memOrdem, o, t.dano / 45 - perdeu / math.max(6, t.vivos0 * 0.5))
	t.ordem = nil
end

local function mandar(t: Vivo, alvos: { BasePart }, dist: number, agora: number): boolean
	avaliar(t)
	local s, isolado = lerSituacao(t, alvos, dist, agora)
	t.proxOrdem = agora + rng:NextNumber(12, 16)
	if s.vivos < 3 then return false end
	local o = EstrategiaZumbi.escolher(memOrdem, EstrategiaZumbi.ordens(s), sorte)
	if not o then return false end
	t.ordem, t.mortes0, t.vivos0, t.dano = o, t.mortesTotal, s.vivos, 0
	Zumbis.ordenar(o, 11, t.e.raiz.Position, if o == "isolar" then isolado else nil)
	workspace:SetAttribute("TernoOrdem", NOME[o])
	Z.agir(t.m, t.e, "t_ordem", 1.2)
	Z.parar(t.e)
	return true
end

-- ===== ferramentas =====
local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude

local function atirar(t: Vivo, alvo: BasePart)
	local m, e = t.m, t.e
	local n = Z.agir(m, e, "t_mira", 0.9)
	e.ocupadoAte = os.clock() + 3.9
	Z.parar(e)
	Z.virarPara(e, alvo.Position)
	empunhar(m, "revolver")
	task.spawn(function()
		task.wait(0.8)
		local acertos = 0
		for _ = 1, 3 do
			if not Z.vale(m, e, n) or not alvo.Parent then break end
			Z.virarPara(e, alvo.Position)
			n = Z.agir(m, e, "t_tiro", 0.5)
			e.ocupadoAte = os.clock() + 2.2
			local origem = (e.raiz.CFrame * CFrame.new(0.6, 1.4, -2.6)).Position
			local rel = alvo.Position + alvo.AssemblyLinearVelocity * 0.12 - origem
			local erro = Config.TERNO_ERRO
			local dir = (CFrame.lookAt(origem, origem + rel) * CFrame.Angles(rng:NextNumber(-erro, erro), rng:NextNumber(-erro, erro), 0)).LookVector
			local pasta = workspace:FindFirstChild("Zumbis") -- não acerta os dele
			filtro.FilterDescendantsInstances = if pasta then { pasta } else { m }
			local res = workspace:Raycast(origem, dir * 110, filtro)
			local ponto = if res then res.Position else origem + dir * 110
			local char = res and res.Instance:FindFirstAncestorOfClass("Model")
			local h = char and char:FindFirstChildOfClass("Humanoid")
			local carne = false
			if res and char and h and Players:GetPlayerFromCharacter(char) and not Rolamento.invencivel(char) then
				carne = true
				acertos += 1
				Coletes.dano(h, Config.TERNO_TIRO, "bala", res.Instance :: BasePart, origem)
			end
			Rede.todos("Poder", "bala", origem, ponto, carne)
			task.wait(0.5)
		end
		EstrategiaZumbi.aprender(memFerramenta, "revolver", acertos / 1.5 - 0.6)
		if Z.vale(m, e, n) then
			n = Z.agir(m, e, "t_recarrega", 1.4)
			task.wait(1.4)
		end
		if m.Parent and m:GetAttribute("NaMao") == "revolver" then empunhar(m, nil) end
	end)
end

local function jogarGranada(t: Vivo, alvo: BasePart)
	local m, e = t.m, t.e
	t.granadas -= 1
	local n = Z.agir(m, e, "t_granada", 1)
	Z.parar(e)
	Z.virarPara(e, alvo.Position)
	empunhar(m, "granada")
	task.delay(0.5, function()
		empunhar(m, nil)
		if not Z.vale(m, e, n) then return end
		local antes = t.dano
		Armas.granadaDe((e.raiz.CFrame * CFrame.new(GranadaModelo.SOLTURA)).Position, alvo.Position - Vector3.new(0, 2.5, 0), 12, Config.TERNO_GRANADA)
		task.wait(Config.GRANADA_PAVIO + 0.3)
		EstrategiaZumbi.aprender(memFerramenta, "granada", (t.dano - antes) / 25 - 0.5)
	end)
end

local function curar(t: Vivo)
	local m, e = t.m, t.e
	t.kits -= 1
	local n = Z.agir(m, e, "t_kit", 2.6)
	Z.parar(e)
	task.delay(2.4, function()
		if not Z.vale(m, e, n) then return end -- levou um tranco no meio: perdeu o kit
		e.hum.Health = math.min(e.hum.MaxHealth, e.hum.Health + e.hum.MaxHealth * 0.3)
		Rede.todos("Poder", "cura", e.raiz.Position)
	end)
end

local function usarFerramenta(t: Vivo, alvo: BasePart, dist: number, alvos: { BasePart }, agora: number): boolean
	local pos = t.e.raiz.Position
	t.proxFerramenta = agora + rng:NextNumber(5, 8)
	local ve = not Z.parede(pos + Vector3.new(0, 1.4, 0), alvo.Position)
	local juntos, dele = 0, 0
	for _, a in alvos do
		if (a.Position - alvo.Position).Magnitude < 11 then juntos += 1 end
	end
	for m, o in Z.vivos do
		if m ~= t.m and (o.raiz.Position - alvo.Position).Magnitude < 12 then dele += 1 end
	end
	local trancado = Config.MAPA_ESTILO == "escola" and not workspace:GetAttribute("PortaoAberto") and EscolaModelo.dentro(alvo.Position, 0) and not EscolaModelo.dentro(pos, 0)
	local q = EstrategiaZumbi.escolher(memFerramenta, {
		{ nome = "revolver", base = if ve and dist > 14 and dist < 80 then 1 else 0 },
		{ nome = "granada", base = if t.granadas > 0 and dist > 20 and dist < 66 and dele < 3 then (if not ve or juntos > 1 then 1.5 else 0.5) else 0 },
		{ nome = "kit", base = if t.kits > 0 and dist > 24 and t.e.hum.Health < t.e.hum.MaxHealth * 0.5 then 2.5 else 0 },
		{ nome = "portao", base = if trancado then 2 else 0 },
	}, sorte)
	if q == "revolver" then atirar(t, alvo)
	elseif q == "granada" then jogarGranada(t, alvo)
	elseif q == "kit" then curar(t)
	elseif q == "portao" then t.portaoAte = agora + 25; return false
	else return false end
	return true
end

-- ===== luta de perto =====
local function golpear(t: Vivo, alvo: BasePart)
	local m, e = t.m, t.e
	local estilo = t.estilo or "boxe"
	local golpes = EstrategiaZumbi.ESTILOS[estilo]
	empunhar(m, if estilo == "machado" then "machado" else nil)
	task.spawn(function()
		local acertou = 0
		local n = 0
		for _, g in golpes do
			if e.hum.Health <= 0 or not m.Parent or t.saindo then return end
			if n ~= 0 and not Z.vale(m, e, n) then break end -- cambaleou no meio
			n = Z.agir(m, e, g.nome, g.dur)
			e.ocupadoAte = os.clock() + g.dur + 0.15
			Z.virarPara(e, alvo.Position)
			if g.avanca > 0 then
				local v = e.raiz.CFrame.LookVector * g.avanca
				e.raiz.AssemblyLinearVelocity = Vector3.new(v.X, e.raiz.AssemblyLinearVelocity.Y, v.Z)
			end
			if g.dano > 0 then
				task.wait(g.t)
				if not Z.vale(m, e, n) then break end
				local char = Z.acertar(m, e, alvo, g.alcance, g.dano * Config.TERNO_FORCA / e.tipo.dano, if estilo == "machado" then "corte" else "outro")
				if char then
					acertou += 1
					if g.joga > 0 then Z.empurrar(char, Z.rumo(e, alvo) * g.joga + Vector3.new(0, g.joga * 0.35, 0), g.cai) end
				elseif estilo == "judo" then
					break -- não pegou: não tem quem jogar
				end
				task.wait(g.dur - g.t)
			else
				task.wait(g.dur)
			end
		end
		EstrategiaZumbi.aprender(memEstilo, estilo, acertou * 0.8 - 0.7)
		t.estilo = nil -- o próximo ataque é outro estilo
	end)
end

-- ===== o que ele faz a cada volta (chamado pelo Zumbis no lugar do pensamento comum) =====
local function irEmbora(t: Vivo, alvo: BasePart?, dist: number, agora: number)
	local e = t.e
	empunhar(t.m, nil)
	if dist > 75 or agora - (t.saindo :: number) > 8 then
		Rede.todos("Poder", "fumaca", e.raiz.Position, "#22242b")
		t.m:Destroy()
		return
	end
	local dir = if alvo then (e.raiz.Position - alvo.Position) * Vector3.new(1, 0, 1) else e.raiz.CFrame.LookVector
	e.hum.WalkSpeed = 17
	Z.irAte(e, e.raiz.Position + (if dir.Magnitude > 0.1 then dir.Unit else Vector3.zAxis) * 30, agora, false)
end

-- onde ficar para mandar: atrás do chefe (ou do meio da horda), longe do jogador
local function posto(t: Vivo, alvo: BasePart): V3
	local soma, n = Vector3.zero, 0
	local chefe: V3? = nil
	for m, o in Z.vivos do
		if m == t.m or not o.horda then continue end
		if m:GetAttribute("Chefe") then chefe = o.raiz.Position end
		soma += o.raiz.Position
		n += 1
	end
	local meio: V3 = chefe or (if n > 0 then soma / n else t.e.raiz.Position)
	local dir = (meio - alvo.Position) * Vector3.new(1, 0, 1)
	if dir.Magnitude < 4 then dir = (t.e.raiz.Position - alvo.Position) * Vector3.new(1, 0, 1) end
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.zAxis
	local longe = math.clamp((meio - alvo.Position).Magnitude + 14, 36, 75)
	for d = longe, longe + 90, 10 do -- fora da escola, enquanto o portão estiver fechado
		local p = alvo.Position + dir * d
		if Config.MAPA_ESTILO ~= "escola" or workspace:GetAttribute("PortaoAberto") or not EscolaModelo.dentro(p, 5) then return p end
	end
	return t.e.raiz.Position
end

local function pensar(m: Model, e: any, alvos: { BasePart }, agora: number)
	local t = eu
	if not t or t.m ~= m then return end
	local pos = e.raiz.Position
	local alvo, dist = maisPerto(pos, alvos)
	if t.saindo then return irEmbora(t, alvo, dist, agora) end
	if e.hum.Health < e.hum.MaxHealth * Config.TERNO_FOGE and t.onda < 100 then
		t.saindo = agora
		avisar("ELE FOI EMBORA ANDANDO\nE VAI SE LEMBRAR DE VOCÊS")
		return
	end
	if not alvo then
		Z.parar(e)
		return
	end
	Zumbis.pontoDaOrdem(pos)
	-- indo mexer no portão
	if agora < t.portaoAte then
		if workspace:GetAttribute("PortaoAberto") or EscolaModelo.dentro(pos, 0) then
			t.portaoAte = 0
		else
			local portao = Vector3.new(0, pos.Y, EscolaModelo.FRENTE + 1.5)
			if (portao - pos).Magnitude < 5 then
				t.portaoAte = 0
				local n = Z.agir(m, e, "t_portao", 2.5)
				Z.parar(e)
				Z.virarPara(e, portao - Vector3.new(0, 0, 5))
				task.delay(2.4, function()
					if Z.vale(m, e, n) and Portao.arrombar(e.raiz.Position) then avisar("ELE ABRIU O PORTÃO") end
				end)
				return
			end
			e.hum.WalkSpeed = 13
			Z.irAte(e, if (portao - pos).Magnitude < 14 then portao else portao + Vector3.new(0, 0, 8), agora, (portao - pos).Magnitude < 14)
			if dist > 12 then return end
		end
	end
	-- briga: chegaram perto demais (ou ele resolveu ir)
	local lutando = agora < t.lutaAte
	if (lutando or (dist < 13 and t.lutaAte == 0)) and agora > t.proxLuta and not Z.parede(pos, alvo.Position) then
		if not lutando then t.lutaAte = agora + 7 end
		if not t.estilo then
			t.estilo = EstrategiaZumbi.escolher(memEstilo, {
				{ nome = "boxe", base = 1 }, { nome = "capoeira", base = 1 }, { nome = "judo", base = 1 }, { nome = "karate", base = 1 }, { nome = "machado", base = 1 },
			}, sorte)
		end
		if dist < 5.5 then
			golpear(t, alvo)
		else
			e.hum.WalkSpeed = Config.TERNO_CORRE
			Z.irAte(e, alvo.Position, agora, dist < 7)
		end
		return
	end
	if t.lutaAte > 0 and not lutando then -- brigou o bastante: volta para trás da horda e para o comando
		t.lutaAte = 0
		t.proxLuta = agora + rng:NextNumber(5, 8)
	end
	if m:GetAttribute("NaMao") == "machado" then empunhar(m, nil) end
	if agora > t.proxOrdem and mandar(t, alvos, dist, agora) then return end
	if agora > t.proxFerramenta and dist > 13 and usarFerramenta(t, alvo, dist, alvos, agora) then return end
	-- sem ninguém para mandar: vai ele mesmo
	local sozinho = true
	for outro, o in Z.vivos do
		if outro ~= m and o.horda then sozinho = false end
	end
	if sozinho and agora > t.proxLuta then
		t.lutaAte = agora + 9
		return
	end
	-- caminhando, sem pressa
	local p = posto(t, alvo)
	local falta = ((p - pos) * Vector3.new(1, 0, 1)).Magnitude
	if falta < 6 then
		Z.parar(e)
		Z.virarPara(e, alvo.Position)
	else
		e.hum.WalkSpeed = if dist < 24 then 13 else Config.TERNO_ANDA
		Z.irAte(e, p, agora, falta < 8)
	end
end

local function nascer(m: Model, n: number)
	local e = Z.vivos[m]
	if not e then return end
	local agora = os.clock()
	local t: Vivo = {
		m = m, e = e, onda = n, proxOrdem = agora + 4, ordem = nil, mortes0 = 0, vivos0 = 0, dano = 0, proxFerramenta = agora + 7,
		granadas = 2 + math.floor(n / 25), kits = 1 + math.floor(n / 50), estilo = nil, proxLuta = 0, lutaAte = 0, proxEsquiva = 0,
		portaoAte = 0, saindo = nil, mortesVistas = {}, mortesTotal = 0,
	}
	eu, onde = t, n
	m:SetAttribute("Horda", nil) -- não entra na conta de "faltam tantos"
	m:SetAttribute("Terno", true)
	e.hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff -- a vida dele aparece no topo da tela
	e.hum.Died:Connect(function()
		local p = Z.chao(e.raiz.Position)
		for k = 1, 2 do Inventario.premioRaro(p + Vector3.new(k * 3 - 4.5, 0, 0), LootRaro.um(rng, 1)) end
		avisar(if n >= 100 then "O HOMEM DE TERNO CAIU\nDESTA VEZ, DE VERDADE" else "O HOMEM DE TERNO CAIU\nMAS ELE SEMPRE VOLTA")
	end)
	m.Destroying:Connect(function()
		if eu == t then eu = nil end
		Zumbis.ordenar(nil, 0, Vector3.zero)
		workspace:SetAttribute("TernoOrdem", nil)
	end)
	e.hum.Died:Connect(function()
		if eu == t then eu = nil end
		Zumbis.ordenar(nil, 0, Vector3.zero)
		workspace:SetAttribute("TernoOrdem", nil)
	end)
	avisar(if n == 5 then "TEM ALGUÉM ATRÁS DELES\nDE TERNO" else "ELE VOLTOU")
end

local function opcoes(n: number): any
	return { vida = 1 + (n - 5) * 0.045 + 0.35 * math.max(0, #Players:GetPlayers() - 1), velocidade = 1, dano = 1 + n / 200, blindado = false }
end

-- Systems/Ondas chama enquanto a onda de chefe estiver em curso: ele vem uma vez por onda, da direção `ang`
function Terno.cuidar(n: number, ang: number)
	if eu or onde == n then return end
	local m = Zumbis.nascerDaOnda("terno", ang, 0.4, opcoes(n))
	if m then nascer(m, n) end
end
-- a onda acabou: ele vai embora
function Terno.sair()
	local t = eu
	if t and not t.saindo then t.saindo = os.clock() end
end
function Terno.novaPartida() onde = nil end
-- painel de teste
function Terno.teste(pos: V3, n: number)
	if eu then return end
	local m = Zumbis.criar("terno", pos, true, opcoes(n))
	if m then nascer(m, n) end
end

function Terno.init()
	Zumbis.definirMente("terno", pensar)
	Zumbis.aoMorrerDaHorda(function()
		local t = eu
		if not t then return end
		t.mortesTotal += 1
		table.insert(t.mortesVistas, os.clock())
	end)
	Coletes.aoFerir(function(hum: Humanoid, dano: number, tipo: string, _parte: BasePart?, origem: V3?)
		local t = eu
		if not t then return end
		if hum ~= t.e.hum then
			if hum.Parent and Players:GetPlayerFromCharacter(hum.Parent) then t.dano += dano end
			return
		end
		-- atiraram nele: às vezes sai da linha de tiro
		local agora = os.clock()
		local e = t.e
		if tipo ~= "bala" or not origem or agora < t.proxEsquiva or agora < e.ocupadoAte or e.caidoAte > 0 or t.saindo or sorte() > Config.TERNO_ESQUIVA then return end
		t.proxEsquiva = agora + rng:NextNumber(1.6, 3)
		local dir = (e.raiz.Position - origem) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 0.1 then return end
		local lado = Vector3.new(-dir.Unit.Z, 0, dir.Unit.X) * (if sorte() < 0.5 then 1 else -1)
		if Z.parede(e.raiz.Position, e.raiz.Position + lado * 8) then lado = -lado end
		Z.agir(t.m, e, "t_esquiva", 0.45)
		e.raiz.AssemblyLinearVelocity = lado * 38 + Vector3.new(0, 6, 0)
	end)
end

return Terno
