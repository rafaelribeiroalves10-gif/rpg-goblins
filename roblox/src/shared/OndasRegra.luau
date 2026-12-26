--!strict
-- A dificuldade de cada onda, só a conta (dá para testar fora do Roblox). Quem usa é Systems/Ondas.
local OndasRegra = {}

export type Peso = { tipo: string, peso: number }
export type Plano = {
	total: number, -- zumbis da onda inteira
	juntos: number, -- vivos ao mesmo tempo
	tipos: { Peso },
	velocidade: number, -- multiplica a do tipo
	vida: number, -- multiplica a do tipo
	blindado: number, -- chance de vir de colete e capacete
	especial: string?, -- "corredores" | "brutos" | "neblina" | "lado"
	chefe: boolean,
}

OndasRegra.LEVAS = { 0, 0.27, 0.54 } -- a onda vem em 3 levas: em que parte da noite cada uma começa
OndasRegra.ESPECIAIS = { "corredores", "neblina", "brutos", "lado" }
OndasRegra.NOME = { corredores = "ONDA DE CORREDORES", neblina = "ONDA NA NEBLINA", brutos = "ONDA DE BRUTAMONTES", lado = "TODOS VÊM DE UM LADO SÓ" } :: { [string]: string }

function OndasRegra.plano(n: number, jogadores: number): Plano
	local extras = math.max(0, jogadores - 1)
	local p: Plano = {
		total = (12 + 6 * (n - 1)) * (1 + 0.5 * extras),
		juntos = 12 + 3 * (n - 1) + 4 * extras,
		tipos = { { tipo = "andarilho", peso = 1 } },
		velocidade = math.min(1 + 0.03 * (n - 1), 1.35),
		vida = math.min(1 + 0.05 * math.max(0, n - 4), 2.2),
		blindado = if n >= 6 then math.min(0.12 + 0.03 * (n - 6), 0.45) else 0,
		especial = nil,
		chefe = n % 10 == 0,
	}
	if n >= 3 then table.insert(p.tipos, { tipo = "corredor", peso = math.min(0.25 + 0.06 * (n - 3), 0.7) }) end
	if n >= 5 then table.insert(p.tipos, { tipo = "operario", peso = 0.5 }) end
	if n >= 6 then table.insert(p.tipos, { tipo = "brutamontes", peso = math.min(0.08 + 0.02 * (n - 6), 0.3) }) end
	if n % 5 == 0 then p.total *= 1.3 end -- horda grande
	if n % 5 == 0 and not p.chefe then
		local e = OndasRegra.ESPECIAIS[(math.floor(n / 10)) % #OndasRegra.ESPECIAIS + 1] -- 5, 15, 25, 35...
		p.especial = e
		if e == "corredores" then
			p.tipos = { { tipo = "corredor", peso = 1 } }
		elseif e == "brutos" then
			p.tipos = { { tipo = "brutamontes", peso = 0.6 }, { tipo = "andarilho", peso = 0.4 } }
			p.total *= 0.6 -- poucos e grandes
		end
	end
	p.total = math.min(math.floor(p.total + 0.5), 160)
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
