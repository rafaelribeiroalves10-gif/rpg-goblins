--!strict
-- Os movimentos das armas no corpo, só a conta (quem aplica é o EfeitosArma, a cada quadro, para todos os jogadores):
--   mirar: a arma sobe até o olho, com a cabeça encostando nela; coice: as duas mãos vão para trás e para cima com a arma;
--   golpes (faca e machado): caminho da mão, para onde a lâmina aponta e o giro do tronco, numa curva só, sem parar no meio;
--   recarga da escopeta: a mão esquerda busca um cartucho por vez no cinto e empurra na janela de baixo;
--   base: pés afastados, um à frente do outro, quando está parado com a arma na mão.
-- Tudo no espaço da HumanoidRootPart (frente = -Z, y = 0 no meio do tronco, chão em -3).
local Config = require(script.Parent.Config) :: any
local PosesArma = require(script.Parent.PosesArma)
local EscopetaModelo = require(script.Parent.EscopetaModelo) :: any

local MovimentoArma = {}
type V3 = Vector3
local V = Vector3.new
local RAD = math.rad

local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- a mão direita com a arma no quadro `alvo` (o Corpo da arma): o punho gira junto, então os dedos não soltam o cabo
function MovimentoArma.bracoComArma(pose: any, alvo: CFrame): CFrame
	local maoNaArma = (pose.tronco * pose.bracoDireito):Inverse() * CFrame.new(pose.maoDireita)
	return pose.tronco:Inverse() * alvo * maoNaArma:Inverse()
end

-- ===================== mirar e coice =====================
-- quanto a arma anda da pose de descanso até o olho
local LONGA, CURTA = V(0.02, 0.46, 0.06), V(0.13, 0.6, 0.14)
MovimentoArma.MIRA = {
	pistola = CURTA, pistola40 = CURTA, sucata = CURTA, revolver = CURTA,
	escopeta = LONGA, dupla = LONGA, fuzil = V(0.02, 0.4, 0.06), ia2 = V(0.02, 0.4, 0.06),
} :: { [string]: V3 }
MovimentoArma.MIRA_TEMPO = 0.2
-- coice nas mãos: para trás, para cima, giro do cano (rad) e quanto demora a voltar
type Coice = { tras: number, sobe: number, giro: number, volta: number }
local COICE: { [string]: Coice } = {
	pistola = { tras = 0.13, sobe = 0.05, giro = 0.22, volta = 0.2 }, pistola40 = { tras = 0.16, sobe = 0.07, giro = 0.28, volta = 0.23 },
	sucata = { tras = 0.16, sobe = 0.07, giro = 0.3, volta = 0.26 }, revolver = { tras = 0.2, sobe = 0.13, giro = 0.46, volta = 0.34 },
	escopeta = { tras = 0.26, sobe = 0.08, giro = 0.24, volta = 0.34 }, dupla = { tras = 0.3, sobe = 0.1, giro = 0.32, volta = 0.42 },
	fuzil = { tras = 0.07, sobe = 0.012, giro = 0.035, volta = 0.09 }, ia2 = { tras = 0.06, sobe = 0.01, giro = 0.03, volta = 0.08 },
}
-- quadro da arma: descanso -> olho (mira 0..1) com o coice de `s` segundos atrás
function MovimentoArma.quadro(tipo: string, pose: any, mira: number, s: number): CFrame
	local k = suave(mira)
	local cf = CFrame.new(pose.maoDireita + (MovimentoArma.MIRA[tipo] or Vector3.zero) * k)
	local c = COICE[tipo]
	if c and s >= 0 and s < c.volta + 0.03 then
		local r = if s < 0.03 then s / 0.03 else (1 - (s - 0.03) / c.volta) ^ 2
		cf *= CFrame.new(0, c.sobe * r, c.tras * r) * CFrame.Angles(c.giro * r * (1 - 0.35 * k), 0, 0)
	end
	return cf
end
-- cabeça (por cima da direção normal): encosta na coronha mirando; olha para a arma recarregando
function MovimentoArma.cabeca(tipo: string, mira: number, recarga: number): CFrame
	local longa = MovimentoArma.MIRA[tipo] ~= CURTA
	local k, r = suave(mira), suave(recarga)
	return CFrame.Angles(-RAD(if longa then 7 else 3) * k - RAD(17) * r, RAD(5) * r, -RAD(if longa then 9 else 2) * k)
end

-- ===================== golpes =====================
-- p: mão direita; d: para onde a arma aponta; n: eixo do corte (o fio vai na direção d x n); giro/tomba: tronco em graus
-- (+ vira para a esquerda / + para trás)
type Chave = { t: number, p: V3, d: V3, n: V3, giro: number, tomba: number }
local DE_CIMA, DA_DIREITA, DA_ESQUERDA = V(1, 0, 0), V(0, -1, 0), V(0, 1, 0)
local function chave(t: number, p: V3, d: V3, n: V3, giro: number, tomba: number): Chave
	return { t = t, p = p, d = d.Unit, n = n, giro = giro, tomba = tomba }
