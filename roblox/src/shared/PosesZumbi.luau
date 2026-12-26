--!strict
-- Poses dos zumbis (R15 em blocos), só a conta: Controllers/AnimZumbi escolhe o modo e aplica nas juntas a cada quadro.
-- Tudo são giros nas juntas (servem em qualquer tamanho de zumbi); o que desloca o corpo é multiplicado por `escala`.
-- Ângulos em radianos: ombro e coxa positivos = para a frente; cotovelo positivo = mão para a frente; joelho = canela para trás.
local PosesZumbi = {}

export type Dados = {
	s: number, -- relógio do zumbi (cada um no seu ritmo)
	fase: number, -- fase do passo
	passo: number, -- 0 parado .. 1 andando
	lado: number, -- -1 ou 1: cabeça torta e perna que arrasta
	golpe: number, -- 0..1
	g: number, -- grito (0..1) ou relógio da escalada
	escala: number,
	corre: number?, -- 0 andando .. 1 disparado
	acao: string?, -- atributo "Acao" (Systems/Zumbis) e há quantos segundos
	ta: number?,
	longa: boolean?, -- segurando arma de duas mãos (Paciente Zero)
}
export type Pose = { [string]: CFrame }
local A = CFrame.Angles
local sin, cos, max = math.sin, math.cos, math.max
local COXA, CANELA, PE = 1, 0.7, 0.3

local function braco(p: Pose, l: string, sobe: number, cotovelo: number, punho: number, abre: number?)
	p[l .. "Shoulder"] = A(sobe, 0, 0) * A(0, 0, (abre or 0) * (if l == "Right" then 1 else -1))
	p[l .. "Elbow"] = A(cotovelo, 0, 0)
	p[l .. "Wrist"] = A(punho, 0, 0)
end
-- a perna não segue a inclinação do corpo e o pé fica plano
local function perna(p: Pose, l: string, corpo: CFrame, coxa: number, joelho: number)
	p[l .. "Hip"] = corpo:Inverse() * A(coxa, 0, 0)
	p[l .. "Knee"] = A(-joelho, 0, 0)
	p[l .. "Ankle"] = A(joelho - coxa, 0, 0)
end
local function altura(coxa: number, joelho: number): number
	return COXA * cos(coxa) + CANELA * cos(coxa - joelho) + PE
end
-- as duas pernas e o corpo: desce até o pé mais baixo encostar no chão
local function emPe(p: Pose, corpo: CFrame, cD: number, jD: number, cE: number, jE: number, escala: number)
	perna(p, "Right", corpo, cD, jD)
	perna(p, "Left", corpo, cE, jE)
	p.Root = CFrame.new(0, (max(altura(cD, jD), altura(cE, jE)) - 2) * escala, 0) * corpo
end
local function andar(p: Pose, corpo: CFrame, d: Dados)
	-- a perna que vai para a frente dobra o joelho; a do lado torto quase não dobra (arrasta)
	local corre = d.corre or 0
	local h, vai = sin(d.fase) * (0.55 + 0.35 * corre) * d.passo, cos(d.fase) * (1 + 0.4 * corre) * d.passo
	local solta = 0.14 -- joelhos sempre um pouco moles
	local dD, dE = if d.lado > 0 then 0.35 else 1, if d.lado > 0 then 1 else 0.35
	emPe(p, corpo, solta - h, solta * 2 + max(0, -vai) * 0.95 * dD, solta + h, solta * 2 + max(0, vai) * 0.95 * dE, d.escala)
end

