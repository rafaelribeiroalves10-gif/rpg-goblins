--!strict
-- Troca rápida de arma (1 grande, 2 pistola, 3 faca/machado, 4 granada, Q a última): só as contas de qual vem depois.
-- Quem desenha e põe na mão é o cliente (Controllers/BarraArmas).
local TrocaArma = {}

-- na ordem da barra
TrocaArma.ORDEM = { "fuzil", "ia2", "sniper", "escopeta", "dupla", "giratoria", "bazuca", "teleguiada", "pistola", "pistola40", "sucata", "revolver", "faca", "machado", "granada" }
TrocaArma.GRUPO = {
	fuzil = 1, ia2 = 1, sniper = 1, escopeta = 1, dupla = 1, giratoria = 1, bazuca = 1, teleguiada = 1,
	pistola = 2, pistola40 = 2, sucata = 2, revolver = 2, faca = 3, machado = 3, granada = 4,
} :: { [string]: number }

-- as armas que ele tem, na ordem da barra
function TrocaArma.lista(tem: { [string]: any }): { string }
	local r: { string } = {}
	for _, t in TrocaArma.ORDEM do
		if tem[t] then table.insert(r, t) end
	end
	return r
end

-- apertou o número do `grupo`: com uma arma dele na mão, a próxima do grupo; senão a última usada dele. nil = nada muda
function TrocaArma.proxima(lista: { string }, naMao: string?, grupo: number, ultima: string?): string?
	local g: { string } = {}
	for _, t in lista do
		if TrocaArma.GRUPO[t] == grupo then table.insert(g, t) end
	end
	if #g == 0 then return nil end
	local i = if naMao then table.find(g, naMao) else nil
	if i then return if #g > 1 then g[i % #g + 1] else nil end
	return if ultima and table.find(g, ultima) then ultima else g[1]
end

return TrocaArma
