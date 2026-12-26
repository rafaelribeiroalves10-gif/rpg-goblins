--!strict
-- Armas (armas de fogo, corpo a corpo e granada): monta as ferramentas em blocos, entrega a cada nascimento e decide os tiros
-- NO SERVIDOR (o cliente só diz para onde está mirando).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Types = require(Shared.Types)
local EscopetaModelo = require(Shared.EscopetaModelo)
local GuiadaModelo = require(Shared.GuiadaModelo)
local BazucaModelo = require(Shared.BazucaModelo)
local SniperModelo = require(Shared.SniperModelo)
local DuplaModelo = require(Shared.DuplaModelo)
local PistolaModelo = require(Shared.PistolaModelo)
local Pistola1911Modelo = require(Shared.Pistola1911Modelo)
local PistolaSucataModelo = require(Shared.PistolaSucataModelo)
local RevolverModelo = require(Shared.RevolverModelo)
local FuzilModelo = require(Shared.FuzilModelo)
local IA2Modelo = require(Shared.IA2Modelo)
local GiratoriaModelo = require(Shared.GiratoriaModelo)
local FacaModelo = require(Shared.FacaModelo)
local MachadoModelo = require(Shared.MachadoModelo)
local GranadaModelo = require(Shared.GranadaModelo)
local Acessorios = require(Shared.Acessorios)
local Barulho = require(ServerScriptService.Server.Util.Barulho)
local Impacto = require(ServerScriptService.Server.Util.Impacto)
local PosesArma = require(Shared.PosesArma)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Personagens = require(script.Parent.Personagens)
local Coletes = require(script.Parent.Coletes)

local Armas = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local TAG = "Arma"
local PegadaModelo = require(Shared.PegadaModelo)
local Corpo = require(Shared.Corpo)
local rng = Random.new()

type Def = {
	nome: string,
	dica: string,
	chumbos: number,
	espalhamento: number,
	alcance: number,
	dano: number,
	cadencia: number,
	capacidade: number,
	recarga: "cartucho" | "carregador",
	tempoRecarga: number,
	automatica: boolean?,
	tras: Vector3?, -- lançadores: boca de trás do tubo (sopro)
	guiado: boolean?, -- o foguete persegue o alvo travado
	foguete: boolean?, -- bazuca: em vez de bala solta um foguete que voa e explode
	espMira: number?, -- sniper: espalhamento olhando pela luneta (atributo Mirando)
	giro: number?, -- metralhadora giratória: segundos segurando o gatilho até os canos embalarem
	melee: boolean?, -- corpo a corpo (faca): não atira, golpeia
	arremesso: boolean?, -- granada: o clique arremessa
	grip: CFrame?, -- encaixe próprio na mão (senão vem da pose)
	-- corpo a corpo: cada golpe do combo { dano, atraso até o acerto, empurrão }; janela para emendar o combo
	golpes: { { dano: number, atraso: number, empurrao: number } }?,
	janela: number?,
	pose: PosesArma.Pose,
	esc: Vector3, -- studs por pixel em cada eixo
	pega: Vector3,
	cano: Vector3,
	partes: () -> Types.Partes,
	-- partes móveis: nome da lista -> { pivô, junta, pivô pai }
	-- partes móveis: lista de caixas -> pivô (com junta Motor6D no Corpo); `origem` = ponto de giro em pixels
	moveis: { { lista: string, pivo: string, junta: string, origem: Vector3? } },
}

