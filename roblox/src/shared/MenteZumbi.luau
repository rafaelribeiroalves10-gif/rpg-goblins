--!strict
-- As contas da cabeça do zumbi (sem Instance: dá para testar fora do Roblox). Quem usa é Systems/Zumbis.
local MenteZumbi = {}

MenteZumbi.VAGAS = 8 -- lugares em volta do jogador (um a cada 45 graus)
local FATIA = math.pi * 2 / MenteZumbi.VAGAS

-- diferença entre dois ângulos, de -pi a pi
local function volta(a: number): number
	return (a + math.pi) % (math.pi * 2) - math.pi
end

-- `alvo` está no campo de visão? (`angulo` total em graus, só no plano)
function MenteZumbi.noCone(olhar: Vector3, de: Vector3, alvo: Vector3, angulo: number): boolean
	local dx, dz = alvo.X - de.X, alvo.Z - de.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local l = math.sqrt(olhar.X * olhar.X + olhar.Z * olhar.Z)
	if d < 0.01 or l < 0.01 then return true end
	return (dx * olhar.X + dz * olhar.Z) / (d * l) >= math.cos(math.rad(angulo / 2))
end

-- escolhe um lugar em volta do alvo: o mais vazio e, entre os vazios, o mais perto de onde o zumbi já está
function MenteZumbi.vaga(alvo: Vector3, eu: Vector3, ocupadas: { [number]: number }): number
	local ang = math.atan2(eu.Z - alvo.Z, eu.X - alvo.X)
	local melhor, custo = 1, math.huge
	for i = 1, MenteZumbi.VAGAS do
		local c = (ocupadas[i] or 0) * 10 + math.abs(volta((i - 1) * FATIA - ang))
		if c < custo then melhor, custo = i, c end
	end
	return melhor
end

-- para onde andar agora para chegar no lugar `vaga`, a `raio` studs do alvo: se ele fica do outro lado, dá a volta por
-- fora, de pouco em pouco, em vez de atravessar o jogador
function MenteZumbi.cerco(alvo: Vector3, eu: Vector3, vaga: number, raio: number): Vector3
	local dx, dz = eu.X - alvo.X, eu.Z - alvo.Z
	local ang, d = math.atan2(dz, dx), math.sqrt(dx * dx + dz * dz)
	local falta = volta((vaga - 1) * FATIA - ang)
	local r = raio
	if math.abs(falta) > 0.6 then
		falta = math.sign(falta) * 0.6
		r = math.max(raio + 2.5, d * 0.8)
	end
	return alvo + Vector3.new(math.cos(ang + falta) * r, 0, math.sin(ang + falta) * r)
end

-- quanto vale ir atrás deste jogador (menor = melhor): perto conta, quem já tem muita gente em cima conta contra,
-- e quem ele já persegue tem vantagem (não fica trocando toda hora)
function MenteZumbi.nota(dist: number, perseguidores: number, atual: boolean, divide: number): number
	return dist + math.max(0, perseguidores - (if atual then 1 else 0)) * divide - (if atual then 12 else 0)
end

return MenteZumbi
