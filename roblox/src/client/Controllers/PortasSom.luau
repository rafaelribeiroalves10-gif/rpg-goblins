--!strict
-- Som e movimento das portas, gavetas e tampas (sistema Portas): abre, fecha e zumbi batendo. Olha os atributos "Mexeu", "Aberto" e
-- "Batida" dos modelos com a etiqueta "Abrivel". Trocar os sons: Shared/Sons (porta_* e gaveta).
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local PortasSom = {}

local NOME: { [string]: string } = { madeira = "porta_madeira", metal = "porta_metal", vidro = "porta_vidro", enrolar = "porta_enrolar", papelao = "caixa_papelao" }
local ligados: { [Instance]: { RBXScriptConnection } } = {}

-- cada dobradiça anda até o "Alvo" dela; o servidor confirma o lugar no fim
local function mexer(m: Instance)
	local tempo = m:GetAttribute("Tempo") :: number? or 0.4
	for _, d in m:GetChildren() do
		local alvo = d:GetAttribute("Alvo")
		if d:IsA("BasePart") and typeof(alvo) == "CFrame" then TweenService:Create(d, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = alvo }):Play() end
	end
end
local lado = 1
local function tremer(m: Instance)
	lado = -lado
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("Treme") and m:GetAttribute("Aberto") == false then
			local alvo = d:GetAttribute("Alvo")
			local parada = if typeof(alvo) == "CFrame" then alvo else d.CFrame
			if typeof(alvo) ~= "CFrame" then d:SetAttribute("Alvo", parada) end -- guarda onde é "fechada" (só neste cliente)
			TweenService:Create(d, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { CFrame = parada * CFrame.Angles(0, math.rad(2.5 * lado), 0) }):Play()
		end
	end
end

local function ligar(m: Instance)
	if ligados[m] then return end
	local function onde(): Vector3? return if m:IsA("Model") then m:GetPivot().Position else nil end
	ligados[m] = {
		m:GetAttributeChangedSignal("Mexeu"):Connect(function()
			mexer(m)
			local p = onde()
			local fecha = m:GetAttribute("Aberto") == false
			if p then Audio.tocar(NOME[tostring(m:GetAttribute("Som"))] or "porta_metal", p, { tom = if fecha then 0.86 else 1.04 }) end
		end),
		m:GetAttributeChangedSignal("Batida"):Connect(function()
			tremer(m)
			local p = onde()
			if p then Audio.tocar("porta_batida", p) end
		end),
	}
end

function PortasSom.start()
	CollectionService:GetInstanceAddedSignal("Abrivel"):Connect(ligar)
	CollectionService:GetInstanceRemovedSignal("Abrivel"):Connect(function(m)
		local cs = ligados[m]
		if cs then for _, c in cs do c:Disconnect() end end
		ligados[m] = nil
	end)
	for _, m in CollectionService:GetTagged("Abrivel") do ligar(m) end
end

return PortasSom