function PosesZumbi.andando(d: Dados): Pose
	local p: Pose = {}
	local corre = d.corre or 0
	local sobe = 1.25 - 0.25 * corre + sin(d.s * 2.1) * 0.07 + d.golpe * 0.95
	local balanco = sin(d.fase) * (0.12 + 0.45 * corre) * d.passo
	-- braços para a frente, cotovelos moles e mãos caídas; no golpe sobem dobrados e as mãos abrem
	braco(p, "Right", sobe + balanco, 0.3 + sin(d.s * 1.6) * 0.08 + d.golpe * 0.6, -0.45 + d.golpe * 0.7)
	braco(p, "Left", sobe - 0.15 - balanco, 0.42 + sin(d.s * 1.4 + 1) * 0.08 + d.golpe * 0.6, -0.6 + d.golpe * 0.8)
	andar(p, A(-0.14 - 0.22 * corre - d.golpe * 0.15, 0, sin(d.fase) * 0.06 * d.passo), d)
	p.Neck = A(-0.18 + 0.25 * corre + sin(d.s * 1.3) * 0.06 - d.golpe * 0.2, sin(d.s * 0.7) * 0.15, 0.22 * d.lado)
	return p
end

function PosesZumbi.dormindo(d: Dados): Pose
	local p: Pose = {}
	local resp = sin(d.s * 0.9) * 0.05
	braco(p, "Right", 0.42 + resp, 0.22, 0)
	braco(p, "Left", 0.36 - resp, 0.3, 0)
	emPe(p, A(-0.38 + resp * 0.5, 0, sin(d.s * 0.5) * 0.06), 0.3, 0.55, 0.22, 0.4, d.escala)
	p.Neck = A(-0.75 + resp, 0, 0.3 * d.lado)
	return p
end

-- o grito de quem acordou: braços para o alto, corpo estica, cabeça para trás
function PosesZumbi.acordando(d: Dados): Pose
	local p: Pose = {}
	braco(p, "Right", 1.3 + d.g * 1.4, 0.7 - d.g * 0.45, -0.4 + d.g * 0.6, d.g * 0.2)
	braco(p, "Left", 1.15 + d.g * 1.4, 0.8 - d.g * 0.45, -0.4 + d.g * 0.6, d.g * 0.2)
	andar(p, A(0.15 * d.g, 0, 0), d)
	p.Neck = A(0.55 * d.g, 0, 0)
	return p
end

-- subindo num carro: um braço puxa (dobra) enquanto o outro estica; os joelhos sobem um de cada vez
function PosesZumbi.escalando(d: Dados): Pose
	local p: Pose = {}
	local puxa = sin(d.g * 9)
	braco(p, "Right", 2.45 + puxa * 0.35, 0.5 - puxa * 0.45, -0.3)
	braco(p, "Left", 2.45 - puxa * 0.35, 0.5 + puxa * 0.45, -0.3)
	local corpo = A(-0.35, 0, 0)
	perna(p, "Right", corpo, 0.7 - puxa * 0.6, 1.0 - puxa * 0.6)
	perna(p, "Left", corpo, 0.7 + puxa * 0.6, 1.0 + puxa * 0.6)
	p.Root = corpo
	p.Neck = A(0.35, 0, 0)
	return p
end

-- sem perna: de bruços, os antebraços no chão puxam um de cada vez; a perna que sobrou arrasta
function PosesZumbi.rastejando(d: Dados): Pose
	local p: Pose = {}
	local puxa = sin(d.fase * 1.6)
	for l, x in { Right = 1, Left = -1 } :: { [string]: number } do
		local sobe = 2.3 + puxa * 0.35 * x + d.golpe * 0.3
		braco(p, l, sobe, 2.95 - sobe, 0.1, 0.1)
		p[l .. "Hip"] = A(-0.1 + puxa * 0.1 * d.passo * x, 0, 0.12 * x)
		p[l .. "Knee"] = A(-0.15 - max(0, puxa * x) * 0.25 * d.passo, 0, 0)
		p[l .. "Ankle"] = A(-0.7, 0, 0) -- peito do pé arrastando
	end
	-- a junta fica no quadril, 1 stud abaixo do meio do tronco
	p.Root = CFrame.new(0, -1.15 * d.escala, -0.4 * d.escala) * A(-1.38, 0, puxa * 0.08) * CFrame.new(0, -d.escala, 0)
	p.Neck = A(1.0 + d.golpe * 0.2, sin(d.s * 0.7) * 0.15, 0)
	return p
