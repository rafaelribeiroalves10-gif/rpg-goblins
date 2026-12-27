--!strict
-- Rolamento (esquiva): tecla C (controle: botão Y). Rola para onde está andando (parado: para onde a câmera olha),
-- ROLAR_DIST studs em ROLAR_MOVE s (rápido no começo, freando), batendo na parede se tiver. O servidor valida
-- (Systems/Rolamento: fôlego, recarga) e marca "Rolando"; aqui marcamos também na hora, para a animação
-- (AnimCorpo) começar sem esperar a rede. Tranco leve na câmera quando os pés tocam o chão.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local evRolar = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Rolar") :: RemoteEvent

local Rolamento = {}

local jogador = Players.LocalPlayer
local proximo = 0
local rolando = false

local function podeRolar(char: Model, hum: Humanoid): boolean
	if rolando or os.clock() < proximo or hum.Health <= 0 or hum.Sit then return false end
	if hum.FloorMaterial == Enum.Material.Air then return false end -- no ar não rola
	if char:GetAttribute("Deitado") or char:GetAttribute("Comendo") or char:GetAttribute("Bebendo") or char:GetAttribute("Curando") or char:GetAttribute("Vasculhando") then return false end
	if char:GetAttribute("Cansado") or (char:GetAttribute("Folego") :: number? or 100) < Config.ROLAR_FOLEGO then return false end
	return true
end

local function tranco()
	local t0 = os.clock()
	local nome = "TrancoRolamento"
	RunService:BindToRenderStep(nome, Enum.RenderPriority.Camera.Value + 1, function()
		local e = os.clock() - t0
		if e > 0.12 then
			RunService:UnbindFromRenderStep(nome)
			return
		end
		local f = (1 - e / 0.12) * 0.012
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
	end)
end

local function rolar()
	local char = jogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or not raiz or not raiz:IsA("BasePart") or not podeRolar(char, hum) then return end
	-- direção: para onde está andando; parado, para onde a câmera olha
	local dir = hum.MoveDirection * Vector3.new(1, 0, 1)
	if dir.Magnitude < 0.1 then dir = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1) end
	if dir.Magnitude < 0.01 then return end
	dir = dir.Unit
	rolando = true
	proximo = os.clock() + Config.ROLAR_TEMPO + Config.ROLAR_RECARGA
	local quando = workspace:GetServerTimeNow()
	char:SetAttribute("Rolando", quando) -- já anima aqui; o servidor confirma com a mesma hora
	evRolar:FireServer(quando)
	local autoAntes = hum.AutoRotate
	hum.AutoRotate = false
	raiz.CFrame = CFrame.lookAt(raiz.Position, raiz.Position + dir)
	local v0 = 2 * Config.ROLAR_DIST / Config.ROLAR_MOVE -- velocidade inicial (cai linear até 0: anda ROLAR_DIST)
	local t0 = os.clock()
	local tocou = false
	local con: RBXScriptConnection
	con = RunService.Heartbeat:Connect(function()
		local s = os.clock() - t0
		if s >= Config.ROLAR_TEMPO or hum.Health <= 0 or not raiz.Parent then
			con:Disconnect()
			hum.AutoRotate = autoAntes
			rolando = false
			return
		end
		if s < Config.ROLAR_MOVE then
			local v = v0 * (1 - s / Config.ROLAR_MOVE)
			local atual = raiz.AssemblyLinearVelocity
			raiz.AssemblyLinearVelocity = Vector3.new(dir.X * v, math.min(atual.Y, 2), dir.Z * v)
			raiz.CFrame = CFrame.lookAt(raiz.Position, raiz.Position + dir)
		end
		if not tocou and s > 0.54 then
			tocou = true
			tranco()
		end
	end)
end

Rolamento.rolar = rolar -- botão do celular

function Rolamento.start()
	ContextActionService:BindAction("Rolar", function(_, estado)
		if estado == Enum.UserInputState.Begin then rolar() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.C, Enum.KeyCode.ButtonY)
end

-- está no meio de um rolamento (até `ate` segundos dele)? (câmera do ombro e arma consultam)
function Rolamento.rolando(char: Model, ate: number?): boolean
	local t0 = char:GetAttribute("Rolando") :: number?
	if not t0 then return false end
	return workspace:GetServerTimeNow() - t0 < (ate or Config.ROLAR_TEMPO)
end

return Rolamento
