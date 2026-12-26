--!strict
-- Encher um galão com calma: põe o jogador no lugar, avisa os clientes (atributos no personagem; o desenho é do AnimCorpo)
-- e só no fim troca o galão vazio pelo cheio. Andar, pegar arma, rolar, deitar ou a fonte parar de valer cancela, sem gastar
-- nada. Quem chama: Combustivel (bombas do posto) e Tanque (caixa de válvulas do caminhão-tanque).
--   Enchendo (hora do servidor em que começou), EncheLado (1 ou -1), EncheGalao e EncheBerco (CFrame no mundo),
--   EncheGiro (graus do bico no berço), EncheSaida (de onde sai a mangueira)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimGalao = require(ReplicatedStorage.Shared.AnimGalao)
local Config = require(ReplicatedStorage.Shared.Config)
local Inventario = require(script.Parent.Inventario)

local EncherGalao = {}

export type Fonte = {
	raiz: CFrame, galao: CFrame, berco: CFrame, giro: Vector3, saida: Vector3, lado: number,
	vale: () -> boolean, -- ainda dá para encher?
	bico: (boolean) -> (), -- saiu do berço / voltou
	conta: (number) -> (), -- litros que já entraram (só para o visor)
	fim: (boolean) -> (), -- true = encheu: descontar os litros
}

local ATRIBUTOS = { "Enchendo", "EncheLado", "EncheGalao", "EncheBerco", "EncheGiro", "EncheSaida" }
local ATRAPALHA = { "Rolando", "Deitado", "Comendo", "Bebendo", "Curando" }
local LONGE = 2.2 -- studs: andou, parou
local ocupado: { [Player]: boolean } = {}

-- lugar livre de peças com colisão (carro encostado, parede)?
function EncherGalao.livre(raiz: CFrame, char: Model): boolean
	for _, p in workspace:GetPartBoundsInBox(raiz, Vector3.new(1.9, 3.4, 0.9)) do
		if not p.CanCollide or p:IsDescendantOf(char) then continue end
		local m = p:FindFirstAncestorOfClass("Model")
		if not (m and m:FindFirstChildOfClass("Humanoid")) then return false end
	end
	return true
end

-- começa; false = não deu (já avisou o jogador)
function EncherGalao.comecar(j: Player, f: Fonte): boolean
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if ocupado[j] or not char or not hum or hum.Health <= 0 or hum.Sit then return false end
	for _, a in ATRAPALHA do
		if a ~= "Rolando" and char:GetAttribute(a) ~= nil then return false end
	end
	ocupado[j] = true
	hum:UnequipTools()
	char:PivotTo(f.raiz)
	local inicio = workspace:GetServerTimeNow()
	char:SetAttribute("EncheLado", f.lado)
	char:SetAttribute("EncheGalao", f.galao)
	char:SetAttribute("EncheBerco", f.berco)
	char:SetAttribute("EncheGiro", f.giro)
	char:SetAttribute("EncheSaida", f.saida)
	char:SetAttribute("Enchendo", inicio) -- por último: é o que liga a animação
	task.spawn(function()
		local fora, deu = false, false
		while true do
			task.wait(0.1)
			local s = workspace:GetServerTimeNow() - inicio
			if not j.Parent or j.Character ~= char or not char.Parent or hum.Health <= 0 or hum.Sit or not f.vale() then break end
			if s > 0.8 and ((char:GetPivot().Position - f.raiz.Position) * Vector3.new(1, 0, 1)).Magnitude > LONGE then break end
			if char:FindFirstChildOfClass("Tool") then break end
			local para = false
			for _, a in ATRAPALHA do
				local v = char:GetAttribute(a)
				if v ~= nil and (a ~= "Rolando" or (v :: number) >= inicio) then para = true end -- "Rolando" fica com a hora do último rolamento
			end
			if para then break end
			local quer = s >= AnimGalao.PEGA and s < AnimGalao.DEVOLVE
			if quer ~= fora then
				fora = quer
				f.bico(fora)
			end
			if s >= AnimGalao.ENCAIXA then f.conta(math.clamp((s - AnimGalao.ENCAIXA) / Config.GALAO_ENCHE, 0, 1) * Config.GALAO_LITROS) end
			if s >= AnimGalao.TEMPO then
				deu = true
				break
			end
		end
		for _, a in ATRIBUTOS do char:SetAttribute(a, nil) end
		ocupado[j] = nil
		if fora then f.bico(false) end
		deu = deu and Inventario.remover(j, "galao", 1)
		f.fim(deu)
		if deu then
			if Inventario.adicionar(j, "gasolina", 1) < 1 then Inventario.largarNoChao((f.raiz * CFrame.new(0, 0, -2)).Position, "gasolina", 1) end
			Inventario.aviso(j, "GALÃO CHEIO: USE PERTO DE UM VEÍCULO")
		elseif j.Parent then
			Inventario.aviso(j, "PAROU DE ENCHER O GALÃO")
		end
	end)
	return true
end

return EncherGalao
