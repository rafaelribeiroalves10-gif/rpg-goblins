--!strict
-- O PACIENTE ZERO: o primeiro infectado, de terno, e o único zumbi que pensa. Aparece em TODA onda, atrás da horda, e comanda.
-- Fica olhando de longe quase o tempo todo; só ataca do meio da onda para o fim, ou numa hora qualquer (surpresa), ou se
-- apanhar muito. A cada volta ele:
--   * manda na horda: escolhe uma ordem (cercar, pinça, distrair, isolar, recuar...) e avalia depois se deu certo;
--   * começa com CHAVE INGLESA e PISTOLA, pega arma melhor do chão e ROUBA a arma da mão de quem chega perto;
--   * usa granada, kit médico e a tranca do portão da escola;
--   * luta de perto com estilos diferentes e desvia de tiro e de golpe.
-- As escolhas saem de Shared/EstrategiaZumbi, com memória: o que funciona contra vocês volta mais vezes, e ela dura a partida
-- inteira, de uma onda para a outra (e as armas também). Ferido, larga o que roubou e vai embora; volta na onda seguinte.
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
local ChaveInglesaModelo = require(Shared.ChaveInglesaModelo)
local PegadaModelo = require(Shared.PegadaModelo)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Armas = require(script.Parent.Armas)
local Coletes = require(script.Parent.Coletes)
local Inventario = require(script.Parent.Inventario)
local Portao = require(script.Parent.Portao)
local Porte = require(script.Parent.Porte)
local Rede = require(script.Parent.Rede)
local Rolamento = require(script.Parent.Rolamento)
local Zumbis = require(script.Parent.Zumbis)

local Terno = {}

