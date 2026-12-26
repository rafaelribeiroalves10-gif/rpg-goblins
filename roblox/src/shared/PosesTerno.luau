--!strict
-- Poses do homem de terno (Systems/Terno), só a conta, no mesmo formato de PosesZumbi: ele anda ereto e calmo, como um jogador,
-- e sabe lutar. Os golpes têm os nomes de Shared/EstrategiaZumbi.ESTILOS; `t` = segundos desde o começo da ação.
local PosesZumbi = require(script.Parent.PosesZumbi)

type Dados = PosesZumbi.Dados
type Pose = PosesZumbi.Pose
local PosesTerno = {}

local A = CFrame.Angles
local sin, cos, max = math.sin, math.cos, math.max
local braco, emPe, rampa = PosesZumbi.ajuda.braco, PosesZumbi.ajuda.emPe, PosesZumbi.ajuda.rampa

-- a cabeça fica sempre reta e de lado, olhando; a mandíbula é que é torta
local function andar(d: Dados): Pose
	local p: Pose = {}
	local corre = d.corre or 0
	local s, c, k = sin(d.fase), cos(d.fase), d.passo
	local amp = 0.42 + corre * 0.4
	if k < 0.12 then -- parado: ajeita a gravata de vez em quando
		local g = d.s % 9
		local ajeita = rampa(g, 0, 0.6) * (1 - rampa(g, 2.4, 3))
		braco(p, "Right", 0.05 + ajeita * 0.75, 0.15 + ajeita * 1.75, 0, 0.06 - ajeita * 0.45)
		braco(p, "Left", 0.05 + sin(d.s) * 0.02, 0.15, 0, 0.06)
		emPe(p, A(0, 0, 0), 0.02, 0.04, -0.02, 0.04, d.escala)
		p.Neck = A(0.02, sin(d.s * 0.45) * 0.35, 0)
		return p
	end
	braco(p, "Right", -s * amp * k, 0.2 + corre * 1.1, 0, 0.04)
	braco(p, "Left", s * amp * k, 0.2 + corre * 1.1, 0, 0.04)
	emPe(p, A(-0.02 - corre * 0.16, s * 0.05 * k, 0), s * amp * k, 0.08 + max(0, c) * (0.5 + corre * 0.7) * k, -s * amp * k, 0.08 + max(0, -c) * (0.5 + corre * 0.7) * k, d.escala)
	p.Neck = A(corre * 0.1, 0, 0)
	return p
end

-- guarda de luta: punhos na altura do queixo, um pé na frente
local function guarda(p: Pose, corpo: CFrame, d: Dados)
	braco(p, "Right", 1.05, 1.75, 0, -0.12)
	braco(p, "Left", 1.25, 1.55, 0, -0.12)
	emPe(p, corpo, -0.2, 0.35, 0.35, 0.45, d.escala)
	p.Neck = A(0, 0, 0)
end
-- 0 -> 1 na hora do golpe (`bate`) -> 0
local function pico(t: number, bate: number, volta: number): number
	return rampa(t, bate - 0.12, bate) * (1 - rampa(t, bate + 0.06, bate + 0.06 + volta))
end
local function girar(p: Pose, ang: number) p.Root = A(0, ang, 0) * p.Root end

local ACOES: { [string]: (Dados, number) -> Pose } = {}

function ACOES.t_jab(d, t)
	local p: Pose, k = {}, pico(t, 0.16, 0.14)
	guarda(p, A(-0.08, -0.35 * k, 0), d)
	braco(p, "Left", 1.25 + 0.3 * k, 1.55 * (1 - k), 0, -0.12)
	return p
end
function ACOES.t_direto(d, t)
	local p: Pose, k = {}, pico(t, 0.18, 0.16)
	guarda(p, A(-0.08 - 0.12 * k, 0.65 * k, 0), d)
	braco(p, "Right", 1.05 + 0.5 * k, 1.75 * (1 - k), 0, -0.12 - 0.1 * k)
	return p
end
function ACOES.t_gancho(d, t)
	local p: Pose, k = {}, pico(t, 0.24, 0.25)
	local arma = rampa(t, 0, 0.12) * (1 - rampa(t, 0.12, 0.24))
	guarda(p, A(-0.1, -0.5 * arma + 0.9 * k, 0), d)
	braco(p, "Right", 1.3 + 0.2 * k, 1.5 - 0.2 * k, 0, 0.9 * arma - 0.35 * k)
	return p
