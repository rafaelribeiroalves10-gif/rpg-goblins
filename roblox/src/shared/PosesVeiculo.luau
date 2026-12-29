--!strict
-- Pose de quem dirige: as mãos no volante (ou no guidão), o corpo se inclina só o que falta para alcançar e a cabeça
-- continua olhando para a frente. Tudo no espaço da HumanoidRootPart (frente = -Z). Quem usa: AnimCorpo.
local Config = require(script.Parent.Config)
local PosesArma = require(script.Parent.PosesArma)

local PosesVeiculo = {}

export type Pose = { tronco: CFrame, cabeca: CFrame, bracoD: CFrame, bracoE: CFrame }

local PIVO_D, PIVO_E = Vector3.new(-0.5, 0.5, 0), Vector3.new(0.5, 0.5, 0)
local FOLGA = 0.12 -- cotovelo um pouco dobrado
local MAX = math.rad(50) -- o mais que o corpo se inclina

PosesVeiculo.VIRA_VOLANTE = math.rad(65) -- quanto o volante gira com a direção toda virada
PosesVeiculo.VIRA_GUIDAO = 0.45
PosesVeiculo.MOTO_DESCE = 0.5

-- `minimo`: inclinação de quem está à vontade (moto: um pouco para a frente); `desce`: na moto a coxa abraça o banco em vez
-- de ficar em cima dele, então o corpo senta mais baixo
function PosesVeiculo.dirigir(maoD: Vector3, maoE: Vector3, minimo: number, desce: number): Pose
	-- guidão virado: um punho vai para a frente e o outro volta; os ombros acompanham em parte
	local d = maoD - maoE
	local vira = 0.6 * math.atan2(-d.Z, math.max(d.X, 0.1))
	local tronco = CFrame.identity
	for k = 0, 20 do
		local a = minimo + (MAX - minimo) * k / 20
		tronco = CFrame.new(0, -1 - desce, 0) * CFrame.Angles(-a, 0, 0) * CFrame.Angles(0, vira, 0) * CFrame.new(0, 1, 0) -- dobra no quadril
		local longe = math.max((tronco * Vector3.new(1, 0.5, 0) - maoD).Magnitude, (tronco * Vector3.new(-1, 0.5, 0) - maoE).Magnitude)
		if longe <= PosesArma.ALCANCE - FOLGA then break end
	end
	local pescoco = CFrame.new(0, 1 + Config.CABECA_STUDS / 2, 0)
	return {
		tronco = tronco,
		cabeca = pescoco * (tronco.Rotation:Inverse():Lerp(CFrame.identity, 0.2)),
		bracoD = tronco:Inverse() * PosesArma.braco(tronco * Vector3.new(1, 0.5, 0), maoD, PIVO_D),
		bracoE = tronco:Inverse() * PosesArma.braco(tronco * Vector3.new(-1, 0.5, 0), maoE, PIVO_E),
	}
end

return PosesVeiculo