local Z = Zumbis.interno
local rng = Random.new()
type V3 = Vector3
type Guardada = Porte.Guardada
type Vivo = {
	m: Model, e: any, onda: number,
	proxOrdem: number, ordem: string?, mortes0: number, vivos0: number, dano: number, -- a ordem em andamento
	proxFerramenta: number, granadas: number, kits: number,
	estilo: string?, proxLuta: number, lutaAte: number,
	proxEsquiva: number, portaoAte: number,
	saindo: number?, -- desde quando está indo embora
	mortesVistas: { number }, -- quando morreram zumbis (últimos 10 s)
	mortesTotal: number,
	armas: { Guardada }, luta: string, -- armas de fogo que tem; e a de perto ("chave" ou "machado")
	roubou: { [Guardada]: boolean },
	atacando: boolean, faseAte: number, comeca: number, nasceu: number, limite: number,
	vai: number, proxRoubo: number, proxBusca: number, busca: BasePart?, buscaAte: number,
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
-- como ele usa cada arma de fogo. nota: o quanto prefere; chumbos: por tiro; mira: segundos parado apontando antes (dá para fugir)
type Fogo = { nota: number, dano: number, erro: number, tiros: number, entre: number, chumbos: number, mira: number, longe: number, longa: boolean }
local FOGO: { [string]: Fogo } = {
	sucata = { nota = 0.8, dano = 11, erro = 0.045, tiros = 2, entre = 0.6, chumbos = 1, mira = 0.8, longe = 70, longa = false },
	pistola = { nota = 1, dano = 11, erro = 0.03, tiros = 3, entre = 0.45, chumbos = 1, mira = 0.8, longe = 85, longa = false },
	pistola40 = { nota = 1.2, dano = 14, erro = 0.03, tiros = 3, entre = 0.5, chumbos = 1, mira = 0.8, longe = 85, longa = false },
	revolver = { nota = 1.3, dano = 17, erro = 0.03, tiros = 2, entre = 0.65, chumbos = 1, mira = 0.9, longe = 85, longa = false },
	escopeta = { nota = 2, dano = 5, erro = 0.09, tiros = 2, entre = 0.95, chumbos = 6, mira = 0.9, longe = 30, longa = true },
	dupla = { nota = 2.1, dano = 5, erro = 0.1, tiros = 2, entre = 0.4, chumbos = 7, mira = 0.9, longe = 28, longa = true },
	fuzil = { nota = 2.4, dano = 8, erro = 0.045, tiros = 6, entre = 0.13, chumbos = 1, mira = 0.9, longe = 100, longa = true },
	ia2 = { nota = 2.4, dano = 8, erro = 0.04, tiros = 6, entre = 0.12, chumbos = 1, mira = 0.9, longe = 100, longa = true },
	sniper = { nota = 2.3, dano = 38, erro = 0.008, tiros = 1, entre = 0.5, chumbos = 1, mira = 1.8, longe = 140, longa = true },
	giratoria = { nota = 3, dano = 4, erro = 0.07, tiros = 16, entre = 0.09, chumbos = 1, mira = 1.6, longe = 80, longa = true },
}
local ROUBA: { [string]: boolean } = { machado = true } -- faca, granada e lançador de foguete ele não quer
for tipo in FOGO do ROUBA[tipo] = true end
local GIRO = CFrame.Angles(0, math.pi, 0)
local function empunhar(m: Model, qual: string?)
	if m:GetAttribute("NaMao") == qual then return end
	m:SetAttribute("NaMao", qual)
	local antiga = m:FindFirstChild("NaMao")
	if antiga then antiga:Destroy() end
	m:SetAttribute("ArmaLonga", if qual and FOGO[qual] and FOGO[qual].longa then true else nil)
	local mao, q = Corpo.mao(m, "Right")
	if not qual or not mao then return end
	local chave = qual == "chave"
	local d = Armas.DEFS[qual]
	if not chave and not d then return end
	local pega, esc = if chave then ChaveInglesaModelo.PEGA else d.pega, if chave then Config.ARMA_TAMANHO.chave else d.esc
	local pasta = Instance.new("Folder")
	pasta.Name = "NaMao"
	-- arma de fogo aponta para onde o braço aponta; chave e machado ficam atravessados na mão
	local punho = mao.CFrame * q * CFrame.new(0, -1, 0) * (if chave or qual == "machado" then CFrame.new(0, 0.12, 0) else CFrame.Angles(-math.pi / 2, 0, 0)) * GIRO
	for _, lista in if chave then ChaveInglesaModelo.montar() else d.partes() do
		for _, cx in lista do Caixas.criar(cx, punho * CFrame.new(-pega * esc), esc, mao, pasta) end
	end
	for _, cx in PegadaModelo.dedos(qual, mao.Color) do Caixas.criar(cx, punho, Vector3.one, mao, pasta) end
	pasta.Parent = m
end
-- a melhor que ele tem para essa distância
local function melhorArma(t: Vivo, dist: number): string
	local melhor, nota = "pistola", -math.huge
	for _, g in t.armas do
		local f = FOGO[g.tipo]
		if not f then continue end
		local n = f.nota - (if dist > f.longe then 5 else 0) + (if f.chumbos > 1 and dist < 20 then 1.5 else 0) - (if g.tipo == "sniper" and dist < 30 then 2 else 0)
		if n > nota then melhor, nota = g.tipo, n end
	end
	return melhor
end
local function tem(t: Vivo, tipo: string): boolean
	if tipo == "machado" then return t.luta == "machado" end
	for _, g in t.armas do
		if g.tipo == tipo then return true end
	end
	return false
end
local function nomeArma(tipo: string): string return string.upper(Armas.DEFS[tipo].nome) end
local function ganhar(t: Vivo, g: Guardada, roubada: boolean)
	table.insert(t.armas, g)
	if g.tipo == "machado" then t.luta = "machado" end
	if roubada then t.roubou[g] = true end
end
-- larga as armas (todas as achadas, ou só as roubadas) em volta dele; a pistola e a chave inglesa são dele
local function largarArmas(t: Vivo, todas: boolean)
	local fica: { Guardada } = {}
	local k = 0
	for i, g in t.armas do
		if i > 1 and (todas or t.roubou[g]) then
			k += 1
			Porte.largar(t.e.raiz.Position + Vector3.new(math.cos(k * 2) * 3, 0, math.sin(k * 2) * 3), g, if t.roubou[g] then "epico" else nil)
			if g.tipo == "machado" then t.luta = "chave" end
		else
			table.insert(fica, g)
		end
	end
	t.armas, t.roubou = fica, {}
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
	t.proxOrdem = agora + rng:NextNumber(12, 16) + math.max(0, 5 - t.onda) * 3 -- nas primeiras ondas, manda menos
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

local function atirar(t: Vivo, alvo: BasePart, dist: number)
	local m, e = t.m, t.e
	local tipo = melhorArma(t, dist)
	local f = FOGO[tipo]
	local forca = math.clamp(0.6 + t.onda * 0.08, 0.6, 1.3) -- nas primeiras ondas ele pega leve
	local n = Z.agir(m, e, "t_mira", f.mira + 0.1)
	e.ocupadoAte = os.clock() + f.mira + f.tiros * f.entre + 1.6
	Z.parar(e)
	Z.virarPara(e, alvo.Position)
	empunhar(m, tipo)
	task.spawn(function()
		task.wait(f.mira)
		local dado = 0
		for _ = 1, f.tiros do
			if not Z.vale(m, e, n) or not alvo.Parent then break end
			Z.virarPara(e, alvo.Position)
			n = Z.agir(m, e, "t_tiro", f.entre)
			e.ocupadoAte = os.clock() + f.entre + 1.6
			local origem = (e.raiz.CFrame * CFrame.new(0.6, 1.4, -2.6)).Position
			local rel = alvo.Position + alvo.AssemblyLinearVelocity * 0.12 - origem
			local pasta = workspace:FindFirstChild("Zumbis") -- não acerta os dele
			filtro.FilterDescendantsInstances = if pasta then { pasta } else { m }
			for c = 1, f.chumbos do
				local erro = f.erro
				local dir = (CFrame.lookAt(origem, origem + rel) * CFrame.Angles(rng:NextNumber(-erro, erro), rng:NextNumber(-erro, erro), 0)).LookVector
				local res = workspace:Raycast(origem, dir * f.longe * 1.3, filtro)
				local char = res and res.Instance:FindFirstAncestorOfClass("Model")
				local h = char and char:FindFirstChildOfClass("Humanoid")
				local carne = false
				if res and char and h and Players:GetPlayerFromCharacter(char) and not Rolamento.invencivel(char) then
					carne = true
					dado += f.dano
					Coletes.dano(h, f.dano * forca, "bala", res.Instance :: BasePart, origem)
				end
				Rede.todos("Poder", "bala", origem, if res then res.Position else origem + dir * f.longe, carne, if c == 1 then "tiro_" .. tipo else "")
			end
			task.wait(f.entre)
		end
		EstrategiaZumbi.aprender(memFerramenta, "arma", dado / 20 - 0.6)
		if Z.vale(m, e, n) then
			n = Z.agir(m, e, "t_recarrega", 1.4)
			task.wait(1.4)
		end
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
		empunhar(m, t.luta)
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
		{ nome = "arma", base = if t.atacando and ve and dist > 14 and dist < FOGO[melhorArma(t, dist)].longe then 1.2 else 0 },
		{ nome = "granada", base = if t.atacando and t.granadas > 0 and dist > 20 and dist < 66 and dele < 3 then (if not ve or juntos > 1 then 1.5 else 0.5) else 0 },
		{ nome = "kit", base = if t.kits > 0 and dist > 24 and t.e.hum.Health < t.e.hum.MaxHealth * 0.5 then 2.5 else 0 },
		{ nome = "portao", base = if t.atacando and trancado then 2 else 0 },
	}, sorte)
	if q == "arma" then atirar(t, alvo, dist)
	elseif q == "granada" then jogarGranada(t, alvo)
	elseif q == "kit" then curar(t)
	elseif q == "portao" then t.portaoAte = agora + 25; return false
	else return false end
	return true
