--!strict
-- Monta a vila militar, o campo de evacuação e o clube de tiro (Shared/VilaModelo) na RUA DO QUARTEL, com a mesma montagem
-- do hospital, e liga os suportes de arma do clube (os mesmos do arsenal do quartel). Chamado pelo sistema Predios.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local VilaModelo = require(ReplicatedStorage.Shared.VilaModelo)
local Hospital = require(script.Parent.Hospital)
local Quartel = require(script.Parent.Quartel)
local Suportes = require(script.Parent.Suportes)

local ACHADOS = {
	{ id = "comida", peso = 2.5, min = 1, max = 2 }, { id = "agua", peso = 2.5, min = 1, max = 2 }, { id = "barra", peso = 1.5, min = 1, max = 3 }, { id = "pano", peso = 1.2, min = 1, max = 4 },
	{ id = "m9", peso = 1.2, min = 8, max = 15 }, { id = "m556", peso = 0.8, min = 8, max = 16 }, { id = "m762", peso = 0.8, min = 8, max = 16 }, { id = "m12", peso = 0.8, min = 3, max = 6 }, { id = "bandagem", peso = 1, min = 1, max = 2 }, { id = "lanterna", peso = 0.4, min = 1, max = 1 },
}

local Vila = {}

-- devolve onde os zumbis nascem e os carros largados
function Vila.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): ({ { pos: Vector3, grande: boolean } }, { CarroModelo.Vaga })
	local ninhos, vagas = Hospital.erguerLugares(pasta, VilaModelo, Quartel.sorteio(ACHADOS), parte, escadaDeMao)
	local pos, giro = VilaModelo.quadro("clube")
	local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
	for _, s in VilaModelo.suportes() do
		local opcoes = if s.jeito == "gancho" then Quartel.ARMAS.leve else Quartel.ARMAS.longa
		Suportes.arma(quadro * s.cf, s.jeito, if s.nasce then Quartel.sorteio(opcoes) else nil, Config.QUARTEL_ARMA_VOLTA)
	end
	return ninhos, vagas
end

return Vila
