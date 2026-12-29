--!strict
-- Zumbis: nascem longe dos jogadores, vagam, enxergam e escutam os jogadores e atacam corpo a corpo.
-- Sentidos: só enxerga o que está na frente e sem parede no meio; escuta tiro, motor e passo (correndo mais que andando;
-- deitado, nada). Perdeu de vista: vai até onde viu por último e procura em volta. Os da horda sabem onde todos estão.
-- Grupo: quem acha alguém grita e chama os outros; cada um pega um lugar em volta do jogador (Shared/MenteZumbi).
-- Golpes: corredor dá bote, brutamontes investe e derruba, andarilho agarra, operário dá pancada (atributos "Acao" e
-- "AcaoT", que os clientes animam). Tiro forte faz cambalear ou cair. Amanheceu: a horda foge e some.
-- Ninhos nas ruínas: quando alguém chega perto de uma ruína (os pontos de loot do hotel, torre, shopping e das ruínas
-- e baldios da cidade), nasce lá dentro um GRUPO dormindo (de pé, cabeça baixa, parado). Chegou perto, atirou, fez
-- barulho ou acertou um deles: o grupo inteiro acorda de uma vez (grito) e vem junto; acordados, não se afastam do
-- ninho sem alvo. Limpou o ninho: ele só enche de novo depois de NINHO_VOLTA s e sem ninguém por perto.
-- A animação (braços para a frente, pernas arrastando, golpe) é feita nos clientes (Controllers/AnimZumbi).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PathfindingService = game:GetService("PathfindingService")
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Genetica = require(Shared.Genetica) -- bônus dos genes (sem gene: 1)
local PredioModelo = require(Shared.PredioModelo)
local Corpo = require(Shared.Corpo)
local MenteZumbi = require(Shared.MenteZumbi)
local EstrategiaZumbi = require(Shared.EstrategiaZumbi)
local ZumbiModelo = require(Shared.ZumbiModelo)
local VisualR6 = require(ServerScriptService.Server.Util.VisualR6)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Ciclo = require(script.Parent.Ciclo)
local Coletes = require(script.Parent.Coletes)
local Inventario = require(script.Parent.Inventario)
local Infeccao = require(script.Parent.Infeccao)
local Personagens = require(script.Parent.Personagens)
local Portao = require(script.Parent.Portao)
local Portas = require(script.Parent.Portas)
local Predios = require(script.Parent.Predios)
local Carros = require(script.Parent.Carros)
local Rede = require(script.Parent.Rede)
local Rolamento = require(script.Parent.Rolamento)
local LootRaro = require(Shared.LootRaro)
local QuartelModelo = require(Shared.QuartelModelo)
local RuasModelo = require(Shared.RuasModelo)
local FechoModelo = require(Shared.FechoModelo)
local EscolaModelo = require(Shared.EscolaModelo)

local Zumbis = {}

local TAG = "Zumbi"
local rng = Random.new()
type Estado = {
	tipo: ZumbiModelo.Tipo,
	hum: Humanoid,
	raiz: BasePart,
	casa: Vector3,
	proxVaguear: number,
	ultimoAtaque: number,
	irritadoAte: number,
	ultimaPos: Vector3,
	tParado: number,
	ultimoAtropelo: number,
	horda: boolean,
	ouviu: Vector3?, -- de onde veio o último tiro que ele escutou
	ouviuAte: number,
	ninho: Ninho?, -- de que ninho ele é (nil = vaga pelo mapa)
	dormindo: boolean,
	chefe: boolean, -- brutamontes que lidera o grupo do ninho: morto, deixa um prêmio raro
	escalando: boolean, -- subindo num carro/obstáculo (não pensa enquanto isso)
	proxEscalar: number, -- quando pode tentar de novo
	proxVidro: number, -- quando pode socar outro vidro
	rota: Rota?, -- caminho calculado (entrar em prédio, subir escada, contornar parede)
	calculando: boolean,
	proxRota: number,
	alvo: BasePart?, -- quem ele está perseguindo
	vaga: number, -- lugar dele em volta do alvo (0 = sem lugar)
	visto: Vector3?, -- onde viu alguém pela última vez (ou onde foi chamado a procurar)
	vistoEm: number,
	procura: number, -- quantos cantos ainda vai olhar antes de desistir
	proxGrito: number,
	ocupadoAte: number, -- no meio de um golpe, grito ou tropeço
	acaoN: number, -- muda a cada ação: uma nova cancela a que estava acontecendo
	proxGolpe: number, -- quando pode dar o golpe especial de novo
	caidoAte: number, -- derrubado (0 = de pé)
	abalo: number, -- dano levado há pouco (cambaleia ou cai)
	abaloEm: number,
	num: number, -- número dele na horda (cada um tem um lugar nas ordens do homem de terno)
	animadoAte: number, -- um chefe mandou correr
	furia: boolean, -- chefe com pouca vida
	recargas: { [string]: number }, -- quando cada poder do chefe volta
	invocou: number?, curou: number?,
	fugindo: number, -- desde quando foge do amanhecer (0 = não)
}
-- caminho do PathfindingService: os pontos, qual é o próximo, para onde ia e quando foi calculado
type Rota = { pontos: { PathWaypoint }, i: number, alvo: Vector3, criada: number }
-- um ninho: os zumbis do grupo, quantos morreram, até quando fica vazio e se espera o jogador sair de perto
-- tamanho: quantos nasceram (todos mortos = esconderijo); esconderijo: o caixote que está lá agora (um por vez)
type Ninho = { pos: Vector3, grande: boolean, chefe: string?, membros: { Model }, mortos: number, vazioAte: number, esperaSair: boolean,
	tamanho: number, esconderijo: BasePart? }
local vivos: { [Model]: Estado } = {}
local proxNum = 0

-- ganchos: os poderes dos chefes (Systems/Chefes) e o homem de terno (Systems/Terno) se ligam aqui
type Poder = (Model, any, BasePart, number, { BasePart }, any) -> boolean
local poderes: { [string]: Poder } = {}
local recargas: { [string]: number } = {}
local mentes: { [string]: (Model, any, { BasePart }, number) -> () } = {}
local aoChefe: { (Model, any, any) -> () } = {}
local aoMorrer: { () -> () } = {}
function Zumbis.definirPoderes(p: { [string]: Poder }, r: { [string]: number }) poderes, recargas = p, r end
function Zumbis.definirMente(tipo: string, f: (Model, any, { BasePart }, number) -> ()) mentes[tipo] = f end
function Zumbis.aoNascerChefe(f: (Model, any, any) -> ()) table.insert(aoChefe, f) end
function Zumbis.aoMorrerDaHorda(f: () -> ()) table.insert(aoMorrer, f) end

-- a ordem do homem de terno para a horda (Shared/EstrategiaZumbi diz para onde cada um vai)
type Ordem = { nome: string, desde: number, ate: number, ponto: Vector3, alvo: BasePart? }
local ordem: Ordem? = nil
function Zumbis.ordenar(nome: string?, dura: number, ponto: Vector3, alvo: BasePart?)
	local agora = os.clock()
	ordem = if nome then { nome = nome, desde = agora, ate = agora + dura, ponto = ponto, alvo = alvo } else nil
end
function Zumbis.pontoDaOrdem(ponto: Vector3)
	if ordem then ordem.ponto = ponto end
end
local base: Model? = nil
local pasta: Folder
local chaoAbaixo: (pos: Vector3) -> Vector3 -- (definido junto dos ninhos)

-- os que vagam de dia e os dos ninhos (os da onda, quem escolhe é o Systems/Ondas)
local function sortearTipo(): string
	local r, soma = rng:NextNumber(), 0
	for _, par in ZumbiModelo.SORTEIO do
		soma += par.chance
		if r <= soma then return par.tipo end
	end
	return "andarilho"
end

local function alvosVivos(): { BasePart }
	local r = {}
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and raiz and raiz:IsA("BasePart") then table.insert(r, raiz) end
	end
	return r
end

-- estas juntas soltam na morte; cotovelo, punho, joelho, tornozelo e cintura ficam: cada membro cai inteiro
local SOLTA: { [string]: boolean } = { Root = true, Neck = true, RightShoulder = true, LeftShoulder = true, RightHip = true, LeftHip = true }
-- desmonta em blocos: solta as juntas dos membros (os enfeites continuam soldados em cada membro)
local function desmontar(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") and SOLTA[d.Name] then d:Destroy() end
	end
	local empurrao = (m:GetAttribute("Empurrao") :: Vector3?) or Vector3.zero -- atropelado: os blocos voam para a frente
	for _, nome in { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
		local pedacos = Corpo.pedacos(m, nome)
		for _, q in pedacos do q.CanCollide = true end
		local p = pedacos[1]
		if p then
			local sorte = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.5, 1.5), rng:NextNumber(-1, 1)) * 12
			p:ApplyImpulse((sorte + empurrao * rng:NextNumber(0.5, 0.9) + Vector3.new(0, empurrao.Magnitude * 0.35, 0)) * p.AssemblyMass)
		end
	end
	Debris:AddItem(m, 8)
