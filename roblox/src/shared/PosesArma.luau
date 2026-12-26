--!strict
-- Poses de arma com o braço "inteiro" (o cotovelo quem dobra é o Shared/Corpo), calculadas uma vez e aplicadas pelos clientes a cada quadro.
-- Tudo no espaço da HumanoidRootPart (frente = -Z), que no R6 fica no centro do tronco.
--   Escopeta: tronco virado 45° (postura de tiro de lado), mão direita no cabo e esquerda na bomba.
--   Pistola: de frente, os dois braços esticados convergindo na arma (mão esquerda apoiando a direita).
local PosesArma = {}

local PIVO_DIREITO, PIVO_ESQUERDO = Vector3.new(-0.5, 0.5, 0), Vector3.new(0.5, 0.5, 0) -- C1 dos ombros do R6
local MAO_LOCAL = Vector3.new(0, -1, 0) -- ponta do braço (onde fica o RightGrip)
PosesArma.ALCANCE = (MAO_LOCAL - PIVO_DIREITO).Magnitude -- ~1,58 stud do ombro até a mão

-- CFrame do braço inteiro com a ponta em `mao` (longe demais: o mais perto possível), com a "frente" do braço para cima.
-- Mais perto que o braço esticado, a ponta fica certa e o ombro sobra para trás: é o cotovelo que dobra (Shared/Corpo).
function PosesArma.braco(ombro: Vector3, mao: Vector3, pivoLocal: Vector3): CFrame
	local a = (MAO_LOCAL - pivoLocal).Unit
	local b = Vector3.new(0, 0, -1)
	local A = (mao - ombro).Unit
	local B = (Vector3.yAxis - A * Vector3.yAxis:Dot(A)).Unit
	local R = CFrame.fromMatrix(Vector3.zero, A, B, A:Cross(B)) * CFrame.fromMatrix(Vector3.zero, a, b, a:Cross(b)):Inverse()
	local sobra = math.max(0, PosesArma.ALCANCE - (mao - ombro).Magnitude)
	return CFrame.new(ombro - A * sobra) * R * CFrame.new(-pivoLocal)
end

-- braço com a mão em `mao` e a ferramenta apontada para `dir` (é o punho que gira): `n` é o eixo do corte, o fio vai para dir x n
function PosesArma.bracoApontando(mao: Vector3, dir: Vector3, n: Vector3): CFrame
	local f = n:Cross(dir)
	f = if f.Magnitude > 0.05 then f.Unit else Vector3.yAxis
	return CFrame.fromMatrix(mao - dir, dir:Cross(f), -dir, -f)
end

export type Pose = {
	giro: number,
	tronco: CFrame, -- RootJoint: HumanoidRootPart -> Torso
	bracoDireito: CFrame, -- Right Shoulder: Torso -> Right Arm
	bracoEsquerdo: CFrame, -- Left Shoulder: Torso -> Left Arm
	maoDireita: Vector3,
	maoEsquerda: Vector3,
	direcao: Vector3, -- para onde a ferramenta aponta
	grip: CFrame, -- Tool.Grip que põe o cabo na mão direita apontando reto para a frente
}

local C0_MAO = CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0) -- RightGrip.C0 padrão do R6

function PosesArma.ombroEsquerdo(giro: number): Vector3
	return (CFrame.Angles(0, -giro, 0) * CFrame.new(-1, 0.5, 0)).Position
end

function PosesArma.criar(giro: number, maoD: Vector3, maoE: Vector3): Pose
	local tronco = CFrame.Angles(0, -giro, 0)
	local bracoD = PosesArma.braco((tronco * CFrame.new(1, 0.5, 0)).Position, maoD, PIVO_DIREITO)
	local bracoE = PosesArma.braco((tronco * CFrame.new(-1, 0.5, 0)).Position, maoE, PIVO_ESQUERDO)
	return {
		giro = giro,
		tronco = tronco,
		bracoDireito = tronco:Inverse() * bracoD,
		bracoEsquerdo = tronco:Inverse() * bracoE,
		maoDireita = maoD,
		maoEsquerda = maoE,
		direcao = -Vector3.zAxis,
		grip = CFrame.new(maoD):Inverse() * bracoD * C0_MAO,
	}
end

-- faca e machado: a mão direita em `maoD` com a ferramenta apontada para `dir`, o fio para baixo
function PosesArma.criarApontando(giro: number, maoD: Vector3, dir: Vector3, maoE: Vector3): Pose
	local pose = PosesArma.criar(giro, maoD, maoE)
	pose.direcao = dir.Unit
	pose.bracoDireito = pose.tronco:Inverse() * PosesArma.bracoApontando(maoD, pose.direcao, Vector3.xAxis)
	return pose
