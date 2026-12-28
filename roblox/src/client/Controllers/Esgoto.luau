--!strict
-- Clima do esgoto (só neste cliente): embaixo da rua o som ecoa como num cano e pingos caem do teto de vez em quando.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local RuasModelo = require(ReplicatedStorage.Shared:WaitForChild("RuasModelo") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Esgoto = {}
local FUNDO_RUA, TETO, AGUA = -5, -7, -18.8
local dentro = false
local ecoAntes = SoundService.AmbientReverb
local proximo = 0

local function pingo(cam: Vector3)
	local x, z = cam.X + (math.random() - 0.5) * 24, cam.Z + (math.random() - 0.5) * 24
	local rp = RaycastParams.new()
	local res = workspace:Raycast(Vector3.new(x, TETO - 0.4, z), Vector3.new(0, -16, 0), rp)
	if not res then return end -- fora da galeria
	local fim = math.max(res.Position.Y, AGUA)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.new(0.1, 0.35, 0.1)
	p.Color = Color3.fromRGB(150, 170, 140)
	p.Transparency = 0.3
	p.Position = Vector3.new(x, TETO - 0.4, z)
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = Vector3.new(x, fim + 0.2, z) }):Play()
	task.delay(0.45, function()
		p:Destroy()
		Audio.tocar("passo_agua", Vector3.new(x, fim, z), { vol = 0.25, tom = 1.7 })
	end)
end

function Esgoto.start()
	if Config.MAPA_ESTILO ~= "escola" then return end
	RunService.Heartbeat:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local p = cam.CFrame.Position
		local agora = p.Y < FUNDO_RUA and not RuasModelo.noRio(p, 0)
		if agora ~= dentro then
			dentro = agora
			if dentro then ecoAntes = SoundService.AmbientReverb end
			SoundService.AmbientReverb = if dentro then Enum.ReverbType.SewerPipe else ecoAntes
		end
		if dentro and os.clock() > proximo then
			proximo = os.clock() + 0.25 + math.random() * 0.5
			pingo(p)
		end
	end)
end

return Esgoto