end

-- uma arma melhor que a dele jogada por perto (inclusive a de quem morreu): vai buscar. true = está indo
local function buscarArma(t: Vivo, dist: number, agora: number): boolean
	local e = t.e
	local pos = e.raiz.Position
	if not t.busca then
		if agora < t.proxBusca or #t.armas >= 4 then return false end
		t.proxBusca = agora + 3
		local melhor = 0
		for _, g in t.armas do
			if FOGO[g.tipo] then melhor = math.max(melhor, FOGO[g.tipo].nota) end
		end
		local fechado = Config.MAPA_ESTILO == "escola" and not workspace:GetAttribute("PortaoAberto")
		t.busca = Porte.armaPerto(pos, 45, function(tipo: string, p: V3): boolean
			if not ROUBA[tipo] or tem(t, tipo) or math.abs(p.Y - pos.Y) > 6 then return false end
			if fechado and EscolaModelo.dentro(p, 2) then return false end
			return tipo == "machado" or FOGO[tipo].nota > melhor + 0.1
		end)
		t.buscaAte = agora + 12
		if not t.busca then return false end
	end
	local b = t.busca :: BasePart
	if not b.Parent or agora > t.buscaAte or dist < 9 then -- já pegaram, não chega lá, ou tem gente em cima dele
		t.busca, t.proxBusca = nil, agora + 8
		return false
	end
	local falta = ((b.Position - pos) * Vector3.new(1, 0, 1)).Magnitude
	if falta > 3.5 then
		e.hum.WalkSpeed = 14
		Z.irAte(e, b.Position, agora, falta < 8)
		return true
	end
	t.busca = nil
	local n = Z.agir(t.m, e, "t_apanha", 0.95)
	Z.parar(e)
	Z.virarPara(e, b.Position)
	task.delay(0.45, function()
		if not Z.vale(t.m, e, n) then return end
		local g = Porte.tomar(b)
		if not g then return end
		ganhar(t, g, false)
		empunhar(t.m, g.tipo)
		avisar("ELE PEGOU DO CHÃO:\n" .. nomeArma(g.tipo))
	end)
	return true
