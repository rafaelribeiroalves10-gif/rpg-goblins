--!strict
-- Acessórios das armas (todos em blocos): mira de ponto vermelho, luneta, silenciador, lanterna, empunhadura
-- frontal e carregador estendido. Cada arma tem encaixes (ENCAIXES) e cada acessório vai num encaixe só.
-- Os blocos dos acessórios ficam em "pixels de acessório" (ESC = 0,05 stud), com a origem no ponto de montagem da
-- arma, +Z para a frente (cano) e +Y para cima. O ponto de montagem (`pos`) fica nos pixels do modelo da arma.
-- Atributos na ferramenta: Acc_mira, Acc_cano, Acc_lateral, Acc_baixo, Acc_carregador (id do acessório ou nil).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local Acessorios = {}

Acessorios.ESC = 0.05
Acessorios.SLOTS = { "mira", "cano", "lateral", "baixo", "carregador" }
Acessorios.NOME_SLOT = { mira = "MIRA", cano = "CANO", lateral = "LANTERNA", baixo = "EMPUNH.", carregador = "CARREG." } :: { [string]: string }

export type Def = { nome: string, slot: string, desc: string }
Acessorios.DEFS = {
	mira_ponto = { nome = "Mira de ponto vermelho", slot = "mira", desc = "Tiro mais preciso; botão direito aproxima um pouco." },
	luneta = { nome = "Luneta", slot = "mira", desc = "Bem mais preciso; botão direito dá zoom." },
	silenciador = { nome = "Silenciador", slot = "cano", desc = "Quase sem barulho e sem clarão: os zumbis longe não escutam. Um pouco menos de dano." },
	lanterna = { nome = "Lanterna", slot = "lateral", desc = "L acende e apaga (todo mundo vê a luz)." },
	empunhadura = { nome = "Empunhadura frontal", slot = "baixo", desc = "Menos coice e um pouco mais preciso." },
	carregador_ext = { nome = "Carregador estendido", slot = "carregador", desc = "+50% de balas no carregador." },
} :: { [string]: Def }

-- onde cada acessório monta em cada arma (pixels do modelo da arma); `l` = comprimento do silenciador e
-- `w`/`d`/`h` = tamanho do carregador estendido (pixels de acessório)
export type Encaixe = { pos: Vector3, l: number?, w: number?, d: number?, h: number? }
Acessorios.ENCAIXES = {
	teleguiada = {},
	bazuca = {},
	sniper = {}, -- já vem com a luneta dela
	dupla = {}, -- escopeta de cano duplo: sem encaixe de acessório
	giratoria = {}, -- metralhadora giratória: sem encaixe de acessório
	sucata = {}, -- pistola caseira de sucata: sem encaixe de acessório (é improvisada)
	pistola = {
		mira = { pos = Vector3.new(0, 7.55, 1.5) }, cano = { pos = Vector3.new(0, 5.6, 14.2), l = 11 },
		lateral = { pos = Vector3.new(0, 0.9, 9) }, carregador = { pos = Vector3.new(0, -5.3, -0.7), w = 5.2, d = 6.2, h = 5 },
	},
	pistola40 = {
		mira = { pos = Vector3.new(0, 7.2, 2) }, cano = { pos = Vector3.new(0, 5.6, 14.95), l = 11 },
		lateral = { pos = Vector3.new(0, 0.9, 9.5) }, carregador = { pos = Vector3.new(0, -7.1, -1.4), w = 3.8, d = 4.1, h = 5 },
	},
	revolver = {
		mira = { pos = Vector3.new(0, 6.5, 4) }, lateral = { pos = Vector3.new(0, 1.8, 12) },
	},
	fuzil = {
		mira = { pos = Vector3.new(0, 4.4, 2) }, cano = { pos = Vector3.new(0, 1.65, 25.2), l = 15 },
		lateral = { pos = Vector3.new(-1.56, 2.5, 16) }, baixo = { pos = Vector3.new(0, 0.35, 14) },
		carregador = { pos = Vector3.new(0, -8.1, 5.3), w = 4.8, d = 9.4, h = 8 },
	},
	ia2 = {
		mira = { pos = Vector3.new(0, 3.72, 3) }, cano = { pos = Vector3.new(0, 1.6, 24.7), l = 15 },
		lateral = { pos = Vector3.new(-1.69, 1.4, 12) }, baixo = { pos = Vector3.new(0, -0.22, 12) },
		carregador = { pos = Vector3.new(0, -7.6, 5.4), w = 4.5, d = 6, h = 8 },
	},
	escopeta = {
		mira = { pos = Vector3.new(0, 2.5, 0.5) }, lateral = { pos = Vector3.new(-1.17, 2.0, 15) },
	},
} :: { [string]: { [string]: Encaixe } }

local hex = Color3.fromHex
local METAL = Enum.Material.Metal