end
-- capoeira: balança de um lado para o outro, uma perna atrás
function ACOES.t_ginga(d, t)
	local p: Pose = {}
	local k = sin(t / 0.55 * math.pi * 2)
	local corpo = A(-0.35, k * 0.4, 0)
	braco(p, "Right", 0.7 + 0.6 * k, 1.5, 0, 0.1)
	braco(p, "Left", 0.7 - 0.6 * k, 1.5, 0, 0.1)
	emPe(p, corpo, 0.3 + 0.75 * k, 0.8, 0.3 - 0.75 * k, 0.8, d.escala)
	p.Root = CFrame.new(k * 0.7 * d.escala, 0, 0) * p.Root
	p.Neck = A(0.25, -k * 0.3, 0)
	return p
end
-- rasteira: agacha e varre o chão com a perna esticada, dando a volta inteira
function ACOES.t_rasteira(d, t)
	local p: Pose = {}
	local baixa = rampa(t, 0, 0.14) * (1 - rampa(t, 0.48, 0.65))
	braco(p, "Right", 0.5 + 0.3 * baixa, 0.3, 0, 0.5 * baixa)
	braco(p, "Left", 0.9, 1.4, 0, 0.1)
	emPe(p, A(-0.25 * baixa, 0, 0), 0.1 + 1.25 * baixa, 0.1, 0.1 + 1.4 * baixa, 0.2 + 2.2 * baixa, d.escala)
	girar(p, rampa(t, 0.1, 0.5) * math.pi * 2)
	return p
end
-- meia-lua: gira e a perna passa alta
function ACOES.t_meialua(d, t)
	local p: Pose = {}
	local alta = rampa(t, 0.14, 0.32) * (1 - rampa(t, 0.48, 0.7))
	braco(p, "Right", 0.4, 0.6, 0, 0.9 * alta + 0.1)
	braco(p, "Left", 0.4, 0.6, 0, 0.9 * alta + 0.1)
	emPe(p, A(0.55 * alta, 0, 0.2 * alta), 1.6 * alta, 0.1, -0.1, 0.25, d.escala)
	girar(p, rampa(t, 0.08, 0.62) * math.pi * 2)
	return p
end
-- judô: segura a lapela e joga por cima do quadril
function ACOES.t_pega(d, t)
	local p: Pose, k = {}, rampa(t, 0.05, 0.22)
	guarda(p, A(-0.12 * k, 0, 0), d)
	braco(p, "Right", 1.35, 1.75 - 1.35 * k, 0, -0.15)
	braco(p, "Left", 1.35, 1.55 - 1.15 * k, 0, -0.15)
	return p
end
function ACOES.t_arremessa(d, t)
	local p: Pose = {}
	local vira = rampa(t, 0, 0.3) * (1 - rampa(t, 0.6, 0.9))
	local joga = rampa(t, 0.2, 0.38) * (1 - rampa(t, 0.6, 0.9))
	braco(p, "Right", 1.4 + 0.6 * vira - 1.5 * joga, 0.5, 0, -0.2)
	braco(p, "Left", 1.4 + 0.6 * vira - 1.5 * joga, 0.7, 0, -0.2)
	emPe(p, A(-0.1 - 0.85 * joga, 0, 0), 0.3 + 0.4 * vira, 0.5 + 0.7 * vira, -0.1 + 0.6 * vira, 0.3 + 0.8 * vira, d.escala)
	girar(p, vira * 2.4)
	p.Neck = A(0.3 * joga, 0, 0)
	return p
end
function ACOES.t_chute(d, t)
	local p: Pose = {}
	local sobe, estica = rampa(t, 0, 0.16) * (1 - rampa(t, 0.36, 0.5)), pico(t, 0.26, 0.12)
	guarda(p, A(0, 0, 0), d)
	emPe(p, A(0.3 * sobe, 0.25 * sobe, 0), 1.5 * sobe, 0.35 + 1.3 * sobe - 1.55 * estica, 0.05, 0.25, d.escala)
	return p
end
function ACOES.t_joelhada(d, t)
	local p: Pose, k = {}, pico(t, 0.24, 0.3)
	guarda(p, A(0, 0, 0), d)
	braco(p, "Right", 1.5 - 0.8 * k, 0.9 + 0.5 * k, 0, -0.15)
	braco(p, "Left", 1.5 - 0.8 * k, 0.9 + 0.5 * k, 0, -0.15)
	emPe(p, A(0.15 * k, 0, 0), 1.75 * k - 0.1, 0.3 + 1.7 * k, 0.05, 0.2, d.escala)
	return p
