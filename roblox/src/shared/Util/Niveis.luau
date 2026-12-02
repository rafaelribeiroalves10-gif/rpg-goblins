--!strict
-- Fórmulas puras (servidor decide; cliente só mostra)
local Config = require(script.Parent.Parent.Config)

local Niveis = {}

function Niveis.vidaHeroi(nivel: number): number
	return Config.Heroi.vidaBase + (nivel - 1) * Config.Heroi.vidaPorNivel
end

function Niveis.danoHeroi(nivel: number): number
	return Config.Heroi.danoBase + (nivel - 1) * Config.Heroi.danoPorNivel
end

-- multiplicador do inimigo pelo nível (dano ×1,5 e vida ×1,3 de base, +12% por nível)
function Niveis.multInimigo(nivel: number): (number, number)
	local k = 1 + Config.porNivel * (nivel - 1)
	return 1.3 * k, 1.5 * k
end

-- XP: base do tipo + bônus se o inimigo for mais forte que o herói
function Niveis.xpDe(base: number, nivelInimigo: number, nivelHeroi: number): number
	local dif = math.max(-3, nivelInimigo - nivelHeroi)
	return math.max(1, math.floor(base * (1 + 0.15 * (nivelInimigo - 1)) * (1 + 0.2 * dif)))
end

return Niveis