local DEFS: { [string]: Def } = {
	escopeta = {
		nome = "Escopeta", dica = "Escopeta — clique atira, R recarrega",
		chumbos = Config.ESCOPETA_CHUMBOS, espalhamento = Config.ESCOPETA_ESPALHAMENTO, alcance = Config.ESCOPETA_ALCANCE,
		dano = Config.ESCOPETA_DANO, cadencia = Config.ESCOPETA_CADENCIA, capacidade = Config.ESCOPETA_CAPACIDADE,
		recarga = "cartucho", tempoRecarga = Config.ESCOPETA_RECARGA, pose = PosesArma.escopeta,
		esc = Vector3.new(Config.ESCOPETA_ESCALA * Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA * Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA), pega = EscopetaModelo.PEGA, cano = EscopetaModelo.CANO,
		partes = EscopetaModelo.montar,
		moveis = { { lista = "bomba", pivo = "Bomba", junta = "JBomba" } },
	},
	pistola = {
		nome = "Pistola", dica = "Pistola — clique atira, R troca o carregador",
		chumbos = 1, espalhamento = Config.PISTOLA_ESPALHAMENTO, alcance = Config.PISTOLA_ALCANCE,
		dano = Config.PISTOLA_DANO, cadencia = Config.PISTOLA_CADENCIA, capacidade = Config.PISTOLA_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.PISTOLA_RECARGA, pose = PosesArma.pistola,
		esc = Vector3.new(Config.PISTOLA_ESCALA * Config.PISTOLA_GROSSURA, Config.PISTOLA_ESCALA, Config.PISTOLA_ESCALA), pega = PistolaModelo.PEGA, cano = PistolaModelo.CANO,
		partes = PistolaModelo.montar,
		moveis = {
			{ lista = "ferrolho", pivo = "Ferrolho", junta = "JFerrolho" },
			{ lista = "carregador", pivo = "Carregador", junta = "JCarregador" },
		},
	},
	pistola40 = {
		nome = "Pistola .40", dica = "Pistola .40 (1911) — clique atira, R troca o carregador",
		chumbos = 1, espalhamento = Config.P40_ESPALHAMENTO, alcance = Config.P40_ALCANCE,
		dano = Config.P40_DANO, cadencia = Config.P40_CADENCIA, capacidade = Config.P40_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.P40_RECARGA, pose = PosesArma.pistola40,
		esc = Vector3.new(Config.P40_ESCALA * Config.P40_GROSSURA, Config.P40_ESCALA, Config.P40_ESCALA),
		pega = Pistola1911Modelo.PEGA, cano = Pistola1911Modelo.CANO,
		partes = Pistola1911Modelo.montar,
		moveis = {
			{ lista = "ferrolho", pivo = "Ferrolho", junta = "JFerrolho" },
			{ lista = "carregador", pivo = "Carregador", junta = "JCarregador" },
			{ lista = "cao", pivo = "Cao", junta = "JCao", origem = Pistola1911Modelo.CAO },
		},
	},
	sucata = {
		nome = "Pistola caseira", dica = "Pistola caseira de sucata — clique atira, R troca o carregador",
		chumbos = 1, espalhamento = Config.SUCATA_ESPALHAMENTO, alcance = Config.SUCATA_ALCANCE,
		dano = Config.SUCATA_DANO, cadencia = Config.SUCATA_CADENCIA, capacidade = Config.SUCATA_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.SUCATA_RECARGA, pose = PosesArma.sucata,
		esc = Vector3.new(Config.SUCATA_ESCALA * Config.SUCATA_GROSSURA, Config.SUCATA_ESCALA, Config.SUCATA_ESCALA),
		pega = PistolaSucataModelo.PEGA, cano = PistolaSucataModelo.CANO,
		partes = PistolaSucataModelo.montar,
		moveis = {
			{ lista = "ferrolho", pivo = "Ferrolho", junta = "JFerrolho" },
			{ lista = "carregador", pivo = "Carregador", junta = "JCarregador" },
		},
	},
	revolver = {
		nome = "Revólver", dica = "Revólver — clique atira, R recarrega o tambor",
		chumbos = 1, espalhamento = Config.REVOLVER_ESPALHAMENTO, alcance = Config.REVOLVER_ALCANCE,
		dano = Config.REVOLVER_DANO, cadencia = Config.REVOLVER_CADENCIA, capacidade = Config.REVOLVER_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.REVOLVER_RECARGA, pose = PosesArma.revolver,
		esc = Vector3.one * Config.REVOLVER_ESCALA, pega = RevolverModelo.PEGA, cano = RevolverModelo.CANO,
		partes = RevolverModelo.montar,
		moveis = {
			{ lista = "tambor", pivo = "Tambor", junta = "JTambor", origem = RevolverModelo.EIXO_TAMBOR },
			{ lista = "balas", pivo = "Tambor", junta = "JTambor", origem = RevolverModelo.EIXO_TAMBOR },
			{ lista = "cao", pivo = "Cao", junta = "JCao", origem = RevolverModelo.CAO },
		},
	},
	fuzil = {
		nome = "Fuzil", dica = "Fuzil — segure o clique (automático), R troca o carregador",
		chumbos = 1, espalhamento = Config.FUZIL_ESPALHAMENTO, alcance = Config.FUZIL_ALCANCE,
		dano = Config.FUZIL_DANO, cadencia = Config.FUZIL_CADENCIA, capacidade = Config.FUZIL_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.FUZIL_RECARGA, pose = PosesArma.fuzil, automatica = true,
		esc = Vector3.new(Config.FUZIL_ESCALA * Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA),
		pega = FuzilModelo.PEGA, cano = FuzilModelo.CANO,
		partes = FuzilModelo.montar,
		moveis = {
			{ lista = "ferrolho", pivo = "Ferrolho", junta = "JFerrolho" },
			{ lista = "carregador", pivo = "Carregador", junta = "JCarregador" },
		},
	},
	ia2 = {
		nome = "Fuzil 5,56", dica = "Fuzil 5,56 (estilo IA2) — segure o clique (automático), R troca o carregador",
		chumbos = 1, espalhamento = Config.IA2_ESPALHAMENTO, alcance = Config.IA2_ALCANCE,
		dano = Config.IA2_DANO, cadencia = Config.IA2_CADENCIA, capacidade = Config.IA2_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.FUZIL_RECARGA, pose = PosesArma.ia2, automatica = true,
		esc = Vector3.new(Config.FUZIL_ESCALA * Config.FUZIL_GROSSURA, Config.FUZIL_ESCALA, Config.FUZIL_ESCALA),
		pega = IA2Modelo.PEGA, cano = IA2Modelo.CANO,
		partes = IA2Modelo.montar,
		moveis = {
			{ lista = "ferrolho", pivo = "Ferrolho", junta = "JFerrolho" },
			{ lista = "carregador", pivo = "Carregador", junta = "JCarregador" },
		},
	},
	teleguiada = {
		nome = "Lançador teleguiado", dica = "Lançador teleguiado — segure o botão direito num zumbi até TRAVADO e atire; R troca o tubo",
		chumbos = 0, espalhamento = Config.BAZUCA_ESPALHAMENTO, espMira = Config.BAZUCA_ESPALHAMENTO_MIRA, alcance = Config.GUIADA_ALCANCE, dano = 0,
		cadencia = Config.GUIADA_CADENCIA, capacidade = 1, recarga = "carregador", tempoRecarga = Config.GUIADA_RECARGA,
		pose = PosesArma.teleguiada, foguete = true, guiado = true, tras = GuiadaModelo.TRAS,
		esc = Vector3.one * Config.GUIADA_ESCALA, pega = GuiadaModelo.PEGA, cano = GuiadaModelo.CANO,
		partes = GuiadaModelo.montar,
		moveis = {
			{ lista = "tubo", pivo = "Tubo", junta = "JTubo" },
			{ lista = "tampa", pivo = "Tubo", junta = "JTubo" },
			{ lista = "led", pivo = "Led", junta = "JLed" },
		},
	},
	bazuca = {
		nome = "Bazuca", dica = "Bazuca — clique lança o foguete (cuidado com quem está atrás); botão direito mira; R põe outro",
		chumbos = 0, espalhamento = Config.BAZUCA_ESPALHAMENTO, espMira = Config.BAZUCA_ESPALHAMENTO_MIRA, alcance = 500, dano = 0,
		cadencia = Config.BAZUCA_CADENCIA, capacidade = 1, recarga = "carregador", tempoRecarga = Config.BAZUCA_RECARGA,
		pose = PosesArma.bazuca, foguete = true, tras = BazucaModelo.TRAS,
		esc = Vector3.one * Config.BAZUCA_ESCALA, pega = BazucaModelo.PEGA, cano = BazucaModelo.CANO,
		partes = BazucaModelo.montar,
		moveis = {
			{ lista = "foguete", pivo = "Foguete", junta = "JFoguete" },
			{ lista = "cao", pivo = "Cao", junta = "JCao", origem = BazucaModelo.CAO },
		},
	},
	sniper = {
		nome = "Sniper", dica = "Sniper de ferrolho — segure o botão direito para mirar pela luneta; R troca o carregador",
		chumbos = 1, espalhamento = Config.SNIPER_ESPALHAMENTO, espMira = Config.SNIPER_ESPALHAMENTO_MIRA, alcance = Config.SNIPER_ALCANCE,
		dano = Config.SNIPER_DANO, cadencia = Config.SNIPER_CADENCIA, capacidade = Config.SNIPER_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.SNIPER_RECARGA, pose = PosesArma.sniper,
		esc = Vector3.new(Config.ESCOPETA_ESCALA * Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA * Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA),
		pega = SniperModelo.PEGA, cano = SniperModelo.CANO,
		partes = SniperModelo.montar,
		moveis = {
			{ lista = "ferrolho", pivo = "Ferrolho", junta = "JFerrolho", origem = SniperModelo.FERROLHO },
			{ lista = "carregador", pivo = "Carregador", junta = "JCarregador" },
			{ lista = "luneta", pivo = "Luneta", junta = "JLuneta" },
		},
	},
	dupla = {
		nome = "Escopeta de cano duplo", dica = "Escopeta de cano duplo — dois tiros quase juntos; R abre a arma e troca os cartuchos",
		chumbos = Config.DUPLA_CHUMBOS, espalhamento = Config.DUPLA_ESPALHAMENTO, alcance = Config.DUPLA_ALCANCE,
		dano = Config.DUPLA_DANO, cadencia = Config.DUPLA_CADENCIA, capacidade = Config.DUPLA_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.DUPLA_RECARGA, pose = PosesArma.dupla,
		esc = Vector3.new(Config.ESCOPETA_ESCALA * Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA * Config.ESCOPETA_GROSSURA, Config.ESCOPETA_ESCALA),
		pega = DuplaModelo.PEGA, cano = DuplaModelo.CANO,
		partes = DuplaModelo.montar,
		moveis = {
			{ lista = "canos", pivo = "Canos", junta = "JCanos", origem = DuplaModelo.DOBRADICA },
			{ lista = "cart_d", pivo = "CartD", junta = "JCartD", origem = DuplaModelo.DOBRADICA },
			{ lista = "cart_e", pivo = "CartE", junta = "JCartE", origem = DuplaModelo.DOBRADICA },
			{ lista = "cao_d", pivo = "CaoD", junta = "JCaoD", origem = DuplaModelo.CAO },
			{ lista = "cao_e", pivo = "CaoE", junta = "JCaoE", origem = DuplaModelo.CAO },
		},
	},
	giratoria = {
		nome = "Metralhadora giratória", dica = "Metralhadora giratória — segure o clique: os canos embalam e ela dispara sem parar; R troca a caixa",
		chumbos = 1, espalhamento = Config.GIRATORIA_ESPALHAMENTO, alcance = Config.GIRATORIA_ALCANCE,
		dano = Config.GIRATORIA_DANO, cadencia = Config.GIRATORIA_CADENCIA, capacidade = Config.GIRATORIA_CAPACIDADE,
		recarga = "carregador", tempoRecarga = Config.GIRATORIA_RECARGA, pose = PosesArma.giratoria, automatica = true,
		giro = Config.GIRATORIA_GIRO,
		esc = Vector3.one * Config.GIRATORIA_ESCALA, pega = GiratoriaModelo.PEGA, cano = GiratoriaModelo.CANO,
		partes = GiratoriaModelo.montar,
		moveis = {
			{ lista = "canos", pivo = "Canos", junta = "JCanos", origem = GiratoriaModelo.EIXO },
			{ lista = "pontas", pivo = "Canos", junta = "JCanos", origem = GiratoriaModelo.EIXO },
			{ lista = "tampa", pivo = "Tampa", junta = "JTampa", origem = GiratoriaModelo.DOBRADICA },
			{ lista = "caixa", pivo = "Caixa", junta = "JCaixa" },
			{ lista = "fita", pivo = "Fita", junta = "JFita" },
		},
	},
	faca = {
		nome = "Faca", dica = "Faca — clique golpeia (combo de 3: corte, corte, estocada)",
		chumbos = 0, espalhamento = 0, alcance = Config.FACA_ALCANCE, dano = 0, cadencia = Config.FACA_INTERVALO,
		capacidade = 0, recarga = "cartucho", tempoRecarga = 1, pose = PosesArma.faca, melee = true,
		grip = CFrame.identity, -- lâmina continuando o braço: aponta para onde o braço aponta (corte e estocada)
		esc = Vector3.new(Config.FACA_ESCALA * Config.FACA_GROSSURA, Config.FACA_ESCALA, Config.FACA_ESCALA),
		pega = FacaModelo.PEGA, cano = FacaModelo.PONTA,
		partes = FacaModelo.montar,
		moveis = {},
		janela = Config.FACA_COMBO_JANELA,
		golpes = {
			{ dano = Config.FACA_DANO[1], atraso = 0.14, empurrao = 10 },
			{ dano = Config.FACA_DANO[2], atraso = 0.14, empurrao = 10 },
			{ dano = Config.FACA_DANO[3], atraso = 0.18, empurrao = 18 },
		},
	},
	machado = {
		nome = "Machado", dica = "Machado — clique golpeia (combo de 2: de cima para baixo e lateral)",
		chumbos = 0, espalhamento = 0, alcance = Config.MACHADO_ALCANCE, dano = 0, cadencia = Config.MACHADO_INTERVALO,
		capacidade = 0, recarga = "cartucho", tempoRecarga = 1, pose = PosesArma.machado, melee = true,
		grip = CFrame.identity, -- o machado continua o braço direito
		esc = Vector3.new(Config.MACHADO_ESCALA * Config.MACHADO_GROSSURA, Config.MACHADO_ESCALA, Config.MACHADO_ESCALA),
		pega = MachadoModelo.PEGA, cano = MachadoModelo.PONTA,
		partes = MachadoModelo.montar,
		moveis = {},
		janela = Config.MACHADO_COMBO_JANELA,
		golpes = {
			{ dano = Config.MACHADO_DANO[1], atraso = 0.42, empurrao = 30 },
			{ dano = Config.MACHADO_DANO[2], atraso = 0.38, empurrao = 26 },
		},
	},
	granada = {
		nome = "Granada", dica = "Granada — clique puxa o pino e arremessa (siga o arco da mira)",
		chumbos = 0, espalhamento = 0, alcance = Config.GRANADA_ALCANCE, dano = 0, cadencia = Config.GRANADA_INTERVALO,
		capacidade = Config.GRANADA_CAPACIDADE, recarga = "cartucho", tempoRecarga = 1, pose = PosesArma.granada,
		arremesso = true, grip = CFrame.identity, -- a granada fica no punho, continuando o braço
		esc = Vector3.one * Config.GRANADA_ESCALA, pega = GranadaModelo.PEGA, cano = GranadaModelo.CENTRO,
		partes = GranadaModelo.montar,
		moveis = {
			{ lista = "colher", pivo = "Colher", junta = "JColher" },
			{ lista = "argola", pivo = "Argola", junta = "JArgola" },
		},
	},
}
local ORDEM = { "escopeta", "pistola", "revolver", "fuzil", "faca", "machado", "pistola40", "granada", "ia2", "sucata", "giratoria", "dupla", "sniper", "bazuca", "teleguiada" } -- ordem dos modelos