end
-- machado: de cima para baixo e depois de lado
function ACOES.t_corte(d, t)
	local p: Pose = {}
	local arma, desce = rampa(t, 0, 0.22), rampa(t, 0.26, 0.36)
	local volta = rampa(t, 0.5, 0.65)
	braco(p, "Right", 1 + 1.7 * arma - 2 * desce + 0.3 * volta, 0.5 + 0.8 * arma * (1 - desce), 0, 0)
	braco(p, "Left", 0.9, 1.3, 0, 0.1)
	emPe(p, A(0.15 * arma - 0.5 * desce * (1 - volta), -0.2 * arma + 0.5 * desce * (1 - volta), 0), -0.2, 0.35, 0.4, 0.55, d.escala)
	return p
end
function ACOES.t_corte2(d, t)
	local p: Pose = {}
	local arma, passa = rampa(t, 0, 0.22), rampa(t, 0.26, 0.38)
	local volta = rampa(t, 0.6, 0.9)
	braco(p, "Right", 1.4, 0.3 + 0.5 * arma * (1 - passa), 0, (1.1 * arma - 1.6 * passa) * (1 - volta))
	braco(p, "Left", 0.7, 1.2, 0, 0.3)
	emPe(p, A(-0.12, (-0.7 * arma + 1.5 * passa) * (1 - volta), 0), -0.25, 0.4, 0.4, 0.55, d.escala)
	return p
end
-- sai da frente do tiro: o corpo tomba de lado
function ACOES.t_esquiva(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.1) * (1 - rampa(t, 0.28, 0.45))
	guarda(p, A(-0.15 * k, 0.3 * k, 0.6 * k * d.lado), d)
	p.Root = CFrame.new(0, 0.26 * k * d.escala, 0) * p.Root
	p.Neck = A(0, -0.3 * k, -0.35 * k * d.lado)
	return p
end
-- golpe de perto: pula para trás com o peito para dentro
function ACOES.t_recua(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.1) * (1 - rampa(t, 0.3, 0.5))
	braco(p, "Right", 0.9 + 0.4 * k, 1.5 - 0.5 * k, 0, 0.1 + 0.5 * k)
	braco(p, "Left", 0.9 + 0.4 * k, 1.5 - 0.5 * k, 0, 0.1 + 0.5 * k)
	emPe(p, A(-0.45 * k, 0, 0), 0.5 * k, 0.3 + 0.2 * k, -0.35 * k, 0.4 + 0.3 * k, d.escala)
	p.Neck = A(0.4 * k, 0, 0)
	return p
end
-- agacha e pega uma arma do chão (a mão chega aos 0,45 s)
function ACOES.t_apanha(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.4) * (1 - rampa(t, 0.55, 0.95))
	braco(p, "Right", 0.05 + 0.85 * k, 0.15, 0, -0.1 * k)
	braco(p, "Left", 0.05 + 0.6 * k, 0.15 + 0.9 * k, 0, 0.1)
	emPe(p, A(-0.75 * k, 0, 0), 0.02 + 1.25 * k, 0.04 + 1.7 * k, -0.02 + 0.35 * k, 0.04 + 1.75 * k, d.escala)
	p.Neck = A(0.2 * k, 0, 0)
	return p
end
-- manda: aponta o braço inteiro, sem pressa
function ACOES.t_ordem(d, t)
	local p: Pose = {}
	local k = rampa(t, 0.1, 0.4) * (1 - rampa(t, 0.95, 1.2))
	braco(p, "Right", 0.05 + 1.5 * k, 0.15 * (1 - k), 0, 0.06)
	braco(p, "Left", 0.05, 0.15, 0, 0.06)
	emPe(p, A(0, 0.2 * k, 0), 0.02, 0.04, -0.02, 0.04, d.escala)
	p.Neck = A(0, -0.15 * k, 0)
	return p
