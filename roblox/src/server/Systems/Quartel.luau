--!strict
-- Monta o quartel (Shared/QuartelModelo) no fim da RUA DO QUARTEL, com o loot separado por tipo: armas que nascem de
-- novo no mesmo lugar, munição, curas, suprimentos e acessórios. Chamado pelo sistema Predios (que sabe fazer as
-- peças e guarda os ninhos).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local QuartelModelo = require(ReplicatedStorage.Shared.QuartelModelo)
local Inventario = require(script.Parent.Inventario)
local Porte = require(script.Parent.Porte)

type Opcao = { id: string, peso: number, min: number, max: number }

local MUNICAO: { Opcao } = {
	{ id = "m9", peso = 2, min = 15, max = 30 }, { id = "m40", peso = 1.5, min = 10, max = 20 }, { id = "m556", peso = 3, min = 20, max = 40 },
	{ id = "m762", peso = 3, min = 20, max = 40 }, { id = "m12", peso = 2, min = 6, max = 12 }, { id = "foguete", peso = 0.4, min = 1, max = 1 }, { id = "missil", peso = 0.2, min = 1, max = 1 },
}
local CURAS: { Opcao } = {
	{ id = "bandagem", peso = 3, min = 2, max = 4 }, { id = "remedio", peso = 2, min = 1, max = 3 }, { id = "antibiotico", peso = 2, min = 1, max = 2 },
	{ id = "kit", peso = 1.8, min = 1, max = 1 }, { id = "soro", peso = 0.4, min = 1, max = 1 },
}
local SUPRIMENTOS: { Opcao } = {
	{ id = "comida", peso = 3, min = 1, max = 3 }, { id = "agua", peso = 3, min = 1, max = 3 }, { id = "barra", peso = 2, min = 2, max = 4 }, { id = "bolacha", peso = 1.5, min = 1, max = 2 },
	{ id = "reparo", peso = 1.5, min = 1, max = 1 }, { id = "sucata", peso = 1, min = 4, max = 8 }, { id = "pano", peso = 1, min = 3, max = 6 }, { id = "metralhadora", peso = 0.15, min = 1, max = 1 },
}
local ACESSORIOS: { Opcao } = {
	{ id = "mira_ponto", peso = 2, min = 1, max = 1 }, { id = "luneta", peso = 1, min = 1, max = 1 }, { id = "silenciador", peso = 1, min = 1, max = 1 },
	{ id = "lanterna", peso = 1.5, min = 1, max = 1 }, { id = "empunhadura", peso = 2, min = 1, max = 1 }, { id = "carregador_ext", peso = 1.5, min = 1, max = 1 },
}
local ARMAS: { [string]: { Opcao } } = {
	leve = { { id = "pistola", peso = 3, min = 1, max = 1 }, { id = "pistola40", peso = 2, min = 1, max = 1 } },
	longa = { { id = "fuzil", peso = 3, min = 1, max = 1 }, { id = "ia2", peso = 3, min = 1, max = 1 }, { id = "escopeta", peso = 2, min = 1, max = 1 } },
	pesada = { { id = "sniper", peso = 4, min = 1, max = 1 }, { id = "bazuca", peso = 2, min = 1, max = 1 }, { id = "giratoria", peso = 1.5, min = 1, max = 1 }, { id = "teleguiada", peso = 1, min = 1, max = 1 } },
	granada = { { id = "granada", peso = 1, min = 1, max = 3 } },
}

local rng = Random.new()
local function sorteio(lista: { Opcao }): () -> (string, number)
	return function(): (string, number)
		local total = 0
		for _, o in lista do total += o.peso end
		local r = rng:NextNumber(0, total)
		for _, o in lista do
			r -= o.peso
			if r <= 0 then return o.id, rng:NextInteger(o.min, o.max) end
		end
		return lista[1].id, lista[1].min
	end
end

local Quartel = {}

type Peca = (pai: Instance, cx: any, base: Vector3, colide: boolean, giro: CFrame?) -> ()
type Escada = (m: Instance, cx: any, pos: Vector3, giro: CFrame?) -> ()

-- devolve onde os zumbis nascem
function Quartel.montar(pasta: Instance, parte: Peca, escadaDeMao: Escada): { { pos: Vector3, grande: boolean } }
	local pos, giro = QuartelModelo.quadro()
	local quadro = CFrame.new(pos) * CFrame.Angles(0, giro, 0)
	local q = QuartelModelo.montar()
	local m = Instance.new("Model")
	m.Name = "Quartel"
	for _, cx in q.solido do parte(m, cx, Vector3.zero, true, quadro) end
	for _, cx in q.visual do parte(m, cx, Vector3.zero, false, quadro) end
	for _, cx in q.escadas do escadaDeMao(m, cx, Vector3.zero, quadro) end
	for _, cx in q.grade do -- segura o corpo; tiro, mira e câmera passam
		local p = Instance.new("Part")
		p.Name = "Grade"
		p.Anchored = true
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = cx.s
		p.CFrame = quadro * CFrame.new(cx.o + cx.s / 2)
		p.Parent = m
	end
	m.Parent = pasta
	local function pilhas(lista: { Vector3 }, opcoes: { Opcao })
		local s = sorteio(opcoes)
		for _, l in lista do Inventario.pilhaFixa(quadro * l, s, Config.QUARTEL_LOOT_VOLTA) end
	end
	pilhas(q.municao, MUNICAO)
	pilhas(q.curas, CURAS)
	pilhas(q.suprimentos, SUPRIMENTOS)
	pilhas(q.acessorios, ACESSORIOS)
	for _, a in q.armas do
		Porte.armaFixa(quadro * a.pos, sorteio(ARMAS[a.grupo]), if a.grupo == "pesada" then Config.QUARTEL_PESADA_VOLTA else Config.QUARTEL_ARMA_VOLTA)
	end
	local ninhos: { { pos: Vector3, grande: boolean } } = {}
	for _, n in q.ninhos do table.insert(ninhos, { pos = quadro * n.pos, grande = n.grande }) end
	return ninhos
end

return Quartel