Armas.DEFS = DEFS -- o Porte usa os modelos para mostrar as armas guardadas no corpo
Armas.ORDEM = ORDEM

local modelos: { [string]: Tool } = {}
local ultimoTiro: { [Tool]: number } = {}
local proxTiro: { [Tool]: number } = {} -- hora "teórica" do próximo tiro (cadência pela média)
-- metralhadora giratória: desde quando o gatilho está apertado (canos embalando) e o último pedido de tiro
local giroDesde: { [Tool]: number } = {}
local giroPedido: { [Tool]: number } = {}
local miraDesde: { [Tool]: number } = {} -- sniper, bazuca e teleguiada: desde quando está mirando

local function pivo(nome: string, pai: Instance): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Size = Vector3.one * 0.2
	p.CFrame = CFrame.identity
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = pai
	return p
end

local function junta(nome: string, a: BasePart, b: BasePart)
	local m = Instance.new("Motor6D")
	m.Name = nome
	m.Part0 = a
	m.Part1 = b
	m.Parent = b
end

local function construir(tipo: string): Tool
	local d = DEFS[tipo]
	local tool = Instance.new("Tool")
	tool.Name = d.nome
	tool.ToolTip = d.dica
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = d.grip or d.pose.grip

	local handle = pivo("Handle", tool)
	handle.Size = Vector3.one * 0.4
	local corpo = pivo("Corpo", tool)
	junta("JCorpo", handle, corpo)

	-- mão em PEGA, frente para -Z
	local esc = d.esc
	local quadro = GIRO * CFrame.new(-d.pega * esc)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = tool
	local partes = d.partes()
	for _, cx in partes.corpo do Caixas.criar(cx, quadro, esc, corpo, visual) end
	for _, mv in d.moveis do
		-- várias listas podem usar o mesmo pivô (ex.: tambor e balas)
		local existente = tool:FindFirstChild(mv.pivo)
		local p: BasePart
		if existente and existente:IsA("BasePart") then
			p = existente
		else
			p = pivo(mv.pivo, tool)
			if mv.origem then p.CFrame = quadro * CFrame.new(mv.origem * esc) end
			junta(mv.junta, corpo, p)
			local j = p:FindFirstChild(mv.junta) :: Motor6D
			j.C0 = corpo.CFrame:ToObjectSpace(p.CFrame)
		end
		for _, cx in partes[mv.lista] do
			Caixas.criar(cx, quadro, esc, p, visual):SetAttribute("Grupo", mv.lista)
		end
	end

	local cano = Instance.new("Attachment")
	cano.Name = "Cano"
	cano.Position = (quadro * CFrame.new(d.cano * esc)).Position
	cano:SetAttribute("Base", cano.Position) -- sem silenciador
	cano.Parent = corpo

	tool:SetAttribute("Tipo", tipo)
	tool:SetAttribute("Municao", d.capacidade)
	tool:SetAttribute("Capacidade", d.capacidade)
	tool:SetAttribute("Cadencia", d.cadencia)
	tool:SetAttribute("Automatica", d.automatica == true)
	tool:SetAttribute("Melee", d.melee == true)
	tool:SetAttribute("Arremesso", d.arremesso == true)
	tool:SetAttribute("Recarregando", false)
	CollectionService:AddTag(tool, TAG)
	return tool