end

-- braço esquerdo (Torso -> Left Arm) levando a mão até `alvo` (espaço da HumanoidRootPart); usado na recarga
function PosesArma.bracoEsquerdoPara(pose: Pose, alvo: Vector3): CFrame
	local bracoE = PosesArma.braco(PosesArma.ombroEsquerdo(pose.giro), alvo, PIVO_ESQUERDO)
	return pose.tronco:Inverse() * bracoE
end
-- braço direito (Torso -> Right Arm) levando a mão até `alvo`; usado nos golpes de faca
function PosesArma.bracoDireitoPara(pose: Pose, alvo: Vector3): CFrame
	local ombro = (CFrame.Angles(0, -pose.giro, 0) * CFrame.new(1, 0.5, 0)).Position
	return pose.tronco:Inverse() * PosesArma.braco(ombro, alvo, PIVO_DIREITO)
end
-- onde a ponta do braço direito realmente fica (espaço da HumanoidRootPart)
function PosesArma.pontaDireita(pose: Pose, bracoRel: CFrame): Vector3
	return (pose.tronco * bracoRel * CFrame.new(MAO_LOCAL)).Position
end
-- direção do braço direito (do ombro para a mão): com o Grip padrão, é para onde a ferramenta aponta
function PosesArma.direcaoDireita(pose: Pose, bracoRel: CFrame): Vector3
	return (pose.tronco * bracoRel).UpVector * -1
end
-- onde a ponta do braço esquerdo realmente fica (espaço da HumanoidRootPart)
function PosesArma.pontaEsquerda(pose: Pose, bracoRel: CFrame): Vector3
	return (pose.tronco * bracoRel * CFrame.new(MAO_LOCAL)).Position
end

-- Neck: Torso -> Head, cabeça olhando para a frente na altura normal
function PosesArma.cabeca(pose: Pose, alturaCabeca: number): CFrame
	return pose.tronco:Inverse() * CFrame.new(0, alturaCabeca, 0)
end

-- Transform de uma junta para chegar na posição relativa `rel` (Part1 = Part0 * C0 * Transform * C1^-1)
function PosesArma.transform(junta: Motor6D, rel: CFrame): CFrame
	return junta.C0:Inverse() * rel * junta.C1
end

-- ===================== deitado =====================
-- Corpo deitado de bruços: o tronco gira DEITADO_PITCH para a frente e desce DEITADO_DESCE (a HumanoidRootPart
-- continua em pé; só o desenho deita). `rolo` gira o corpo no próprio eixo (positivo: apoia no ombro direito e
-- levanta o lado esquerdo, como na troca de carregador deitado); o corpo sobe o necessário para não entrar no chão.
PosesArma.DEITADO_PITCH = math.rad(84)
PosesArma.DEITADO_DESCE = 2.35
function PosesArma.troncoDeitado(rolo: number): CFrame
	local a = math.abs(rolo)
	local sobe = 0.5 * math.cos(a) + math.sin(a) - 0.5 -- a quina do ombro desce quando gira
	return CFrame.new(0, -PosesArma.DEITADO_DESCE + sobe, 0) * CFrame.Angles(-PosesArma.DEITADO_PITCH, 0, 0) * CFrame.Angles(0, rolo, 0)
end
-- pescoço deitado: a cabeça levanta (gira no pescoço, não no centro) para olhar para a frente; `lado` inclina
function PosesArma.cabecaDeitado(levanta: number, vira: number, lado: number, alturaCabeca: number): CFrame
	return CFrame.new(0, 1, 0) * CFrame.Angles(levanta, vira, lado) * CFrame.new(0, alturaCabeca - 1, 0)
