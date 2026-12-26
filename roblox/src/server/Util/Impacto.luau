--!strict
-- Tiro ou explosão acertando o cenário: a arma avisa, e quem tem coisa que quebra (as bombas do posto) se inscreve.
-- Fica em Util, como o Barulho, para as armas não dependerem do sistema de cada objeto.
local Impacto = {}

local tiros: { (BasePart, number) -> () } = {}
local explosoes: { (Vector3, number, number) -> () } = {}

function Impacto.aoTiro(f: (BasePart, number) -> ()) table.insert(tiros, f) end
function Impacto.aoExplodir(f: (Vector3, number, number) -> ()) table.insert(explosoes, f) end

-- bala acertou `parte` (peça parada do mapa) tirando `dano`
function Impacto.tiro(parte: BasePart, dano: number)
	for _, f in tiros do task.spawn(f, parte, dano) end
end

-- estouro em `pos`: `dano` no centro, zero em `raio`
function Impacto.explosao(pos: Vector3, raio: number, dano: number)
	for _, f in explosoes do task.spawn(f, pos, raio, dano) end
end

return Impacto
