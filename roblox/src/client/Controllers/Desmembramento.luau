--!strict
-- Efeitos do desmembramento (Systems/Desmembramento avisa pelo remote "Desmembrou"): jato de sangue no corte, som
-- de carne e o toco sangrando por DURA_TOCO s (pinga do lugar da junta, que acompanha o corpo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Desmembramento = {}

local DURA_TOCO = 2.5
-- junta de cada membro no Torso (o toco fica onde ela está)
local JUNTA: { [string]: string } = {
	Head = "Neck", ["Left Arm"] = "Left Shoulder", ["Right Arm"] = "Right Shoulder", ["Left Leg"] = "Left Hip", ["Right Leg"] = "Right Hip",
}

local function posToco(char: Model, nome: string): Vector3?
	local torso = char:FindFirstChild("Torso")
	local j = torso and torso:FindFirstChild(JUNTA[nome] or "")
	if j and j:IsA("Motor6D") and j.Part0 then return (j.Part0.CFrame * j.C0).Position end
	return if torso and torso:IsA("BasePart") then torso.Position else nil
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
