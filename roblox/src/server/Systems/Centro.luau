--!strict
-- Monta o escritório e o conjunto de apartamentos (Shared/CentroModelo) na RUA DO MERCADO, com a mesma montagem do
-- hospital. O que tem nas gavetas, armários e geladeiras é do sistema Vasculhar. Chamado pelo sistema Predios.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local CentroModelo = require(ReplicatedStorage.Shared.CentroModelo)
local Hospital = require(script.Parent.Hospital)
local Quartel = require(script.Parent.Quartel)

local ACHADOS = {
	{ id = "comida", peso = 2.5, min = 1, max = 2 }, { id = "agua", peso = 2.5, min = 1, max = 2 }, { id = "barra", peso = 1.5, min = 1, max = 3 }, { id = "bolacha", peso = 1.5, min = 1, max = 2 }, { id = "pano", peso = 1.2, min = 1, max = 4 },
	{ id = "sucata", peso = 1.5, min = 1, max = 4 }, { id = "reparo", peso = 0.5, min = 1, max = 1 }, { id = "m9", peso = 1.2, min = 8, max = 15 }, { id = "m12", peso = 0.8, min = 3, max = 6 }, { id = "bandagem", peso = 1, min = 1, max = 2 }, { id = "lanterna", peso = 0.4, min = 1, max = 1 },
}

local Centro = {}

-- devolve onde os zumbis nascem e os carros largados
function Centro.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): ({ { pos: Vector3, grande: boolean } }, { CarroModelo.Vaga })
	return Hospital.erguerLugares(pasta, CentroModelo, Quartel.sorteio(ACHADOS), parte, escadaDeMao)
end

return Centro
