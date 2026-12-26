--!strict
-- A animação de encher o galão, só a conta (o servidor usa os tempos; o cliente, em AnimCorpo, aplica no corpo).
-- Tudo no espaço da HumanoidRootPart (frente = -Z). lado = 1: a mão que trabalha é a direita; -1: a esquerda.
--   0 .. POE            agacha e põe o galão no chão
--   POE .. PEGA         levanta e pega o bico
--   PEGA .. ENCAIXA     leva o bico até o gargalo
--   ENCAIXA .. fim(1)   enchendo (Config.GALAO_ENCHE segundos)
--   depois: devolve o bico, fecha a tampa, agacha e levanta com o galão cheio
local Config = require(script.Parent.Config)

local AnimGalao = {}

AnimGalao.POE, AnimGalao.PEGA, AnimGalao.ENCAIXA = 0.9, 1.5, 2.2
AnimGalao.PARA = AnimGalao.ENCAIXA + Config.GALAO_ENCHE
AnimGalao.DEVOLVE = AnimGalao.PARA + 0.65
AnimGalao.FECHA = AnimGalao.DEVOLVE + 0.4
AnimGalao.ERGUE = AnimGalao.FECHA + 0.3
AnimGalao.TEMPO = AnimGalao.ERGUE + 0.8

AnimGalao.ALCA = Vector3.new(-0.155, 1.66, 0) -- no galão (GalaoModelo, em studs)
AnimGalao.GARGALO = Vector3.new(0.47, 1.6, 0)
local PUNHO = Vector3.new(0, 0.02, 0.35) -- no bico (BombaModelo.bico)
local PONTA = Vector3.new(0, -0.08, -1.3)
local BRACO = 1.581 -- do ombro até a ponta da mão (PosesArma.ALCANCE)
local NO_GALAO = -80 -- graus: ponta para baixo, dentro do gargalo

export type Lugar = { lado: number, galao: CFrame, berco: Vector3, giro: Vector3 } -- giro.X, giro.Y: graus do bico no berço (sobe a ponta, roda)
export type Quadro = {
	tronco: CFrame, olha: number, trabalha: Vector3, apoio: Vector3, -- mãos no espaço do TRONCO
	coxaFrente: number, coxaTras: number, -- graus, já desfazendo a inclinação do tronco (a da frente é a do lado do apoio)
	galao: CFrame, cheio: boolean, bico: CFrame?, enchendo: number, -- enchendo: 0..1, só enquanto a gasolina corre
}

local RAD = math.rad
local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function entre(s: number, a: number, b: number): number return suave((s - a) / (b - a)) end
local function mix(a: Vector3, b: Vector3, u: number): Vector3 return a + (b - a) * u end

-- quanto está agachado (0..1) em cada momento
local AGACHA: { { number } } = {
	{ 0.1, 0 }, { 0.75, 1 }, { AnimGalao.POE, 1 }, { AnimGalao.PEGA - 0.1, 0.12 }, { AnimGalao.ENCAIXA, 0.4 }, { AnimGalao.PARA, 0.4 },
	{ AnimGalao.DEVOLVE - 0.05, 0.12 }, { AnimGalao.FECHA - 0.05, 0.9 }, { AnimGalao.ERGUE, 1 }, { AnimGalao.TEMPO - 0.1, 0 },
}
local function agachado(s: number): number
	if s <= AGACHA[1][1] then return 0 end
	for i = 1, #AGACHA - 1 do
		local a, b = AGACHA[i], AGACHA[i + 1]
		if s < b[1] then return a[2] + (b[2] - a[2]) * entre(s, a[1], b[1]) end
	end
	return 0
end