end

-- a arma que o jogador tem na mão, se ele quiser
local function armaNaMao(alvo: BasePart): string?
	local tool = alvo.Parent and alvo.Parent:FindFirstChildOfClass("Tool")
	local tipo = tool and tool:GetAttribute("Tipo") :: string?
	return if tipo and ROUBA[tipo] then tipo else nil
end
local function roubar(t: Vivo, char: Model): boolean
	local j = Players:GetPlayerFromCharacter(char)
	if not j then return false end
	local g = Porte.entregar(j, ROUBA)
	if not g then return false end
	t.proxRoubo = os.clock() + 75
	if tem(t, g.tipo) then -- já tem uma: joga longe
		Porte.largar(t.e.raiz.Position - t.e.raiz.CFrame.LookVector * 6, g, "epico")
	else
		ganhar(t, g, true)
	end
	empunhar(t.m, g.tipo)
	avisar("ELE ROUBOU A ARMA DE\n" .. string.upper(j.DisplayName))
	Inventario.aviso(j, `ELE ROUBOU SUA ARMA ({nomeArma(g.tipo)}): FIRA ELE PARA RECUPERAR`)
	return true
end

-- ===== luta de perto =====
local function golpear(t: Vivo, alvo: BasePart)
	local m, e = t.m, t.e
	local estilo = t.estilo or "boxe"
	local golpes = EstrategiaZumbi.ESTILOS[estilo]
	empunhar(m, if estilo == "arma" then t.luta else nil) -- os outros estilos são de mão limpa
	local forte = Config.TERNO_FORCA * (if estilo == "arma" and t.luta == "machado" then 1.25 else 1)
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
				local char = Z.acertar(m, e, alvo, g.alcance, g.dano * forte / e.tipo.dano, if estilo == "arma" and t.luta == "machado" then "corte" else "outro")
				if char then
					acertou += 1
					if g.joga > 0 then Z.empurrar(char, Z.rumo(e, alvo) * g.joga + Vector3.new(0, g.joga * 0.35, 0), g.cai) end
					if estilo == "roubar" and g.nome == "t_pega" and roubar(t, char) then acertou += 2 end
				elseif estilo == "judo" or estilo == "roubar" then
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
	if dist > 75 or agora - (t.saindo :: number) > 8 then
		Rede.todos("Poder", "fumaca", e.raiz.Position, "#22242b")
		t.m:Destroy()
		return
	end
	local dir = if alvo then (e.raiz.Position - alvo.Position) * Vector3.new(1, 0, 1) else e.raiz.CFrame.LookVector
	e.hum.WalkSpeed = 18
	Z.irAte(e, e.raiz.Position + (if dir.Magnitude > 0.1 then dir.Unit else Vector3.zAxis) * 30, agora, false)
end

