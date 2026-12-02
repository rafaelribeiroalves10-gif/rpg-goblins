--!strict
-- ÚNICO Script do servidor: carrega os sistemas em duas fases (init de todos, depois start de todos)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
Net.iniciar() -- remotes existem antes de qualquer sistema

local ORDEM = {"PlayerData", "Stats", "Mundo", "Goblins", "Combate"}
local sistemas: {[string]: any} = {}
for _, nome in ORDEM do
	sistemas[nome] = require(script.Systems:WaitForChild(nome))
end
for _, nome in ORDEM do
	local s = sistemas[nome]
	if typeof(s.init) == "function" then s.init() end
end
for _, nome in ORDEM do
	local s = sistemas[nome]
	if typeof(s.start) == "function" then task.spawn(s.start) end
end
print("[Pedravale] servidor pronto")
