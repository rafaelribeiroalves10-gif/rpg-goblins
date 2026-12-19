--!strict
-- Estilo HQ / mangá (só no cliente, cada jogador escolhe com K):
--   HQ (padrão): cores chapadas e fortes, como quadrinho — as texturas dos materiais viram cor lisa
--     (SmoothPlastic; vidro, neon e água ficam), contraste alto, sombra dura em blocos (Lighting Voxel, no
--     default.project.json) e CONTORNO DE TINTA preto nas coisas perto (pessoas, zumbis, moto, viatura, itens no
--     chão e o prédio mais perto), com Highlight. Onomatopeias em letra pixelada: BANG!, BLAM!, TRA-TA-TA!,
--     POW!, SLASH!, BOOOM!, GRRAAH! (zumbi acordando). Moldura de quadro de HQ na borda da tela.
--   MANGÁ: igual, em preto e branco com contraste de nanquim e onomatopeias pretas e brancas.
--   NORMAL: desliga tudo (materiais e cores originais do Roblox).
-- O Roblox não deixa trocar o shader nem baixar a resolução: o "pixelado" vem dos blocos dos modelos, da sombra
-- em blocos e das letras pixeladas; o resto é cor, contraste e contorno.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")

local EstiloHQ = {}

export type Modo = "hq" | "manga" | "normal"
local MODOS: { Modo } = { "hq", "manga", "normal" }
local NOME_MODO = { hq = "ESTILO: QUADRINHO", manga = "ESTILO: MANGÁ (P&B)", normal = "ESTILO: NORMAL" }

local jogador = Players.LocalPlayer
local modo: Modo = "hq"
local cor: ColorCorrectionEffect
local moldura: ScreenGui
local avisoTxt: TextLabel
local pastaOnoma: Folder

-- ===================== materiais chapados =====================
local MANTER: { [Enum.Material]: boolean } = {
	[Enum.Material.Neon] = true, [Enum.Material.Glass] = true, [Enum.Material.ForceField] = true,
	[Enum.Material.SmoothPlastic] = true, [Enum.Material.Water] = true,
}
local originais: { [BasePart]: Enum.Material } = setmetatable({}, { __mode = "k" }) :: any
local fila: { BasePart } = {}

local function achatar(p: BasePart)
	if MANTER[p.Material] or originais[p] then return end
	originais[p] = p.Material
	p.Material = Enum.Material.SmoothPlastic
end

local function restaurarTudo()
	for p, m in originais do
		if p.Parent then p.Material = m end
	end
	table.clear(originais)
	table.clear(fila)
end

local function enfileirar(d: Instance)
	if d:IsA("BasePart") then table.insert(fila, d) end
end

-- ===================== contorno de tinta (Highlight, no máximo 31 por cliente) =====================
local MAX_CONTORNOS = 28
local contornos: { Highlight } = {}
local RAIO_CONTORNO = 140