-- blocos do acessório `id` (pixels de acessório, origem no ponto de montagem). `e` = encaixe (tamanhos)
function Acessorios.caixas(id: string, e: Encaixe?): { Caixa }
	local L: { Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or METAL })
	end
	local preto, cinza, escuro = hex("#1e1f22"), hex("#3a3d42"), hex("#141518")
	if id == "mira_ponto" then
		B(-1.2, 0, -2.5, 2.4, 0.8, 5, preto) -- base no trilho
		B(-1.4, 0.8, -1.5, 2.8, 0.6, 3, cinza); B(-1.4, 3.0, -1.5, 2.8, 0.5, 3, cinza) -- moldura
		B(-1.4, 1.4, -1.5, 0.5, 1.6, 3, cinza); B(0.9, 1.4, -1.5, 0.5, 1.6, 3, cinza)
		B(-0.9, 1.4, 1.2, 1.8, 1.6, 0.08, hex("#6fa8b8"), Enum.Material.Glass) -- vidro
		B(-0.2, 2.0, 1.1, 0.4, 0.4, 0.06, hex("#ff2a20"), Enum.Material.Neon) -- ponto vermelho
		B(1.4, 1.0, -0.6, 0.5, 0.8, 1.2, escuro) -- botão
	elseif id == "luneta" then
		B(-1.2, 0, -4.5, 2.4, 1.6, 1.4, preto); B(-1.2, 0, 2.5, 2.4, 1.6, 1.4, preto) -- anéis
		B(-1.3, 1.6, -7, 2.6, 2.6, 14, hex("#2a2c2f")) -- tubo
		B(-1.8, 1.1, 7, 3.6, 3.6, 3, hex("#2a2c2f")) -- objetiva
		B(-1.6, 1.3, -9.4, 3.2, 3.2, 2.4, hex("#2a2c2f")) -- ocular
		B(-1.5, 1.4, 10, 3.0, 3.0, 0.06, hex("#5a8fb0"), Enum.Material.Glass)
		B(-1.3, 1.6, -9.5, 2.6, 2.6, 0.06, hex("#3a5f78"), Enum.Material.Glass)
		B(-0.6, 4.2, -0.8, 1.2, 1, 1.6, cinza); B(1.3, 2.3, -0.8, 1, 1.2, 1.6, cinza) -- torres de regulagem
	elseif id == "silenciador" then
		local l = if e and e.l then e.l else 12
		B(-1.3, -1.3, 0, 2.6, 2.6, l, hex("#2b2d30"))
		B(-1.45, -1.45, 0, 2.9, 2.9, 1.2, escuro) -- rosca
		for z = 3, l - 2, 3 do B(-1.35, -1.35, z, 2.7, 2.7, 0.3, hex("#202225")) end -- anéis
		B(-0.5, -0.5, l, 1, 1, 0.05, hex("#050505")) -- boca
	elseif id == "lanterna" then
		B(-1, -1, -4, 2, 2, 6, preto)
		B(-1.3, -1.3, 2, 2.6, 2.6, 1.6, cinza) -- cabeça
		B(-1, -1, 3.62, 2, 2, 0.08, hex("#fff2c8"), Enum.Material.Neon) -- lente
		B(-0.4, 1, -2.5, 0.8, 0.5, 1, hex("#6f7378")) -- botão
	elseif id == "empunhadura" then
		B(-1.2, -0.8, -1.6, 2.4, 0.8, 3.2, preto) -- trava no trilho
		B(-0.9, -6.5, -1.1, 1.8, 5.7, 2.2, hex("#2a2c2f"), Enum.Material.Plastic)
		for y = -6, -2, 1.3 do B(-0.95, y, -1.15, 1.9, 0.3, 2.3, escuro, Enum.Material.Plastic) end -- ranhuras
	elseif id == "carregador_ext" then
		local w, d, h = if e and e.w then e.w else 4, if e and e.d then e.d else 5, if e and e.h then e.h else 5
		B(-w / 2, -h, -d / 2, w, h, d, hex("#232427"), Enum.Material.Plastic)
		B(-w / 2 - 0.2, -h - 0.6, -d / 2 - 0.2, w + 0.4, 0.6, d + 0.4, escuro, Enum.Material.Plastic) -- base
		B(w / 2 - 0.05, -h + 0.8, -d / 4, 0.1, h - 1.6, d / 2, hex("#3a3d42"), Enum.Material.Plastic) -- janelinha
	end
	return L
end

-- multiplicadores dos acessórios de uma ferramenta (lê os atributos Acc_*)
export type Efeitos = { espalhamento: number, dano: number, coice: number, capacidade: number, barulho: number, silenciada: boolean }
function Acessorios.efeitos(t: Instance): Efeitos
	local r: Efeitos = { espalhamento = 1, dano = 1, coice = 1, capacidade = 1, barulho = 110, silenciada = false }
	local mira = t:GetAttribute("Acc_mira")
	if mira == "mira_ponto" then r.espalhamento *= 0.65 elseif mira == "luneta" then r.espalhamento *= 0.5 end
	if t:GetAttribute("Acc_baixo") == "empunhadura" then
		r.espalhamento *= 0.85
		r.coice *= 0.6
	end
	if t:GetAttribute("Acc_cano") == "silenciador" then
		r.dano *= 0.9
		r.coice *= 0.85
		r.barulho = 15
		r.silenciada = true
	end
	if t:GetAttribute("Acc_carregador") == "carregador_ext" then r.capacidade = 1.5 end
	return r
end

return Acessorios
