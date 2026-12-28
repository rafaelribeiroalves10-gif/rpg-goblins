--!strict
-- Prateleira cheia: dezenas de avisos de "Pegar" a um palmo um do outro, todos na tecla E. Aqui só fica ligado o que
-- está mais perto do meio da tela (o que a câmera olha), entre os que o personagem alcança; os outros ficam com
-- alcance zero, só neste cliente. Vale para tudo que o servidor marca com a etiqueta "Mirado" (Systems/Prateleiras).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Prateleiras = {}

local PASSO = 0.1
local alcances: { [ProximityPrompt]: number } = {} -- o alcance que o servidor deu
local escolhido: ProximityPrompt? = nil

local function entrar(d: Instance)
	if not d:IsA("ProximityPrompt") or alcances[d] then return end
	alcances[d] = d.MaxActivationDistance
	d.MaxActivationDistance = 0
end

local function escolher(): ProximityPrompt?
	local char = Players.LocalPlayer.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	if not raiz or not raiz:IsA("BasePart") or not cam then return nil end
	local aqui, olho, frente = raiz.Position, cam.CFrame.Position, cam.CFrame.LookVector
	local melhor: ProximityPrompt?, nota = nil, -math.huge
	for p, alcance in alcances do
		local b = p.Parent
		if not p.Enabled or not b or not b:IsA("BasePart") then continue end
		local pos = b.Position
		if (pos - aqui).Magnitude > alcance then continue end
		local n = (pos - olho).Unit:Dot(frente) + (if p == escolhido then 0.0004 else 0) -- quem já está fica, no empate
		if n > nota then melhor, nota = p, n end
	end
	return melhor
end

function Prateleiras.start()
	CollectionService:GetInstanceAddedSignal("Mirado"):Connect(entrar)
	CollectionService:GetInstanceRemovedSignal("Mirado"):Connect(function(d) alcances[d :: any] = nil end)
	for _, d in CollectionService:GetTagged("Mirado") do entrar(d) end
	while true do
		task.wait(PASSO)
		local novo = escolher()
		if novo == escolhido then continue end
		local antes = escolhido
		if antes and alcances[antes] then antes.MaxActivationDistance = 0 end
		if novo then novo.MaxActivationDistance = alcances[novo] end
		escolhido = novo
	end
end

return Prateleiras