end

-- separa os blocos do visual pelo tamanho, para o cliente tirar os que não dá para ver de longe (Controllers/AnimZumbi):
--   Visual/Perto: miudezas (rosto, manchas, rasgos); Visual/Medio: dobras, calça, sapato; o resto (chapéu, capuz, camisa,
--   mangas) fica sempre, porque muda a cor e a forma do zumbi
local function separarVisual(m: Model)
	local visual = m:FindFirstChild("Visual")
	if not visual then return end
	local perto, medio = Instance.new("Folder"), Instance.new("Folder")
	perto.Name, medio.Name = "Perto", "Medio"
	for _, p in visual:GetChildren() do
		if not p:IsA("Part") then continue end
		local s = p.Size
		local face = math.max(s.X * s.Y, s.X * s.Z, s.Y * s.Z) -- studs² da maior face
		local solda = p:FindFirstChildOfClass("Weld")
		local membro = solda and solda.Part0 and Corpo.nome6(solda.Part0.Name) or ""
		if face < Config.ZUMBI_FACE_PERTO then
			p.CastShadow = false
			p.Parent = perto
		elseif face < Config.ZUMBI_FACE_MEDIO or p.Shape == Enum.PartType.Cylinder or string.find(membro, "Leg") then
			p.Parent = medio
		end
	end
	perto.Parent, medio.Parent = visual, visual
end

