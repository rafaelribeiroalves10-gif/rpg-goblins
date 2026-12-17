--!strict
-- Pose de duas mãos para a escopeta no R6 (braços sem cotovelo).
-- Truque: o tronco vira 45° para a direita (postura de tiro de lado), assim o ombro esquerdo vem para a frente
-- e as duas mãos alcançam a arma com o braço reto: direita no cabo, esquerda na bomba. A cabeça continua olhando para a frente.
-- Tudo no espaço da HumanoidRootPart (frente = -Z), que no R6 fica no centro do tronco.
local PoseEscopeta = {}

PoseEscopeta.GIRO_TRONCO = math.rad(45)
PoseEscopeta.MAO_DIREITA = Vector3.new(0.26, 0.34, -0.8) -- cabo da arma
PoseEscopeta.DISTANCIA_BOMBA = 1.15 -- mão esquerda, à frente da direita ao longo do cano

-- posição da mão em relação ao pivô do ombro, no espaço do braço (pivô do R6: C1 dos ombros)
local PIVO_DIREITO, PIVO_ESQUERDO = Vector3.new(-0.5, 0.5, 0), Vector3.new(0.5, 0.5, 0)
local MAO_LOCAL = Vector3.new(0, -1, 0)

-- CFrame do centro do braço para que a ponta (mão) caia exatamente em `mao`, com a "frente" do braço para cima
local function braco(ombro: Vector3, mao: Vector3, pivoLocal: Vector3): CFrame
	local a = (MAO_LOCAL - pivoLocal).Unit
	local b = Vector3.new(0, 0, -1)
	local A = (mao - ombro).Unit
	local B = (Vector3.yAxis - A * Vector3.yAxis:Dot(A)).Unit
	local R = CFrame.fromMatrix(Vector3.zero, A, B, A:Cross(B)) * CFrame.fromMatrix(Vector3.zero, a, b, a:Cross(b)):Inverse()
	return CFrame.new(ombro) * R * CFrame.new(-pivoLocal)
end

local tronco = CFrame.Angles(0, -PoseEscopeta.GIRO_TRONCO, 0) -- tronco em relação à HumanoidRootPart
local maoD = PoseEscopeta.MAO_DIREITA
local maoE = maoD + Vector3.new(0, 0, -PoseEscopeta.DISTANCIA_BOMBA)
local bracoD = braco((tronco * CFrame.new(1, 0.5, 0)).Position, maoD, PIVO_DIREITO)
local bracoE = braco((tronco * CFrame.new(-1, 0.5, 0)).Position, maoE, PIVO_ESQUERDO)

-- posições relativas (Part0 -> Part1) que cada junta deve ter
PoseEscopeta.TRONCO = tronco -- RootJoint: HumanoidRootPart -> Torso
PoseEscopeta.BRACO_DIREITO = tronco:Inverse() * bracoD -- Right Shoulder: Torso -> Right Arm
PoseEscopeta.BRACO_ESQUERDO = tronco:Inverse() * bracoE -- Left Shoulder: Torso -> Left Arm
-- Neck: Torso -> Head (cabeça de volta para a frente, na mesma altura)
function PoseEscopeta.cabeca(alturaCabeca: number): CFrame
	return tronco:Inverse() * CFrame.new(0, alturaCabeca, 0)
end

-- Tool.Grip que põe o cabo da arma na mão direita apontando reto para a frente
local C0_MAO = CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0) -- RightGrip.C0 padrão do R6
PoseEscopeta.GRIP = CFrame.new(maoD):Inverse() * bracoD * C0_MAO
PoseEscopeta.GRIP_UMA_MAO = CFrame.identity

-- Transform de uma junta para chegar na posição relativa `rel` (Part1 = Part0 * C0 * Transform * C1^-1)
function PoseEscopeta.transform(junta: Motor6D, rel: CFrame): CFrame
	return junta.C0:Inverse() * rel * junta.C1
end

return PoseEscopeta
