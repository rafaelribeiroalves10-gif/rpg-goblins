--!strict
-- O cérebro do homem de terno, só contas (dá para testar fora do Roblox): que ordem dar para a horda, com que estilo lutar e
-- para onde cada zumbi vai em cada ordem. Ele APRENDE durante a partida: o que machuca os jogadores ganha pontos e volta
-- mais vezes, o que só gasta zumbi perde; e quase nunca repete a última escolha, para não ficar previsível.
local EstrategiaZumbi = {}

export type Memoria = { valor: { [string]: number }, usos: { [string]: number }, ultima: string?, penultima: string? }
export type Opcao = { nome: string, base: number } -- base: o quanto a situação pede isso (0 = nem pensar)
export type Situacao = {
	vivos: number, -- zumbis da onda de pé
	jogadores: number,
	separado: boolean, -- tem jogador longe dos outros
	dentro: boolean, -- jogadores dentro da escola
	perdas: number, -- zumbis mortos nos últimos 10 s
	vida: number, -- 0..1, a dele
	fraco: boolean, -- tem jogador com pouca vida
	perto: number, -- distância do jogador mais perto dele
}

function EstrategiaZumbi.nova(): Memoria return { valor = {}, usos = {}, ultima = nil, penultima = nil } end

-- a melhor opção para agora; `sorte` devolve 0..1 (um pouco de acaso: ele também experimenta)
function EstrategiaZumbi.escolher(mem: Memoria, opcoes: { Opcao }, sorte: () -> number): string?
	local melhor: string?, nota = nil, -math.huge
	local total = 1
	for _, u in mem.usos do total += u end
	for _, o in opcoes do
		if o.base <= 0 then continue end
		local n = o.base + (mem.valor[o.nome] or 0) + 0.45 * math.sqrt(math.log(1 + total) / (1 + (mem.usos[o.nome] or 0))) + -- o que faz tempo que não tenta vai ficando tentador
			 sorte() * 0.7 - (if o.nome == mem.ultima then 0.9 elseif o.nome == mem.penultima then 0.6 else 0)
		if n > nota then melhor, nota = o.nome, n end
	end
	if melhor then
		mem.ultima, mem.penultima = melhor, mem.ultima
		mem.usos[melhor] = (mem.usos[melhor] or 0) + 1
	end
	return melhor
end

-- `resultado`: -1 (péssimo) a 1 (ótimo)
function EstrategiaZumbi.aprender(mem: Memoria, nome: string, resultado: number)
	local v = mem.valor[nome] or 0
	mem.valor[nome] = v + (math.clamp(resultado, -1, 1) - v) * 0.4
end

function EstrategiaZumbi.ordens(s: Situacao): { Opcao }
	local muitos = s.vivos >= 8
	return {
		{ nome = "investir", base = if s.fraco or s.vivos >= 20 then 1.2 else 0.6 }, -- todos de uma vez, correndo
		{ nome = "cercar", base = if muitos and not s.dentro then 1.1 else 0 }, -- fecham a roda de longe e só então atacam
		{ nome = "pinca", base = if s.vivos >= 6 and not s.dentro then 0.9 else 0 }, -- metade por cada lado
		{ nome = "distrair", base = if s.vivos >= 6 and not s.dentro then 0.8 else 0 }, -- uns pela frente, o resto pelas costas
		{ nome = "isolar", base = if s.jogadores > 1 and s.separado then 1.5 elseif s.jogadores > 1 and s.fraco then 1 else 0 }, -- todos em um só
		{ nome = "recuar", base = if s.perdas >= 6 and s.vivos >= 4 then 1.5 else 0 }, -- saem da mira, se juntam e voltam
		{ nome = "proteger", base = if s.vida < 0.5 or s.perto < 18 then 1.1 else 0 }, -- metade fica entre ele e o jogador
	}
end