end
-- Leva uma pose de arma (em pé) para o corpo `tronco` (deitado ou no meio do caminho):
--   o braço direito sai do ombro novo com a MESMA direção de antes (a arma continua apontando para a frente),
--   mais o giro `puxa` em volta do ombro (X: cano para cima, Y: traz a arma para baixo do rosto, Z: deita a arma no
--   próprio eixo, para o carregador ficar à mão); a mão esquerda vai junto com a arma
--   (a recarga continua encaixando no carregador) ou, com `peso`, para `bolso` (espaço da HumanoidRootPart).
-- Devolve os braços Torso -> Arm (direito, esquerdo).
function PosesArma.deitar(pose: Pose, bD: CFrame, bE: CFrame, tronco: CFrame, puxa: Vector3, bolso: Vector3?, peso: number?): (CFrame, CFrame)
	local armaD = pose.tronco * bD -- braço direito em pé, no espaço da raiz
	local eixo = armaD.Rotation:VectorToWorldSpace(MAO_LOCAL).Unit -- para onde o braço (e a arma) aponta
	local extra = CFrame.Angles(puxa.X, puxa.Y, 0) * CFrame.fromAxisAngle(eixo, puxa.Z)
	local ombroD = (tronco * CFrame.new(1, 0.5, 0)).Position
	local ombroAntes = (pose.tronco * CFrame.new(1, 0.5, 0)).Position
	local novoD = CFrame.new(ombroD) * extra * CFrame.new(-ombroAntes) * armaD
	local leva = novoD * armaD:Inverse() -- o que a arma fez (de em pé para deitado)
	local alvo = leva * (pose.tronco * bE * CFrame.new(MAO_LOCAL)).Position
	if bolso and peso and peso > 0 then alvo = alvo:Lerp(bolso, math.clamp(peso, 0, 1)) end
	local ombroE = (tronco * CFrame.new(-1, 0.5, 0)).Position
	local novoE = PosesArma.braco(ombroE, alvo, PIVO_ESQUERDO)
	return tronco:Inverse() * novoD, tronco:Inverse() * novoE
end

PosesArma.GRIP_UMA_MAO = CFrame.identity
-- armas compridas: as mãos ficam por baixo, com o cano rente em cima delas (Shared/PegadaModelo põe os dedos)
PosesArma.escopeta = PosesArma.criar(math.rad(45), Vector3.new(0.26, -0.005, -0.8), Vector3.new(-0.08, 0.065, -2.03))
PosesArma.sniper = PosesArma.escopeta
-- bazuca: tubo em cima do ombro direito, do lado da cabeça
PosesArma.teleguiada = PosesArma.criar(math.rad(52), Vector3.new(1.06, 0.4, -0.76), Vector3.new(0.98, 0.4, -1.36))
PosesArma.bazuca = PosesArma.criar(math.rad(52), Vector3.new(1.06, 0.52, -0.76), Vector3.new(0.98, 0.52, -1.31))
PosesArma.dupla = PosesArma.escopeta -- cano duplo: mão esquerda na telha
PosesArma.pistola = PosesArma.criar(0, Vector3.new(0.05, 0.42, -1.26), Vector3.new(-0.1, 0.25, -1.18))
PosesArma.revolver = PosesArma.pistola -- mesma empunhadura de duas mãos
PosesArma.pistola40 = PosesArma.pistola
PosesArma.sucata = PosesArma.pistola -- pistola caseira: mesma empunhadura
-- faca: postura de luta, a ponta para cima e para a frente e o braço esquerdo em guarda
PosesArma.faca = PosesArma.criarApontando(0.3, Vector3.new(0.5, -0.02, -0.95), Vector3.new(-0.32, 0.42, -1), Vector3.new(-0.42, 0.42, -1.1))
-- machado: em guarda, atravessado na frente do peito com a cabeça para cima; a mão esquerda fica MAO_ESQUERDA_MACHADO studs
-- mais acima no cabo
PosesArma.MAO_ESQUERDA_MACHADO = 0.68
do
	local maoD, dir = Vector3.new(0.62, -0.4, -0.75), Vector3.new(-0.5, 0.72, -0.6).Unit
	PosesArma.machado = PosesArma.criarApontando(0.45, maoD, dir, maoD + dir * PosesArma.MAO_ESQUERDA_MACHADO)
end
-- fuzil: postura de lado como a escopeta, mão esquerda um pouco mais alta (guarda-mão fica acima do cabo)
PosesArma.fuzil = PosesArma.criar(math.rad(45), Vector3.new(0.26, 0.05, -0.8), Vector3.new(-0.1, 0.14, -2.03))
PosesArma.ia2 = PosesArma.fuzil -- mesmo encaixe de mão
-- metralhadora giratória: no quadril direito, corpo bem de lado (65°) para o motor passar na frente do tronco sem
-- atravessar; mão direita no cabo de pistola e a esquerda na empunhadura dianteira (~1 stud à frente)
PosesArma.giratoria = PosesArma.criar(math.rad(65), Vector3.new(1.1, -0.52, -0.3), Vector3.new(1.0, -0.5, -1.35))
-- granada: no punho direito na frente do peito, mão esquerda segurando a argola (a granada continua o braço)
do
	local giro = 0.15
	local ombro = (CFrame.Angles(0, -giro, 0) * CFrame.new(1, 0.5, 0)).Position
	local maoD = ombro + Vector3.new(-0.35, -0.35, -1).Unit * PosesArma.ALCANCE
	PosesArma.granada = PosesArma.criar(giro, maoD, Vector3.new(0.1, 0.25, -1.2))
end

return PosesArma