end

-- arma que o jogador está segurando agora (ou nil)
local function empunhada(j: Player): (Tool?, Def?, Model?, Humanoid?)
	local char = j.Character
	if not char then return nil, nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil, nil, nil, nil end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool or not CollectionService:HasTag(tool, TAG) then return nil, nil, nil, nil end
	local d = DEFS[tool:GetAttribute("Tipo") :: string]
	if not d then return nil, nil, nil, nil end
	return tool, d, char, hum
end

-- ===================== granada =====================
local pastaGranadas: Folder

-- estouro: dano e empurrão caindo com a distância; parede (peça ancorada) no meio protege quase tudo
local function explodir(pos: Vector3, raio: number?, danoMax: number?, forca: number?)
	local R, DANO, EMPURRAO = raio or Config.GRANADA_RAIO, danoMax or Config.GRANADA_DANO, forca or Config.GRANADA_EMPURRAO
	Rede.todos("EfeitoExplosao", pos, R)
	Impacto.explosao(pos, R, DANO)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { pastaGranadas }
	local vistos: { [Instance]: boolean } = {}
	local centro = pos + Vector3.new(0, 0.6, 0)
	for _, p in workspace:GetPartBoundsInRadius(pos, R, params) do
		local m = p:FindFirstAncestorOfClass("Model")
		local h = m and m:FindFirstChildOfClass("Humanoid")
		if h and m then
			if vistos[m] then continue end
			vistos[m] = true
			if h.Health <= 0 then continue end
			local raiz = m:FindFirstChild("HumanoidRootPart")
			local alvo: BasePart = if raiz and raiz:IsA("BasePart") then raiz else p
			local rel = alvo.Position - centro
			local f = math.clamp(1 - (rel.Magnitude - 3) / (R - 3), 0, 1)
			if f <= 0 then continue end
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { m, pastaGranadas }
			local res = workspace:Raycast(centro, rel, rp)
			if res and res.Instance.Anchored then f *= 0.2 end
			local plano = Vector3.new(rel.X, 0, rel.Z)
			local dir = if plano.Magnitude > 0.1 then plano.Unit else Vector3.zero
			local empurrao = (dir + Vector3.new(0, 0.6, 0)) * EMPURRAO * f
			m:SetAttribute("Empurrao", empurrao) -- zumbi que morrer se desmonta voando para longe
			Coletes.dano(h, DANO * f, "explosao", nil, centro)
			if h.Health > 0 then
				if not alvo.Anchored then alvo:ApplyImpulse(empurrao * 0.5 * alvo.AssemblyMass) end
				task.delay(0.5, function() -- sobreviveu: o próximo tiro não deve arremessar os pedaços
					if h.Health > 0 then m:SetAttribute("Empurrao", nil) end
				end)
			end
		elseif not p.Anchored then
			local a = p.AssemblyRootPart or p
			if vistos[a] or a.Anchored then continue end
			vistos[a] = true
			local rel = a.Position - centro
			local f = math.clamp(1 - rel.Magnitude / R, 0, 1)
			local dir = if rel.Magnitude > 0.1 then rel.Unit else Vector3.yAxis
			a:ApplyImpulse((dir + Vector3.new(0, 0.8, 0)) * EMPURRAO * f * a.AssemblyMass)
		end
	end
end

Armas.explodir = explodir -- as bombas do posto também usam

-- ===================== foguete da bazuca =====================
-- O servidor anda o foguete por raios (sem peça física) e avisa os clientes, que desenham o mesmo caminho.
type Foguete = { id: number, origem: Vector3, dir: Vector3, t0: number, pos: Vector3, ignorar: { Instance } }
local foguetes: { Foguete } = {}
local proxFoguete = 0
local function lancarFoguete(origem: Vector3, dir: Vector3, ignorar: { Instance })
	proxFoguete += 1
	local t0 = workspace:GetServerTimeNow()
	table.insert(ignorar, pastaGranadas)
	table.insert(foguetes, { id = proxFoguete, origem = origem, dir = dir, t0 = t0, pos = origem, ignorar = ignorar })
	Rede.todos("Foguete", proxFoguete, origem, dir, t0)
end
local function passoFoguetes()
	local agora = workspace:GetServerTimeNow()
	for i = #foguetes, 1, -1 do
		local f = foguetes[i]
		local t = agora - f.t0
		local novo = BazucaModelo.posicao(f.origem, f.dir, t, Config.BAZUCA_VEL)
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = f.ignorar
		local res = Impacto.raio(f.pos, novo - f.pos, rp)
		f.pos = novo
		if res or t > Config.BAZUCA_VIDA then
			table.remove(foguetes, i) -- antes de explodir: um erro no dano não repete a explosão
			Rede.todos("Foguete", f.id)
			explodir(if res then res.Position + res.Normal * 0.8 else novo, Config.BAZUCA_RAIO, Config.BAZUCA_DANO, Config.BAZUCA_EMPURRAO)
		end
	end
end
-- ===================== míssil teleguiado =====================
-- Pula do tubo, acende o motor e, com alvo travado, sobe e mergulha em cima dele (debaixo de teto ou perto, vai reto).
-- O caminho depende do alvo, então o servidor manda posição e direção 10 vezes por segundo.
type Missil = {
	id: number, t0: number, pos: Vector3, dir: Vector3, vel: number, ignorar: { Instance }, prox: number,
	alvo: Model?, fim: Vector3?, subindo: boolean,
}
local misseis: { Missil } = {}
local function lancarMissil(origem: Vector3, dir: Vector3, ignorar: { Instance }, alvo: Model?)
	proxFoguete += 1
	local t0 = workspace:GetServerTimeNow()
	table.insert(ignorar, pastaGranadas)
	local raiz = alvo and alvo:FindFirstChild("HumanoidRootPart")
	local fim = if raiz and raiz:IsA("BasePart") then raiz.Position else nil
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignorar
	local teto = workspace:Raycast(origem, Vector3.new(0, 30, 0), rp) ~= nil
	table.insert(misseis, {
		id = proxFoguete, t0 = t0, pos = origem, dir = dir, vel = 40, ignorar = ignorar, prox = 0,
		alvo = alvo, fim = fim, subindo = fim ~= nil and not teto and (fim - origem).Magnitude > 45,
	})
	Rede.todos("Foguete", proxFoguete, origem, dir, t0, "guiado")
