--!strict
-- Câmera em terceira pessoa por cima do ombro (em cima da câmera Classic do Roblox, sem trocar o módulo dela):
--   * com arma na mão (a pé): o cursor trava no meio da tela (mira em cruz), a câmera vai para o ombro direito
--     (Humanoid.CameraOffset) e o personagem vira para onde a câmera olha — dá para andar de lado e atirar
--     para a frente, como o Shift Lock do Roblox. V troca de ombro; botão direito (com mira) chega mais perto.
--   * sem arma, na moto/viatura, na metralhadora, com o inventário/menu/painel aberto ou segurando ALT: volta ao
--     normal (cursor solto, o personagem vira para onde anda).
--   * em primeira pessoa (zoom todo para dentro) o deslocamento do ombro some.
-- A mira de todo tiro sai daqui (CameraOmbro.mira): um raio da câmera pelo centro da tela (ou pelo cursor) que
-- ignora o próprio personagem, peças invisíveis do loot, chuva e efeitos — o servidor atira da boca do cano até
-- esse ponto, então o que está na cruz é o que leva o tiro.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")

local AnimCorpo = require(script.Parent:WaitForChild("AnimCorpo") :: ModuleScript) :: any
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local DEITADO_CAMERA = Config.DEITADO_CAMERA
local Locomocao = require(script.Parent:WaitForChild("Locomocao") :: ModuleScript) :: any

local CameraOmbro = {}

local jogador = Players.LocalPlayer
local OMBRO = Vector3.new(1.9, 0.6, 0) -- deslocamento normal (direita, cima)
local OMBRO_MIRA = Vector3.new(1.4, 0.45, 0) -- mirando com o botão direito
local PRIMEIRA_PESSOA = 1.2 -- distância câmera-cabeça abaixo disso = primeira pessoa

local ativo = false
local lado = 1 -- 1 = ombro direito, -1 = esquerdo
local mirandoAgora = false
local altSolto = false
local offsetAtual = Vector3.zero
local telas: { GuiObject } = {} -- painéis com o atributo "Tela" (inventário, menu, painel de teste)
local cruz: ScreenGui

-- a arma na mão (ferramenta com a tag "Arma"), se houver
local function armaNaMao(char: Model): Tool?
	local t = char:FindFirstChildOfClass("Tool")
	if t and CollectionService:HasTag(t, "Arma") then return t end
	return nil
end

function CameraOmbro.telaAberta(): boolean -- inventário, menu, painel... (quem é do combate some da frente)
	if GuiService.MenuIsOpen then return true end
	for _, g in telas do
		if g.Visible and g.Parent then
			local sg = g:FindFirstAncestorOfClass("ScreenGui")
			if not sg or sg.Enabled then return true end
		end
	end
	return false
end

-- o que o raio da mira atravessa: o próprio personagem, peças sem colisão e invisíveis (base do loot, feixes,
-- chuva, a mira da granada), vidro quebrado não
local function filtroMira(char: Model?): RaycastParams
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ignorar: { Instance } = {}
	if char then table.insert(ignorar, char) end
	for _, nome in { "Itens", "ArmasNoChao", "MiraGranada", "ChuvaLocal", "FogoFogueiras", "Granadas" } do
		local f = workspace:FindFirstChild(nome)
		if f then table.insert(ignorar, f) end
	end
	rp.FilterDescendantsInstances = ignorar
	return rp
end

