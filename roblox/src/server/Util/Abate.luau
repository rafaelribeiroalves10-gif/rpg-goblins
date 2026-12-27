--!strict
-- Quem derrubou o zumbi: as armas chamam logo depois do dano e só o jogador que matou recebe o aviso (AvisosCombate).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ZumbiModelo = require(ReplicatedStorage.Shared.ZumbiModelo)
local Rede = require(ServerScriptService.Server.Systems.Rede)

local Abate = {}

-- `hum` estava vivo antes do golpe de `j` com `arma` (tipo da arma, ou "metralhadora")
function Abate.ver(j: Player, hum: Humanoid, arma: string)
	local m = hum.Parent
	if hum.Health > 0 or not m or not CollectionService:HasTag(m, "Zumbi") then return end
	local t = ZumbiModelo.TIPOS[m:GetAttribute("Tipo") :: string? or ""]
	Rede.para(j, "Abate", m:GetAttribute("NomeChefe") :: string? or (if t then t.nome else "Zumbi"), arma)
end

return Abate