-- zumbi número `i`, há `t` segundos na ordem: para onde ir (nil = ataque normal). `ponto` é onde está o homem de terno
function EstrategiaZumbi.destino(ordem: string, eu: Vector3, alvo: Vector3, ponto: Vector3, i: number, t: number): Vector3?
	local rel = (eu - alvo) * Vector3.new(1, 0, 1)
	local d = rel.Magnitude
	local recuando = ordem == "recuar"
	if d < 9 and not recuando then return nil end -- já está em cima: ataca
	local ang = math.atan2(rel.Z, rel.X)
	local function em(a: number, r: number): Vector3 return alvo + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r) end
	local function rumo(quer: number, r: number): Vector3 -- dá a volta por fora, sem atravessar o jogador
		local falta = (quer - ang + math.pi) % (math.pi * 2) - math.pi
		return em(ang + math.clamp(falta, -0.6, 0.6), if math.abs(falta) > 0.6 then math.max(r, math.min(d, 30)) else r)
	end
	local frente = math.atan2(ponto.Z - alvo.Z, ponto.X - alvo.X)
	if ordem == "cercar" then
		if t > 9 then return nil end
		return rumo(i * 2.399963, 20) -- ângulo de ouro: espalha por igual com qualquer quantidade
	elseif ordem == "pinca" then
		if d < 14 or t > 12 then return nil end
		return rumo(frente + (if i % 2 == 0 then 1.4 else -1.4), 12)
	elseif ordem == "distrair" then
		if i % 3 == 0 or d < 13 or t > 12 then return nil end
		return rumo(frente + math.pi + (if i % 2 == 0 then 0.5 else -0.5), 12)
	elseif recuando then
		if t > 7 or d < 6 then return nil end
		local a = i * 2.399963
		return ponto + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + i % 4 * 2)
	elseif ordem == "proteger" then
		if i % 2 == 0 then return nil end
		local lado = Vector3.new(-math.sin(frente), 0, math.cos(frente)) * ((i % 7) - 3) * 2.2
		return ponto - Vector3.new(math.cos(frente), 0, math.sin(frente)) * 9 + lado
	end
	return nil
end

-- estilos de luta de perto e o que cada golpe faz. t: quando acerta; dur: até o próximo; joga: empurrão; cai: s no chão
export type Golpe = { nome: string, t: number, dur: number, dano: number, alcance: number, joga: number, cai: number, avanca: number }
EstrategiaZumbi.ESTILOS = {
	boxe = {
		{ nome = "t_jab", t = 0.16, dur = 0.34, dano = 8, alcance = 5, joga = 4, cai = 0, avanca = 14 },
		{ nome = "t_direto", t = 0.18, dur = 0.38, dano = 10, alcance = 5, joga = 8, cai = 0, avanca = 14 },
		{ nome = "t_gancho", t = 0.24, dur = 0.6, dano = 17, alcance = 5, joga = 24, cai = 0, avanca = 10 },
	},
	capoeira = {
		{ nome = "t_ginga", t = 9, dur = 0.55, dano = 0, alcance = 0, joga = 0, cai = 0, avanca = 0 },
		{ nome = "t_rasteira", t = 0.32, dur = 0.65, dano = 8, alcance = 6, joga = 8, cai = 0.9, avanca = 8 },
		{ nome = "t_meialua", t = 0.4, dur = 0.8, dano = 20, alcance = 6.5, joga = 30, cai = 0, avanca = 6 },
	},
	judo = {
		{ nome = "t_pega", t = 0.22, dur = 0.4, dano = 3, alcance = 5, joga = 0, cai = 0, avanca = 18 },
		{ nome = "t_arremessa", t = 0.35, dur = 0.9, dano = 16, alcance = 7, joga = 40, cai = 1.3, avanca = 0 },
	},
	karate = {
		{ nome = "t_chute", t = 0.26, dur = 0.5, dano = 14, alcance = 6, joga = 26, cai = 0, avanca = 16 },
		{ nome = "t_direto", t = 0.18, dur = 0.36, dano = 10, alcance = 5, joga = 6, cai = 0, avanca = 14 },
		{ nome = "t_joelhada", t = 0.24, dur = 0.65, dano = 16, alcance = 4.5, joga = 14, cai = 0, avanca = 12 },
	},
	roubar = { -- segura e arranca a arma da mão (Systems/Terno), depois afasta com o joelho
		{ nome = "t_pega", t = 0.22, dur = 0.45, dano = 2, alcance = 5, joga = 0, cai = 0, avanca = 20 },
		{ nome = "t_joelhada", t = 0.24, dur = 0.65, dano = 10, alcance = 5, joga = 30, cai = 0.6, avanca = 0 },
	},
	arma = { -- com a chave inglesa (ou o machado que achou) na mão
		{ nome = "t_corte", t = 0.34, dur = 0.65, dano = 20, alcance = 6.5, joga = 10, cai = 0, avanca = 12 },
		{ nome = "t_corte2", t = 0.34, dur = 0.9, dano = 26, alcance = 6.5, joga = 22, cai = 0, avanca = 12 },
	},
} :: { [string]: { Golpe } }

return EstrategiaZumbi