-- hora de atacar? Do meio da onda para o fim, numa hora sorteada, ou se já apanhou demais
local function verHora(t: Vivo, agora: number)
	if t.atacando then
		if agora > t.faseAte then
			t.atacando = false
			t.faseAte = agora + rng:NextNumber(Config.TERNO_ESPERA[1], Config.TERNO_ESPERA[2])
		end
		return
	end
	if agora < t.faseAte then return end
	local total, restam = workspace:GetAttribute("OndaTotal"), workspace:GetAttribute("OndaRestam")
	local foi = if typeof(total) == "number" and typeof(restam) == "number" and total > 0 then 1 - restam / total else 0
	if foi >= t.comeca or agora > t.limite or t.e.hum.Health < t.e.hum.MaxHealth * 0.65 then
		if t.comeca > 0 then avisar("O PACIENTE ZERO\nVEM AÍ") end
		t.atacando, t.comeca = true, 0 -- da primeira vez em diante: ataca, volta, ataca
		t.faseAte = agora + rng:NextNumber(Config.TERNO_ATACA[1], Config.TERNO_ATACA[2])
		t.proxFerramenta, t.proxLuta, t.vai = agora + 1, 0, agora + rng:NextNumber(8, 14)
	end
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
	local longe = math.clamp((meio - alvo.Position).Magnitude + 14, if t.atacando then 34 else 55, 80)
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
		largarArmas(t, false) -- ferido, devolve o que roubou
		avisar("ELE FOI EMBORA ANDANDO\nE VAI SE LEMBRAR DE VOCÊS")
		return
	end
	if not alvo then
		Z.parar(e)
		return
	end
	Zumbis.pontoDaOrdem(pos)
	verHora(t, agora)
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
	if t.atacando and agora > t.vai and dist < 70 then -- larga o posto e parte para cima
		t.vai = agora + rng:NextNumber(16, 24)
		t.lutaAte, t.proxLuta = agora + 9, 0
	end
	local lutando = agora < t.lutaAte
	if (lutando or (dist < (if t.atacando then 13 else 8) and t.lutaAte == 0)) and agora > t.proxLuta and not Z.parede(pos, alvo.Position) then
		if not lutando then t.lutaAte = agora + (if t.atacando then 7 else 2.5) end -- fora da hora dele, só se defende
		if not t.estilo then
			t.estilo = EstrategiaZumbi.escolher(memEstilo, {
				{ nome = "boxe", base = 1 }, { nome = "capoeira", base = 1 }, { nome = "judo", base = 1 }, { nome = "karate", base = 1 }, { nome = "arma", base = 1.3 },
				{ nome = "roubar", base = if agora > t.proxRoubo and #t.armas < 5 and armaNaMao(alvo) then 1.7 else 0 },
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
	if not m:GetAttribute("NaMao") or m:GetAttribute("ArmaLonga") then empunhar(m, t.luta) end -- anda com a chave inglesa (ou a pistola) na mão
	if buscarArma(t, dist, agora) then return end
	if agora > t.proxOrdem and mandar(t, alvos, dist, agora) then return end
	if agora > t.proxFerramenta and dist > 13 and usarFerramenta(t, alvo, dist, alvos, agora) then return end
	-- sem ninguém para mandar: vai ele mesmo
	local sozinho = true
	for outro, o in Z.vivos do
		if outro ~= m and o.horda then sozinho = false end
	end
	if sozinho and t.atacando and agora > t.proxLuta then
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

local guardado: { armas: { Guardada }, luta: string, roubou: { [Guardada]: boolean } }? = nil -- o que levou da onda passada
local apresentado = false

local function nascer(m: Model, n: number)
	local e = Z.vivos[m]
	if not e then return end
	local agora = os.clock()
	local g = guardado or { armas = { { tipo = "pistola", acc = {} } :: Guardada }, luta = "chave", roubou = {} }
	guardado = nil
	local t: Vivo = {
		m = m, e = e, onda = n, proxOrdem = agora + 6, ordem = nil, mortes0 = 0, vivos0 = 0, dano = 0, proxFerramenta = agora + 7,
		granadas = if n < 5 then 0 else 2 + math.floor(n / 25), kits = 1 + math.floor(n / 50), estilo = nil, proxLuta = 0, lutaAte = 0, proxEsquiva = 0,
		portaoAte = 0, saindo = nil, mortesVistas = {}, mortesTotal = 0, armas = g.armas, luta = g.luta, roubou = g.roubou,
		atacando = false, faseAte = agora + 8, nasceu = agora, limite = agora + rng:NextNumber(90, 130),
		comeca = if sorte() < Config.TERNO_SURPRESA then rng:NextNumber(0.08, 0.5) else rng:NextNumber(0.5, 0.8),
		vai = 0, proxRoubo = 0, proxBusca = agora + 5, busca = nil, buscaAte = 0,
	}
	eu, onde = t, n
	m:SetAttribute("Horda", nil) -- não entra na conta de "faltam tantos"
	m:SetAttribute("Terno", true)
	empunhar(m, t.luta)
	e.hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff -- a vida dele aparece no topo da tela
	local acabou = false
	local function acabar()
		if acabou then return end
		acabou = true
		if eu == t then eu = nil end
		Zumbis.ordenar(nil, 0, Vector3.zero)
		workspace:SetAttribute("TernoOrdem", nil)
	end
	e.hum.Died:Connect(function()
		if acabou then return end
		largarArmas(t, true)
		local p = Z.chao(e.raiz.Position)
		local chefe = n % 5 == 0
		for k = 1, if chefe then 2 else 1 do Inventario.premioRaro(p + Vector3.new(k * 3 - 4.5, 0, 0), LootRaro.um(rng, if chefe then 1 else 0.25)) end
		avisar(if n >= 100 then "O PACIENTE ZERO CAIU\nDESTA VEZ, DE VERDADE" else "O PACIENTE ZERO CAIU\nMAS ELE SEMPRE VOLTA")
		acabar()
	end)
	m.Destroying:Connect(function()
		if acabou then return end
		guardado = { armas = t.armas, luta = t.luta, roubou = t.roubou }
		if not t.saindo then onde = nil end -- sumiu por ficar longe demais: volta nesta mesma onda
		acabar()
	end)
	if not apresentado then
		apresentado = true
		avisar("TEM ALGUÉM ATRÁS DELES\nO PACIENTE ZERO")
	end
end

local function opcoes(n: number): any
	return { vida = math.min(1, 0.55 + n * 0.09) + math.max(0, n - 5) * 0.045 + 0.35 * math.max(0, #Players:GetPlayers() - 1), velocidade = 1, dano = 1 + n / 200, blindado = false }
end

-- Systems/Ondas chama enquanto a onda estiver em curso: ele vem uma vez por onda, da direção `ang`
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
function Terno.novaPartida() onde, guardado = nil, nil end
-- painel de teste
function Terno.teste(pos: V3, n: number)
	if eu then return end
	local m = Zumbis.criar("terno", pos, true, opcoes(n))
	if m then nascer(m, n) end
end
function Terno.atacarJa()
	local t = eu
	if t then t.atacando, t.faseAte, t.limite = false, 0, 0 end
end

-- alguém golpeou de perto: às vezes ele pula para trás e já responde
local function verGolpe(_j: Player, raizJ: BasePart, alcance: number)
	local t = eu
	if not t then return end
	local e, agora = t.e, os.clock()
	local rel = (e.raiz.Position - raizJ.Position) * Vector3.new(1, 0, 1)
	if rel.Magnitude > alcance + 2 or rel.Magnitude < 0.1 or rel.Unit:Dot(raizJ.CFrame.LookVector) < 0.3 then return end
	if agora < t.proxEsquiva or e.caidoAte > 0 or t.saindo or sorte() > Config.TERNO_ESQUIVA_GOLPE then return end
	t.proxEsquiva = agora + rng:NextNumber(1.2, 2.2)
	Z.agir(t.m, e, "t_recua", 0.5)
	Z.virarPara(e, raizJ.Position)
	local v = rel.Unit * 42
	if Z.parede(e.raiz.Position, e.raiz.Position + rel.Unit * 7) then v = Vector3.new(-rel.Unit.Z, 0, rel.Unit.X) * 42 end -- sem espaço atrás: vai de lado
	e.raiz.AssemblyLinearVelocity = v + Vector3.new(0, 8, 0)
	t.proxLuta = 0
	if t.lutaAte == 0 then t.lutaAte = agora + 3 end
end

function Terno.init()
	Armas.aoGolpear(verGolpe)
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
