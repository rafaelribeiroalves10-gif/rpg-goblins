--!strict
-- Monta a metalúrgica e o ferro-velho (Shared/FabricaModelo) na RUA DA FABRICA, com a mesma montagem do hospital. O que
-- nasce no chão aqui é peça: sucata, kit de reparo, pano, lenha. Chamado pelo sistema Predios.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local FabricaModelo = require(ReplicatedStorage.Shared.FabricaModelo)
local Hospital = require(script.Parent.Hospital)
local Quartel = require(script.Parent.Quartel)

local ACHADOS = {
	{ id = "sucata", peso = 5, min = 3, max = 7 }, { id = "reparo", peso = 2, min = 1, max = 1 }, { id = "pano", peso = 1.5, min = 2, max = 4 }, { id = "lenha", peso = 1.2, min = 2, max = 4 },
	{ id = "agua", peso = 1, min = 1, max = 2 }, { id = "comida", peso = 1, min = 1, max = 2 }, { id = "m12", peso = 0.7, min = 4, max = 8 }, { id = "lanterna", peso = 0.4, min = 1, max = 1 }, { id = "metralhadora", peso = 0.12, min = 1, max = 1 },
}

local Fabrica = {}

-- devolve onde os zumbis nascem e os carros largados
function Fabrica.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): ({ { pos: Vector3, grande: boolean } }, { CarroModelo.Vaga })
	return Hospital.erguerLugares(pasta, FabricaModelo, Quartel.sorteio(ACHADOS), parte, escadaDeMao)
end

return Fabrica