end

-- 0 antes de `a`, 1 depois de `b`, suave no meio
local function rampa(t: number, a: number, b: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

PosesZumbi.ajuda = { braco = braco, perna = perna, emPe = emPe, rampa = rampa } -- Shared/PosesTerno usa as mesmas contas

-- as ações do servidor; devolve nil se não conhece (ou já acabou): fica a pose normal
local ACOES: { [string]: (Dados, number) -> Pose? } = {}

-- corredor: agacha (0 a 0,4 s), voa esticado com as mãos na frente e cai de joelho dobrado
function ACOES.bote(d, t)
	local p: Pose = {}
	local agacha = rampa(t, 0, 0.3) * (1 - rampa(t, 0.38, 0.48))
	local voa = rampa(t, 0.38, 0.5) * (1 - rampa(t, 0.95, 1.1))
	local cai = rampa(t, 0.95, 1.1) * (1 - rampa(t, 1.4, 1.7))
	for l, x in { Right = 1, Left = -1 } :: { [string]: number } do
		braco(p, l, 0.9 - agacha * 1.5 + voa * 1.5 + cai * 0.1, 0.4 + agacha * 0.5 - voa * 0.2, -0.3 + voa * 0.6, 0.1 * voa * x * x)
	end
	local dobra = agacha * 0.95 + cai * 0.7
	local corpo = A(-0.14 - agacha * 0.5 - voa * 0.75 - cai * 0.45, 0, 0)
	if voa > 0.5 then -- no ar: pernas para trás
		perna(p, "Right", corpo, -0.55 * voa, 0.35)
		perna(p, "Left", corpo, -0.2 * voa, 0.9)
		p.Root = corpo
	else
		emPe(p, corpo, 0.14 + dobra, 0.28 + dobra * 1.7, 0.1 + dobra * 0.7, 0.3 + dobra * 1.6, d.escala)
	end
	p.Neck = A(0.1 + agacha * 0.5 + voa * 0.55, 0, 0.1 * d.lado)
	return p
end

-- brutamontes: bate no peito se inclinando (0 a 0,8 s) e dispara de ombro na frente
function ACOES.investida(d, t)
	local p: Pose = {}
	local vai = rampa(t, 0.65, 0.85)
	local bate = sin(t * 22) * (1 - vai)
	braco(p, "Right", 0.75 + bate * 0.35 + vai * 0.35, 1.5 - vai * 0.2, 0.2, 0.15)
	braco(p, "Left", 0.75 - bate * 0.35 - vai * 0.9 + sin(d.fase) * 0.4 * vai, 1.5 - vai * 0.7, 0.2, 0.15)
	local dd = table.clone(d)
	dd.corre = vai
	andar(p, A(0.12 - vai * 0.62, vai * 0.35, 0), dd)
	p.Neck = A(0.3 + vai * 0.25, -vai * 0.3, 0)
	return p
end

-- bateu na parede: cambaleia no lugar com a mão na cabeça
function ACOES.tonto(d, t)
	local p: Pose = {}
	local gira = t * 5
	braco(p, "Right", 1.9, 1.9, 0.2, 0.1)
	braco(p, "Left", 0.2 + sin(gira) * 0.2, 0.4, 0, 0.35)
	emPe(p, A(-0.1 + cos(gira) * 0.12, 0, sin(gira) * 0.16), 0.2, 0.45, 0.05, 0.3, d.escala)
	p.Neck = A(-0.3 + sin(gira) * 0.2, 0, cos(gira) * 0.3)
	return p
end

-- andarilho: abraça e morde sem parar
function ACOES.agarra(d, t)
	local p: Pose = {}
	local pega = rampa(t, 0.1, 0.35)
	local morde = max(0, sin((t - 0.35) * math.pi * 2 / 0.7)) * pega
	braco(p, "Right", 1.35 + pega * 0.15, 0.5 + pega * 0.35, 0.2, 0.5 * (1 - pega) - 0.25 * pega)
	braco(p, "Left", 1.35 + pega * 0.15, 0.5 + pega * 0.35, 0.2, 0.5 * (1 - pega) - 0.25 * pega)
	emPe(p, A(-0.2 - morde * 0.18, 0, sin(t * 9) * 0.05), 0.4, 0.55, -0.1, 0.25, d.escala)
	p.Neck = A(0.25 - morde * 0.55, 0, 0.3 * d.lado * (1 - morde))
	return p
end

-- operário: os dois braços bem para o alto (até 0,45 s) e desce com o corpo todo
function ACOES.pancada(d, t)
	local p: Pose = {}
	local arma = rampa(t, 0, 0.4) * (1 - rampa(t, 0.46, 0.58))
	local desce = rampa(t, 0.46, 0.58) * (1 - rampa(t, 0.8, 1.1))
	local sobe = 1.2 + arma * 1.65 - desce * 0.45
	braco(p, "Right", sobe, 0.35 + arma * 0.6 - desce * 0.2, 0, -0.12)
	braco(p, "Left", sobe, 0.35 + arma * 0.6 - desce * 0.2, 0, -0.12)
	emPe(p, A(-0.12 + arma * 0.32 - desce * 0.5, 0, 0), 0.35 + desce * 0.25, 0.5 + desce * 0.35, -0.05 - desce * 0.1, 0.25 + desce * 0.2, d.escala)
	p.Neck = A(0.1 + desce * 0.3 - arma * 0.1, 0, 0.12 * d.lado)
	return p
end

-- levou um tiro forte: o corpo joga para trás, um passo para se segurar
function ACOES.cambaleia(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.09) * (1 - rampa(t, 0.25, 0.6))
	braco(p, "Right", 1.1 - k * 0.6, 0.4 + k * 0.5, -0.2, k * 0.7)
	braco(p, "Left", 1.0 + k * 0.5, 0.4 + k * 0.7, -0.2, k * 0.5)
	emPe(p, A(-0.14 + k * 0.6, k * 0.35 * d.lado, 0), 0.2 + k * 0.3, 0.35 + k * 0.3, 0.1 - k * 0.6, 0.3 + k * 0.2, d.escala)
	p.Neck = A(-0.1 + k * 0.5, 0, 0.2 * d.lado + k * 0.2)
	return p
end

-- derrubado (o corpo está caído de verdade, é a física): membros soltos se mexendo devagar
function ACOES.caido(d, t)
	local p: Pose = { Root = CFrame.identity }
	local mexe = rampa(t, 0.8, 1.4) * sin(t * 6)
	braco(p, "Right", 0.5 + mexe * 0.3, 0.5, 0, 0.7)
	braco(p, "Left", 0.2 - mexe * 0.3, 0.9, 0, 0.5)
	for l, x in { Right = 1, Left = -1 } :: { [string]: number } do
		p[l .. "Hip"] = A(0.3 + mexe * 0.25 * x, 0, 0.18 * x)
		p[l .. "Knee"] = A(-0.6 - mexe * 0.25 * x, 0, 0)
		p[l .. "Ankle"] = A(-0.2, 0, 0)
	end
	p.Neck = A(0.1 + mexe * 0.2, 0, 0.25 * d.lado)
	return p
end

-- perdeu de vista: para e olha para um lado e para o outro, farejando
function ACOES.procura(d, t)
	local p: Pose = {}
	local olha = sin(t / 1.3 * math.pi * 2)
	braco(p, "Right", 0.5, 0.7, -0.4)
	braco(p, "Left", 0.35, 0.9, -0.5)
	emPe(p, A(-0.22, olha * 0.25, 0), 0.25, 0.45, 0.05, 0.3, d.escala)
	p.Neck = A(0.2 + sin(t * 14) * 0.04, olha * 0.8, 0.1 * d.lado)
	return p
end

function ACOES.grito(d, t)
	if t > 1 then return nil end
	local dd = table.clone(d)
	dd.g = sin(t * math.pi)
	return PosesZumbi.acordando(dd)
end

-- ===== chefes (Systems/Chefes) =====
-- pisão: ergue o joelho e os braços e desce tudo no chão aos 0,85 s
function ACOES.pisao(d, t)
	local p: Pose = {}
	local arma = rampa(t, 0, 0.55) * (1 - rampa(t, 0.74, 0.85))
	local bate = rampa(t, 0.74, 0.85) * (1 - rampa(t, 1.1, 1.5))
	braco(p, "Right", 0.6 + arma * 2 - bate * 0.3, 0.6, 0, 0.35)
	braco(p, "Left", 0.6 + arma * 2 - bate * 0.3, 0.6, 0, 0.35)
	emPe(p, A(-0.1 + arma * 0.3 - bate * 0.5, 0, 0), 0.2 + arma * 1.3 + bate * 0.4, 0.35 + arma * 1.2 + bate * 0.5, 0.05 + bate * 0.4, 0.3 + bate * 0.6, d.escala)
	p.Neck = A(0.1 + bate * 0.3, 0, 0)
	return p
end
-- cuspe: puxa o ar para trás e joga a cabeça para a frente (0,5 s)
function ACOES.cuspe(d, t)
	local p: Pose = {}
	local puxa = rampa(t, 0, 0.4) * (1 - rampa(t, 0.44, 0.54))
	local vai = rampa(t, 0.44, 0.54) * (1 - rampa(t, 1.05, 1.5))
	braco(p, "Right", 0.5 - puxa * 0.6 - vai * 0.4, 0.5, 0, 0.35 + puxa * 0.4)
	braco(p, "Left", 0.5 - puxa * 0.6 - vai * 0.4, 0.5, 0, 0.35 + puxa * 0.4)
	emPe(p, A(0.35 * puxa - 0.65 * vai, 0, 0), 0.35, 0.5, -0.15, 0.3, d.escala)
	p.Neck = A(0.45 * puxa + 0.35 * vai, 0, 0)
	return p
end
-- arremesso: ergue com os dois braços acima da cabeça e solta aos 0,7 s
function ACOES.arremesso(d, t)
	local p: Pose = {}
	local ergue = rampa(t, 0, 0.45)
	local solta = rampa(t, 0.6, 0.75)
	local volta = rampa(t, 1.15, 1.6)
	local s = 0.9 + (ergue * 2 - solta * 1.7) * (1 - volta)
	braco(p, "Right", s, 0.5 + ergue * 0.5 * (1 - solta), 0, -0.05)
	braco(p, "Left", s, 0.5 + ergue * 0.5 * (1 - solta), 0, -0.05)
	emPe(p, A(-0.12 + (0.35 * ergue - 0.85 * solta) * (1 - volta), 0, 0), 0.35, 0.5, -0.25, 0.35, d.escala)
	p.Neck = A(0.2, 0, 0)
	return p
end
-- chama, cura ou ordena: braços abertos para o céu, tremendo
function ACOES.invoca(d, t)
	local p: Pose = {}
	local k = rampa(t, 0, 0.35)
	local treme = sin(t * 26) * 0.05 * k
	braco(p, "Right", 0.9 + 1.4 * k + treme, 0.6 - 0.35 * k, 0.2, 0.75 * k)
	braco(p, "Left", 0.9 + 1.4 * k - treme, 0.6 - 0.35 * k, 0.2, 0.75 * k)
	emPe(p, A(0.28 * k + treme, 0, 0), 0.25, 0.4, -0.05, 0.3, d.escala)
	p.Neck = A(0.5 * k, treme * 2, 0)
	return p
end

function PosesZumbi.acao(d: Dados): Pose?
	local f = if d.acao then ACOES[d.acao] else nil
	return if f then f(d, d.ta or 0) else nil
end

return PosesZumbi
