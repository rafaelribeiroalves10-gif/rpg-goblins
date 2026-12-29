--!strict
-- Anima as peças que o servidor manda andar (Systems/Deslizar): porta de carro, tampa de bueiro.
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Deslizar = {}

local ligados: { [Instance]: RBXScriptConnection } = {}

local function andar(p: BasePart)
	local alvo = p:GetAttribute("Alvo")
	if typeof(alvo) ~= "CFrame" then return end
	local cai = p:GetAttribute("Cai") == true
	TweenService:Create(p, TweenInfo.new(p:GetAttribute("Tempo") :: number? or 0.5, Enum.EasingStyle.Quad, if cai then Enum.EasingDirection.In else Enum.EasingDirection.Out), { CFrame = alvo }):Play()
end

local function ligar(p: Instance)
	if ligados[p] or not p:IsA("BasePart") then return end
	ligados[p] = p:GetAttributeChangedSignal("Vez"):Connect(function() andar(p) end)
	andar(p) -- a porta do carro nasce já abrindo
end

function Deslizar.start()
	CollectionService:GetInstanceAddedSignal("Desliza"):Connect(ligar)
	CollectionService:GetInstanceRemovedSignal("Desliza"):Connect(function(p)
		local c = ligados[p]
		if c then c:Disconnect() end
		ligados[p] = nil
	end)
	for _, p in CollectionService:GetTagged("Desliza") do ligar(p) end
end

return Deslizar
