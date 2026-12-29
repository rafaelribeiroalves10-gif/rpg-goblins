--!strict
-- Gira as rodas e vira o guidão de TODAS as motos, e as 4 rodas e o volante das viaturas, com as da frente virando
-- (o caminhão tem mais um eixo atrás, T2E/T2D)
-- (efeito só visual, roda em cada cliente).
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local MotoModelo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MotoModelo") :: ModuleScript) :: any
local ViaturaModelo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ViaturaModelo") :: ModuleScript) :: any

local PosesVeiculo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PosesVeiculo") :: ModuleScript) :: any

local Rodas = {}

type Estado = { giro: number, ester: number }
local estados: { [Instance]: Estado } = {}

local function junta(m: Instance, parte: string, nome: string): Motor6D?
	local p = m:FindFirstChild(parte)
	local j = p and p:FindFirstChild(nome)
	return if j and j:IsA("Motor6D") then j else nil
end

function Rodas.start()
	for _, tag in { "Moto", "Viatura" } do
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
			estados[m] = nil
		end)
	end
	local raioV = ViaturaModelo.RAIO_RODA
	local raio = MotoModelo.RAIO_RODA * Config.MOTO_ESCALA
	RunService.PreSimulation:Connect(function(dt: number)
		for _, m in CollectionService:GetTagged("Moto") do
			if not m:IsA("Model") then continue end
			local raiz = m.PrimaryPart
			if not raiz then continue end
			local e = estados[m]
			if not e then
				e = { giro = 0, ester = 0 }
				estados[m] = e
			end
			local v = raiz.AssemblyLinearVelocity:Dot(raiz.CFrame.LookVector)
			e.giro = (e.giro + v * dt / raio) % (math.pi * 2)
			local banco = m:FindFirstChild("Banco")
			local alvo = if banco and banco:IsA("VehicleSeat") and banco.Occupant then banco.SteerFloat else 0
			e.ester += (alvo - e.ester) * math.min(1, dt * 6)
			local jF, jT, jG = junta(m, "RodaF", "JRodaF"), junta(m, "RodaT", "JRodaT"), junta(m, "Garfo", "JGarfo")
			if jF then jF.Transform = CFrame.Angles(e.giro, 0, 0) end
			if jT then jT.Transform = CFrame.Angles(e.giro, 0, 0) end
			if jG then jG.Transform = CFrame.Angles(0, -e.ester * PosesVeiculo.VIRA_GUIDAO, 0) end
		end
		for _, m in CollectionService:GetTagged("Viatura") do
			if not m:IsA("Model") then continue end
			local raiz = m.PrimaryPart
			if not raiz then continue end
			local e = estados[m]
			if not e then
				e = { giro = 0, ester = 0 }
				estados[m] = e
			end
			local v = raiz.AssemblyLinearVelocity:Dot(raiz.CFrame.LookVector)
			e.giro = (e.giro + v * dt / (m:GetAttribute("RaioRoda") :: number? or raioV)) % (math.pi * 2)
			local banco = m:FindFirstChild("Banco")
			local alvo = if banco and banco:IsA("VehicleSeat") and banco.Occupant then banco.SteerFloat else 0
			e.ester += (alvo - e.ester) * math.min(1, dt * 5)
			local jV = junta(m, "Volante", "JVolante")
			if jV then jV.Transform = CFrame.Angles(0, 0, e.ester * PosesVeiculo.VIRA_VOLANTE) end
			for _, nome in { "FE", "FD", "TE", "TD", "T2E", "T2D" } do
				local j = junta(m, "Roda" .. nome, "J" .. nome)
				if j then
					local frente = nome == "FE" or nome == "FD"
					j.Transform = (if frente then CFrame.Angles(0, -e.ester * 0.5, 0) else CFrame.identity) * CFrame.Angles(e.giro, 0, 0)
				end
			end
		end
	end)
end

return Rodas
