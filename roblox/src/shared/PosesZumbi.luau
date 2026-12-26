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
	local h, vai = sin(d.fase) * 0.55 * d.passo, cos(d.fase) * d.passo
	local solta = 0.14 -- joelhos sempre um pouco moles
	local dD, dE = if d.lado > 0 then 0.35 else 1, if d.lado > 0 then 1 else 0.35
	emPe(p, corpo, solta - h, solta * 2 + max(0, -vai) * 0.95 * dD, solta + h, solta * 2 + max(0, vai) * 0.95 * dE, d.escala)
end

function PosesZumbi.andando(d: Dados): Pose
	local p: Pose = {}
	local sobe = 1.25 + sin(d.s * 2.1) * 0.07 + d.golpe * 0.95
	local balanco = sin(d.fase) * 0.12 * d.passo
	-- braços para a frente, cotovelos moles e mãos caídas; no golpe sobem dobrados e as mãos abrem
	braco(p, "Right", sobe + balanco, 0.3 + sin(d.s * 1.6) * 0.08 + d.golpe * 0.6, -0.45 + d.golpe * 0.7)
	braco(p, "Left", sobe - 0.15 - balanco, 0.42 + sin(d.s * 1.4 + 1) * 0.08 + d.golpe * 0.6, -0.6 + d.golpe * 0.8)
	andar(p, A(-0.14 - d.golpe * 0.15, 0, sin(d.fase) * 0.06 * d.passo), d)
	p.Neck = A(-0.18 + sin(d.s * 1.3) * 0.06 - d.golpe * 0.2, sin(d.s * 0.7) * 0.15, 0.22 * d.lado)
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

return PosesZumbi
