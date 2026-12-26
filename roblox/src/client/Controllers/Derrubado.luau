--!strict
-- Golpe forte de zumbi (remote "Derrubar"): empurra o personagem daqui (a física dele é deste cliente) e, se `tempo` > 0,
-- ele cai de verdade e levanta sozinho. Dano e quem acertou são decididos no servidor (Systems/Zumbis).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local evDerrubar = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Derrubar") :: RemoteEvent

local Derrubado = {}

local vez = 0

local function tremer(forca: number)
	local t0 = os.clock()
	local nome = "TremeGolpe"
	pcall(RunService.UnbindFromRenderStep, RunService, nome)
	RunService:BindToRenderStep(nome, Enum.RenderPriority.Camera.Value + 1, function()
		local k = 1 - (os.clock() - t0) / 0.35
		if k <= 0 then
			RunService:UnbindFromRenderStep(nome)
			return
		end
		local f = forca * k
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
	end)
end

function Derrubado.start()
	evDerrubar.OnClientEvent:Connect(function(vel: Vector3, tempo: number)
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not raiz or not raiz:IsA("BasePart") or hum.Health <= 0 or hum.Sit then return end
		tremer(if tempo > 0 then 0.06 else 0.035)
		raiz.AssemblyLinearVelocity = vel
		if tempo <= 0 then return end
		vez += 1
		local minha = vez
		hum.PlatformStand = true
		raiz:ApplyAngularImpulse(raiz.CFrame.RightVector * raiz.AssemblyMass * 6)
		task.wait(tempo)
		if vez == minha and hum.Parent then hum.PlatformStand = false end
	end)
end

return Derrubado
