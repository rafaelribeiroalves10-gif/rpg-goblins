--!strict
-- Deitar (tecla Z; controle: direcional para baixo): deita de bruços / levanta. Pular (Espaço) também levanta.
-- Deitado: rasteja devagar (o servidor baixa a velocidade), a câmera desce (CameraOmbro), dá para atirar e
-- recarregar (EfeitosArma vira o corpo de lado na recarga) e os zumbis só percebem de mais perto. Marca o
-- atributo "Deitado" na hora aqui (a animação começa sem esperar a rede) e o servidor confirma (Systems/Deitar).
-- Levanta sozinho ao comer, beber, se tratar, vasculhar, sentar, cair ou morrer.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local evDeitar = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Deitar") :: RemoteEvent

local Deitar = {}

local jogador = Players.LocalPlayer
local deitado = false
local noArDesde = 0
local ultimo = 0 -- não troca mais rápido que o servidor aceita

local function impede(char: Model, hum: Humanoid): boolean
	return hum.Health <= 0 or hum.Sit or char:GetAttribute("Comendo") ~= nil or char:GetAttribute("Bebendo") ~= nil
		or char:GetAttribute("Curando") ~= nil or char:GetAttribute("Vasculhando") ~= nil or char:GetAttribute("Rolando") ~= nil
		or hum:GetState() == Enum.HumanoidStateType.Swimming
end

-- o tronco e a cabeça deitados não podem bater no chão (senão a física empurra o boneco)
local function colisao(char: Model, liga: boolean)
	for _, nome in { "UpperTorso", "LowerTorso", "Head" } do
		local p = char:FindFirstChild(nome)
		if p and p:IsA("BasePart") then p.CanCollide = liga end
	end
end

local mudar: (boolean) -> ()
function mudar(quer: boolean)
	local char = jogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then return end
	if os.clock() - ultimo < 0.3 then return end
	ultimo = os.clock()
	if quer then
		if deitado or impede(char, hum) or hum.FloorMaterial == Enum.Material.Air then return end
		deitado = true
		local meu = workspace:GetServerTimeNow()
		char:SetAttribute("Deitado", meu)
		-- o servidor confirma trocando pelo valor dele; se em 1 s continuar o nosso, ele recusou: levanta aqui também
		task.delay(1, function()
			if deitado and char.Parent and char:GetAttribute("Deitado") == meu then mudar(false) end
		end)
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		colisao(char, false)
	else
		if not deitado then return end
		deitado = false
		char:SetAttribute("Deitado", nil)
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		colisao(char, true)
	end
	evDeitar:FireServer(quer)
end

function Deitar.alternar() mudar(not deitado) end -- tecla e botão do celular

function Deitar.start()
	ContextActionService:BindAction("Deitar", function(_, estado)
		if estado == Enum.UserInputState.Begin then Deitar.alternar() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.Z, Enum.KeyCode.DPadDown)
	UserInputService.JumpRequest:Connect(function()
		if deitado then mudar(false) end
	end)
	jogador.CharacterAdded:Connect(function()
		deitado = false
	end)
	RunService.Heartbeat:Connect(function()
		if not deitado then return end
		local char = jogador.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum then
			deitado = false
			return
		end
		-- o servidor tirou (sentou, começou a comer...) ou algo impede: levanta
		local agora = os.clock()
		if hum.FloorMaterial == Enum.Material.Air then
			if noArDesde == 0 then noArDesde = agora end
		else
			noArDesde = 0
		end
		local caiu = noArDesde > 0 and agora - noArDesde > 0.6
		if impede(char, hum) or caiu or (char:GetAttribute("Deitado") == nil) then
			mudar(false)
		end
	end)
end

-- o personagem local está deitado?
function Deitar.estaDeitado(): boolean
	return deitado
end

return Deitar