end
-- vira `dir` na direção de `para`, no máximo `max` radianos
local function virar(dir: Vector3, para: Vector3, max: number): Vector3
	local ang = math.acos(math.clamp(dir:Dot(para), -1, 1))
	if ang <= max then return para end
	local eixo = dir:Cross(para)
	if eixo.Magnitude < 1e-3 then eixo = dir:Cross(if math.abs(dir.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis) end
	return CFrame.fromAxisAngle(eixo.Unit, max):VectorToWorldSpace(dir).Unit
end
local function passoMisseis(dt: number)
	local agora = workspace:GetServerTimeNow()
	dt = math.min(dt, 0.1)
	for i = #misseis, 1, -1 do
		local m = misseis[i]
		local t = agora - m.t0
		-- alvo vivo: atualiza onde ele está; morreu ou sumiu: vai até o último lugar
		local alvo = m.alvo
		if alvo then
			local h, r = alvo:FindFirstChildOfClass("Humanoid"), alvo:FindFirstChild("HumanoidRootPart")
			if alvo.Parent and h and h.Health > 0 and r and r:IsA("BasePart") then m.fim = r.Position else m.alvo = nil end
		end
		local estourar: Vector3? = nil
		if t >= Config.GUIADA_MOTOR then
			m.vel = math.min(Config.GUIADA_VEL, m.vel + 170 * dt)
			local fim = m.fim
			if fim then
				local rel = fim - m.pos
				local chao = Vector3.new(rel.X, 0, rel.Z).Magnitude
				local altura = math.clamp(chao * 0.45, 12, 45)
				if m.subindo and (chao < 28 or m.pos.Y - fim.Y > 50) then m.subindo = false end
				local para = if m.subindo then rel + Vector3.new(0, altura, 0) else rel
				if para.Magnitude > 0.1 then m.dir = virar(m.dir, para.Unit, Config.GUIADA_VIRA * (if m.subindo then 1 else 2) * dt) end
				-- encostou, ou passou raspando e já está se afastando
				if rel.Magnitude < 3.5 or (rel.Magnitude < 12 and rel:Dot(m.dir) < 0) then estourar = m.pos end
			end
		end
		local novo = m.pos + m.dir * m.vel * dt
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = m.ignorar
		local res = Impacto.raio(m.pos, novo - m.pos, rp)
		if res then estourar = res.Position + res.Normal * 0.8 end
		m.pos = novo
		if estourar or t > Config.GUIADA_VIDA then
			table.remove(misseis, i)
			Rede.todos("Foguete", m.id)
			explodir(estourar or novo, Config.GUIADA_RAIO, Config.GUIADA_DANO, Config.GUIADA_EMPURRAO)
		elseif agora >= m.prox then
			m.prox = agora + 0.1
			Rede.todos("Foguete", m.id, m.pos, m.dir, agora, m.vel)
		end
	end
end
-- confere o alvo que o cliente diz que travou: zumbi vivo, no alcance, mais ou menos na frente e com tempo de mira
local function alvoValido(trava: any, tool: Tool, origem: Vector3, dir: Vector3): Model?
	if typeof(trava) ~= "Instance" or not trava:IsA("Model") or not trava:IsDescendantOf(workspace) or not CollectionService:HasTag(trava, "Zumbi") then return nil end
	if not tool:GetAttribute("Mirando") or os.clock() - (miraDesde[tool] or math.huge) < Config.GUIADA_TRAVA * 0.8 then return nil end
	local h, r = trava:FindFirstChildOfClass("Humanoid"), trava:FindFirstChild("HumanoidRootPart")
	if not h or h.Health <= 0 or not r or not r:IsA("BasePart") then return nil end
	local rel = r.Position - origem
	if rel.Magnitude > Config.GUIADA_ALCANCE + 20 or rel.Magnitude < Config.GUIADA_MIN * 0.7 or rel.Unit:Dot(dir) < 0.8 then return nil end
	return trava
end

-- sopro: quem está perto da boca de trás (cone estreito, sem parede no meio) se queima
local function sopro(tras: Vector3, dir: Vector3, char: Model)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local vistos: { [Instance]: boolean } = {}
	for _, p in workspace:GetPartBoundsInRadius(tras + dir * (Config.BAZUCA_SOPRO / 2), Config.BAZUCA_SOPRO / 2 + 1, params) do
		local m = p:FindFirstAncestorOfClass("Model")
		local h = m and m:FindFirstChildOfClass("Humanoid")
		if not m or not h or vistos[m] or h.Health <= 0 then continue end
		vistos[m] = true
		local raiz = m:FindFirstChild("HumanoidRootPart")
		local rel = (if raiz and raiz:IsA("BasePart") then raiz.Position else p.Position) - tras
		if rel.Magnitude > 0.5 and rel.Unit:Dot(dir) < 0.6 then continue end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char, m }
		local res = workspace:Raycast(tras, rel, rp)
		if res and res.Instance.Anchored then continue end
		Coletes.dano(h, Config.BAZUCA_SOPRO_DANO * math.clamp(1.2 - rel.Magnitude / Config.BAZUCA_SOPRO, 0.2, 1), "explosao", nil, tras)
	end
end

-- granada solta no mundo: bola física invisível com os blocos do corpo soldados (a colher já voou)
local function criarGranada(cf: CFrame, vel: Vector3, raio: number?, dano: number?)
	local bola = Instance.new("Part")
	bola.Name = "Granada"
	bola.Shape = Enum.PartType.Ball
	bola.Size = Vector3.one * 0.55
	bola.Transparency = 1
	bola.CanQuery = false
	bola.CanTouch = false
	bola.CustomPhysicalProperties = PhysicalProperties.new(2, 0.8, 0.25, 1, 1)
	bola.CFrame = cf
	local esc = Vector3.one * Config.GRANADA_ESCALA
	local quadro = cf * CFrame.new(-GranadaModelo.CENTRO * esc)
	for _, cx in GranadaModelo.montar().corpo do Caixas.criar(cx, quadro, esc, bola, bola) end
	bola.Parent = pastaGranadas
	bola:SetNetworkOwner(nil)
	bola.AssemblyLinearVelocity = vel
	bola.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-4, 4), rng:NextNumber(-8, 8))
	task.delay(Config.GRANADA_PAVIO, function()
		if bola.Parent then
			local pos = bola.Position
			bola:Destroy()
			explodir(pos, raio, dano)
		end
	end)
end

-- granada de quem não é jogador (Systems/Terno)
function Armas.granadaDe(origem: Vector3, alvo: Vector3, raio: number, dano: number)
	local vel = GranadaModelo.arremesso(origem, alvo, workspace.Gravity, Config.GRANADA_ALCANCE)
	criarGranada(CFrame.lookAt(origem, origem + vel), vel, raio, dano)
end

-- ainda está tirando a arma do coldre/costas (animação de saque): não atira nem golpeia
local function sacando(tool: Tool): boolean
	return os.clock() - (tool:GetAttribute("SacadoEm") :: number? or -99) < Config.SAQUE_TEMPO * 0.7
end

