--!strict
-- Monta o Mercadão Pedravale (Shared/SupermercadoModelo) na RUA DO MERCADO, com a montagem do hospital, e põe o
-- Açougueiro para tomar conta dele: um ninho com chefe (Systems/Zumbis). Chamado pelo sistema Predios.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local SupermercadoModelo = require(ReplicatedStorage.Shared.SupermercadoModelo)
local Hospital = require(script.Parent.Hospital)
local Quartel = require(script.Parent.Quartel)

local ACHADOS = {
	{ id = "comida", peso = 4, min = 1, max = 3 }, { id = "agua", peso = 4, min = 1, max = 3 }, { id = "maca", peso = 2, min = 1, max = 3 }, { id = "barra", peso = 2, min = 1, max = 4 }, { id = "bolacha", peso = 2, min = 1, max = 3 },
	{ id = "pano", peso = 0.8, min = 1, max = 3 }, { id = "sucata", peso = 0.8, min = 1, max = 4 }, { id = "reparo", peso = 0.4, min = 1, max = 1 }, { id = "m12", peso = 0.6, min = 3, max = 6 }, { id = "m9", peso = 0.8, min = 8, max = 15 },
}

local Supermercado = {}

-- devolve onde os zumbis nascem (o primeiro é o do chefe) e os carros largados
function Supermercado.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): ({ { pos: Vector3, grande: boolean, chefe: string? } }, { CarroModelo.Vaga })
	local ninhos, vagas = Hospital.erguerLugares(pasta, SupermercadoModelo, Quartel.sorteio(ACHADOS), parte, escadaDeMao)
	local pos, giro = SupermercadoModelo.quadro("supermercado")
	local lista: { { pos: Vector3, grande: boolean, chefe: string? } } = { { pos = CFrame.new(pos) * CFrame.Angles(0, giro, 0) * SupermercadoModelo.CHEFE.pos, grande = true, chefe = SupermercadoModelo.CHEFE.id } }
	for _, n in ninhos do table.insert(lista, { pos = n.pos, grande = n.grande }) end
	return lista, vagas
end

return Supermercado