end
local function descanso(tipo: string, t: number): Chave
	local pose = (PosesArma :: any)[tipo]
	return chave(t, pose.maoDireita, pose.direcao, DE_CIMA, 0, 0)
end
local GOLPES: { [string]: { { Chave } } } = {
	faca = {
		{ -- 1: corte da direita para a esquerda
			descanso("faca", 0), chave(0.1, V(1.05, 0.62, -0.55), V(0.55, 0.45, -0.6), DA_DIREITA, -24, 3),
			chave(0.2, V(0.2, 0.3, -1.4), V(0, 0, -1), DA_DIREITA, 10, -8), chave(0.29, V(-0.65, -0.05, -0.85), V(-0.9, -0.15, -0.5), DA_DIREITA, 30, -6),
			descanso("faca", 0.42),
		},
		{ -- 2: corte de volta, com as costas da mão
			descanso("faca", 0), chave(0.1, V(-0.55, 0.5, -0.9), V(-0.9, 0.3, -0.5), DA_ESQUERDA, 28, 0),
			chave(0.2, V(0.25, 0.25, -1.4), V(0.1, 0, -1), DA_ESQUERDA, -4, -8), chave(0.29, V(1.1, -0.05, -0.65), V(0.9, -0.1, -0.5), DA_ESQUERDA, -28, -4),
			descanso("faca", 0.42),
		},
		{ -- 3: estocada, com o corpo inteiro atrás dela
			descanso("faca", 0), chave(0.13, V(0.85, 0.1, -0.35), V(0, 0.12, -1), DE_CIMA, -30, 6),
			chave(0.23, V(0.2, 0.3, -1.55), V(-0.05, 0.05, -1), DE_CIMA, 26, -16), chave(0.32, V(0.2, 0.28, -1.5), V(-0.05, 0.02, -1), DE_CIMA, 24, -15),
			descanso("faca", 0.5),
		},
	},
	machado = {
		{ -- 1: de cima para baixo (a cabeça do machado passa por trás das costas)
			descanso("machado", 0), chave(0.24, V(0.45, 1.75, -0.1), V(-0.1, 0.6, 0.8), DE_CIMA, -12, 13),
			chave(0.42, V(0.25, 0.75, -1.3), V(-0.1, 0.12, -1), DE_CIMA, 5, -12), chave(0.52, V(0.2, 0.05, -1.2), V(-0.1, -0.2, -1), DE_CIMA, 8, -19),
			chave(0.61, V(0.2, -0.05, -1.15), V(-0.1, -0.2, -1), DE_CIMA, 7, -17), descanso("machado", 0.85),
		},
		{ -- 2: lateral, da direita para a esquerda
			descanso("machado", 0), chave(0.22, V(1.05, 0.45, -0.1), V(0.75, 0.35, 0.6), DA_DIREITA, -36, 4),
			chave(0.39, V(0.4, 0.35, -1.3), V(-0.05, 0, -1), DA_DIREITA, 8, -9), chave(0.51, V(-0.3, 0.1, -1.05), V(-0.85, -0.12, -0.5), DA_DIREITA, 42, -8),
			descanso("machado", 0.85),
		},
	},
}
-- curva que passa por todas as chaves sem parar em nenhuma (Hermite, com a velocidade tirada das vizinhas)
local function curva(L: { Chave }, s: number, campo: string): any
	local i = 1
	while i < #L - 1 and s > L[i + 1].t do i += 1 end
	local function val(j: number): any return (L[j] :: any)[campo] end
	local function vel(j: number): any
		if j == 1 or j == #L then return val(j) * 0 end
		return (val(j + 1) - val(j - 1)) * (1 / (L[j + 1].t - L[j - 1].t))
	end
	local h = L[i + 1].t - L[i].t
	local u = math.clamp((s - L[i].t) / h, 0, 1)
	local u2, u3 = u * u, u * u * u
	return val(i) * (2 * u3 - 3 * u2 + 1) + vel(i) * (h * (u3 - 2 * u2 + u)) + val(i + 1) * (3 * u2 - 2 * u3) + vel(i + 1) * (h * (u3 - u2))
end
local function tronco(giro: number, tomba: number): CFrame -- tomba em volta do quadril
	return CFrame.Angles(0, RAD(giro), 0) * CFrame.new(0, -1, 0) * CFrame.Angles(RAD(tomba), 0, 0) * CFrame.new(0, 1, 0)