-- ponto para onde a arma aponta: centro da tela no modo ombro, o cursor fora dele
function CameraOmbro.mira(): Vector3
	local cam = workspace.CurrentCamera
	local char = jogador.Character
	local raio: Ray
	if ativo or UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		local v = cam.ViewportSize
		raio = cam:ViewportPointToRay(v.X / 2, v.Y / 2)
	else
		local m = UserInputService:GetMouseLocation()
		raio = cam:ViewportPointToRay(m.X, m.Y)
	end
	local origem, dir = raio.Origin, raio.Direction.Unit
	-- começa o raio na altura do personagem: parede atrás dele (entre a câmera e ele) não conta
	local cabeca = char and char:FindFirstChild("Head")
	if cabeca and cabeca:IsA("BasePart") then
		local avanco = (cabeca.Position - origem):Dot(dir)
		if avanco > 0 then origem += dir * avanco end
	end
	local rp = filtroMira(char)
	for _ = 1, 4 do -- atravessa peças transparentes que ainda pegam raio (vidro estourado, fumaça)
		local res = workspace:Raycast(origem, dir * 1000, rp)
		if not res then break end
		if res.Instance.Transparency < 0.9 then return res.Position end
		origem = res.Position + dir * 0.05
	end
	return origem + dir * 1000
end

function CameraOmbro.mirando(liga: boolean)
	mirandoAgora = liga
end

-- botão direito segurado (o EfeitosArma diminui o balanço da arma e não baixa a arma correndo)
function CameraOmbro.estaMirando(): boolean
	return mirandoAgora
end

function CameraOmbro.ativo(): boolean
	return ativo
end

-- deslocamento do ombro sem enfiar a câmera na parede: mede da cabeça para o lado
local function ombroLivre(char: Model, alvo: Vector3): Vector3
	local cabeca = char:FindFirstChild("Head")
	local raiz = char:FindFirstChild("HumanoidRootPart")
	if not cabeca or not cabeca:IsA("BasePart") or not raiz or not raiz:IsA("BasePart") then return alvo end
	local mundo = raiz.CFrame:VectorToWorldSpace(alvo)
	local res = workspace:Raycast(cabeca.Position, mundo, filtroMira(char))
	if res then
		local k = math.max(0, (res.Position - cabeca.Position).Magnitude - 0.6) / mundo.Magnitude
		return alvo * k
	end
	return alvo
end

local function criarCruz()
	cruz = Instance.new("ScreenGui")
	cruz.Name = "MiraOmbro"
	cruz.ResetOnSpawn = false
	cruz.IgnoreGuiInset = true
	cruz.Enabled = false
	local function traco(x: number, y: number, w: number, h: number)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.new(0.5, x, 0.5, y)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = Color3.fromRGB(242, 237, 224)
		f.BorderSizePixel = 0
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(20, 18, 16)
		s.Thickness = 1
		s.Parent = f
		f.Parent = cruz
	end
	traco(0, -9, 2, 8); traco(0, 9, 2, 8); traco(-9, 0, 8, 2); traco(9, 0, 8, 2) -- quatro traços (pixel)
	traco(0, 0, 2, 2) -- pontinho do meio
	cruz.Parent = jogador:WaitForChild("PlayerGui")
end

local function soltar(hum: Humanoid?)
	if hum then
		hum.AutoRotate = true
		hum.CameraOffset = Vector3.zero
	end
	offsetAtual = Vector3.zero
	if ativo then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
	ativo = false
	cruz.Enabled = false
end

