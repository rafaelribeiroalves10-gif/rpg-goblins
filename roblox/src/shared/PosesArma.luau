--!strict
-- Poses de arma para o R6 (braços sem cotovelo), calculadas uma vez e aplicadas pelos clientes a cada quadro.
-- Tudo no espaço da HumanoidRootPart (frente = -Z), que no R6 fica no centro do tronco.
--   Escopeta: tronco virado 45° (postura de tiro de lado), mão direita no cabo e esquerda na bomba.
--   Pistola: de frente, os dois braços esticados convergindo na arma (mão esquerda apoiando a direita).
local PosesArma = {}

local PIVO_DIREITO, PIVO_ESQUERDO = Vector3.new(-0.5, 0.5, 0), Vector3.new(0.5, 0.5, 0) -- C1 dos ombros do R6
local MAO_LOCAL = Vector3.new(0, -1, 0) -- ponta do braço (onde fica o RightGrip)
PosesArma.ALCANCE = (MAO_LOCAL - PIVO_DIREITO).Magnitude -- ~1,58 stud do ombro até a mão

-- CFrame do centro do braço para que a ponta caia em `mao` (ou o mais perto possível), com a "frente" do braço para cima
function PosesArma.braco(ombro: Vector3, mao: Vector3, pivoLocal: Vector3): CFrame
	local a = (MAO_LOCAL - pivoLocal).Unit
	local b = Vector3.new(0, 0, -1)
	local A = (mao - ombro).Unit
	local B = (Vector3.yAxis - A * Vector3.yAxis:Dot(A)).Unit
	local R = CFrame.fromMatrix(Vector3.zero, A, B, A:Cross(B)) * CFrame.fromMatrix(Vector3.zero, a, b, a:Cross(b)):Inverse()
	return CFrame.new(ombro) * R * CFrame.new(-pivoLocal)
end

export type Pose = {
	giro: number,
	tronco: CFrame, -- RootJoint: HumanoidRootPart -> Torso
	bracoDireito: CFrame, -- Right Shoulder: Torso -> Right Arm
	bracoEsquerdo: CFrame, -- Left Shoulder: Torso -> Left Arm
	maoDireita: Vector3,
	maoEsquerda: Vector3,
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
		grip = CFrame.new(maoD):Inverse() * bracoD * C0_MAO,
	}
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

PosesArma.GRIP_UMA_MAO = CFrame.identity
PosesArma.escopeta = PosesArma.criar(math.rad(45), Vector3.new(0.26, 0.34, -0.8), Vector3.new(0.26, 0.34, -1.95))
PosesArma.pistola = PosesArma.criar(0, Vector3.new(0.05, 0.42, -1.26), Vector3.new(-0.1, 0.25, -1.18))
PosesArma.revolver = PosesArma.pistola -- mesma empunhadura de duas mãos
PosesArma.pistola40 = PosesArma.pistola
-- faca: postura de luta, faca baixa à frente e braço esquerdo em guarda
PosesArma.faca = PosesArma.criar(0.2, Vector3.new(0.27, -0.08, -1.09), Vector3.new(-0.4, 0.5, -1.2))
-- machado: duas mãos no cabo; a ferramenta continua o braço direito e a mão esquerda fica MAO_ESQUERDA_MACHADO
-- studs mais acima no cabo
PosesArma.MAO_ESQUERDA_MACHADO = 0.4
do
	local giro = 0.45
	local ombro = (CFrame.Angles(0, -giro, 0) * CFrame.new(1, 0.5, 0)).Position
	local dir = Vector3.new(-0.45, -0.3, -1).Unit
	local maoD = ombro + dir * PosesArma.ALCANCE
	PosesArma.machado = PosesArma.criar(giro, maoD, maoD + dir * PosesArma.MAO_ESQUERDA_MACHADO)
end
-- fuzil: postura de lado como a escopeta, mão esquerda um pouco mais alta (guarda-mão fica acima do cabo)
PosesArma.fuzil = PosesArma.criar(math.rad(45), Vector3.new(0.26, 0.34, -0.8), Vector3.new(0.26, 0.6, -1.9))
PosesArma.ia2 = PosesArma.fuzil -- mesmo encaixe de mão
-- granada: no punho direito na frente do peito, mão esquerda segurando a argola (a granada continua o braço)
do
	local giro = 0.15
	local ombro = (CFrame.Angles(0, -giro, 0) * CFrame.new(1, 0.5, 0)).Position
	local maoD = ombro + Vector3.new(-0.35, -0.35, -1).Unit * PosesArma.ALCANCE
	PosesArma.granada = PosesArma.criar(giro, maoD, Vector3.new(0.1, 0.25, -1.2))
end

return PosesArma
