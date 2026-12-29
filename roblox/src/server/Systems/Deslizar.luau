--!strict
-- Peça ancorada que vai de um lugar a outro (porta de carro, tampa de bueiro). Quem anima é cada cliente
-- (Controllers/Deslizar), liso; o servidor diz para onde e só põe a peça no lugar quando termina.
local CollectionService = game:GetService("CollectionService")

local Deslizar = {}

local vez: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any

-- `cai`: começa devagar e termina rápido (fechar); senão, o contrário (abrir)
function Deslizar.mover(p: BasePart, alvo: CFrame, tempo: number, cai: boolean?)
	local minha = (vez[p] or 0) + 1
	vez[p] = minha
	p:SetAttribute("Alvo", alvo)
	p:SetAttribute("Tempo", tempo)
	p:SetAttribute("Cai", cai == true)
	p:SetAttribute("Vez", minha) -- por último: é o que dispara o movimento no cliente
	if not CollectionService:HasTag(p, "Desliza") then CollectionService:AddTag(p, "Desliza") end
	task.delay(tempo + 0.05, function()
		if vez[p] == minha and p.Parent then p.CFrame = alvo end
	end)
end

return Deslizar