local function candidatos(origem: Vector3): { { alvo: Instance, d: number } }
	local r: { { alvo: Instance, d: number } } = {}
	local function por(alvo: Instance, pos: Vector3, peso: number?)
		local d = (pos - origem).Magnitude
		if d <= RAIO_CONTORNO * (peso or 1) then table.insert(r, { alvo = alvo, d = d / (peso or 1) }) end
	end
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local raiz = c and c:FindFirstChild("HumanoidRootPart")
		if c and raiz and raiz:IsA("BasePart") then por(c, raiz.Position, if p == jogador then 10 else 1.5) end
	end
	for _, tag in { "Zumbi", "Moto", "Viatura" } do
		for _, m in CollectionService:GetTagged(tag) do
			if m:IsA("Model") then
				local pp = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart", true)
				if pp and pp:IsA("BasePart") then por(m, pp.Position, if tag == "Zumbi" then 1.2 else 1) end
			end
		end
	end
	for _, nome in { "Itens", "ArmasNoChao" } do
		local f = workspace:FindFirstChild(nome)
		if f then
			for _, b in f:GetChildren() do
				if b:IsA("BasePart") then por(b, b.Position, if b:GetAttribute("Raridade") then 0.6 else 0.3) end
			end
		end
	end
	-- os prédios inteiros (o contorno pega a silhueta): só os dois mais perto
	local predios = workspace:FindFirstChild("Predios")
	if predios then
		local lista: { { alvo: Instance, d: number } } = {}
		for _, m in predios:GetChildren() do
			if m:IsA("Model") and m.Name ~= "Cidade" then
				local ok, cf, tam = pcall(m.GetBoundingBox, m)
				if ok then
					local d = math.max(0, (cf.Position - origem).Magnitude - (tam :: Vector3).Magnitude / 2)
					if d < 150 then table.insert(lista, { alvo = m, d = d }) end
				end
			end
		end
		table.sort(lista, function(a, b) return a.d < b.d end)
		for i = 1, math.min(2, #lista) do table.insert(r, { alvo = lista[i].alvo, d = 60 + i }) end
	end
	table.sort(r, function(a, b) return a.d < b.d end)
	return r
end

local function atualizarContornos()
	local cam = workspace.CurrentCamera
	if modo == "normal" then
		for _, h in contornos do h.Adornee = nil; h.Enabled = false end
		return
	end
	local lista = candidatos(cam.Focus.Position)
	for i, h in contornos do
		local c = lista[i]
		h.OutlineColor = if modo == "manga" then Color3.fromRGB(20, 20, 20) else Color3.fromRGB(43, 28, 20)
		if c then
			if h.Adornee ~= c.alvo then h.Adornee = c.alvo end
			h.Enabled = true
		else
			h.Adornee = nil
			h.Enabled = false
		end
	end
end

-- ===================== onomatopeias =====================
local ultimaOnoma: { [any]: number } = {}

-- texto de quadrinho no mundo em `pos` (some sozinho); `chave` evita repetir o mesmo som muito rápido
function EstiloHQ.onomatopeia(pos: Vector3, texto: string, corTexto: Color3?, tamanho: number?, chave: any?)
	if modo == "normal" then return end
	local cam = workspace.CurrentCamera
	if (cam.CFrame.Position - pos).Magnitude > 120 then return end
	local agora = os.clock()
	if chave ~= nil then
		if agora - (ultimaOnoma[chave] or 0) < 0.35 then return end
		ultimaOnoma[chave] = agora
	end
	local tam = tamanho or 1
	local ancora = Instance.new("Part")
	ancora.Anchored = true
	ancora.CanCollide = false
	ancora.CanQuery = false
	ancora.CanTouch = false
	ancora.Transparency = 1
	ancora.Size = Vector3.one * 0.2
	ancora.CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 1.2, 0.8, (math.random() - 0.5) * 1.2))
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(7 * tam, 2.4 * tam)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = ancora
	local txt = Instance.new("TextLabel")
	txt.BackgroundTransparency = 1
	txt.AnchorPoint = Vector2.new(0.5, 0.5)
	txt.Position = UDim2.fromScale(0.5, 0.5)
	txt.Size = UDim2.fromScale(0.2, 0.2)
	txt.Font = Enum.Font.Arcade
	txt.TextScaled = true
	txt.Text = texto
	txt.Rotation = math.random(-14, 14)
	local manga = modo == "manga"
	txt.TextColor3 = if manga then Color3.new(1, 1, 1) else (corTexto or Color3.fromRGB(255, 214, 40))
	local borda = Instance.new("UIStroke")
	borda.Color = Color3.new(0, 0, 0)
	borda.Thickness = 3
	borda.Parent = txt
	txt.Parent = bb
	bb.Parent = ancora
	ancora.Parent = pastaOnoma
	-- pula grande e encolhe um pouco, depois sobe sumindo
	TweenService:Create(txt, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	task.delay(0.35, function()
		if not ancora.Parent then return end
		TweenService:Create(txt, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(borda, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		TweenService:Create(ancora, TweenInfo.new(0.4), { CFrame = ancora.CFrame + Vector3.new(0, 1.2, 0) }):Play()
	end)
	Debris:AddItem(ancora, 0.9)
end

-- ===================== moldura de quadro de HQ =====================
local function criarMoldura()
	moldura = Instance.new("ScreenGui")
	moldura.Name = "MolduraHQ"
	moldura.IgnoreGuiInset = true
	moldura.ResetOnSpawn = false
	moldura.DisplayOrder = -5 -- embaixo do HUD
	local q = Instance.new("Frame")
	q.BackgroundTransparency = 1
	q.Size = UDim2.fromScale(1, 1)
	q.Parent = moldura
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(0, 0, 0)
	s.Thickness = 7
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = q
	-- cantos em degrau (pixel)
	for _, c in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.AnchorPoint = c
		f.Position = UDim2.fromScale(c.X, c.Y)
		f.Size = UDim2.fromOffset(18, 18)
		f.Parent = q
	end
	avisoTxt = Instance.new("TextLabel")
	avisoTxt.BackgroundColor3 = Color3.new(1, 1, 1)
	avisoTxt.BorderSizePixel = 0
	avisoTxt.AnchorPoint = Vector2.new(0.5, 0)
	avisoTxt.Position = UDim2.new(0.5, 0, 0, 22)
	avisoTxt.Size = UDim2.fromOffset(320, 34)
	avisoTxt.Font = Enum.Font.Arcade
	avisoTxt.TextSize = 22
	avisoTxt.TextColor3 = Color3.new(0, 0, 0)
	avisoTxt.Visible = false
	local sa = Instance.new("UIStroke")
	sa.Color = Color3.new(0, 0, 0)
	sa.Thickness = 3
	sa.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	sa.Parent = avisoTxt
	avisoTxt.Parent = moldura -- legenda de quadrinho (caixa branca com borda preta)
	moldura.Parent = jogador:WaitForChild("PlayerGui")
end

-- ===================== troca de modo =====================
local function aplicar()
	local ligado = modo ~= "normal"
	cor.Enabled = ligado
	if modo == "hq" then
		cor.Contrast = 0.12 -- suave: cor limpa e quente, sem contraste duro
		cor.Saturation = 0.22
		cor.Brightness = 0.04
		cor.TintColor = Color3.fromRGB(255, 247, 236)
	elseif modo == "manga" then
		cor.Contrast = 0.4
		cor.Saturation = -1
		cor.Brightness = 0.05
		cor.TintColor = Color3.fromRGB(255, 252, 244) -- papel
	end
	moldura.Enabled = ligado
	if ligado then
		for _, d in workspace:GetDescendants() do enfileirar(d) end
	else
		restaurarTudo()
	end
	atualizarContornos()
end

function EstiloHQ.modo(): Modo
	return modo
end

local function trocar()
	local i = table.find(MODOS, modo) or 1
	modo = MODOS[i % #MODOS + 1]
	aplicar()
	avisoTxt.Text = NOME_MODO[modo]
	avisoTxt.Visible = true
	moldura.Enabled = true
	local este = modo
	task.delay(1.6, function()
		if modo == este then
			avisoTxt.Visible = false
			moldura.Enabled = modo ~= "normal"
		end
	end)
end

function EstiloHQ.init()
	cor = Instance.new("ColorCorrectionEffect")
	cor.Name = "EstiloHQ"
	cor.Parent = Lighting
	pastaOnoma = Instance.new("Folder")
	pastaOnoma.Name = "Onomatopeias"
	pastaOnoma.Parent = workspace
	for _ = 1, MAX_CONTORNOS do
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Enabled = false
		h.Parent = pastaOnoma
		table.insert(contornos, h)
	end
	criarMoldura()
end

function EstiloHQ.start()
	-- o mapa chega aos poucos (StreamingEnabled): achata o que for entrando, 1.500 peças por quadro
	workspace.DescendantAdded:Connect(function(d)
		if modo ~= "normal" then enfileirar(d) end
	end)
	RunService.Heartbeat:Connect(function()
		local n = 0
		while #fila > 0 and n < 1500 do
			local p = table.remove(fila) :: BasePart
			if p.Parent and modo ~= "normal" then achatar(p) end
			n += 1
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.3)
			atualizarContornos()
		end
	end)
	-- zumbi de ninho acordando: GRRAAH!
	local function verZumbi(m: Instance)
		m:GetAttributeChangedSignal("Acordou"):Connect(function()
			local cab = m:FindFirstChild("Head")
			if cab and cab:IsA("BasePart") then
				EstiloHQ.onomatopeia(cab.Position + Vector3.new(0, 1.5, 0), "GRRAAH!", Color3.fromRGB(140, 220, 70), 1, m)
			end
		end)
	end
	for _, m in CollectionService:GetTagged("Zumbi") do verZumbi(m) end
	CollectionService:GetInstanceAddedSignal("Zumbi"):Connect(verZumbi)
	ContextActionService:BindAction("EstiloHQ", function(_, estado)
		if estado == Enum.UserInputState.Begin then trocar() end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.K)
	aplicar()
end

return EstiloHQ