-- o que a onda muda no zumbi: multiplica vida e velocidade; de colete e capacete
export type Opcoes = { vida: number, velocidade: number, blindado: boolean, dano: number? }
local function criar(id: string, pos: Vector3, horda: boolean?, op: Opcoes?): Model?
	local b = base
	if not b then return nil end
	local t = table.clone(ZumbiModelo.TIPOS[id])
	if not t.unico and not t.exato then t.escala *= rng:NextNumber(0.94, 1.07) end -- uns mais altos que os outros
	if op then
		t.vida *= op.vida
		t.velocidade *= op.velocidade
		t.dano *= op.dano or 1
	end
	local m = b:Clone()
	m.Name = "Zumbi"
	for _, s in m:GetDescendants() do
		if s:IsA("BaseScript") or s:IsA("Animator") then s:Destroy() end
	end
	local vis = ZumbiModelo.montar(id, rng:NextInteger(1, 2 ^ 30), op ~= nil and op.blindado)
	VisualR6.aplicar(m, vis.partes, { cabeca = vis.pele, bracos = vis.pele, tronco = vis.tronco, pernas = vis.calca }, 4)
	separarVisual(m)
	if t.escala ~= 1 then m:ScaleTo(t.escala) end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then p.CollisionGroup = "Zumbis" end -- a moto passa por dentro; o atropelo é calculado
	end
	m:PivotTo(CFrame.new(pos + Vector3.new(0, 3 * t.escala + 0.2, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))

	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local raiz = m:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.HipHeight = 2 * t.escala
	hum.MaxHealth = t.vida
	hum.Health = t.vida
	hum.WalkSpeed = t.velocidade * 0.45
	if horda then m:SetAttribute("Horda", true) end
	if op and op.blindado then m:SetAttribute("Blindado", true) end
	local chefe = t.chefe
	if chefe then
		m:SetAttribute("Chefe", true)
		m:SetAttribute("NomeChefe", chefe.nome)
	end
	hum.DisplayName = if t.exato then t.nome else "Zumbi " .. t.nome
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	hum.NameDisplayDistance = 40
	hum.BreakJointsOnDeath = false
	m:SetAttribute("Tipo", id)
	CollectionService:AddTag(m, TAG)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- com StreamingEnabled chega inteiro no cliente
	m.Parent = pasta
	pcall(raiz.SetNetworkOwner, raiz, nil)

	local e: Estado = {
		tipo = t, hum = hum, raiz = raiz, casa = pos, proxVaguear = 0, ultimoAtaque = 0,
		irritadoAte = 0, ultimaPos = raiz.Position, tParado = 0, ultimoAtropelo = 0, horda = horda == true,
		ouviu = nil, ouviuAte = 0, ninho = nil, dormindo = false, chefe = false, escalando = false, proxEscalar = 0, proxVidro = 0, rota = nil, calculando = false, proxRota = 0,
		alvo = nil, vaga = 0, visto = nil, vistoEm = 0, procura = 0, proxGrito = 0, ocupadoAte = 0, acaoN = 0, proxGolpe = 0,
		caidoAte = 0, abalo = 0, abaloEm = 0, fugindo = 0, num = proxNum, animadoAte = 0, furia = false, recargas = {},
	}
	proxNum += 1
	vivos[m] = e
	if chefe then
		e.proxGolpe = os.clock() + 3
		for _, f in aoChefe do f(m, e, chefe) end
	end
	local vida = hum.Health
	hum.HealthChanged:Connect(function(nova)
		if nova < vida then e.irritadoAte = os.clock() + 10 end -- levou tiro: fica bravo e enxerga mais longe
		vida = nova
	end)
	hum.Died:Connect(function()
		vivos[m] = nil
		e.acaoN += 1 -- larga quem estava segurando
		raiz.Anchored = false -- morreu no meio de uma escalada: cai
		m:SetAttribute("Escalando", nil)
		local nh = e.ninho
		if nh then nh.mortos += 1 end
		if e.horda and id ~= "terno" then
			for _, f in aoMorrer do f() end
		end
		if e.chefe then -- o chefe do ninho carregava alguma coisa boa
			Inventario.premioRaro(chaoAbaixo(raiz.Position), LootRaro.um(rng, Config.CHEFE_EPICO))
		end
		if chefe then -- chefe da onda: três prêmios (quatro da 50 em diante), o primeiro sempre épico
			local n = if chefe.quantos then 2 elseif chefe.onda >= 50 then 4 else 3
			for k = 1, n do
				local a = k * math.pi * 2 / n
				Inventario.premioRaro(chaoAbaixo(raiz.Position + Vector3.new(math.cos(a) * 3, 0, math.sin(a) * 3)), LootRaro.um(rng, if k == 1 then 1 else 0.5))
			end
		end
		Inventario.soltarLoot(raiz.Position - Vector3.new(0, 2.5, 0)) -- às vezes deixa alguma coisa no chão
		if id == "brutamontes" and rng:NextNumber() < Config.SORO_BRUTAMONTES then
			Inventario.largarNoChao(raiz.Position + Vector3.new(1.5, -2.5, 0), "soro", 1) -- carregava um soro
		end
		if t.unico then ZumbiModelo.TIPOS[id] = nil end -- zumbi de jogador: o tipo era só dele
		desmontar(m)
	end)
	return m
end

-- jogador que morreu infectado levanta como zumbi: pele esverdeada a partir da dele, a calça dele, regata suja,
-- e o nome dele em cima ("Zumbi Fulano")
local function virarZumbi(j: Player, cf: CFrame)
	local ap = Personagens.obter(j)
	local pele = Color3.fromHex(ap.pele):Lerp(Color3.fromHex("#7f9a62"), 0.6)
	local id = `jogador_{j.UserId}_{math.floor(os.clock())}`
	ZumbiModelo.TIPOS[id] = {
		nome = j.DisplayName, pele = "#" .. pele:ToHex(), camisa = "#c9c0a8", calca = ap.calca,
		vida = 120, velocidade = 9, dano = 15, escala = 1, unico = true,
	}
	local m = criar(id, cf.Position - Vector3.new(0, 3, 0), false)
	if not m then return end
	m:PivotTo(CFrame.new(cf.Position + Vector3.new(0, 0.2, 0)) * cf.Rotation)
	local e = vivos[m]
	if e then e.irritadoAte = os.clock() + 15 end -- levanta com fome: enxerga longe
	-- levanta devagar: fica parado um instante
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = true
		task.delay(1.2, function()
			if hum.Health > 0 then hum.PlatformStand = false end
		end)
	end
end

-- ponto no chão longe o bastante de todos os jogadores (mas não demais de algum)
-- `ang` e `abre`: só dessa direção
local function pontoNascer(mn: number, mx: number, direcao: number?, abre: number?): Vector3?
	local alvos = alvosVivos()
	for k = 1, 36 do -- o mapa é quase todo prédio: insiste mais
		local centro = if #alvos > 0 then alvos[rng:NextInteger(1, #alvos)].Position else Vector3.zero
		local folga = abre or 0
		local ang, d = if direcao then direcao + rng:NextNumber(-folga, folga) else rng:NextNumber(0, math.pi * 2), rng:NextNumber(mn, mx) + math.min(k, 12) * 5 -- não achou: tenta mais longe
		local p = Vector3.new(centro.X + math.cos(ang) * d, 0, centro.Z + math.sin(ang) * d)
		local naAvenida = false
		if k > 4 and Config.MAPA_ESTILO == "escola" then -- jogador na outra margem do rio: vêm pela Av. Marginal
			local g, rua = RuasModelo.giro(RuasModelo.RIO.rua), RuasModelo.RIO
			if centro.X * math.sin(g) + centro.Z * math.cos(g) > rua.ate then
				local x = centro.X * math.cos(g) - centro.Z * math.sin(g) + (if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(mn, mx)
				if math.abs(x) < 300 then p, naAvenida = RuasModelo.ponto(rua.rua, x, rua.fim + rng:NextNumber(3, 13)), true end
			end
		end
		local ok = p.Magnitude < Config.MAPA_RAIO and Vector2.new(p.X, p.Z).Magnitude > 40 and (naAvenida or not PredioModelo.dentro(p, 3))
			and (Config.MAPA_ESTILO ~= "escola" or FechoModelo.dentro(p, 4))
			and not (Config.MAPA_ESTILO == "escola" and EscolaModelo.dentro(p, 4))
		for _, a in alvos do
			if (a.Position - p).Magnitude < mn then ok = false end
		end
		if ok then return p end
	end
	return nil
end

-- o grupo inteiro do ninho acorda de uma vez (os clientes animam o grito)
local function acordar(nh: Ninho, agora: number, onde: Vector3?)
	local t = workspace:GetServerTimeNow()
	for _, m in nh.membros do
		local e = vivos[m]
		if e and e.dormindo then
			e.dormindo = false
			e.irritadoAte = math.max(e.irritadoAte, agora + 12)
			e.proxGrito = agora + 20 -- já grita ao acordar
			if onde then e.visto, e.vistoEm, e.procura = onde, agora, Config.ZUMBI_PROCURA end
			m:SetAttribute("Dormindo", nil)
			m:SetAttribute("Acordou", t)
		end
	end
end

-- ===== escalar carro / obstáculo =====
-- Obstáculo na frente (na direção de `para`) entre ESCALAR_MIN e ESCALAR_MAX de altura, com espaço em cima: o zumbi
-- agarra a beirada (pose "Escalando" nos clientes), se puxa para cima e fica de pé lá em cima. Com o corpo ancorado
-- enquanto sobe (sem física brigando); o tempo depende da altura e do tipo (corredor rápido, brutamontes devagar).
local filtroEscalar = RaycastParams.new()
filtroEscalar.IgnoreWater = true
filtroEscalar.FilterType = Enum.RaycastFilterType.Exclude

-- desmembrado (Systems/Desmembramento): sem perna rasteja devagar
local function fatorVel(m: Model): number
	return (m:GetAttribute("FatorVel") :: number?) or 1
end
local function semBracos(m: Model): boolean
	return m:GetAttribute("SemBracoE") == true and m:GetAttribute("SemBracoD") == true
end

local function tentarEscalar(m: Model, e: Estado, para: Vector3, agora: number): boolean
	if m:GetAttribute("Rastejando") or semBracos(m) then return false end -- rastejando ou sem braços: não escala
	if e.escalando or agora < e.proxEscalar then return false end
	e.proxEscalar = agora + 0.8
	local raiz = e.raiz
	local esc = e.tipo.escala
	local pe = raiz.Position.Y - 3 * esc -- altura dos pés
	local plano = Vector3.new(para.X - raiz.Position.X, 0, para.Z - raiz.Position.Z)
	if plano.Magnitude < 0.5 then return false end
	local dir = plano.Unit
	local ignorar: { Instance } = { pasta }
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(ignorar, p.Character) end
	end
	for _, nome in { "Itens", "ArmasNoChao", "Motos", "Granadas" } do
		local f = workspace:FindFirstChild(nome)
		if f then table.insert(ignorar, f) end
	end
	filtroEscalar.FilterDescendantsInstances = ignorar
	-- tem coisa na frente, na altura do joelho?
	local frente = workspace:Raycast(Vector3.new(raiz.Position.X, pe + 0.8, raiz.Position.Z), dir * (2.5 + esc), filtroEscalar)
	if not frente then return false end
	-- onde fica o topo (um pouco depois da beirada) e se dá para ficar de pé lá
	local sobre = frente.Position + dir * 1.3
	local topo = workspace:Raycast(Vector3.new(sobre.X, pe + Config.ZUMBI_ESCALAR_MAX + 1, sobre.Z), Vector3.new(0, -(Config.ZUMBI_ESCALAR_MAX + 1), 0), filtroEscalar)
	if not topo then return false end
	local altura = topo.Position.Y - pe
	if altura < Config.ZUMBI_ESCALAR_MIN or altura > Config.ZUMBI_ESCALAR_MAX then return false end
	if workspace:Raycast(topo.Position + Vector3.new(0, 0.1, 0), Vector3.new(0, 5 * esc, 0), filtroEscalar) then return false end -- sem espaço em cima
	-- sobe
	e.escalando = true
	m:SetAttribute("Escalando", workspace:GetServerTimeNow())
	local rapidez = if e.tipo.velocidade >= 14 then 0.6 elseif esc > 1.2 then 1.6 else 1
	local tSobe = (0.35 + altura * 0.16) * rapidez
	local inicio = raiz.CFrame
	local olhar = CFrame.lookAt(Vector3.zero, dir)
	local agarra = CFrame.new(frente.Position - dir * 0.6 + Vector3.new(0, raiz.Position.Y - pe, 0)) * olhar -- encostado
	local emCima = CFrame.new(topo.Position + Vector3.new(0, 3 * esc + 0.1, 0)) * olhar
	local meio = CFrame.new(Vector3.new(agarra.X, emCima.Y, agarra.Z)) * olhar -- já em cima, ainda na beirada
	raiz.Anchored = true
	e.hum:Move(Vector3.zero)
	task.spawn(function()
		local function mover(de: CFrame, ate: CFrame, tempo: number)
			local t0 = os.clock()
			while os.clock() - t0 < tempo do
				if e.hum.Health <= 0 or not m.Parent then return end
				local k = (os.clock() - t0) / tempo
				k = k * k * (3 - 2 * k)
				raiz.CFrame = de:Lerp(ate, k)
				RunService.Heartbeat:Wait()
			end
			raiz.CFrame = ate
		end
		mover(inicio, agarra, 0.15 * rapidez) -- encosta na lataria
		mover(agarra, meio, tSobe) -- se puxa para cima
		mover(meio, emCima, 0.25 * rapidez) -- passa a perna e fica de pé
		if m.Parent then
			raiz.Anchored = false
			m:SetAttribute("Escalando", nil)
		end
		e.escalando = false
		e.tParado = 0
		-- subiu num carro: às vezes pisa e estoura um vidro
		if m.Parent and e.hum.Health > 0 and rng:NextNumber() < Config.ZUMBI_PISA_VIDRO then
			local v = Carros.carroPerto(raiz.Position, 0.5)
			if v then Carros.quebrarVidro(v, raiz.Position - Vector3.new(0, 2.5 * esc, 0)) end
		end
		e.ultimaPos = raiz.Position
	end)
	return true
end

-- soca a janela do carro encostado (anima o golpe nos clientes e o vidro estoura logo depois)
local function socarVidro(m: Model, e: Estado, v: any, agora: number)
	if semBracos(m) then return end -- sem braços não soca
	e.proxVidro = agora + rng:NextNumber(2, 3.5)
	local raiz = e.raiz
	local alvo = Vector3.new(v.centro.X, raiz.Position.Y, v.centro.Z)
	if (alvo - raiz.Position).Magnitude > 0.3 then raiz.CFrame = CFrame.lookAt(raiz.Position, alvo) end
	e.hum:Move(Vector3.zero)
	m:SetAttribute("Ataque", workspace:GetServerTimeNow())
	task.delay(0.25, function()
		if e.hum.Health > 0 and m.Parent then
			Carros.quebrarVidro(v, raiz.Position + raiz.CFrame.LookVector * 1.5)
		end
	end)
end

-- ===== entrar nos prédios: pathfinding =====
-- Com o alvo à vista e no mesmo nível, o zumbi vai reto (como sempre). Com parede no meio ou o alvo em outro andar,
-- pede um caminho ao PathfindingService (entra pela porta, sobe escada e escada de mão, rampa, pula o que precisar)
-- e segue os pontos. No máximo ZUMBI_ROTAS_JUNTAS cálculos ao mesmo tempo; cada zumbi recalcula de ZUMBI_ROTA_INTERVALO
-- em ZUMBI_ROTA_INTERVALO s, e só se o alvo andou ou o caminho ficou velho.
local rotasCalculando = 0
local filtroVisao = RaycastParams.new()
filtroVisao.IgnoreWater = true
filtroVisao.FilterType = Enum.RaycastFilterType.Exclude
local proxFiltroVisao = 0
local function atualizarFiltroVisao(agora: number)
	if agora < proxFiltroVisao then return end
	proxFiltroVisao = agora + 1
	local ignorar: { Instance } = { pasta }
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(ignorar, p.Character) end
	end
	for _, nome in { "Itens", "ArmasNoChao", "Motos", "Granadas", "Carros", "AdesivosLocais" } do
		local f = workspace:FindFirstChild(nome)
		if f then table.insert(ignorar, f) end
	end
	filtroVisao.FilterDescendantsInstances = ignorar
end

-- dá para ir reto até `alvo`? (mesmo nível e nada sólido entre o peito do zumbi e ele)
local function veDireto(e: Estado, alvo: Vector3): boolean
	local o = e.raiz.Position + Vector3.new(0, 1, 0)
	if math.abs(alvo.Y - e.raiz.Position.Y) > 4 * e.tipo.escala then return false end
	local res = workspace:Raycast(o, alvo - o, filtroVisao)
	if res then return false end
	return Config.MAPA_ESTILO ~= "escola" or not QuartelModelo.gradeNoMeio(o, alvo) -- enxerga pela grade, mas tem que dar a volta
end

local function pedirRota(e: Estado, destino: Vector3, agora: number)
	if e.calculando or agora < e.proxRota or rotasCalculando >= Config.ZUMBI_ROTAS_JUNTAS then return end
	e.calculando = true
	e.proxRota = agora + Config.ZUMBI_ROTA_INTERVALO
	rotasCalculando += 1
	local esc = e.tipo.escala
	task.spawn(function()
		local caminho = PathfindingService:CreatePath({
			AgentRadius = 1.6 * esc, AgentHeight = 5.4 * esc, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4,
		})
		local ok = pcall(function() caminho:ComputeAsync(e.raiz.Position, destino) end)
		rotasCalculando -= 1
		e.calculando = false
		if ok and caminho.Status == Enum.PathStatus.Success and e.hum.Health > 0 then
			e.rota = { pontos = caminho:GetWaypoints(), i = 2, alvo = destino, criada = os.clock() }
		else
			e.rota = nil -- sem caminho: vai reto (e pula/escala/soca vidro como antes)
		end
		caminho:Destroy()
	end)
end

-- anda para o próximo ponto da rota; devolve false se não há rota (ou acabou)
local function seguirRota(e: Estado, pos: Vector3): boolean
	local r = e.rota
	if not r then return false end
	local pe = pos.Y - 3 * e.tipo.escala
	local wp = r.pontos[r.i]
	while wp do
		local dh = Vector2.new(wp.Position.X - pos.X, wp.Position.Z - pos.Z).Magnitude
		if dh < 2.2 and math.abs(wp.Position.Y - pe) < 3.5 then
			r.i += 1
			wp = r.pontos[r.i]
		else
			break
		end
	end
	if not wp then
		e.rota = nil
		return false
	end
	if wp.Action == Enum.PathWaypointAction.Jump then e.hum.Jump = true end
	e.hum:MoveTo(wp.Position)
	return true
end

-- vai até `destino`: reto se der, senão pelo caminho calculado
local function irAte(e: Estado, destino: Vector3, agora: number, perto: boolean)
	if perto or veDireto(e, destino) then
		e.rota = nil
		e.hum:MoveTo(destino)
		return
	end
	local r = e.rota
	if not r or (r.alvo - destino).Magnitude > 8 or os.clock() - r.criada > Config.ZUMBI_ROTA_VELHA then
		pedirRota(e, destino, agora)
	end
	if not seguirRota(e, e.raiz.Position) then e.hum:MoveTo(destino) end
end

-- ===== ações: golpes especiais, grito, cambalear, cair =====
local function sorteia(faixa: { number }): number
	return rng:NextNumber(faixa[1], faixa[2])
end
local function parar(e: Estado)
	e.rota = nil
	e.hum:MoveTo(e.raiz.Position)
	e.hum:Move(Vector3.zero)
end
-- começa uma ação que dura `dur` s (os clientes animam pelo nome); devolve o número dela: mudou = foi interrompida
local function agir(m: Model, e: Estado, nome: string, dur: number): number
	e.acaoN += 1
	e.ocupadoAte = os.clock() + dur
	m:SetAttribute("Acao", nome)
	m:SetAttribute("AcaoT", workspace:GetServerTimeNow())
	return e.acaoN
end
local function vale(m: Model, e: Estado, n: number): boolean
	return e.acaoN == n and e.hum.Health > 0 and m.Parent ~= nil
end
local function virarPara(e: Estado, para: Vector3)
	local p = e.raiz.Position
	local reto = Vector3.new(para.X, p.Y, para.Z)
	if (reto - p).Magnitude > 0.3 then e.raiz.CFrame = CFrame.lookAt(p, reto) end
end

-- cai no chão de verdade (física) e levanta depois de `tempo` s (o pensar tira)
local function cair(m: Model, e: Estado, vel: Vector3, tempo: number)
	if e.escalando or e.raiz.Anchored then return end
	agir(m, e, "caido", tempo)
	e.caidoAte = os.clock() + tempo
	e.rota = nil
	e.hum.PlatformStand = true
	e.raiz:ApplyImpulse(vel * e.raiz.AssemblyMass)
end

-- cada dano em zumbi passa por aqui: vai atrás de quem atirou; o dano somado em meio segundo faz cambalear ou cair
local function levouTiro(hum: Humanoid, dano: number, tipo: string, parte: BasePart?, origem: Vector3?)
	local m = hum.Parent
	local e = if m and m:IsA("Model") then vivos[m] else nil
	if not e or not m or not m:IsA("Model") or hum.Health <= 0 or dano <= 0 then return end
	local agora = os.clock()
	if origem and not e.alvo then
		e.ouviu, e.ouviuAte, e.visto = origem, agora + 20, nil
	end
	if agora - e.abaloEm > 0.5 then e.abalo = 0 end
	e.abaloEm = agora
	e.abalo += dano / hum.MaxHealth
	if e.escalando or agora < e.caidoAte or m:GetAttribute("Rastejando") then return end
	local grande = e.tipo.escala > 1.2
	local dir = if origem then (e.raiz.Position - origem) * Vector3.new(1, 0, 1) else Vector3.zero
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.zero
	local naPerna = tipo == "bala" and parte ~= nil and string.find(Corpo.nome6(parte.Name) or "", "Leg") ~= nil
	local cai = (tipo == "explosao" and not e.tipo.chefe) or (not grande and (e.abalo >= Config.ZUMBI_CAI or (naPerna and e.abalo >= 0.12 and rng:NextNumber() < Config.ZUMBI_CAI_PERNA)))
	if cai then
		e.abalo = 0
		cair(m, e, dir * (if tipo == "explosao" then 26 else 14) + Vector3.new(0, 10, 0), Config.ZUMBI_CAIDO)
	elseif e.abalo >= Config.ZUMBI_CAMBALEIA * (if grande then 1.6 else 1) then
		e.abalo = 0
		agir(m, e, "cambaleia", 0.5)
		parar(e)
		e.raiz:ApplyImpulse(dir * 9 * e.raiz.AssemblyMass)
	end
end

-- acerta o alvo se ainda dá (perto, sem porta no meio, sem estar rolando); devolve o personagem acertado
local function acertar(m: Model, e: Estado, alvo: BasePart, alcance: number, mult: number, tipo: Coletes.TipoDano?): Model?
	local char = alvo.Parent
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not char:IsA("Model") or not h or h.Health <= 0 or e.hum.Health <= 0 then return nil end
	if (alvo.Position - e.raiz.Position).Magnitude > alcance or Portas.entre(e.raiz.Position, alvo.Position) then return nil end
	if Rolamento.invencivel(char) then return nil end -- rolando: passa
	Coletes.dano(h, e.tipo.dano * mult * ((m:GetAttribute("FatorDano") :: number?) or 1), tipo or "mordida", nil, e.raiz.Position) -- sem braço, mais fraco
	return char
end
-- empurra (e derruba, se `tempo` > 0) o jogador: a física do personagem é do cliente dele (Controllers/Derrubado)
local function empurrarJogador(char: Model, vel: Vector3, tempo: number)
	local j = Players:GetPlayerFromCharacter(char)
	local h = char:FindFirstChildOfClass("Humanoid")
	if j and h and h.Health > 0 and not h.Sit then Rede.para(j, "Derrubar", vel, tempo) end
end

local function rumo(e: Estado, alvo: BasePart): Vector3
	local d = (alvo.Position - e.raiz.Position) * Vector3.new(1, 0, 1)
	return if d.Magnitude > 0.1 then d.Unit else e.raiz.CFrame.LookVector
end

-- corredor: agacha e pula em cima
local function bote(m: Model, e: Estado, alvo: BasePart)
	local n = agir(m, e, "bote", 1.7)
	parar(e)
	virarPara(e, alvo.Position)
	task.spawn(function()
		task.wait(0.4)
		if not vale(m, e, n) then return end
		local dir = rumo(e, alvo)
		virarPara(e, alvo.Position)
		e.hum.WalkSpeed = Config.BOTE_VEL
		e.hum:MoveTo(e.raiz.Position + dir * 40)
		e.hum.Jump = true
		e.raiz.AssemblyLinearVelocity = dir * Config.BOTE_VEL + Vector3.new(0, 24, 0)
		local t0 = os.clock()
		while os.clock() - t0 < 0.6 do
			RunService.Heartbeat:Wait()
			if not vale(m, e, n) then return end
			local char = acertar(m, e, alvo, 3.6 * math.max(1, e.tipo.escala), Config.BOTE_DANO)
			if char then
				empurrarJogador(char, dir * 22 + Vector3.new(0, 8, 0), 0)
				break
			end
		end
		e.hum.WalkSpeed = e.tipo.velocidade
		parar(e) -- errou ou acertou: fica um instante se recuperando
	end)
end

-- brutamontes: urra e corre reto (não faz curva); pega alguém, derruba; bate na parede, fica tonto
local function investida(m: Model, e: Estado, alvo: BasePart, alvos: { BasePart })
	local n = agir(m, e, "investida", 0.8 + Config.INVESTIDA_TEMPO + 0.4)
	m:SetAttribute("Acordou", workspace:GetServerTimeNow()) -- o som do grito
	parar(e)
	virarPara(e, alvo.Position)
	task.spawn(function()
		task.wait(0.8)
		if not vale(m, e, n) then return end
		local dir = rumo(e, alvo)
		e.hum.WalkSpeed = Config.INVESTIDA_VEL
		e.hum:MoveTo(e.raiz.Position + dir * 60)
		local t0 = os.clock()
		local pegos: { [BasePart]: boolean } = {}
		while os.clock() - t0 < Config.INVESTIDA_TEMPO do
			RunService.Heartbeat:Wait()
			if not vale(m, e, n) then return end
			for _, a in alvos do
				if pegos[a] or not a.Parent then continue end
				local char = acertar(m, e, a, 4.6 * e.tipo.escala / 1.35, 1)
				if char then
					pegos[a] = true
					empurrarJogador(char, dir * 38 + Vector3.new(0, 20, 0), 1.3)
				end
			end
			if os.clock() - t0 > 0.35 and (e.raiz.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude < 5 then
				Portas.empurrar(e.raiz.Position)
				agir(m, e, "tonto", Config.INVESTIDA_TONTO)
				break
			end
		end
		e.hum.WalkSpeed = e.tipo.velocidade
		parar(e)
	end)
end

-- andarilho: agarra e morde várias vezes; solta se o jogador rolar, se levar um tranco ou morrer
local function agarrar(m: Model, e: Estado, alvo: BasePart, char: Model)
	local n = agir(m, e, "agarra", 0.35 + Config.AGARRA_MORDIDAS * 0.7)
	parar(e)
	local j = Players:GetPlayerFromCharacter(char)
	task.spawn(function()
		task.wait(0.35)
		if not vale(m, e, n) or char:GetAttribute("Agarrado") then return end
		if (alvo.Position - e.raiz.Position).Magnitude > 5 or Rolamento.invencivel(char) then return end
		char:SetAttribute("Agarrado", true)
		if j then Rede.para(j, "AvisoInventario", "AGARRADO! ROLE PARA SE SOLTAR") end
		local solto = false
		for _ = 1, Config.AGARRA_MORDIDAS do
			local t0 = os.clock()
			while os.clock() - t0 < 0.65 and not solto do
				RunService.Heartbeat:Wait()
				local h = char:FindFirstChildOfClass("Humanoid")
				solto = not vale(m, e, n) or not char.Parent or not h or h.Health <= 0 or char:GetAttribute("Rolando") ~= nil
					or (alvo.Position - e.raiz.Position).Magnitude > 7
				if not solto then virarPara(e, alvo.Position) end
			end
			if solto then break end
			acertar(m, e, alvo, 7, Config.AGARRA_DANO)
		end
		char:SetAttribute("Agarrado", nil)
		if solto and vale(m, e, n) then agir(m, e, "cambaleia", 0.7) end -- se soltou: o zumbi se desequilibra
	end)
end

-- operário: levanta os dois braços e desce com tudo
local function pancada(m: Model, e: Estado, alvo: BasePart)
	local n = agir(m, e, "pancada", 1.1)
	parar(e)
	virarPara(e, alvo.Position)
	task.delay(0.55, function()
		if not vale(m, e, n) then return end
		local char = acertar(m, e, alvo, Config.ZUMBIS_ALCANCE_ATAQUE * e.tipo.escala + 1.5, if e.tipo.chefe then 1.3 else Config.PANCADA_DANO)
		if char then empurrarJogador(char, rumo(e, alvo) * 26 + Vector3.new(0, 10, 0), 0) end
	end)
end

-- chefe: tenta os poderes dele em ordem sorteada (os do corpo aqui, os outros em Systems/Chefes)
local function golpeDeChefe(m: Model, e: Estado, alvo: BasePart, dist: number, alvos: { BasePart }, agora: number, chefe: any): boolean
	local lista = table.clone(chefe.poderes)
	rng:Shuffle(lista)
	for _, nome in lista do
		if agora < (e.recargas[nome] or 0) then continue end
		local fez = false
		if nome == "pancada" then
			fez = dist < Config.ZUMBIS_ALCANCE_ATAQUE * e.tipo.escala and not Portas.entre(e.raiz.Position, alvo.Position)
			if fez then pancada(m, e, alvo) end
		elseif nome == "bote" or nome == "investida" then
			local f: { number } = if nome == "bote" then Config.BOTE_DIST else Config.INVESTIDA_DIST
			fez = dist > f[1] and dist < f[2] and not e.rota and veDireto(e, alvo.Position)
			if fez and nome == "bote" then bote(m, e, alvo) elseif fez then investida(m, e, alvo, alvos) end
		else
			local f = poderes[nome]
			fez = f ~= nil and f(m, e, alvo, dist, alvos, chefe)
		end
		if fez then
			e.recargas[nome] = agora + (recargas[nome] or 5) * rng:NextNumber(0.9, 1.3)
			e.proxGolpe = agora + rng:NextNumber(Config.CHEFE_ENTRE[1], Config.CHEFE_ENTRE[2]) * (if e.furia then 0.65 else 1)
			return true
		end
	end
	e.proxGolpe = agora + 0.4
	return false
end

-- tenta o golpe do tipo dele; devolve true se começou
local function golpeEspecial(m: Model, e: Estado, alvo: BasePart, dist: number, alvos: { BasePart }, agora: number): boolean
	if agora < e.proxGolpe or m:GetAttribute("Rastejando") then return false end
	local char = alvo.Parent
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not char:IsA("Model") or not h then return false end
	if e.tipo.chefe then return golpeDeChefe(m, e, alvo, dist, alvos, agora, e.tipo.chefe) end
	local tipo = m:GetAttribute("Tipo")
	if tipo == "corredor" or tipo == "brutamontes" then
		local f: { number } = if tipo == "corredor" then Config.BOTE_DIST else Config.INVESTIDA_DIST
		if dist < f[1] or dist > f[2] or e.rota or not veDireto(e, alvo.Position) then return false end
		if tipo == "corredor" then
			e.proxGolpe = agora + sorteia(Config.BOTE_RECARGA)
			bote(m, e, alvo)
		else
			e.proxGolpe = agora + sorteia(Config.INVESTIDA_RECARGA)
			investida(m, e, alvo, alvos)
		end
		return true
	end
	if dist > Config.ZUMBIS_ALCANCE_ATAQUE * e.tipo.escala or semBracos(m) or Portas.entre(e.raiz.Position, alvo.Position) then return false end
	if tipo == "operario" then
		if rng:NextNumber() > Config.PANCADA_CHANCE then
			e.proxGolpe = agora + 2.5
			return false
		end
		e.proxGolpe = agora + sorteia(Config.PANCADA_RECARGA)
		pancada(m, e, alvo)
		return true
	elseif not h.Sit and not char:GetAttribute("Agarrado") then
		if rng:NextNumber() > Config.AGARRA_CHANCE then
			e.proxGolpe = agora + 2.5
			return false
		end
		e.proxGolpe = agora + sorteia(Config.AGARRA_RECARGA)
		agarrar(m, e, alvo, char)
		return true
	end
	return false
end

-- ===== sentidos =====
-- enxerga `alvo` daqui? (parede tapa; vidro e grade não). Deitado atrás de um murinho não aparece.
local function enxerga(e: Estado, alvo: BasePart): boolean
	local o = e.raiz.Position + Vector3.new(0, 1.5 * e.tipo.escala, 0)
	local deitado = alvo.Parent ~= nil and alvo.Parent:GetAttribute("Deitado") ~= nil
	local fim = alvo.Position + Vector3.new(0, if deitado then 0 else 1.2, 0)
	for _ = 1, 3 do
		local res = workspace:Raycast(o, fim - o, filtroVisao)
		if not res then return true end
		if res.Instance.Transparency < 0.4 then return false end
		if (fim - res.Position).Magnitude < 0.4 then return true end
		o = res.Position + (fim - o).Unit * 0.2 -- vidro: continua do outro lado
	end
	return false
end

-- barulho em `origem`. `forte` (tiro, alarme): deixa bravo e acorda ninho de longe; passo só chama quem está perto
local function escutar(origem: Vector3, raio: number, forte: boolean)
	local agora = os.clock()
	for _, e in vivos do
		if (e.raiz.Position - origem).Magnitude > raio * (if e.dormindo and not forte then 0.6 else 1) then continue end
		if forte then e.irritadoAte = math.max(e.irritadoAte, agora + 8) end
		e.ouviu = origem
		e.ouviuAte = agora + (if forte then 20 else 8)
		if not e.alvo then e.visto = nil end -- o barulho novo vale mais que a lembrança
	end
end
local function passosDosJogadores(alvos: { BasePart })
	local chuva = 1 - 0.4 * (workspace:GetAttribute("Chuva") :: number? or 0)
	for _, a in alvos do
		local char = a.Parent
		local h = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not h or char:GetAttribute("Deitado") then continue end
		local v = (a.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local raio = if h.Sit then (if v > 6 then Config.ZUMBI_OUVE_MOTOR else 0)
			elseif v < 3 then 0
			elseif char:GetAttribute("Correndo") then Config.ZUMBI_OUVE_CORRER
			else Config.ZUMBI_OUVE_ANDAR
		if raio > 0 then escutar(a.Position, raio * chuva, false) end
	end
end

-- quantos perseguem cada jogador e que lugares em volta dele estão ocupados (refeito a cada volta do laço)
local perseguindo: { [BasePart]: number } = {}
local lugares: { [BasePart]: { [number]: number } } = {}
local function contarCerco()
	table.clear(perseguindo)
	table.clear(lugares)
	for _, e in vivos do
		local a = e.alvo
		if not a then continue end
		perseguindo[a] = (perseguindo[a] or 0) + 1
		if e.vaga > 0 then
			local l = lugares[a] or {}
			lugares[a] = l
			l[e.vaga] = (l[e.vaga] or 0) + 1
		end
	end
end

local function escolherAlvo(e: Estado, alvos: { BasePart }, agora: number): BasePart?
	local irritado = agora < e.irritadoAte
	local pos, olhar = e.raiz.Position, e.raiz.CFrame.LookVector
	local faro = (if irritado then Config.ZUMBIS_FARO_IRRITADO else Config.ZUMBIS_FARO)
		* (1 - 0.4 * (workspace:GetAttribute("Neblina") :: number? or 0)) -- na neblina enxergam menos
	if ordem and ordem.alvo and e.horda and not e.tipo.chefe and agora < ordem.ate and table.find(alvos, ordem.alvo) then return ordem.alvo end -- "todos em um só"
	local melhor: BasePart?, nota = nil, math.huge
	for _, a in alvos do
		local d = (a.Position - pos).Magnitude
		local n = MenteZumbi.nota(d, perseguindo[a] or 0, a == e.alvo, Config.ZUMBI_DIVIDE)
		if n >= nota then continue end
		local nh = e.ninho
		if nh and nh.chefe and (a.Position - nh.pos).Magnitude > Config.MINICHEFE.CERCO then continue end -- defende o lugar dele: não vai longe
		if not e.horda then -- a horda sabe onde todo mundo está
			local deitado = a.Parent ~= nil and a.Parent:GetAttribute("Deitado") ~= nil
			local fator = (if deitado and not irritado then Config.DEITADO_FARO else 1) * Genetica.fator(a.Parent, "faro") -- deitado: passa mais despercebido
			if d > faro * fator then continue end
			if a ~= e.alvo and d > Config.ZUMBI_SENTE * fator and not MenteZumbi.noCone(olhar, pos, a.Position, Config.ZUMBI_VISAO_ANGULO) then continue end
			if not enxerga(e, a) then continue end
		end
		melhor, nota = a, n
	end
	return melhor
end

-- achou alguém: para, grita, e os acordados em volta vêm procurar ali
local function gritar(m: Model, e: Estado, alvo: BasePart, agora: number)
	e.proxGrito = agora + 25
	agir(m, e, "grito", 0.9)
	m:SetAttribute("Acordou", workspace:GetServerTimeNow())
	parar(e)
	virarPara(e, alvo.Position)
	for outro, o in vivos do
		if outro == m or o.dormindo or o.alvo or (o.raiz.Position - e.raiz.Position).Magnitude > Config.ZUMBI_GRITO_RAIO then continue end
		o.visto, o.vistoEm, o.procura = alvo.Position, agora, Config.ZUMBI_PROCURA
		o.proxGrito = agora + 12 -- foi chamado: não grita de novo em seguida
	end
end

-- atrás de `alvo`: chega (cercando, se tem mais gente), escala, dá o golpe. Devolve true se começou outra coisa
local function perseguir(m: Model, e: Estado, alvo: BasePart, alvos: { BasePart }, agora: number): boolean
	local pos = e.raiz.Position
	local dist = (alvo.Position - pos).Magnitude
	local o = if ordem and agora < ordem.ate and e.horda and not e.tipo.chefe then ordem else nil
	e.hum.WalkSpeed = e.tipo.velocidade * (if e.horda and not e.tipo.chefe then Config.HORDA_VELOCIDADE else 1) * fatorVel(m)
		* (if agora < e.animadoAte or (o and o.nome == "investir") then 1.25 else 1) * (if e.furia then 1.35 else 1)
	if golpeEspecial(m, e, alvo, dist, alvos, agora) then return true end
	-- alvo dentro da escola com o portão fechado: não dá para entrar por outro lado, então vai para o portão e bate
	if Config.MAPA_ESTILO == "escola" and not workspace:GetAttribute("PortaoAberto") and EscolaModelo.dentro(alvo.Position, 0)
		and not EscolaModelo.dentro(pos, 0) and alvo.Position.Y > -4 and pos.Y > -4 then
		local portao = Vector3.new(math.clamp(pos.X, -7, 7), pos.Y, EscolaModelo.FRENTE - 1)
		irAte(e, if (portao - pos).Magnitude < 14 then portao else portao + Vector3.new(0, 0, 9), agora, (portao - pos).Magnitude < 14)
		return false
	end
	-- ordem do homem de terno: vai para o lugar dele no plano
	if o then
		local p = EstrategiaZumbi.destino(o.nome, pos, alvo.Position, o.ponto, e.num, agora - o.desde)
		if p and (o.nome == "recuar" or o.nome == "proteger" or not workspace:Raycast(alvo.Position, p - alvo.Position, filtroVisao)) then
			irAte(e, p, agora, false)
			return false
		end
	end
	local cercou = false
	if dist > 4.5 and dist < Config.ZUMBI_CERCO_RAIO and (perseguindo[alvo] or 0) > 1 and veDireto(e, alvo.Position) then
		if e.vaga == 0 then
			local l = lugares[alvo] or {}
			lugares[alvo] = l
			e.vaga = MenteZumbi.vaga(alvo.Position, pos, l)
			l[e.vaga] = (l[e.vaga] or 0) + 1
		end
		local p = MenteZumbi.cerco(alvo.Position, pos, e.vaga, 3)
		if not workspace:Raycast(alvo.Position, p - alvo.Position, filtroVisao) then -- parede no lugar dele: vai reto
			e.rota = nil
			e.hum:MoveTo(p)
			cercou = true
		end
	end
	-- reto se te vê no mesmo nível; senão pelo caminho (porta, escada, contornando parede)
	if not cercou then irAte(e, alvo.Position, agora, dist < 5 or dist > Config.ZUMBI_ROTA_RAIO) end
	-- o jogador subiu em cima de um carro (ou o zumbi empacou nele): escala atrás
	local acima = alvo.Position.Y - pos.Y
	if e.rota then
		-- seguindo um caminho: só se empacar (pula e recalcula)
	elseif dist < 9 and acima > 1.2 then
		if tentarEscalar(m, e, alvo.Position, agora) then return true end
	elseif e.tParado > 0.5 then
		-- empacou num carro: às vezes soca a janela (barulho, alarme), senão sobe por cima
		local v = if agora > e.proxVidro then Carros.carroPerto(pos, 2.5) else nil
		if v and rng:NextNumber() < Config.ZUMBI_SOCA_VIDRO then
			socarVidro(m, e, v, agora)
			return true
		end
		if tentarEscalar(m, e, alvo.Position, agora) then return true end
	end
	local alcance = Config.ZUMBIS_ALCANCE_ATAQUE * e.tipo.escala
	if dist < alcance and agora - e.ultimoAtaque > Config.ZUMBIS_INTERVALO_ATAQUE and not Portas.entre(pos, alvo.Position) then
		e.ultimoAtaque = agora
		m:SetAttribute("Ataque", workspace:GetServerTimeNow()) -- os clientes animam o golpe
		local n = e.acaoN
		task.delay(0.25, function()
			if vale(m, e, n) then acertar(m, e, alvo, alcance + 1.5, 1) end -- cambaleou no meio: errou
		end)
	end
	return false
end

-- sem ninguém por perto: passeia, bate num vidro, entra num prédio. Devolve true se está ocupado com outra coisa
local function vagar(m: Model, e: Estado, agora: number): boolean
	local pos = e.raiz.Position
	e.hum.WalkSpeed = e.tipo.velocidade * 0.45 * fatorVel(m)
	-- vagando encostado num carro: de vez em quando bate no vidro
	if agora > e.proxVidro and rng:NextNumber() < Config.ZUMBI_VIDRO_A_TOA then
		local v = Carros.carroPerto(pos, 2)
		if v then
			socarVidro(m, e, v, agora)
			return true
		end
	end
	if e.rota and seguirRota(e, pos) then
		-- passeando para dentro de um prédio/ruína
	elseif agora > e.proxVaguear then
		e.proxVaguear = agora + rng:NextNumber(4, 9)
		-- às vezes entra num prédio ou ruína perto (os pontos lá dentro), andando pelo caminho
		local dentro: Vector3? = nil
		if not e.ninho and rng:NextNumber() < Config.ZUMBI_ENTRA_PREDIO then
			local perto: { Vector3 } = {}
			for _, n in Predios.ninhos() do
				if (n.pos - pos).Magnitude < 70 then table.insert(perto, n.pos) end
			end
			if #perto > 0 then dentro = perto[rng:NextInteger(1, #perto)] end
		end
		if dentro then
			e.proxRota = 0
			pedirRota(e, dentro, agora)
			e.hum:MoveTo(dentro) -- até a rota chegar
		else
			local a = rng:NextNumber(0, math.pi * 2)
			local raio = if e.ninho then rng:NextNumber(1, 5) else rng:NextNumber(5, 25) -- os do ninho não saem da ruína
			e.hum:MoveTo(e.casa + Vector3.new(math.cos(a), 0, math.sin(a)) * raio)
		end
	end
	return false
end

local function pensar(m: Model, e: Estado, alvos: { BasePart }, agora: number)
	if e.escalando then return end
	if e.caidoAte > 0 then
		if agora < e.caidoAte then return end
		e.caidoAte = 0
		e.hum.PlatformStand = false -- levanta
		e.ocupadoAte = agora + 0.5
	end
	if agora < e.ocupadoAte then return end
	if m:GetAttribute("Acao") then m:SetAttribute("Acao", nil) end
	atualizarFiltroVisao(agora)
	local pos = e.raiz.Position
	if e.fugindo > 0 then
		-- amanheceu: corre para longe do jogador mais perto
		local perto: BasePart?, d = nil, math.huge
		for _, a in alvos do
			local x = (a.Position - pos).Magnitude
			if x < d then perto, d = a, x end
		end
		local dir = if perto then (pos - perto.Position) * Vector3.new(1, 0, 1) else e.raiz.CFrame.LookVector
		dir = if dir.Magnitude > 0.1 then dir.Unit else e.raiz.CFrame.LookVector
		e.alvo, e.vaga = nil, 0
		e.hum.WalkSpeed = math.max(Config.FUGA_VEL, e.tipo.velocidade) * fatorVel(m)
		if agora > e.proxVaguear then
			e.proxVaguear = agora + 3
			local a = rng:NextNumber(-0.6, 0.6) -- cada um para um lado
			e.casa = pos + CFrame.Angles(0, a, 0):VectorToWorldSpace(dir) * 60
		end
		irAte(e, e.casa, agora, false)
	elseif mentes[m:GetAttribute("Tipo") :: string] then
		mentes[m:GetAttribute("Tipo") :: string](m, e, alvos, agora)
	else
		if e.dormindo then
			-- dormindo: parado; acorda (com o grupo) se alguém chega perto, se levou dano ou se escutou barulho
			local onde: Vector3? = if e.ouviu and agora < e.ouviuAte then e.ouviu else nil
			local acorda = onde ~= nil or agora < e.irritadoAte
			for _, a in alvos do
				local deitado = a.Parent ~= nil and a.Parent:GetAttribute("Deitado") ~= nil
				if (a.Position - pos).Magnitude < Config.NINHO_ACORDA * (if deitado then Config.DEITADO_FARO else 1) * Genetica.fator(a.Parent, "faro") then
					acorda, onde = true, a.Position
				end
			end
			local nh = e.ninho
			if not nh or not acorda then return end
			acordar(nh, agora, onde)
		end
		local alvo = escolherAlvo(e, alvos, agora)
		if alvo then
			local novo = e.alvo == nil
			if alvo ~= e.alvo then
				-- conta já, para o próximo zumbi desta volta não escolher o mesmo
				local antes = e.alvo
				if antes then perseguindo[antes] = math.max(0, (perseguindo[antes] or 0) - 1) end
				perseguindo[alvo] = (perseguindo[alvo] or 0) + 1
				e.vaga = 0
			end
			e.alvo, e.visto, e.vistoEm, e.procura = alvo, alvo.Position, agora, Config.ZUMBI_PROCURA
			if novo and not e.horda and agora > e.proxGrito then
				gritar(m, e, alvo, agora)
				return
			end
			if perseguir(m, e, alvo, alvos, agora) then return end
		else
			local a = e.alvo
			if a then
				if a.Parent and agora - e.vistoEm < 1.5 then
					e.visto = a.Position -- acabou de sumir: ainda percebe para que lado foi
				else
					e.alvo, e.vaga = nil, 0
				end
			end
			local visto, ouviu = e.visto, e.ouviu
			if visto and agora - e.vistoEm < Config.ZUMBI_MEMORIA then
				-- perdeu de vista: vai até lá e olha uns cantos em volta
				e.hum.WalkSpeed = e.tipo.velocidade * 0.85 * fatorVel(m)
				irAte(e, visto, agora, false)
				if ((visto - pos) * Vector3.new(1, 0, 1)).Magnitude < 4 or e.tParado > 0.9 then
					e.tParado = 0
					e.procura -= 1
					if e.procura < 0 then
						e.visto = nil
					else
						local g = rng:NextNumber(0, math.pi * 2)
						e.visto = visto + Vector3.new(math.cos(g), 0, math.sin(g)) * rng:NextNumber(7, 16)
						agir(m, e, "procura", 1.3)
						parar(e)
						return
					end
				end
			elseif ouviu and agora < e.ouviuAte then
				-- escutou: vai andando até de onde veio o barulho e procura ali
				e.hum.WalkSpeed = e.tipo.velocidade * 0.8 * fatorVel(m)
				irAte(e, ouviu, agora, (pos - ouviu).Magnitude > Config.ZUMBI_ROTA_RAIO)
				if (pos - ouviu).Magnitude < 6 then
					e.ouviuAte = 0
					e.visto, e.vistoEm, e.procura = ouviu, agora, 2
				end
			elseif vagar(m, e, agora) then
				return
			end
		end
	end
	-- empacou em algum entulho: pula
	if e.hum.MoveDirection.Magnitude > 0 and (pos - e.ultimaPos).Magnitude < 0.4 then
		e.tParado += 0.2
		if e.tParado > 0.5 then -- porta ou portão fechado: bate até arrombar
			Portas.empurrar(pos)
			Portao.empurrar(pos)
		end
		if e.tParado > 1.2 then
			e.hum.Jump = true
			e.tParado = 0
			if e.rota then -- empacou no caminho: recalcula daqui
				e.rota = nil
				e.proxRota = 0
			end
		end
	else
		e.tParado = 0
	end
	e.ultimaPos = pos
end

-- moto bateu no zumbi `m` andando na direção `dir` a `vel` studs/s.
-- Devolve (morreu, tipo) ou nil se este zumbi já foi atropelado há pouco.
function Zumbis.atropelar(m: Model, dir: Vector3, vel: number): (boolean?, string?)
	local e = vivos[m]
	local agora = os.clock()
	if not e or e.hum.Health <= 0 or agora - e.ultimoAtropelo < 0.6 then return nil, nil end
	e.ultimoAtropelo = agora
	e.irritadoAte = agora + 10
	m:SetAttribute("Empurrao", dir * vel)
	e.hum:TakeDamage(math.max(0, vel - 8) * Config.ATROPELO_DANO_POR_VEL)
	local morreu = e.hum.Health <= 0
	if not morreu then cair(m, e, dir * vel * 0.55 + Vector3.new(0, 22, 0), 1.3) end -- sobreviveu: voa e fica caído um pouco
	return morreu, (m:GetAttribute("Tipo") :: string?)
end

-- ===== ninhos nas ruínas =====
-- o chão logo abaixo de `pos` (raio curto: dentro das ruínas não pode pegar o andar de cima nem cair dois andares)
chaoAbaixo = function(pos: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar: { Instance } = { pasta }
	for _, p in Players:GetPlayers() do
		if p.Character then table.insert(ignorar, p.Character) end
	end
	rp.FilterDescendantsInstances = ignorar
	local res = workspace:Raycast(pos, Vector3.new(0, -8, 0), rp)
	return if res then res.Position else pos - Vector3.new(0, 3, 0)
end
local ninhos: { Ninho } = {}

local function cuidarNinhos(alvos: { BasePart }, agora: number)
	local lista = Predios.ninhos() -- os prédios vão sendo montados aos poucos: a lista cresce
	for i = #ninhos + 1, #lista do
		table.insert(ninhos, { pos = lista[i].pos, grande = lista[i].grande, chefe = lista[i].chefe, membros = {}, mortos = 0, vazioAte = 0, esperaSair = false, tamanho = 0, esconderijo = nil })
	end
	-- quantos zumbis de ninho estão vivos
	local total = 0
	for _, nh in ninhos do
		local vivosNh: { Model } = {}
		for _, m in nh.membros do
			if vivos[m] then table.insert(vivosNh, m) end
		end
		if #nh.membros > 0 and #vivosNh == 0 then
			-- acabou o grupo: se mataram alguém, o ninho fica vazio um tempo; se só sumiram (longe), enche de novo
			if nh.mortos > 0 then
				nh.vazioAte = agora + (if nh.chefe then Config.MINICHEFE.VOLTA else Config.NINHO_VOLTA)
				nh.esperaSair = true
			end
			-- limparam o grupo inteiro: aparece o esconderijo do ninho (loot raro)
			if nh.mortos >= nh.tamanho and nh.tamanho > 0 and not (nh.esconderijo and nh.esconderijo.Parent) then
				nh.esconderijo = Inventario.esconderijo(nh.pos, nh.grande)
			end
			nh.tamanho = 0
			nh.mortos = 0
		end
		nh.membros = vivosNh
		total += #vivosNh
	end
	for _, nh in ninhos do
		if #nh.membros > 0 then continue end
		-- jogador mais perto (no plano, e sem estar muitos andares acima/abaixo)
		local maisPerto = math.huge
		for _, a in alvos do
			if (a.Position.Y < -4) ~= (nh.pos.Y < -4) then continue end -- um no esgoto e o outro na rua
			local d = Vector2.new(a.Position.X - nh.pos.X, a.Position.Z - nh.pos.Z).Magnitude
			if math.abs(a.Position.Y - nh.pos.Y) < 40 and d < maisPerto then maisPerto = d end
		end
		if nh.esperaSair then
			if maisPerto > Config.NINHO_ATIVA * 1.5 then nh.esperaSair = false end
			continue
		end
		if agora < nh.vazioAte or maisPerto > Config.NINHO_ATIVA or maisPerto < 10 then continue end
		local faixa = if nh.grande then Config.NINHO_GRANDE else Config.NINHO_PEQUENO
		local n = rng:NextInteger(faixa[1], faixa[2])
		if nh.chefe then n = 1 + Config.MINICHEFE.GUARDAS elseif total + n > Config.NINHO_MAX then continue end
		for k = 1, n do
			local guardiao = nh.chefe ~= nil and k == 1 -- o chefe do lugar: mais fraco que o da onda, e mais duro com mais gente
			local tipo = if guardiao then nh.chefe :: string elseif nh.grande and not nh.chefe and k == 1 and rng:NextNumber() < 0.3 then "brutamontes" else sortearTipo()
			local off = if k == 1 then Vector3.zero else Vector3.new(rng:NextNumber(-2.2, 2.2), 0, rng:NextNumber(-2.2, 2.2))
			if nh.chefe and k > 1 then local a = k * math.pi * 2 / Config.MINICHEFE.GUARDAS; off = Vector3.new(math.cos(a), 0, math.sin(a)) * 3.2 end
			local m = criar(tipo, nh.pos + off, false, if guardiao then { vida = Config.MINICHEFE.VIDA * (1 + 0.45 * math.max(0, Personagens.emJogo() - 1)), velocidade = 1, blindado = false, dano = Config.MINICHEFE.DANO } else nil)
			local e = m and vivos[m]
			if m and e then
				e.ninho = nh
				e.dormindo = true
				e.chefe = tipo == "brutamontes" and k == 1 and nh.grande
				e.casa = nh.pos
				m:SetAttribute("Dormindo", true)
				if guardiao then m:SetAttribute("MiniChefe", true) end
				table.insert(nh.membros, m)
			end
		end
		nh.tamanho = #nh.membros
		nh.mortos = 0
		total += #nh.membros
	end
end

-- painel de teste: enche de novo todos os ninhos já limpos
function Zumbis.encherNinhos()
	for _, nh in ninhos do
		nh.vazioAte = 0
		nh.esperaSair = false
	end
end

function Zumbis.init()
	Infeccao.definirVirar(virarZumbi)
	-- tiro: quem está no raio escuta, fica bravo e vai ver o que foi (com silenciador o raio é bem pequeno)
	Barulho.ouvir(function(origem: Vector3, raio: number)
		escutar(origem, raio, true)
	end)
	Coletes.aoFerir(levouTiro)
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, "Zumbis")
	pasta = Instance.new("Folder")
	pasta.Name = "Zumbis"
	pasta.Parent = workspace
end

function Zumbis.start()
	base = VisualR6.criarRigR15()
	local proxNascer = 0
	local proxNinhos = 0
	local proxPassos = 0
	local eraNoite = false
	while true do
		task.wait(0.2)
		local agora = os.clock()
		local alvos = alvosVivos()
		local ciclo = Ciclo.estado()
		if eraNoite and not ciclo.noite then
			for m, e in vivos do
				if e.horda then e.fugindo = agora end
			end
		end
		eraNoite = ciclo.noite
		contarCerco()
		if agora > proxPassos then
			proxPassos = agora + 0.5
			passosDosJogadores(alvos)
		end
		local n = 0 -- só os que vagam (os dos ninhos têm limite próprio)
		for m, e in vivos do
			if not e.ninho and not e.horda then n += 1 end
			if not m.Parent then
				vivos[m] = nil
				continue
			end
			-- muito longe de todo mundo: some (vai nascer de novo perto de alguém)
			local longe = #alvos > 0
			for _, a in alvos do
				if (a.Position - e.raiz.Position).Magnitude < (if e.horda then Config.ONDA_SOME else Config.ZUMBIS_SOME) then longe = false end
			end
			if e.fugindo > 0 then -- amanheceu: some quando ninguém está perto (ou depois de um tempo)
				local perto = false
				for _, a in alvos do
					if (a.Position - e.raiz.Position).Magnitude < Config.FUGA_SOME then perto = true end
				end
				if not perto or agora - e.fugindo > Config.FUGA_TEMPO then longe = true end
			end
			if longe or e.raiz.Position.Y < -30 then
				vivos[m] = nil
				e.acaoN += 1
				if e.tipo.unico then ZumbiModelo.TIPOS[m:GetAttribute("Tipo") :: any] = nil end -- tipo feito só para ele
				m:Destroy()
				continue
			end
			pensar(m, e, alvos, agora)
		end
		if agora > proxNinhos then
			proxNinhos = agora + 1
			cuidarNinhos(alvos, agora)
		end
		-- os que vagam: menos à noite, para sobrar lugar para a onda
		local maximo = if ciclo.noite then Config.ZUMBIS_NOITE else Config.ZUMBIS_MAX
		if n < maximo and agora > proxNascer and #alvos > 0 then
			proxNascer = agora + 1.5
			local p = pontoNascer(Config.ZUMBIS_DISTANCIA_NASCER[1], Config.ZUMBIS_DISTANCIA_NASCER[2])
			if p then criar(sortearTipo(), p, false) end
		end
	end
end

-- um zumbi da onda, longe dos jogadores e vindo da direção `ang` (radianos, com `abre` de folga); nil = não achou lugar
function Zumbis.nascerDaOnda(id: string, ang: number, abre: number, op: Opcoes): Model?
	local p = pontoNascer(Config.HORDA_DISTANCIA_NASCER[1], Config.HORDA_DISTANCIA_NASCER[2], ang, abre)
	return if p then criar(id, p, true, op) else nil
end

-- o que Systems/Chefes e Systems/Terno usam daqui de dentro
Zumbis.interno = {
	vivos = vivos, alvos = alvosVivos, agir = agir, vale = vale, parar = parar, virarPara = virarPara, rumo = rumo, acertar = acertar,
	empurrar = empurrarJogador, irAte = irAte,
	chao = function(p: Vector3): Vector3 return chaoAbaixo(p) end,
	parede = function(de: Vector3, ate: Vector3): boolean
		atualizarFiltroVisao(os.clock())
		return workspace:Raycast(de, ate - de, filtroVisao) ~= nil
	end,
} :: any

-- usado pela galeria/testes
Zumbis.criar = criar

return Zumbis