function AnimGalao.quadro(s: number, l: Lugar): Quadro
	local A = AnimGalao
	s = math.clamp(s, 0, A.TEMPO)
	local c = agachado(s)
	local enche = if s >= A.ENCAIXA and s < A.PARA then (s - A.ENCAIXA) / (A.PARA - A.ENCAIXA) else 0
	local treme = if enche > 0 then math.sin(s * 38) * 0.012 else 0
	-- galão: vai pendurado na mão até o lugar, e no fim sobe com ela
	local naMao = Vector3.new(1.45 * l.lado, -1.01, -0.12)
	local noChao = l.galao * A.ALCA
	local u = entre(s, 0.12, A.POE) * (1 - entre(s, A.ERGUE, A.TEMPO - 0.1))
	local alca = mix(naMao, noChao, u) + Vector3.new(0.18 * l.lado, 0.1, 0) * math.sin(u * math.pi)
	local galao = CFrame.new(alca - noChao) * l.galao * CFrame.new(treme, 0, 0)

	-- bico: do berço até o gargalo e de volta
	local bico: CFrame? = nil
	if s >= A.PEGA - 0.08 and s < A.DEVOLVE + 0.05 then
		local k = entre(s, A.PEGA, A.ENCAIXA) * (1 - entre(s, A.PARA, A.DEVOLVE))
		local fim = CFrame.Angles(RAD(NO_GALAO), 0, 0)
		local ate = l.galao * A.GARGALO - Vector3.new(0, 0.3, 0) - fim * PONTA
		local p = mix(l.berco, ate, k) + Vector3.new(0, 0.3, -0.15) * math.sin(k * math.pi)
		bico = CFrame.new(p + Vector3.new(0, treme, 0)) * CFrame.Angles(RAD(l.giro.X + (NO_GALAO - l.giro.X) * k), 0, 0) * CFrame.Angles(0, 0, RAD(l.giro.Y * (1 - k)))
	end

	-- mão que trabalha: alça -> bico -> tampa -> alça
	local tampa = l.galao * A.GARGALO + Vector3.new(0, 0.12, 0)
	local mao = alca
	if s >= A.POE and s < A.PEGA then
		mao = mix(alca, CFrame.new(l.berco) * CFrame.Angles(RAD(l.giro.X), 0, 0) * PUNHO, entre(s, A.POE, A.PEGA - 0.08))
	elseif s >= A.PEGA and s < A.DEVOLVE and bico then
		mao = bico * PUNHO
	elseif s >= A.DEVOLVE and s < A.FECHA then
		mao = mix(CFrame.new(l.berco) * CFrame.Angles(RAD(l.giro.X), 0, 0) * PUNHO, tampa, entre(s, A.DEVOLVE, A.FECHA - 0.1))
	elseif s >= A.FECHA and s < A.ERGUE then
		mao = mix(tampa, alca, entre(s, A.FECHA + 0.05, A.ERGUE))
	end

	-- tronco: agacha e inclina; e, como o braço do R6 não dobra, avança ou recua até a mão cair bem em cima do alvo
	local reto = CFrame.new(0, -c + treme, 0) * CFrame.Angles(-RAD(38 * c), 0, 0)
	local d = mao - reto * Vector3.new(l.lado, 0.5, 0)
	local anda = math.clamp(d.Z + math.sqrt(math.max(0, BRACO * BRACO - d.X * d.X - d.Y * d.Y)), -0.6, 0.6) * entre(s, 0, 0.35) * (1 - entre(s, A.TEMPO - 0.35, A.TEMPO))
	local tronco = CFrame.new(0, 0, anda) * reto

	-- a outra mão apoia na coxa; pernas: uma na frente e outra atrás, na conta para os pés ficarem no chão
	local v = suave(c * 1.6)
	local apoio = mix(Vector3.new(-1.5 * l.lado, -1, 0), Vector3.new(-0.85 * l.lado, -0.95, -0.72), v)
	local abre = math.deg(math.acos(math.clamp((3 + (tronco * Vector3.new(0, -1, 0)).Y) / 2, 0, 1)))
	return {
		tronco = tronco, olha = 8 + 22 * u - (if bico and enche == 0 then 14 else 0),
		trabalha = tronco:Inverse() * mao, apoio = apoio,
		coxaFrente = 38 * c + abre, coxaTras = 38 * c - abre,
		galao = galao, cheio = s >= A.FECHA, bico = bico, enchendo = enche,
	}
end

return AnimGalao