end
local function revolver(d: Dados, sobe: number, coice: number): Pose
	local p: Pose = {}
	braco(p, "Right", 0.1 + 1.45 * sobe + 0.4 * coice, 0.15 * (1 - sobe) + 0.25 * coice, 0, -0.1 * sobe)
	if d.longa then -- arma comprida: a outra mão segura na frente
		braco(p, "Left", 0.05 + 1.35 * sobe + 0.2 * coice, 0.15 + 0.2 * sobe, 0, 0.06 - 0.62 * sobe)
		emPe(p, A(-0.06 * sobe + 0.05 * coice, -0.35 * sobe, 0), -0.12 * sobe, 0.12, 0.2 * sobe, 0.25, d.escala)
		p.Neck = A(0, 0.3 * sobe, 0)
		braco(p, "Right", 0.1 + 1.4 * sobe + 0.1 * coice, 0.15 * (1 - sobe) + 0.1 * coice, 0, -0.3 * sobe)
		return p
	end
	braco(p, "Left", 0.05, 0.15, 0, 0.06) -- a outra mão solta: atira com uma só
	emPe(p, A(0, 0.35 * sobe, 0), -0.12 * sobe, 0.12, 0.15 * sobe, 0.2, d.escala)
	p.Neck = A(0, -0.3 * sobe, 0)
	return p
end
function ACOES.t_mira(d, t) return revolver(d, rampa(t, 0.1, 0.5), 0) end
function ACOES.t_tiro(d, t) return revolver(d, 1, rampa(t, 0, 0.05) * (1 - rampa(t, 0.08, 0.35))) end
function ACOES.t_recarrega(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.25) * (1 - rampa(t, 1.1, 1.4))
	braco(p, "Right", 0.1 + 0.6 * k, 0.15 + 1.3 * k, 0, -0.2 * k)
	braco(p, "Left", 0.05 + (0.75 + sin(t * 12) * 0.12) * k, 0.15 + 1.35 * k, 0, -0.3 * k)
	emPe(p, A(0, 0, 0), 0.02, 0.04, -0.02, 0.04, d.escala)
	p.Neck = A(-0.3 * k, 0, 0)
	return p
end
function ACOES.t_granada(d, t)
	local p: Pose = {}
	local arma, joga = rampa(t, 0, 0.35), rampa(t, 0.42, 0.56)
	local volta = rampa(t, 0.7, 0.95)
	braco(p, "Right", (0.1 + 2.5 * arma - 1.3 * joga) * (1 - volta), 1.2 * arma * (1 - joga), 0, 0.15)
	braco(p, "Left", 0.1 + 1.2 * arma * (1 - joga), 0.2, 0, 0.05)
	emPe(p, A(0.25 * arma - 0.5 * joga * (1 - volta), (-0.5 * arma + 0.9 * joga) * (1 - volta), 0), -0.3 * arma, 0.3 * arma + 0.05, 0.35 * arma, 0.35 * arma + 0.05, d.escala)
	return p
end
-- kit médico: enfaixa o próprio braço
function ACOES.t_kit(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.4) * (1 - rampa(t, 2.1, 2.5))
	braco(p, "Left", 0.05 + 0.85 * k, 0.15 + 1.1 * k, 0, 0.06 - 0.3 * k)
	braco(p, "Right", 0.05 + (0.8 + sin(t * 9) * 0.15) * k, 0.15 + 1.2 * k, 0, 0.06 - (0.45 + cos(t * 9) * 0.1) * k)
	emPe(p, A(-0.05 * k, 0, 0), 0.02, 0.04, -0.02, 0.04, d.escala)
	p.Neck = A(-0.35 * k, 0.25 * k, 0)
	return p
end
-- mexe na tranca do portão com as duas mãos
function ACOES.t_portao(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.3) * (1 - rampa(t, 2.2, 2.5))
	braco(p, "Right", 0.05 + 1.15 * k, 0.15 + (0.5 + sin(t * 8) * 0.15) * k, 0, -0.2 * k)
	braco(p, "Left", 0.05 + 1.05 * k, 0.15 + (0.5 - sin(t * 8) * 0.15) * k, 0, -0.2 * k)
	emPe(p, A(-0.08 * k, 0, 0), 0.02, 0.06, 0.1 * k, 0.12, d.escala)
	p.Neck = A(-0.15 * k, 0, 0)
	return p
end

function PosesTerno.pose(d: Dados): Pose
	local f = if d.acao then ACOES[d.acao] else nil
	if f then return f(d, d.ta or 0) end
	return PosesZumbi.acao(d) or andar(d) -- cambalear e cair: iguais aos outros
end

return PosesTerno
