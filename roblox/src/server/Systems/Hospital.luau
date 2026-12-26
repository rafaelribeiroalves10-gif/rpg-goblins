--!strict
-- Monta o hospital (Shared/HospitalModelo) na RUA DO HOSPITAL: prédio, móveis, luzes, loot e os armários de remédio que
-- funcionam. Chamado pelo sistema Predios, do mesmo jeito que o Quartel (de onde vêm os sorteios e a montagem de móveis).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local HospitalModelo = require(ReplicatedStorage.Shared.HospitalModelo)
local Inventario = require(script.Parent.Inventario)
local Porte = require(script.Parent.Porte)
local Quartel = require(script.Parent.Quartel)
local Suportes = require(script.Parent.Suportes)

local Hospital = {}

-- devolve onde os zumbis nascem e os carros largados
function Hospital.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): ({ { pos: Vector3, grande: boolean } }, { CarroModelo.Vaga })
	local pos, giro = HospitalModelo.quadro()
	local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
	local h = HospitalModelo.montar()
	local m = Instance.new("Model")
	m.Name = "Hospital"
	for _, cx in h.solido do parte(m, cx, Vector3.zero, true, quadro) end
	for _, cx in h.visual do parte(m, cx, Vector3.zero, false, quadro) end
	for _, cx in h.escadas do escadaDeMao(m, cx, Vector3.zero, quadro) end
	Quartel.mobiliar(m, h.inclinado, quadro)
	for _, l in h.luzes do -- luz de emergência
		local p = Instance.new("Part")
		p.Name = "Luz"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.one * 0.2
		p.CFrame = quadro * CFrame.new(l)
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(214, 236, 226)
		pl.Brightness = 0.9
		pl.Range = 26
		pl.Parent = p
		p.Parent = m
	end
	m.Parent = pasta
	for _, l in h.curas do Inventario.pilhaFixa(quadro * l, Quartel.sorteio(Quartel.CURAS), Config.QUARTEL_LOOT_VOLTA) end
	for _, l in h.suprimentos do Inventario.pilhaFixa(quadro * l, Quartel.sorteio(Quartel.SUPRIMENTOS), Config.QUARTEL_LOOT_VOLTA) end
	for _, l in h.armas do Porte.armaFixa(quadro * l, Quartel.sorteio(Quartel.ARMAS.leve), Config.QUARTEL_ARMA_VOLTA) end
	for _, v in h.remedios do Suportes.remedio(quadro * v.cf, v.id, v.nasce, Config.QUARTEL_LOOT_VOLTA) end
	local vagas: { CarroModelo.Vaga } = {}
	for _, v in h.vagas do
		local n = table.clone(v)
		n.centro, n.bau, n.frente, n.tras, n.giro = quadro * v.centro, quadro * v.bau, quadro * v.frente, quadro * v.tras, giro
		table.insert(vagas, n)
	end
	local ninhos: { { pos: Vector3, grande: boolean } } = {}
	for _, n in h.ninhos do table.insert(ninhos, { pos = quadro * n.pos, grande = n.grande }) end
	return ninhos, vagas
end

return Hospital
