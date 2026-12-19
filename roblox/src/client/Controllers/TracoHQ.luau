--!strict
-- Traço de nanquim do estilo quadrinho/mangá (só no cliente): cada bloco perto da câmera ganha uma linha preta em
-- cada uma das 12 quinas — o rosto (olhos, boca), a roupa, as armas, os zumbis, a moto, as paredes — como se cada
-- peça tivesse sido desenhada a caneta. O Roblox não deixa fazer filtro de tela (shader), então a linha é feita
-- de peças finas de verdade: ficam atrás de parede quando têm que ficar e acompanham quem anda (soldadas).
--   * só no raio TRACO_RAIO em volta da câmera e no máximo MAX_PECAS blocos (as pessoas e zumbis primeiro);
--   * a espessura acompanha o tamanho do bloco (olho = linha fina, parede = linha grossa);
--   * no estilo NORMAL (tecla K) some tudo.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local EstiloHQ = require(script.Parent:WaitForChild("EstiloHQ") :: ModuleScript) :: any

local TracoHQ = {}

local jogador = Players.LocalPlayer
local RAIO = 46 -- studs em volta do foco da câmera
local MAX_PECAS = 420 -- blocos com traço ao mesmo tempo (12 linhas cada)
local NOVAS_POR_VEZ = 90 -- blocos novos por atualização (para não engasgar andando)
local TINTA = Color3.fromRGB(43, 28, 20) -- marrom bem escuro: traço mais macio que o preto

local pasta: Folder
local tracos: { [BasePart]: { BasePart } } = {}
local quantos = 0

local function apagar(p: BasePart)
	local l = tracos[p]
	if not l then return end
	for _, b in l do b:Destroy() end
	tracos[p] = nil
	quantos -= 1
end

local function apagarTudo()
	for p in tracos do apagar(p) end
	pasta:ClearAllChildren()
	table.clear(tracos)
	quantos = 0
end

-- as 12 quinas de um bloco: 4 em cada eixo
local function desenhar(p: BasePart)
	local s = p.Size
	local maior = math.max(s.X, s.Y, s.Z)
	local t = math.clamp(maior * 0.022, 0.025, 0.09)
	local cf = p.CFrame
	local solto = not p.Anchored
	local l: { BasePart } = {}
	local function barra(tam: Vector3, off: Vector3)
		local b = Instance.new("Part")
		b.Name = "Traco"
		b.Size = tam
		b.Color = TINTA
		b.Material = Enum.Material.SmoothPlastic
		b.CanCollide = false
		b.CanQuery = false
		b.CanTouch = false
		b.CastShadow = false
		b.TopSurface = Enum.SurfaceType.Smooth
		b.BottomSurface = Enum.SurfaceType.Smooth
		b.CFrame = cf * CFrame.new(off)
		if solto then
			b.Anchored = false
			b.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0 = p
			w.Part1 = b
			w.Parent = b
		else
			b.Anchored = true
		end
		b.Parent = pasta
		table.insert(l, b)
	end
	local hx, hy, hz = s.X / 2, s.Y / 2, s.Z / 2
	for _, a in { -1, 1 } do
		for _, c in { -1, 1 } do
			barra(Vector3.new(s.X + t, t, t), Vector3.new(0, a * hy, c * hz))
			barra(Vector3.new(t, s.Y + t, t), Vector3.new(a * hx, 0, c * hz))
			barra(Vector3.new(t, t, s.Z + t), Vector3.new(a * hx, c * hy, 0))
		end
	end
	tracos[p] = l
	quantos += 1
end

local function serve(p: BasePart): boolean
	if not p:IsA("Part") or p.Shape ~= Enum.PartType.Block then return false end
	if p.Transparency > 0.6 or p.Name == "Traco" or p.Name == "Feixe" then return false end
	local s = p.Size
	local maior = math.max(s.X, s.Y, s.Z)
	return maior >= 0.12 and maior < 160 and p.Material ~= Enum.Material.Neon
end

-- o que deveria ter traço agora: os blocos dos personagens, zumbis, veículos e itens perto (são visuais, sem
-- CanQuery, então vêm pelas tags e pastas) e as peças do mapa no raio (consulta espacial)
local function escolher(foco: Vector3): { BasePart }
	local lista: { { p: BasePart, d: number } } = {}
	local vistos: { [BasePart]: boolean } = {}
	local function por(p: BasePart, bonus: number)
		if vistos[p] or not serve(p) then return end
		vistos[p] = true
		local d = (p.Position - foco).Magnitude
		if d <= RAIO then table.insert(lista, { p = p, d = d - bonus }) end
	end
	local function modelo(m: Instance, bonus: number)
		local raiz = if m:IsA("BasePart") then m else (m :: any).PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
		if not raiz or not raiz:IsA("BasePart") or (raiz.Position - foco).Magnitude > RAIO + 10 then return end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then por(d, bonus) end
		end
	end
	local cam = workspace.CurrentCamera
	for _, pl in Players:GetPlayers() do
		local c = pl.Character
		if c then
			local cab = c:FindFirstChild("Head")
			local primeira = pl == jogador and cab and cab:IsA("BasePart") and (cam.CFrame.Position - cab.Position).Magnitude < 1.5
			if not primeira then modelo(c, 1000) end
		end
	end
	for _, tag in { "Zumbi", "Moto", "Viatura" } do
		for _, m in CollectionService:GetTagged(tag) do modelo(m, if tag == "Zumbi" then 900 else 500) end
	end
	for _, nome in { "Itens", "ArmasNoChao", "Porte" } do
		local f = workspace:FindFirstChild(nome)
		if f then
			for _, b in f:GetChildren() do modelo(b, 400) end
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { pasta }
	for _, p in workspace:GetPartBoundsInRadius(foco, RAIO, op) do por(p, 0) end
	table.sort(lista, function(a, b) return a.d < b.d end)
	local r: { BasePart } = {}
	for i = 1, math.min(MAX_PECAS, #lista) do r[i] = lista[i].p end
	return r
end

local function atualizar()
	if EstiloHQ.modo() == "normal" then
		if quantos > 0 then apagarTudo() end
		return
	end
	local cam = workspace.CurrentCamera
	local char = jogador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local foco = if raiz and raiz:IsA("BasePart") then raiz.Position else cam.Focus.Position
	local querem = escolher(foco)
	local fica: { [BasePart]: boolean } = {}
	for _, p in querem do fica[p] = true end
	for p in tracos do
		-- saiu do raio, sumiu, mexeu de tamanho ou (se ancorado) de lugar: refaz
		if not fica[p] or not p.Parent then apagar(p) end
	end
	local novas = 0
	for _, p in querem do
		if not tracos[p] then
			desenhar(p)
			novas += 1
			if novas >= NOVAS_POR_VEZ then break end
		end
	end
end

function TracoHQ.init()
	pasta = Instance.new("Folder")
	pasta.Name = "TracosHQ"
	pasta.Parent = workspace
end

function TracoHQ.start()
	task.spawn(function()
		while true do
			task.wait(0.35)
			local ok, erro = pcall(atualizar :: any)
			if not ok then warn("[TracoHQ] " .. tostring(erro)) end
		end
	end)
end

return TracoHQ
