--!strict
-- Oficina das armas: põe e tira acessórios (decidido NO SERVIDOR). O cliente manda (tipo da arma, encaixe, "por"
-- com o id do acessório do inventário, ou "tirar"). Pôr gasta o item do inventário (se já tinha outro no encaixe,
-- ele volta para o inventário); tirar devolve para o inventário ou, se não couber, larga no chão.
-- Não mexe em arma no meio da recarga.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Acessorios = require(Shared.Acessorios)
local Itens = require(Shared.Itens)
local Rede = require(script.Parent.Rede)
local Armas = require(script.Parent.Armas)
local Inventario = require(script.Parent.Inventario)
local Porte = require(script.Parent.Porte)

local Oficina = {}

-- a arma `tipo` do jogador (na mão, na barra ou guardada enquanto a mão está presa)
local function armaDe(j: Player, tipo: string): Tool?
	local lugares: { Instance } = {}
	if j.Character then table.insert(lugares, j.Character) end
	for _, nome in { "Backpack", "ArmasGuardadas" } do
		local f = j:FindFirstChild(nome)
		if f then table.insert(lugares, f) end
	end
	for _, lugar in lugares do
		for _, t in lugar:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Tipo") == tipo then return t end
		end
	end
	return nil
end

local function devolver(j: Player, id: string)
	if Inventario.adicionar(j, id, 1) >= 1 then return end
	local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
	if raiz and raiz:IsA("BasePart") then
		Inventario.largarNoChao(raiz.Position + raiz.CFrame.LookVector * 3, id, 1)
		Inventario.aviso(j, "INVENTÁRIO CHEIO: O ACESSÓRIO FICOU NO CHÃO")
	end
end

local function mexer(j: Player, tipo: any, slot: any, acao: any, id: any)
	if typeof(tipo) ~= "string" or typeof(slot) ~= "string" then return end
	local encaixes = Acessorios.ENCAIXES[tipo]
	if not encaixes or not encaixes[slot] then return end
	local tool = armaDe(j, tipo)
	if not tool then return end
	if tool:GetAttribute("Recarregando") then
		Inventario.aviso(j, "ESPERE A RECARGA TERMINAR")
		return
	end
	local atual = tool:GetAttribute("Acc_" .. slot) :: string?
	if acao == "tirar" then
		if not atual then return end
		tool:SetAttribute("Acc_" .. slot, nil)
		if atual == "lanterna" then tool:SetAttribute("LanternaLigada", nil) end
		Armas.montarAcessorios(tool)
		Porte.atualizar(j)
		devolver(j, atual)
		Inventario.aviso(j, `{string.upper(Acessorios.DEFS[atual].nome)} TIRADO`)
	elseif acao == "por" then
		if typeof(id) ~= "string" then return end
		local a = Acessorios.DEFS[id]
		local item = Itens.POR_ID[id]
		if not a or not item or a.slot ~= slot then return end
		if Inventario.contar(j, id) < 1 then
			Inventario.aviso(j, `SEM {string.upper(a.nome)} NO INVENTÁRIO`)
			return
		end
		Inventario.remover(j, id, 1)
		tool:SetAttribute("Acc_" .. slot, id)
		Armas.montarAcessorios(tool)
		Porte.atualizar(j)
		if atual then devolver(j, atual) end
		Inventario.aviso(j, `{string.upper(a.nome)} INSTALADO`)
	end
end

function Oficina.init()
	Rede.on("Acessorio", 0.2, mexer)
end

return Oficina