end
function MovimentoArma.fimGolpe(tipo: string, combo: number): number
	local L = GOLPES[tipo][combo] or GOLPES[tipo][1]
	return L[#L].t
end
-- golpe `combo` em `s` segundos: braço direito, braço esquerdo e o tronco (nil: não está golpeando)
function MovimentoArma.golpe(tipo: string, combo: number, s: number): (CFrame?, CFrame?, CFrame?)
	local L = GOLPES[tipo][combo] or GOLPES[tipo][1]
	if s < 0 or s > L[#L].t then return nil, nil, nil end
	local pose = (PosesArma :: any)[tipo]
	local p, d, n = curva(L, s, "p"), curva(L, s, "d"), curva(L, s, "n")
	d = d.Unit
	-- a mão só vai até onde o braço alcança (a esquerda, no cabo, conta com o lugar de verdade)
	local ombro = pose.tronco * V(1, 0.5, 0)
	local ate = p - ombro
	p = ombro + ate.Unit * math.clamp(ate.Magnitude, 0.82, PosesArma.ALCANCE)
	local bD = pose.tronco:Inverse() * PosesArma.bracoApontando(p, d, n)
	local bE: CFrame
	if tipo == "machado" then
		bE = PosesArma.bracoEsquerdoPara(pose, p + d * PosesArma.MAO_ESQUERDA_MACHADO)
	else -- a esquerda recolhe para o peito e equilibra o corpo
		local k = suave(s / 0.12) * (1 - suave((s - L[#L].t + 0.14) / 0.14))
		bE = PosesArma.bracoEsquerdoPara(pose, pose.maoEsquerda:Lerp(V(-0.95, 0.05, -1.05), k))
	end
	return bD, bE, tronco(curva(L, s, "giro"), curva(L, s, "tomba"))
end
-- tronco no arremesso da granada: abre para trás e joga o ombro
local ARREMESSO: { Chave } = {
	chave(0, V(0, 0, 0), V(0, 0, -1), DE_CIMA, 0, 0), chave(0.15, V(0, 0, 0), V(0, 0, -1), DE_CIMA, -4, 1), chave(0.38, V(0, 0, 0), V(0, 0, -1), DE_CIMA, -30, 11),
	chave(0.5, V(0, 0, 0), V(0, 0, -1), DE_CIMA, 2, -6), chave(0.64, V(0, 0, 0), V(0, 0, -1), DE_CIMA, 26, -20), chave(1.05, V(0, 0, 0), V(0, 0, -1), DE_CIMA, 0, 0),
}
function MovimentoArma.arremesso(s: number): CFrame?
	if s < 0 or s > 1.05 then return nil end
	return tronco(curva(ARREMESSO, s, "giro"), curva(ARREMESSO, s, "tomba"))
end

-- ===================== recarga da escopeta =====================
local POSE_E = PosesArma.escopeta
local ESC: V3 = Config.ARMA_TAMANHO.escopeta
-- a arma desce, empina um pouco e deita, com a janela de baixo virada para a mão esquerda
MovimentoArma.ESCOPETA_RECARGA = CFrame.new(0.45, -0.1, -0.72) * CFrame.Angles(0.3, 0.12, -0.5)
local NO_CORPO = CFrame.Angles(0, math.pi, 0) * CFrame.new(-EscopetaModelo.PEGA * ESC)
MovimentoArma.JANELA_ESCOPETA = (NO_CORPO * CFrame.new(V(0, -0.6, 3.6) * ESC)).Position -- por onde entra o cartucho (espaço do Corpo)
local CINTO = V(-0.62, -0.72, -0.85)
-- u: 0 = acabou de empurrar um cartucho .. 1 = empurrou o próximo. Devolve a mão esquerda e se ela está com um cartucho
function MovimentoArma.cartucho(arma: CFrame, u: number): (V3, boolean)
	local janela = (arma * CFrame.new(MovimentoArma.JANELA_ESCOPETA + V(0, -0.12, 0))).Position
	local fora = (arma * CFrame.new(MovimentoArma.JANELA_ESCOPETA + V(0, -0.42, 0.12))).Position
	if u < 0.18 then return janela:Lerp(fora, suave(u / 0.18)), false end
	if u < 0.45 then return fora:Lerp(CINTO, suave((u - 0.18) / 0.27)), false end
	if u < 0.55 then return CINTO, u > 0.5 end
	if u < 0.85 then return CINTO:Lerp(fora, suave((u - 0.55) / 0.3)), true end
	return fora:Lerp(janela, suave((u - 0.85) / 0.15)), true
end
function MovimentoArma.quadroEscopeta(recarga: number): CFrame -- 0: na pose .. 1: arma deitada para carregar
	return CFrame.new(POSE_E.maoDireita):Lerp(MovimentoArma.ESCOPETA_RECARGA, suave(recarga))
end

-- ===================== base (pés) =====================
MovimentoArma.BASE_DESCE = 0.05 -- o corpo baixa um pouco, com os joelhos soltos
-- onde ficam as solas: abertas na linha do quadril da pose, pelo menos um pouco de lado
function MovimentoArma.solas(pose: any): (V3, V3) -- direita, esquerda
	local a = math.max(pose.giro, 0.42)
	local x, z = 0.72 * math.cos(a), 0.72 * math.sin(a)
	return V(x, -3, z), V(-x, -3, -z)
end

return MovimentoArma
