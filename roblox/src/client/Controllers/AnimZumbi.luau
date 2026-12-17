--!strict
-- Anima todos os zumbis em blocos: braços esticados para a frente balançando, pernas arrastando conforme a velocidade,
-- cabeça torta, tronco curvado e o golpe (braços sobem e descem) quando o servidor marca "Ataque".
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local AnimZumbi = {}

type Estado = { fase: number, semente: number, lado: number }
local estados: { [Instance]: Estado } = {}

local function motor(pai: Instance?, nome: string): Motor6D?
	local m = pai and pai:FindFirstChild(nome)
	return if m and m:IsA("Motor6D") then m else nil
end

-- gira a parte em torno do próprio centro (R no espaço da Part1)
local function noCentro(j: Motor6D, R: CFrame): CFrame
	return j.C1:Inverse() * R * j.C1
end

function AnimZumbi.start()
	CollectionService:GetInstanceRemovedSignal("Zumbi"):Connect(function(m)
		estados[m] = nil
	end)
	RunService.PreSimulation:Connect(function(dt: number)
		local agoraServidor = workspace:GetServerTimeNow()
		local t = os.clock()
		for _, m in CollectionService:GetTagged("Zumbi") do
			if not m:IsA("Model") then continue end
			local hum = m:FindFirstChildOfClass("Humanoid")
			local raiz = m:FindFirstChild("HumanoidRootPart")
			local torso = m:FindFirstChild("Torso")
			if not hum or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") or not torso then continue end
			local e = estados[m]
			if not e then
				e = { fase = math.random() * 6, semente = math.random() * 10, lado = if math.random() < 0.5 then -1 else 1 }
				estados[m] = e
			end
			local escala = raiz.Size.Y / 2
			local v = Vector3.new(raiz.AssemblyLinearVelocity.X, 0, raiz.AssemblyLinearVelocity.Z).Magnitude / escala
			e.fase += dt * v * 0.55
			local passo = math.min(1, v / 6)
			local perna = math.sin(e.fase) * 0.55 * passo
			local s = t + e.semente

			-- golpe: 0 -> 1 -> 0 em 0,45 s
			local dA = agoraServidor - ((m:GetAttribute("Ataque") :: number?) or -99)
			local golpe = if dA >= 0 and dA < 0.45 then math.sin(dA / 0.45 * math.pi) else 0

			local braco = 1.45 + math.sin(s * 2.1) * 0.07 + golpe * 0.75
			local oD, oE = motor(torso, "Right Shoulder"), motor(torso, "Left Shoulder")
			local qD, qE = motor(torso, "Right Hip"), motor(torso, "Left Hip")
			local pescoco, cintura = motor(torso, "Neck"), motor(raiz, "RootJoint")
			if oD then oD.Transform = CFrame.Angles(0, 0, braco + math.sin(e.fase) * 0.12 * passo) end
			if oE then oE.Transform = CFrame.Angles(0, 0, -(braco - 0.15) + math.sin(e.fase) * 0.12 * passo) end
			if qD then qD.Transform = CFrame.Angles(0, 0, -perna) end
			if qE then qE.Transform = CFrame.Angles(0, 0, -perna) end
			if pescoco then
				pescoco.Transform = noCentro(pescoco, CFrame.Angles(-0.18 + math.sin(s * 1.3) * 0.06 - golpe * 0.2, math.sin(s * 0.7) * 0.15, 0.22 * e.lado))
			end
			if cintura then
				cintura.Transform = noCentro(cintura, CFrame.Angles(-0.12 - golpe * 0.15, 0, math.sin(e.fase) * 0.06 * passo))
			end
		end
	end)
end

return AnimZumbi
