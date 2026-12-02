--!strict
-- ÚNICO LocalScript: carrega os controladores em duas fases
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Shared.Net)
Net.iniciar()

local ORDEM = {"HUD", "Efeitos", "Controles"}
local c: {[string]: any} = {}
for _, nome in ORDEM do c[nome] = require(script.Controllers:WaitForChild(nome)) end
for _, nome in ORDEM do if typeof(c[nome].init) == "function" then c[nome].init() end end
for _, nome in ORDEM do if typeof(c[nome].start) == "function" then task.spawn(c[nome].start) end end
