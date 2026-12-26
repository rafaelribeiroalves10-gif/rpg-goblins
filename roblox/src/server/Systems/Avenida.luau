--!strict
-- Monta a praça da igreja e o posto de gasolina (Shared/AvenidaModelo) na AV. DA ESCOLA, com a mesma montagem do hospital.
-- O que nasce no chão aqui é coisa de casa: comida, água, pano. Chamado pelo sistema Predios.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AvenidaModelo = require(ReplicatedStorage.Shared.AvenidaModelo)
local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local Hospital = require(script.Parent.Hospital)
local Quartel = require(script.Parent.Quartel)

local ACHADOS = {
	{ id = "comida", peso = 3, min = 1, max = 2 }, { id = "agua", peso = 3, min = 1, max = 2 }, { id = "bolacha", peso = 1.5, min = 1, max = 2 }, { id = "barra", peso = 1.5, min = 1, max = 3 }, { id = "maca", peso = 1.5, min = 1, max = 2 },
	{ id = "pano", peso = 1.5, min = 1, max = 4 }, { id = "sucata", peso = 1, min = 2, max = 4 }, { id = "m9", peso = 0.8, min = 8, max = 15 }, { id = "lanterna", peso = 0.4, min = 1, max = 1 },
}

local Avenida = {}

-- devolve onde os zumbis nascem e os carros largados
function Avenida.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): ({ { pos: Vector3, grande: boolean } }, { CarroModelo.Vaga })
	return Hospital.erguerLugares(pasta, AvenidaModelo, Quartel.sorteio(ACHADOS), parte, escadaDeMao)
end

return Avenida
