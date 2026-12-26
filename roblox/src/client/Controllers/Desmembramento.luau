--!strict
-- Efeitos do desmembramento (Systems/Desmembramento avisa pelo remote "Desmembrou"): jato de sangue no corte, som
-- de carne e o toco sangrando por DURA_TOCO s (pinga do lugar da junta, que acompanha o corpo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Corpo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Corpo") :: ModuleScript) :: any
local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Desmembramento = {}

local DURA_TOCO = 2.5
-- onde cada membro prende no tronco inteiro (o toco fica ali)
local JUNTA: { [string]: Vector3 } = {
	Head = Vector3.new(0, 1, 0), ["Left Arm"] = Vector3.new(-1, 0.5, 0), ["Right Arm"] = Vector3.new(1, 0.5, 0),
	["Left Leg"] = Vector3.new(-0.5, -1, 0), ["Right Leg"] = Vector3.new(0.5, -1, 0),
}

local function posToco(char: Model, nome: string): Vector3?
	local onde = JUNTA[nome] or Vector3.zero
	local torso, q = Corpo.ancora(char, "Torso", onde.Y)
	return if torso then torso.CFrame * q * onde else nil
end

local function aoDesmembrar(char: any, nome: any, pos: any, dir: any)
	if typeof(pos) ~= "Vector3" then return end
	local d = if typeof(dir) == "Vector3" then dir else Vector3.zero
	if not Particulas.perto(pos, 120) then return end
	Particulas.sangue(pos, d, 14) -- jato no corte
	Audio.tocar("impacto_carne", pos)
	if nome == "Head" then Audio.tocar("impacto_carne", pos) end
	if typeof(char) ~= "Instance" or not char:IsA("Model") or typeof(nome) ~= "string" then return end
	task.spawn(function() -- o toco pinga por um tempo
		local t0 = os.clock()
		while os.clock() - t0 < DURA_TOCO and char.Parent do
			local p = posToco(char, nome)
			if p then Particulas.sangue(p, Vector3.new(0, -0.3, 0), 2) end
			task.wait(0.12 + (os.clock() - t0) * 0.08) -- vai diminuindo
		end
	end)
end

function Desmembramento.start()
	local ev = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Desmembrou") :: RemoteEvent
	ev.OnClientEvent:Connect(aoDesmembrar)
end

return Desmembramento