local function arremessar(alvo: Vector3, j: Player, tool: Tool, d: Def, char: Model, hum: Humanoid)
	local agora = os.clock()
	if agora - (ultimoTiro[tool] or 0) < d.cadencia * 0.6 then return end
	local mun = tool:GetAttribute("Municao") :: number? or 0
	if mun <= 0 then return end
	ultimoTiro[tool] = agora
	tool:SetAttribute("Municao", mun - 1)
	Rede.todos("EfeitoGolpe", j, tool, 1, nil) -- todos animam: puxa o pino, arma o braço e joga
	task.delay(Config.GRANADA_SOLTA, function()
		local raiz = char:FindFirstChild("HumanoidRootPart")
		if not raiz or not raiz:IsA("BasePart") then return end
		if hum.Health <= 0 or tool.Parent ~= char then
			-- morreu ou guardou com o pino puxado: a granada cai no pé
			criarGranada(raiz.CFrame * CFrame.new(0.6, -1.5, -0.8), Vector3.new(0, 4, 0))
			return
		end
		local origem = (raiz.CFrame * CFrame.new(GranadaModelo.SOLTURA)).Position
		local cabeca = char:FindFirstChild("Head")
		if cabeca and cabeca:IsA("BasePart") then -- não sai do outro lado de uma parede colada no rosto
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char, pastaGranadas }
			local res = workspace:Raycast(cabeca.Position, origem - cabeca.Position, rp)
			if res then origem = res.Position + res.Normal * 0.35 end
		end
		local vel = GranadaModelo.arremesso(origem, alvo, workspace.Gravity, d.alcance)
		criarGranada(CFrame.lookAt(origem, origem + vel), vel)
	end)
end

-- mirar pela luneta (sniper): todos veem a arma subir ao rosto, quem mira anda devagar e o tiro sai certeiro
local function mirar(j: Player, liga: any)
	local tool, d = empunhada(j)
	if not tool or not d or not d.espMira then return end
	local quer = liga == true and not tool:GetAttribute("Recarregando")
	if (tool:GetAttribute("Mirando") == true) == quer then return end
	tool:SetAttribute("Mirando", quer)
	miraDesde[tool] = os.clock()
end

local function atirar(j: Player, alvo: any, trava: any)
	if typeof(alvo) ~= "Vector3" or alvo ~= alvo or alvo.Magnitude > 1e5 then return end
	local tool, d, char, hum = empunhada(j)
	if not tool or not d or not char or not hum then return end
	if sacando(tool) then return end
	if d.arremesso then
		arremessar(alvo, j, tool, d, char, hum)
		return
	end
	local agora = os.clock()
	-- cadência pela média: aceita a variação da rede (até 40% adiantado), mas não deixa atirar mais rápido na soma
	local tat = proxTiro[tool] or 0
	if agora < tat - d.cadencia * 0.4 then return end
	local mun = tool:GetAttribute("Municao") :: number? or 0
	if mun <= 0 then return end
	if d.giro then
		-- giratória: o cliente manda pedidos enquanto segura o gatilho; os primeiros só embalam os canos
		if not giroDesde[tool] or agora - (giroPedido[tool] or 0) > 0.3 then giroDesde[tool] = agora end
		giroPedido[tool] = agora
		if not tool:GetAttribute("Girando") then tool:SetAttribute("Girando", true) end -- os clientes giram os canos
		if agora - giroDesde[tool] < d.giro * 0.85 then return end -- 15% de folga para a rede
	end
	if tool:GetAttribute("Recarregando") then
		if d.recarga == "carregador" then return end -- no meio da troca de carregador não atira
		tool:SetAttribute("Recarregando", false) -- na escopeta, atirar interrompe a recarga
	end

	-- origem: boca do cano, se ela estiver perto do corpo (senão usa a cabeça)
	local raiz = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local cabeca = char:FindFirstChild("Head") :: BasePart?
	if not raiz or not cabeca then return end
	local corpo = tool:FindFirstChild("Corpo")
	local cano = corpo and corpo:FindFirstChild("Cano")
	local origem = cabeca.Position
	if cano and cano:IsA("Attachment") and (cano.WorldPosition - raiz.Position).Magnitude < 10 then
		origem = cano.WorldPosition
	end
	local dir = alvo - origem
	dir = if dir.Magnitude > 0.1 then dir.Unit else raiz.CFrame.LookVector

	local ignorar: { Instance } = { char }
	local motos = workspace:FindFirstChild("Motos")
	if motos then table.insert(ignorar, motos) end
	local assento = hum.SeatPart
	if assento and assento.Parent then table.insert(ignorar, assento.Parent) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignorar

	local base = CFrame.lookAt(origem, origem + dir)
	local ef = Acessorios.efeitos(tool)
	local S, A = d.espalhamento * ef.espalhamento, d.alcance
	if d.espMira and tool:GetAttribute("Mirando") and agora - (miraDesde[tool] or agora) > Config.SNIPER_MIRA_TEMPO * 0.7 then S = d.espMira end
	Barulho.fazer(origem, ef.barulho) -- zumbis no raio escutam (com silenciador, quase nada)
	local pontos: { Vector3 } = {}
	local carne: { boolean | string } = {} -- true = sangue, "colete" = faísca no colete, false = poeira
	for _ = 1, d.chumbos do
		local dd = (base * CFrame.Angles(rng:NextNumber(-S, S), rng:NextNumber(-S, S), 0)).LookVector
		local res = Impacto.raio(origem, dd * A, params)
		local ponto = if res then res.Position else origem + dd * A
		local acertouCarne: boolean | string = false
		if res then
			local parte = res.Instance :: BasePart
			local m = parte:FindFirstAncestorOfClass("Model")
			local outro = m and m:FindFirstChildOfClass("Humanoid")
			if outro and outro ~= hum and outro.Health > 0 then
				local queda = 1 - 0.6 * math.clamp(res.Distance / A, 0, 1)
				local dano = d.dano * queda * ef.dano
				local segurado = Coletes.dano(outro, dano, "bala", parte, origem)
				acertouCarne = if segurado >= dano * 0.5 then "colete" else true
			elseif not Impacto.conta(parte) then
				parte:ApplyImpulse(dd * 8 * parte.AssemblyMass)
			else
				Impacto.tiro(parte, d.dano)
			end
		end
		table.insert(pontos, ponto)
		table.insert(carne, acertouCarne)
	end

	proxTiro[tool] = math.max(proxTiro[tool] or 0, agora) + d.cadencia
	ultimoTiro[tool] = agora
	tool:SetAttribute("Municao", mun - 1)
	Rede.todos("EfeitoTiro", j, tool, origem, pontos, carne)
	if d.foguete then
		-- não sai do outro lado de uma parede colada no rosto
		local parede = workspace:Raycast(cabeca.Position, origem - cabeca.Position, params)
		if parede then origem = parede.Position + parede.Normal * 0.3 end
		local desvio = CFrame.Angles(rng:NextNumber(-S, S), rng:NextNumber(-S, S), 0)
		local para = (base * desvio).LookVector
		if d.guiado then lancarMissil(origem, para, ignorar, alvoValido(trava, tool, origem, para)) else lancarFoguete(origem, para, ignorar) end
		local tras = d.tras or d.cano
		sopro(origem - para * ((d.cano.Z - tras.Z) * d.esc.Z), -para, char)
	end
end

-- ===================== corpo a corpo (faca, machado) =====================
type Combo = { ultimo: number, combo: number }
local combos: { [Tool]: Combo } = {}

-- avisa antes de cada golpe de perto dos jogadores (Systems/Terno desvia)
local aoGolpe: { (Player, BasePart, number) -> () } = {}
function Armas.aoGolpear(f: (Player, BasePart, number) -> ()) table.insert(aoGolpe, f) end

