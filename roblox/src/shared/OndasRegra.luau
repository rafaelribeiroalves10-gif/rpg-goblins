--!strict
-- A dificuldade de cada onda, da 1 à 100, só a conta (dá para testar fora do Roblox). Quem usa é Systems/Ondas.
-- Até a 10 cresce depressa; depois devagar, sem parar. A cada 5 vem um chefe (Shared/ChefesModelo); a 8, 13, 18, 23... é especial.
local OndasRegra = {}

export type Peso = { tipo: string, peso: number }
export type Plano = {
	total: number, -- zumbis da onda inteira
	juntos: number, -- vivos ao mesmo tempo
	tipos: { Peso },
	velocidade: number, -- multiplica a do tipo
	vida: number, -- multiplica a do tipo
	dano: number, -- multiplica o do tipo
	blindado: number, -- chance de vir de colete e capacete
	especial: string?, -- "corredores" | "brutos" | "neblina" | "lado"
	chefe: boolean,
}

OndasRegra.ULTIMA = 100
OndasRegra.LEVAS = { 0, 0.27, 0.54 } -- a onda vem em 3 levas: em que parte da noite cada uma começa
OndasRegra.ESPECIAIS = { "corredores", "neblina", "brutos", "lado" }
OndasRegra.NOME = { corredores = "ONDA DE CORREDORES", neblina = "ONDA NA NEBLINA", brutos = "ONDA DE BRUTAMONTES", lado = "TODOS VÊM DE UM LADO SÓ" } :: { [string]: string }

function OndasRegra.plano(n: number, jogadores: number): Plano
	local extras = math.max(0, jogadores - 1)
	local p: Plano = {
		total = (12 + 6 * math.min(n - 1, 9) + math.max(0, n - 10)) * (1 + 0.5 * extras),
		juntos = 12 + 3 * (n - 1) + 4 * extras,
		tipos = { { tipo = "andarilho", peso = 1 } },
		velocidade = math.min(1 + 0.03 * math.min(n - 1, 9) + 0.0025 * math.max(0, n - 10), 1.45),
		vida = 1 + 0.05 * math.clamp(n - 4, 0, 16) + 0.015 * math.max(0, n - 20),
		dano = 1 + 0.006 * math.max(0, n - 5),
		blindado = if n >= 6 then math.min(0.1 + 0.006 * (n - 6), 0.6) else 0,
		especial = nil,
		chefe = n % 5 == 0,
	}
	if n >= 3 then table.insert(p.tipos, { tipo = "corredor", peso = math.min(0.25 + 0.06 * (n - 3), 0.7) }) end
	if n >= 5 then table.insert(p.tipos, { tipo = "operario", peso = 0.5 }) end
	if n >= 6 then table.insert(p.tipos, { tipo = "brutamontes", peso = math.min(0.08 + 0.01 * (n - 6), 0.5) }) end
	if n >= 8 and n % 5 == 3 then
		local e = OndasRegra.ESPECIAIS[math.floor((n - 8) / 5) % #OndasRegra.ESPECIAIS + 1] -- 8, 13, 18, 23...
		p.especial = e
		if e == "corredores" then
			p.tipos = { { tipo = "corredor", peso = 1 } }
		elseif e == "brutos" then
			p.tipos = { { tipo = "brutamontes", peso = 0.6 }, { tipo = "andarilho", peso = 0.4 } }
			p.total *= 0.6 -- poucos e grandes
		end
	end
	p.total = math.min(math.floor(p.total + 0.5), 200)
	p.juntos = math.min(p.juntos, 40)
	return p
end

-- sorteia um tipo; `r` de 0 a 1
function OndasRegra.sortear(tipos: { Peso }, r: number): string
	local soma = 0
	for _, t in tipos do soma += t.peso end
	r *= soma
	for _, t in tipos do
		r -= t.peso
		if r <= 0 then return t.tipo end
	end
	return tipos[#tipos].tipo
end

-- quantos já podem ter nascido na leva `k` (a última completa o total)
function OndasRegra.ateLeva(total: number, k: number): number
	return if k >= #OndasRegra.LEVAS then total else math.floor(total * k / #OndasRegra.LEVAS + 0.5)
end

return OndasRegra
