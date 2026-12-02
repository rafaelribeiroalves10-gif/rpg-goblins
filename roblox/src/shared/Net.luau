--!strict
-- Remotes do jogo: uma lista só. O servidor cria; o cliente espera a pasta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

export type Nome = "Atacar" | "Esquivar" | "Estado" | "Numero" | "Aviso"
local NOMES: {Nome} = {"Atacar", "Esquivar", "Estado", "Numero", "Aviso"}

local Net = {}
local pasta: Folder

function Net.iniciar()
	if RunService:IsServer() then
		local f = ReplicatedStorage:FindFirstChild("Remotes")
		if not f then
			f = Instance.new("Folder")
			f.Name = "Remotes"
			f.Parent = ReplicatedStorage
		end
		for _, n in NOMES do
			if not f:FindFirstChild(n) then
				local r = Instance.new("RemoteEvent")
				r.Name = n
				r.Parent = f
			end
		end
		pasta = f :: Folder
	else
		pasta = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
end

function Net.evento(nome: Nome): RemoteEvent
	if not pasta then Net.iniciar() end
	return pasta:WaitForChild(nome) :: RemoteEvent
end

return Net
