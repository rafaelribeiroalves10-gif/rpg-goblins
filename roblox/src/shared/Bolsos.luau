--!strict
-- Porta-carregadores do corpo: 2 de pistola e 2 de fuzil no cinto, 3 que servem para os dois no colete. A munição vai
-- primeiro para eles; a mochila só guarda o que não coube. Só contas puras: quem guarda e decide é o servidor
-- (Systems/Inventario), que publica a lista no atributo "Bolsos" do Player; o cliente só desenha.
local Bolsos = {}

-- que bolso serve para cada calibre e quanto cabe em um. Foguete e míssil não cabem: só na mochila
Bolsos.CABE = {
	m9 = { tipo = "pistola", n = 15 }, m40 = { tipo = "pistola", n = 10 }, m38 = { tipo = "pistola", n = 12 },
	m762 = { tipo = "fuzil", n = 30 }, m556 = { tipo = "fuzil", n = 30 }, m12 = { tipo = "fuzil", n = 8 },
} :: { [string]: { tipo: string, n: number } }

-- na ordem da tela; "geral" serve para pistola e fuzil
Bolsos.LUGARES = {
	{ onde = "cinto", tipo = "pistola" }, { onde = "cinto", tipo = "pistola" }, { onde = "cinto", tipo = "fuzil" }, { onde = "cinto", tipo = "fuzil" },
	{ onde = "colete", tipo = "geral" }, { onde = "colete", tipo = "geral" }, { onde = "colete", tipo = "geral" },
}

export type Bolso = { lugar: number, id: string, qtd: number } -- lugar = posição em LUGARES; id "" = vazio
export type Pilha = { id: string, qtd: number }

function Bolsos.novos(cinto: boolean, colete: boolean): { Bolso }
	local r: { Bolso } = {}
	for i, l in Bolsos.LUGARES do
		if (l.onde == "cinto" and cinto) or (l.onde == "colete" and colete) then table.insert(r, { lugar = i, id = "", qtd = 0 }) end
	end
	return r
end

function Bolsos.serve(b: Bolso, id: string): boolean
	local c, tipo = Bolsos.CABE[id], Bolsos.LUGARES[b.lugar].tipo
	return c ~= nil and (tipo == "geral" or tipo == c.tipo)
end

function Bolsos.contar(bolsos: { Bolso }, id: string): number
	local n = 0
	for _, b in bolsos do
		if b.id == id then n += b.qtd end
	end
	return n
end

function Bolsos.vazios(bolsos: { Bolso }): number
	local n = 0
	for _, b in bolsos do
		if b.id == "" then n += 1 end
	end
	return n
end

-- põe `qtd` de `id` nos bolsos: completa os que já têm e depois ocupa os vazios (até `vazios`). Devolve o que não coube
function Bolsos.por(bolsos: { Bolso }, id: string, qtd: number, vazios: number?): number
	local c = Bolsos.CABE[id]
	if not c then return qtd end
	for _, b in bolsos do
		if b.id == id then
			local n = math.min(qtd, c.n - b.qtd)
			b.qtd += n
			qtd -= n
		end
	end
	local pode = vazios or #bolsos
	for _, b in bolsos do
		if qtd <= 0 or pode <= 0 then break end
		if b.id == "" and Bolsos.serve(b, id) then
			local n = math.min(qtd, c.n)
			b.id, b.qtd = id, n
			qtd -= n
			pode -= 1
		end
	end
	return qtd
end

-- tira até `qtd` de `id`; devolve quanto faltou
function Bolsos.tirar(bolsos: { Bolso }, id: string, qtd: number): number
	for i = #bolsos, 1, -1 do
		local b = bolsos[i]
		if b.id == id and qtd > 0 then
			local n = math.min(qtd, b.qtd)
			b.qtd -= n
			qtd -= n
			if b.qtd <= 0 then b.id, b.qtd = "", 0 end
		end
	end
	return qtd
end

-- passa munição da mochila para os bolsos. `usa` = calibres das armas que o jogador tem: vêm primeiro, um bolso de cada
-- por vez, e tomam o bolso de um calibre sem arma (ou um
-- repetido, se a arma ainda não tem nenhum) quando o que estava nele couber na mochila (`pilha` = máximo por espaço).
function Bolsos.arrumar(bolsos: { Bolso }, mochila: { Pilha }, usa: { [string]: boolean }, pilha: (string) -> number)
	if #bolsos == 0 then return end
	local ordem: { string } = {}
	for _, e in mochila do
		if Bolsos.CABE[e.id] and not table.find(ordem, e.id) then table.insert(ordem, e.id) end
	end
	table.sort(ordem, function(a, b)
		local ua, ub = usa[a] == true, usa[b] == true
		if ua ~= ub then return ua end
		return a < b
	end)
	local function passar(id: string, vazios: number): boolean -- true = passou alguma coisa
		local mexeu = false
		for i = #mochila, 1, -1 do
			local e = mochila[i]
			if e.id ~= id then continue end
			local livres = Bolsos.vazios(bolsos)
			local resto = Bolsos.por(bolsos, id, e.qtd, vazios)
			vazios -= livres - Bolsos.vazios(bolsos)
			if resto < e.qtd then mexeu = true end
			e.qtd = resto
			if resto <= 0 then e.id, e.qtd = "", 0 end
		end
		return mexeu
	end
	local function encher()
		for _, id in ordem do passar(id, 0) end -- completa os que já têm
		for _, grupo in { true, false } do -- primeiro os calibres das armas que ele tem
			local mexeu = true
			while mexeu do
				mexeu = false
				for _, id in ordem do
					if (usa[id] == true) == grupo and passar(id, 1) then mexeu = true end
				end
			end
		end
	end
	encher()
	local function bolsosDe(id: string): number
		local n = 0
		for _, b in bolsos do
			if b.id == id then n += 1 end
		end
		return n
	end
	local trocou = false
	for _, id in ordem do
		if not usa[id] then continue end
		for _, b in bolsos do
			if b.id == "" or b.id == id or not Bolsos.serve(b, id) then continue end
			if usa[b.id] and (bolsosDe(id) > 0 or bolsosDe(b.id) < 2) then continue end -- duas armas: pelo menos um bolso para cada
			-- onde o que está no bolso caberia na mochila
			local max = pilha(b.id)
			local alvo: Pilha? = nil
			for _, e in mochila do
				if (e.id == b.id and e.qtd + b.qtd <= max) or (e.id == "" and not alvo) then alvo = e end
			end
			if not alvo then -- nenhum espaço livre: só se uma pilha desse calibre inteira couber no bolso (troca de lugar)
				for _, e in mochila do
					if e.id == id and e.qtd <= Bolsos.CABE[id].n then
						e.id, b.id = b.id, e.id
						e.qtd, b.qtd = b.qtd, e.qtd
						trocou = true
						break
					end
				end
				continue
			end
			local tem = false
			for _, e in mochila do if e.id == id then tem = true end end
			if not tem then break end
			alvo.id, alvo.qtd = b.id, alvo.qtd + b.qtd
			b.id, b.qtd = "", 0
			trocou = true
			passar(id, 1)
		end
	end
	if not trocou then return end
	for _, e in mochila do -- o que saiu dos bolsos pode caber em algum que ficou livre
		if Bolsos.CABE[e.id] and not table.find(ordem, e.id) then table.insert(ordem, e.id) end
	end
	encher()
end

return Bolsos
