--!strict
-- Números do jogo num lugar só (o cliente também lê: as checagens que valem ficam no servidor)
local Config = {}

Config.Heroi = {
	vidaBase = 120, vidaPorNivel = 18,
	vigorMax = 100, vigorRegen = 22, -- por segundo, depois de 0,8 s sem gastar
	vigorAtaque = 14, vigorEsquiva = 26,
	danoBase = 14, danoPorNivel = 3,
	alcanceAtaque = 7, -- studs, medido no servidor
	recargaAtaque = 0.55, recargaEsquiva = 0.8,
	esquivaImpulso = 70, esquivaInvencivel = 0.35,
}

-- XP para passar do nível n para n+1
function Config.xpPara(nivel: number): number
	return math.floor(40 + nivel * nivel * 18)
end

Config.Goblin = {
	g = {nome = "Goblin", vida = 60, dano = 6, vel = 14, alcance = 5, recarga = 1.3, escala = 1, cor = Color3.fromRGB(106, 168, 79), tunica = Color3.fromRGB(58, 106, 154), xp = 15},
	l = {nome = "Goblin Lanceiro", vida = 75, dano = 8, vel = 13, alcance = 7, recarga = 1.5, escala = 1.05, cor = Color3.fromRGB(95, 158, 72), tunica = Color3.fromRGB(138, 58, 42), xp = 21},
	b = {nome = "Goblin Bruto", vida = 170, dano = 18, vel = 11, alcance = 7, recarga = 2.2, escala = 1.4, cor = Color3.fromRGB(79, 138, 58), tunica = Color3.fromRGB(74, 74, 90), xp = 36},
	h = {nome = "Hobgoblin Legionário", vida = 150, dano = 13, vel = 12, alcance = 6, recarga = 1.5, escala = 1.45, cor = Color3.fromRGB(200, 100, 46), tunica = Color3.fromRGB(122, 30, 30), xp = 38},
}
-- dificuldade por nível do inimigo (igual ao jogo do navegador: 12% por nível)
Config.porNivel = 0.12
Config.eliteChance = 0.12

-- onde nascem os grupos de inimigos: {tipo, x, z, nivelMin, nivelMax}
Config.Spawns = {
	{"g", 60, -80, 1, 2}, {"g", 70, -90, 1, 2}, {"g", 52, -95, 1, 2},
	{"l", -70, -100, 2, 3}, {"g", -60, -110, 2, 3},
	{"b", 0, -170, 4, 5}, {"g", 12, -160, 3, 4}, {"g", -12, -160, 3, 4},
	{"h", 140, -40, 6, 7}, {"h", 150, -50, 6, 7},
}
Config.renascer = 45 -- segundos para um inimigo comum voltar

Config.Salvar = {chave = "pedravale_v1", intervalo = 60}

return Config
