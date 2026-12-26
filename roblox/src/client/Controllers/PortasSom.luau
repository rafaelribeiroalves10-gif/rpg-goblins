--!strict
-- Som das portas, gavetas e tampas (sistema Portas): abre, fecha e zumbi batendo. Olha os atributos "Mexeu", "Aberto" e
-- "Batida" dos modelos com a etiqueta "Abrivel". Trocar os sons: Shared/Sons (porta_* e gaveta).
local CollectionService = game:GetService("CollectionService")
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local PortasSom = {}

local NOME: { [string]: string } = { madeira = "porta_madeira", metal = "porta_metal", vidro = "porta_vidro", enrolar = "porta_enrolar", papelao = "caixa_papelao" }
local ligados: { [Instance]: { RBXScriptConnection } } = {}

local function ligar(m: Instance)
	if ligados[m] then return end
	local function onde(): Vector3? return if m:IsA("Model") then m:GetPivot().Position else nil end
	ligados[m] = {
		m:GetAttributeChangedSignal("Mexeu"):Connect(function()
			local p = onde()
			local fecha = m:GetAttribute("Aberto") == false
			if p then Audio.tocar(NOME[tostring(m:GetAttribute("Som"))] or "porta_metal", p, { tom = if fecha then 0.86 else 1.04 }) end
		end),
		m:GetAttributeChangedSignal("Batida"):Connect(function()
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
