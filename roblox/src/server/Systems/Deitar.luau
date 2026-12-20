--!strict
-- Deitar (tecla Z no cliente): marca o atributo "Deitado" (hora do servidor) no personagem; os clientes animam
-- (AnimCorpo/EfeitosArma), a velocidade cai para DEITADO_VEL (Sobrevivencia) e os zumbis só percebem de mais perto.
-- Levanta sozinho se sentar, morrer ou começar a comer/beber/se tratar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rede = require(script.Parent.Rede)

local Deitar = {}

local function impede(char: Model, hum: Humanoid): boolean
	return hum.Health <= 0 or hum.Sit or char:GetAttribute("Comendo") ~= nil or char:GetAttribute("Bebendo") ~= nil
		or char:GetAttribute("Curando") ~= nil or char:GetAttribute("Rolando") ~= nil
end

local function deitar(j: Player, quer: any)
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then return end
	if quer == true then
		if impede(char, hum) or char:GetAttribute("Deitado") then return end
		char:SetAttribute("Deitado", workspace:GetServerTimeNow())
	else
		char:SetAttribute("Deitado", nil)
	end
end

function Deitar.init()
	Rede.on("Deitar", 0.25, deitar, true) -- estado: o último pedido vale
end

function Deitar.start()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		for _, j in Players:GetPlayers() do
			local char = j.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hum and char:GetAttribute("Deitado") and impede(char, hum) then char:SetAttribute("Deitado", nil) end
		end
	end)
end

return Deitar