local function quadro(dt: number)
	local char = jogador.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or not raiz or not raiz:IsA("BasePart") or hum.Health <= 0 then
		soltar(hum)
		return
	end
	local cam = workspace.CurrentCamera
	local t = armaNaMao(char)
	local cabeca = char:FindFirstChild("Head")
	local dist = if cabeca and cabeca:IsA("BasePart") then (cam.CFrame.Position - cabeca.Position).Magnitude else 10
	local quer = t ~= nil and hum.SeatPart == nil and not altSolto and not CameraOmbro.telaAberta()
		and cam.CameraType == Enum.CameraType.Custom and cam.CameraSubject == hum
		and char:GetAttribute("Curando") == nil
	local desce = Vector3.new(0, -DEITADO_CAMERA * AnimCorpo.deitado(char), 0) -- deitado: câmera baixa
	if not quer then
		if ativo or hum.CameraOffset.Magnitude > 0 then soltar(hum) end
		if desce.Y < 0 then
			hum.CameraOffset = desce
			offsetAtual = desce
		end
		return
	end
	ativo = true
	cruz.Enabled = UserInputService.MouseEnabled or UserInputService.TouchEnabled
	if UserInputService.MouseEnabled then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false -- a cruz no meio da tela faz o papel do cursor
	end
	-- o personagem vira para onde a câmera olha (só no giro, sem inclinar)
	hum.AutoRotate = false
	local olhar = cam.CFrame.LookVector
	local plano = Vector3.new(olhar.X, 0, olhar.Z)
	local rolouEm = char:GetAttribute("Rolando") :: number?
	local rolando = rolouEm ~= nil and workspace:GetServerTimeNow() - rolouEm < 0.65 -- rolando: o corpo vai para onde rola
	if plano.Magnitude > 0.01 and not rolando then
		local alvo = CFrame.lookAt(raiz.Position, raiz.Position + plano)
		raiz.CFrame = raiz.CFrame:Lerp(alvo, math.min(1, dt * 18))
	end
	-- ombro (some em primeira pessoa), suave para não dar tranco
	local base = if dist < PRIMEIRA_PESSOA then Vector3.zero elseif mirandoAgora then OMBRO_MIRA else OMBRO
	local alvoOff = ombroLivre(char, Vector3.new(base.X * lado, base.Y, base.Z)) + desce
	offsetAtual = offsetAtual:Lerp(alvoOff, math.min(1, dt * 10))
	hum.CameraOffset = offsetAtual
end

-- pouso de pulo/queda: a câmera desce junto com o corpo (uma fração) e olha um tiquinho para baixo, e volta.
-- Só desloca o quadro desenhado (a câmera do Roblox refaz o CFrame dela a cada quadro, então não acumula).
local pousoAnt = 0 -- a câmera guarda a direção do quadro anterior: o olhar para baixo entra pela diferença
local function pouso()
	local char = jogador.Character
	local L = char and Locomocao.de(char)
	local cam = workspace.CurrentCamera
	if pousoAnt > 0 and (not L or L.agacha <= 0.001) then
		cam.CFrame *= CFrame.Angles(pousoAnt * 0.12, 0, 0)
		pousoAnt = 0
	end
	if not L or L.agacha <= 0.001 or cam.CameraType ~= Enum.CameraType.Custom then return end
	local d = L.agacha * Config.CAMERA_POUSO
	cam.CFrame *= CFrame.new(0, -d, 0) * CFrame.Angles(-(d - pousoAnt) * 0.12, 0, 0)
	pousoAnt = d
end

function CameraOmbro.init()
	criarCruz()
	-- painéis que soltam o cursor quando abertos (marcados com o atributo "Tela" pelos controllers)
	local pg = jogador:WaitForChild("PlayerGui")
	local function ver(d: Instance)
		if d:IsA("GuiObject") and d:GetAttribute("Tela") then table.insert(telas, d) end
	end
	for _, d in pg:GetDescendants() do ver(d) end
	pg.DescendantAdded:Connect(function(d) task.defer(ver, d) end)
	pg.DescendantRemoving:Connect(function(d)
		local i = table.find(telas, d :: any)
		if i then table.remove(telas, i) end
	end)
end

function CameraOmbro.start()
	-- depois da câmera do Roblox, para o cursor travado e o ombro valerem neste quadro
	RunService:BindToRenderStep("CameraOmbro", Enum.RenderPriority.Camera.Value + 2, quadro)
	RunService:BindToRenderStep("CameraPouso", Enum.RenderPriority.Camera.Value + 3, pouso)
	ContextActionService:BindAction("TrocarOmbro", function(_, estado)
		if estado ~= Enum.UserInputState.Begin or not ativo then return Enum.ContextActionResult.Pass end
		lado = -lado
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.V, Enum.KeyCode.ButtonR3)
	ContextActionService:BindAction("SoltarCursor", function(_, estado)
		altSolto = estado == Enum.UserInputState.Begin
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.LeftAlt)
	jogador.CharacterAdded:Connect(function()
		offsetAtual = Vector3.zero
		ativo = false
	end)
end

return CameraOmbro