local function golpear(j: Player)
	local tool, d, char, hum = empunhada(j)
	if not tool or not d or not d.melee or not d.golpes or not char or not hum then return end
	if sacando(tool) then return end
	local golpes = d.golpes
	local agora = os.clock()
	local c: Combo = combos[tool] or { ultimo = -9, combo = 0 }
	combos[tool] = c
	if agora - c.ultimo < d.cadencia - 0.06 then return end
	c.combo = if agora - c.ultimo < (d.janela or 1) then c.combo % #golpes + 1 else 1
	c.ultimo = agora
	local combo = c.combo
	local g = golpes[combo]
	Rede.todos("EfeitoGolpe", j, tool, combo, nil) -- todos começam a animação
	local raizJ = char:FindFirstChild("HumanoidRootPart")
	if raizJ and raizJ:IsA("BasePart") then
		for _, f in aoGolpe do f(j, raizJ, d.alcance) end
	end
	task.delay(g.atraso, function() -- momento em que a lâmina passa na frente
		local raiz = char:FindFirstChild("HumanoidRootPart")
		if tool.Parent ~= char or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") then return end
		local frente = raiz.CFrame.LookVector
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignorar: { Instance } = { char }
		local motos = workspace:FindFirstChild("Motos")
		if motos then table.insert(ignorar, motos) end
		params.FilterDescendantsInstances = ignorar
		local atingidos: { [Humanoid]: boolean } = {}
		local pontos: { Vector3 } = {}
		for _, p in workspace:GetPartBoundsInRadius(raiz.Position + frente * d.alcance * 0.47, d.alcance * 0.58, params) do
			local m = p:FindFirstAncestorOfClass("Model")
			local h = m and m:FindFirstChildOfClass("Humanoid")
			local rel = p.Position - raiz.Position
			if h and m and h ~= hum and h.Health > 0 and not atingidos[h] and rel.Magnitude < d.alcance and rel.Unit:Dot(frente) > 0.2 then
				atingidos[h] = true
				Coletes.dano(h, g.dano, "corte", p, raiz.Position)
				table.insert(pontos, p.Position)
				local alvo = m:FindFirstChild("HumanoidRootPart")
				if alvo and alvo:IsA("BasePart") and not alvo.Anchored then
					alvo:ApplyImpulse((frente * g.empurrao + Vector3.new(0, 6 + g.empurrao * 0.2, 0)) * alvo.AssemblyMass)
				end
				if #pontos >= 2 then break end -- no máximo 2 por golpe
			end
		end
		if #pontos > 0 then Rede.todos("EfeitoGolpe", j, tool, combo, pontos) end
	end)
end

-- de onde vem a munição (o inventário liga isto no init dele: Armas não pode depender do Inventario)
local contarMunicao: (Player, string) -> number = function() return math.huge end
local gastarMunicao: (Player, string, number) -> number = function(_, _, n) return n end
function Armas.definirMunicao(contar: (Player, string) -> number, gastar: (Player, string, number) -> number)
	contarMunicao, gastarMunicao = contar, gastar
end

