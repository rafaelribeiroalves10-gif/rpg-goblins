--!strict
-- Monta o hospital (Shared/HospitalModelo) na RUA DO HOSPITAL: prédio, móveis, luzes, loot e os armários de remédio que
-- funcionam. Chamado pelo sistema Predios, do mesmo jeito que o Quartel (de onde vêm os sorteios e a montagem de móveis).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CarroModelo = require(ReplicatedStorage.Shared.CarroModelo)
local FabricaModelo = require(ReplicatedStorage.Shared.FabricaModelo)
local HospitalModelo = require(ReplicatedStorage.Shared.HospitalModelo)
local Inventario = require(script.Parent.Inventario)
local Portas = require(script.Parent.Portas)
local Porte = require(script.Parent.Porte)
local Prateleiras = require(script.Parent.Prateleiras)
local Quartel = require(script.Parent.Quartel)

local Hospital = {}

type Sorteio = () -> (string, number)
type Ninhos = { { pos: Vector3, grande: boolean } }

-- ergue um modelo do feitio do hospital (a fábrica e o ferro-velho também usam); `achados` = o que nasce nos pontos de
-- suprimentos. Devolve onde os zumbis nascem e os carros largados.
function Hospital.erguer(pasta: Instance, nome: string, h: HospitalModelo.Modelo, pos: Vector3, giro: number, achados: Sorteio, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): (Ninhos, { CarroModelo.Vaga })
	local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
	local m = Instance.new("Model")
	m.Name = nome
	for _, cx in h.solido do parte(m, cx, Vector3.zero, true, quadro) end
	for _, cx in h.visual do parte(m, cx, Vector3.zero, false, quadro) end
	for _, cx in h.escadas do escadaDeMao(m, cx, Vector3.zero, quadro) end
	Quartel.mobiliar(m, h.inclinado, quadro)
	local controles = Portas.montar(m, h.abrir, quadro)
	if h.produtos then Prateleiras.montar(m, h.produtos, controles, quadro) end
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
	for _, l in h.suprimentos do Inventario.pilhaFixa(quadro * l, achados, Config.QUARTEL_LOOT_VOLTA) end
	for _, l in h.armas do Porte.armaFixa(quadro * l, Quartel.sorteio(Quartel.ARMAS.leve), Config.QUARTEL_ARMA_VOLTA) end
	Quartel.prateleiras(h.remedios, controles, quadro)
	local vagas: { CarroModelo.Vaga } = {}
	for _, v in h.vagas do
		local n = table.clone(v)
		n.centro, n.bau, n.frente, n.tras, n.giro = quadro * v.centro, quadro * v.bau, quadro * v.frente, quadro * v.tras, giro
		table.insert(vagas, n)
	end
	local ninhos: Ninhos = {}
	for _, n in h.ninhos do table.insert(ninhos, { pos = quadro * n.pos, grande = n.grande }) end
	return ninhos, vagas
end

-- ergue todos os LUGARES de um modelo (FabricaModelo, AvenidaModelo)
type Lugares = { LUGARES: { [string]: FabricaModelo.Lugar }, quadro: (string) -> (Vector3, number), montar: (string) -> HospitalModelo.Modelo }
function Hospital.erguerLugares(pasta: Instance, modelo: Lugares, achados: Sorteio, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): (Ninhos, { CarroModelo.Vaga })
	local ninhos: Ninhos = {}
	local vagas: { CarroModelo.Vaga } = {}
	for qual, g in modelo.LUGARES do
		local pos, giro = modelo.quadro(qual)
		local n, v = Hospital.erguer(pasta, g.nome, modelo.montar(qual), pos, giro, achados, parte, escadaDeMao)
		table.move(n, 1, #n, #ninhos + 1, ninhos)
		table.move(v, 1, #v, #vagas + 1, vagas)
	end
	return ninhos, vagas
end

function Hospital.montar(pasta: Instance, parte: Quartel.Peca, escadaDeMao: Quartel.Escada): (Ninhos, { CarroModelo.Vaga })
	local pos, giro = HospitalModelo.quadro()
	return Hospital.erguer(pasta, "Hospital", HospitalModelo.montar(), pos, giro, Quartel.sorteio(Quartel.SUPRIMENTOS), parte, escadaDeMao)
end

return Hospital
