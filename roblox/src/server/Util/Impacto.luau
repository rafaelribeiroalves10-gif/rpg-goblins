--!strict
-- Tiro ou explosão acertando o cenário: a arma avisa, e quem tem coisa que quebra (as bombas do posto) se inscreve.
-- Fica em Util, como o Barulho, para as armas não dependerem do sistema de cada objeto.
local CollectionService = game:GetService("CollectionService")

local Impacto = {}

local tiros: { (BasePart, number) -> () } = {}
local explosoes: { (Vector3, number, number) -> () } = {}

function Impacto.aoTiro(f: (BasePart, number) -> ()) table.insert(tiros, f) end
function Impacto.aoExplodir(f: (Vector3, number, number) -> ()) table.insert(explosoes, f) end

-- raio de tiro: atravessa os veículos (params ignora a pasta deles), menos as peças "AlvoMovel" (o caminhão-tanque)
function Impacto.raio(origem: Vector3, vetor: Vector3, params: RaycastParams): RaycastResult?
	local res = workspace:Raycast(origem, vetor, params)
	local alvos = CollectionService:GetTagged("AlvoMovel")
	if #alvos == 0 then return res end
	local so = RaycastParams.new()
	so.IgnoreWater = true
	so.FilterType = Enum.RaycastFilterType.Include
	so.FilterDescendantsInstances = alvos
	local movel = workspace:Raycast(origem, vetor, so)
	return if movel and (not res or movel.Distance < res.Distance) then movel else res
end

-- segura a bala e conta dano: peça parada do mapa ou alvo móvel
function Impacto.conta(parte: BasePart): boolean
	return parte.Anchored or CollectionService:HasTag(parte, "AlvoMovel")
end

-- bala acertou `parte` (peça parada do mapa) tirando `dano`
function Impacto.tiro(parte: BasePart, dano: number)
	for _, f in tiros do task.spawn(f, parte, dano) end
end

-- estouro em `pos`: `dano` no centro, zero em `raio`
function Impacto.explosao(pos: Vector3, raio: number, dano: number)
	for _, f in explosoes do task.spawn(f, pos, raio, dano) end
end

return Impacto