local function avisar(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

-- recarga gastando munição do inventário (do calibre da arma): carregador completa o que falta com o que tiver;
-- escopeta e revólver põem um cartucho por vez enquanto tiver
local function recarregar(j: Player)
	local tool, d, char = empunhada(j)
	if not tool or not d or not char or d.arremesso or d.melee then return end
	if tool:GetAttribute("Recarregando") then return end
	local cap = tool:GetAttribute("Capacidade") :: number? or d.capacidade
	if (tool:GetAttribute("Municao") :: number? or 0) >= cap then return end
	local calibre = (Config.MUNICAO :: any)[tool:GetAttribute("Tipo")] :: string?
	if calibre and contarMunicao(j, calibre) <= 0 then
		avisar(j, `SEM MUNIÇÃO {string.upper((Config.NOME_CALIBRE :: any)[calibre] or calibre)}`)
		return
	end
	if tool:GetAttribute("Mirando") then tool:SetAttribute("Mirando", false) end
	tool:SetAttribute("Recarregando", true)
	local faltam = cap - (tool:GetAttribute("Municao") :: number? or 0)
	tool:SetAttribute("RecargaQtd", if calibre then math.min(faltam, contarMunicao(j, calibre)) else faltam) -- quantos cartuchos a animação põe
	tool:SetAttribute("RecargaInicio", workspace:GetServerTimeNow()) -- os clientes sincronizam a animação
	task.spawn(function()
		if d.recarga == "carregador" then
			-- completa o carregador no fim da animação (se não guardou a arma nem morreu), com o que tiver
			task.wait(d.tempoRecarga)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if tool:GetAttribute("Recarregando") and tool.Parent == char and hum and hum.Health > 0 then
				local mun = tool:GetAttribute("Municao") :: number? or 0
				local falta = math.max(0, cap - mun)
				local veio = if calibre then gastarMunicao(j, calibre, math.min(falta, contarMunicao(j, calibre))) else falta
				tool:SetAttribute("Municao", mun + veio)
			end
		else
			while true do
				task.wait(d.tempoRecarga)
				-- parou se atirou, guardou a arma, morreu ou acabou a munição
				if not tool:GetAttribute("Recarregando") or tool.Parent ~= char then break end
				local hum = char:FindFirstChildOfClass("Humanoid")
				if not hum or hum.Health <= 0 then break end
				if calibre and gastarMunicao(j, calibre, 1) < 1 then
					avisar(j, "ACABOU A MUNIÇÃO")
					break
				end
				local mun = (tool:GetAttribute("Municao") :: number? or 0) + 1
				tool:SetAttribute("Municao", mun)
				if mun >= cap then break end
			end
		end
		tool:SetAttribute("Recarregando", false)
	end)
end

local repor: { [Tool]: number } = {} -- segundos acumulados para ganhar mais uma granada

-- refaz os blocos dos acessórios na ferramenta (pela lista de atributos Acc_*): mira, silenciador (o cano vai
-- para a ponta dele), lanterna (com a luz, apagada), empunhadura e carregador estendido (preso no carregador, que
-- se mexe na recarga). Ajusta a capacidade do carregador.
function Armas.montarAcessorios(tool: Tool)
	local tipo = tool:GetAttribute("Tipo") :: string
	local d = DEFS[tipo]
	local encaixes = Acessorios.ENCAIXES[tipo]
	local visual = tool:FindFirstChild("Visual")
	local corpo = tool:FindFirstChild("Corpo")
	if not d or not visual or not corpo or not corpo:IsA("BasePart") then return end
	for _, p in visual:GetChildren() do
		if p:GetAttribute("Acessorio") then p:Destroy() end
	end
	local esc = d.esc
	local escA = Vector3.one * Acessorios.ESC
	local cano = corpo:FindFirstChild("Cano")
	if cano and cano:IsA("Attachment") then cano.Position = cano:GetAttribute("Base") :: Vector3? or cano.Position end
	if encaixes then
		for _, slot in Acessorios.SLOTS do
			local id = tool:GetAttribute("Acc_" .. slot) :: string?
			local e = encaixes[slot]
			if not id or not e then continue end
			-- o carregador estendido vai preso na peça do carregador (desce e cai junto na recarga)
			local ancora: BasePart = corpo
			local pivoMag = tool:FindFirstChild("Carregador")
			if slot == "carregador" and pivoMag and pivoMag:IsA("BasePart") then ancora = pivoMag end
			local quadro = ancora.CFrame * GIRO * CFrame.new(-d.pega * esc) * CFrame.new(e.pos * esc)
			for _, cx in Acessorios.caixas(id, e) do
				local p = Caixas.criar(cx, quadro, escA, ancora, visual)
				p:SetAttribute("Acessorio", id)
				if slot == "carregador" then p:SetAttribute("Grupo", "carregador") end
				if id == "lanterna" and cx.mat == Enum.Material.Neon then
					p.Name = "Lente"
					local luz = Instance.new("SpotLight")
					luz.Name = "Luz"
					luz.Face = Enum.NormalId.Back -- a frente da arma é -Z da ferramenta
					luz.Angle = 50
					luz.Range = 40
					luz.Brightness = 3
					luz.Color = Color3.fromRGB(255, 240, 205)
					luz.Enabled = tool:GetAttribute("LanternaLigada") == true
					luz.Parent = p
				end
			end
			if slot == "cano" and cano and cano:IsA("Attachment") then
				cano.Position += Vector3.new(0, 0, -((e.l or 12) * Acessorios.ESC)) -- a boca passa para a ponta do silenciador
			end
		end
	end
	local cap = math.floor(d.capacidade * Acessorios.efeitos(tool).capacidade + 0.5)
	tool:SetAttribute("Capacidade", cap)
	if (tool:GetAttribute("Municao") :: number? or 0) > cap then tool:SetAttribute("Municao", cap) end
end

-- liga/desliga a lanterna da arma na mão
local function lanterna(j: Player)
	local tool = empunhada(j)
	if not tool or tool:GetAttribute("Acc_lateral") ~= "lanterna" then return end
	local liga = not tool:GetAttribute("LanternaLigada")
	tool:SetAttribute("LanternaLigada", liga)
	local visual = tool:FindFirstChild("Visual")
	local lente = visual and visual:FindFirstChild("Lente")
	local luz = lente and lente:FindFirstChild("Luz")
	if luz and luz:IsA("SpotLight") then luz.Enabled = liga end
end

-- uma ferramenta nova da arma `tipo` (cópia do modelo), marcando a hora do saque a cada vez que vai para a mão
function Armas.criarFerramenta(tipo: string): Tool
	local t = modelos[tipo]:Clone()
	t.Equipped:Connect(function()
		t:SetAttribute("SacadoEm", os.clock())
		-- os dedos das duas mãos em volta da arma, da cor da mão de quem segura
		local char = t.Parent
		if not char then return end
		local mao = Corpo.mao(char, "Right")
		local esq = Corpo.mao(char, "Left")
		local handle = t:FindFirstChild("Handle")
		if not mao or not handle or not handle:IsA("BasePart") then return end
		local antigos = t:FindFirstChild("Dedos")
		if antigos then antigos:Destroy() end
		local dedos = Instance.new("Folder")
		dedos.Name = "Dedos"
		for _, cx in PegadaModelo.dedos(tipo, mao.Color) do Caixas.criar(cx, handle.CFrame * GIRO, Vector3.one, handle, dedos) end
		if esq then -- presos na mão esquerda: vão junto com ela na recarga
			local d = DEFS[tipo]
			local quadro = esq.CFrame * PegadaModelo.naMaoEsquerda(d.pose, d.grip or d.pose.grip)
			local pasta = Instance.new("Folder")
			pasta.Name = "Esquerda"
			for _, cx in PegadaModelo.dedosEsquerda(tipo, esq.Color, PosesArma.MAO_ESQUERDA_MACHADO) do Caixas.criar(cx, quadro, Vector3.one, esq, pasta) end
			pasta.Parent = dedos
		end
		dedos.Parent = t
	end)
	t.Unequipped:Connect(function()
		local d = t:FindFirstChild("Dedos")
		if d then d:Destroy() end
	end)
	return t
end

function Armas.init()
	pastaGranadas = Instance.new("Folder")
	pastaGranadas.Name = "Granadas"
	pastaGranadas.Parent = workspace
	-- granadas voltam aos poucos para o bolso
	task.spawn(function()
		while true do
			task.wait(1)
			for _, t in CollectionService:GetTagged(TAG) do
				if not t:IsA("Tool") or not DEFS[t:GetAttribute("Tipo") :: string] or not DEFS[t:GetAttribute("Tipo") :: string].arremesso then continue end
				local mun, cap = t:GetAttribute("Municao") :: number? or 0, t:GetAttribute("Capacidade") :: number? or 0
				if mun >= cap then
					repor[t] = 0
					continue
				end
				if Config.GRANADA_REPOR <= 0 then continue end -- desligado: granada só achando ou fazendo
				repor[t] = (repor[t] or 0) + 1
				if repor[t] >= Config.GRANADA_REPOR then
					repor[t] = 0
					t:SetAttribute("Municao", mun + 1)
				end
			end
		end
	end)
	for _, tipo in ORDEM do
		modelos[tipo] = construir(tipo)
	end
	Rede.on("Atirar", 0.04, atirar) -- a giratória atira a cada 0,06 s
	Rede.on("Mirar", 0.05, mirar, true) -- true: o último pedido (soltar) nunca se perde
	Rede.on("Recarregar", 0.4, recarregar)
	Rede.on("Golpear", 0.2, golpear)
	Rede.on("Lanterna", 0.25, lanterna)
	-- só a faca é item inicial (na bainha da perna); as outras armas se acham pelo mapa (sistema Porte)
	Personagens.aoNascer(function(j: Player)
		local mochila = j:WaitForChild("Backpack", 10)
		if not mochila then return end
		Armas.criarFerramenta("faca").Parent = mochila
	end)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(t)
		if t:IsA("Tool") then
			ultimoTiro[t] = nil
			proxTiro[t] = nil
			giroDesde[t] = nil
			giroPedido[t] = nil
			miraDesde[t] = nil
			combos[t] = nil
			repor[t] = nil
		end
	end)
	-- duas mãos a pé; montado na moto volta para a pose de uma mão (o braço fica no padrão do R6)
	RunService.Heartbeat:Connect(function(dt: number)
		local agora = os.clock()
		passoFoguetes()
		passoMisseis(dt)
		for _, t in CollectionService:GetTagged(TAG) do
			if not t:IsA("Tool") then continue end
			local d = DEFS[t:GetAttribute("Tipo") :: string]
			if not d then continue end
			if t:GetAttribute("Mirando") and not t:IsDescendantOf(workspace) then t:SetAttribute("Mirando", false) end -- guardou a sniper
			-- giratória: soltou o gatilho (sem pedidos há 0,3 s), guardou ou largou: os canos desembalam
			if d.giro and t:GetAttribute("Girando") and (agora - (giroPedido[t] or 0) > 0.3 or not t:IsDescendantOf(workspace)) then
				t:SetAttribute("Girando", false)
				giroDesde[t] = nil
			end
			local hum = t.Parent and t.Parent:FindFirstChildOfClass("Humanoid")
			local grip = if hum and hum.Sit then PosesArma.GRIP_UMA_MAO else d.grip or d.pose.grip
			if t.Grip ~= grip then t.Grip = grip end
			-- dirigindo, a mão esquerda está no guidão ou no volante: os dedos dela somem
			local sentado = hum ~= nil and hum.Sit
			local dedos = t:FindFirstChild("Dedos")
			local pasta = dedos and dedos:FindFirstChild("Esquerda")
			if pasta and (pasta:GetAttribute("Some") == true) ~= sentado then
				pasta:SetAttribute("Some", sentado)
				for _, p in pasta:GetChildren() do
					if p:IsA("BasePart") then p.Transparency = if sentado then 1 else 0 end
				end
			end
		end
	end)
end

return Armas
