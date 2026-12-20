--!strict
-- Chuva e raios no cliente (o tempo vem do servidor: Systems/Tempo, atributos no workspace).
--   Gotas em blocos finos caindo em volta da câmera, inclinadas pelo vento; cada uma para onde bater (chão, teto,
--   viatura) e às vezes respinga. Quantidade pela força da chuva (Chuva 0..1). Embaixo de teto não chove em você.
--   Poças escuras e espelhadas aparecem perto da câmera conforme o chão molha (Umidade) e somem quando seca.
--   Na chuva (sem teto em cima da câmera), gotas escorrem pela tela.
--   Raio (Rede "Raio"): risco em zigue-zague do céu até o ponto, com galhos, clarão na tela, luz no chão e, depois de
--   um tempo que depende da distância, o tranco do trovão na câmera. Sons: "chuva" (loop, mais baixo embaixo de teto),
--   "trovao"/"trovao_longe" do catálogo Shared/Sons (Config.SOM_CHUVA / SOM_TROVAO, se tiverem id, valem no lugar).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local evRaio = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Raio") :: RemoteEvent
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any

local Chuva = {}

local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB
local MAX_GOTAS = 260
local RAIO_AREA = 55
local MAX_POCAS = 28

type Gota = { parte: BasePart, pos: Vector3, chao: number, ativa: boolean }
local gotas: { Gota } = {}
local pocas: { BasePart } = {}
local pasta: Folder
local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
local respingosNoSegundo = 0
local tremor = 0

local function peca(tam: Vector3, cor: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = tam
	p.Color = cor
	p.Material = mat or Enum.Material.SmoothPlastic
	return p
end

local function vento(): Vector3
	return Vector3.new(workspace:GetAttribute("VentoX") :: number? or 0, 0, workspace:GetAttribute("VentoZ") :: number? or 0)
end

-- sorteia onde a gota começa (em cima da câmera) e onde ela vai parar
local function nascer(g: Gota, centro: Vector3)
	local a, d = math.random() * math.pi * 2, math.sqrt(math.random()) * RAIO_AREA
	g.pos = centro + Vector3.new(math.cos(a) * d, 18 + math.random() * 30, math.sin(a) * d)
	local res = workspace:Raycast(g.pos, Vector3.new(0, -200, 0), filtro)
	g.chao = if res then res.Position.Y else g.pos.Y - 200
end

local function respingo(pos: Vector3)
	if respingosNoSegundo > 40 then return end
	respingosNoSegundo += 1
	for k = 1, 2 do
		local p = peca(Vector3.new(0.12, 0.05, 0.12), rgb(190, 205, 220))
		p.Transparency = 0.3
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.05, 0))
		p.Parent = pasta
		local a = math.random() * math.pi * 2
		TweenService:Create(p, TweenInfo.new(0.22), {
			CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 0.4 * k, 0.25, math.sin(a) * 0.4 * k)), Transparency = 1,
		}):Play()
		Debris:AddItem(p, 0.25)
	end
end

-- poça num ponto de chão perto da câmera
local function porPoca(p: BasePart, centro: Vector3)
	for _ = 1, 4 do
		local a, d = math.random() * math.pi * 2, 6 + math.random() * 45
		local de = centro + Vector3.new(math.cos(a) * d, 30, math.sin(a) * d)
		local res = workspace:Raycast(de, Vector3.new(0, -80, 0), filtro)
		if res and res.Normal.Y > 0.9 then
			p.Size = Vector3.new(1.5 + math.random() * 4, 0.04, 1.5 + math.random() * 3.5)
			p.CFrame = CFrame.new(res.Position + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, math.random() * 3, 0)
			return
		end
	end
	p.CFrame = CFrame.new(0, -500, 0)
end

-- ===================== raio =====================
local clarao: ColorCorrectionEffect
local function raio(ponto: Vector3)
	local cor = rgb(225, 232, 255)
	local topo = ponto + Vector3.new((math.random() - 0.5) * 40, 260, (math.random() - 0.5) * 40)
	local function risco(de: Vector3, ate: Vector3, grossura: number, partes: number)
		local anterior = de
		for k = 1, partes do
			local t = k / partes
			local alvo = de:Lerp(ate, t)
			if k < partes then alvo += Vector3.new((math.random() - 0.5) * 14, 0, (math.random() - 0.5) * 14) end
			local dist = (alvo - anterior).Magnitude
			local s = peca(Vector3.new(grossura, grossura, dist), cor, Enum.Material.Neon)
			s.CFrame = CFrame.lookAt(anterior, alvo) * CFrame.new(0, 0, -dist / 2)
			s.Parent = pasta
			TweenService:Create(s, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			Debris:AddItem(s, 0.4)
			anterior = alvo
		end
	end
	risco(topo, ponto, 0.6, 12)
	for _ = 1, 3 do -- galhos
		local de = topo:Lerp(ponto, 0.2 + math.random() * 0.5)
		risco(de, de + Vector3.new((math.random() - 0.5) * 60, -40 - math.random() * 40, (math.random() - 0.5) * 60), 0.3, 5)
	end
	local luz = peca(Vector3.one, cor, Enum.Material.Neon)
	luz.Transparency = 1
	luz.CFrame = CFrame.new(ponto + Vector3.new(0, 3, 0))
	local pl = Instance.new("PointLight")
	pl.Color = cor
	pl.Range = 60
	pl.Brightness = 8
	pl.Parent = luz
	luz.Parent = pasta
	Debris:AddItem(luz, 0.3)
	-- marca queimada no chão
	local marca = peca(Vector3.new(3, 0.04, 3), rgb(30, 26, 22))
	marca.CFrame = CFrame.new(ponto + Vector3.new(0, 0.03, 0))
	marca.Parent = pasta
	TweenService:Create(marca, TweenInfo.new(20), { Transparency = 1 }):Play()
	Debris:AddItem(marca, 20)
	-- clarão na tela (piscando duas vezes)
	clarao.Brightness = 0.7
	TweenService:Create(clarao, TweenInfo.new(0.12), { Brightness = 0.1 }):Play()
	task.delay(0.15, function()
		clarao.Brightness = 0.5
		TweenService:Create(clarao, TweenInfo.new(0.4), { Brightness = 0 }):Play()
	end)
	-- trovão: chega depois (1 stud ~ 0,28 m; som a 343 m/s)
	local cam = workspace.CurrentCamera
	local dist = (cam.CFrame.Position - ponto).Magnitude
	task.delay(dist * 0.28 / 343, function()
		tremor = math.max(tremor, math.clamp(1 - dist / 400, 0.15, 1))
		local vol = math.clamp(1.4 - dist / 300, 0.3, 1.2)
		if Config.SOM_TROVAO ~= "" then
			local som = Instance.new("Sound")
			som.SoundId = Config.SOM_TROVAO
			som.Volume = vol
			som.Parent = SoundService
			som:Play()
			Debris:AddItem(som, 8)
		else
			Audio.tocar(if dist > 250 then "trovao_longe" else "trovao", nil, { vol = vol, prioridade = true })
		end
	end)
end

-- ===================== gotas na tela =====================
local telaGotas: { Frame } = {}
local function criarTela()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ChuvaTela"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	for _ = 1, 14 do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = rgb(200, 215, 230)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Size = UDim2.fromOffset(5, 9)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = f
		f.Parent = gui
		table.insert(telaGotas, f)
	end
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function escorrer(f: Frame)
	f.Position = UDim2.fromScale(math.random(), math.random() * 0.7)
	f.Size = UDim2.fromOffset(math.random(4, 8), math.random(7, 14))
	f.BackgroundTransparency = 0.55
	TweenService:Create(f, TweenInfo.new(0.8 + math.random() * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Position = f.Position + UDim2.fromScale(0, 0.1 + math.random() * 0.25), BackgroundTransparency = 1,
	}):Play()
end

function Chuva.start()
	pasta = Instance.new("Folder")
	pasta.Name = "ChuvaLocal"
	pasta.Parent = workspace
	clarao = Instance.new("ColorCorrectionEffect")
	clarao.Name = "Relampago"
	clarao.Parent = Lighting
	criarTela()
	for _ = 1, MAX_GOTAS do
		local p = peca(Vector3.new(0.06, 0.06, 1.2), rgb(175, 192, 210), Enum.Material.Glass)
		p.Transparency = 0.45
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = pasta
		table.insert(gotas, { parte = p :: BasePart, pos = Vector3.new(0, -500, 0), chao = -600, ativa = false })
	end
	for _ = 1, MAX_POCAS do
		local p = peca(Vector3.new(3, 0.04, 3), rgb(55, 62, 72), Enum.Material.Glass)
		p.Reflectance = 0.3
		p.Transparency = 1
		p.CFrame = CFrame.new(0, -500, 0)
		p.Parent = pasta
		table.insert(pocas, p)
	end
	local somChuva: Sound? = nil
	if Config.SOM_CHUVA ~= "" then
		local s = Instance.new("Sound")
		s.SoundId = Config.SOM_CHUVA
		s.Looped = true
		s.Volume = 0
		s.Parent = SoundService
		s:Play()
		somChuva = s
	else
		somChuva = Audio.loop("chuva", SoundService)
	end
	local abafa, abafaAlvo = 1, 1 -- embaixo de teto a chuva fica mais baixa
	evRaio.OnClientEvent:Connect(function(ponto: any)
		if typeof(ponto) == "Vector3" then raio(ponto) end
	end)

	local accPocas, accTela, accSeg = 0, 0, 0
	local partes: { BasePart } = {}
	local quadros: { CFrame } = {}
	RunService.PreRender:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		local centro = cam.CFrame.Position
		local forca = workspace:GetAttribute("Chuva") :: number? or 0
		local ativas = math.floor(MAX_GOTAS * math.clamp(forca, 0, 1))
		local vel = Vector3.new(0, -75, 0) + vento() * 1.2
		filtro.FilterDescendantsInstances = { pasta }
		accSeg += dt
		if accSeg > 1 then
			accSeg = 0
			respingosNoSegundo = 0
		end
		table.clear(partes)
		table.clear(quadros)
		for i, g in gotas do
			if i <= ativas then
				if not g.ativa or g.pos.Y <= g.chao or (Vector2.new(g.pos.X - centro.X, g.pos.Z - centro.Z)).Magnitude > RAIO_AREA * 1.3 then
					if g.ativa and g.pos.Y <= g.chao and math.random() < 0.25 then respingo(Vector3.new(g.pos.X, g.chao, g.pos.Z)) end
					g.ativa = true
					nascer(g, centro)
				end
				g.pos += vel * dt
				table.insert(partes, g.parte)
				table.insert(quadros, CFrame.lookAt(g.pos, g.pos + vel))
			elseif g.ativa then
				g.ativa = false
				table.insert(partes, g.parte)
				table.insert(quadros, CFrame.new(0, -500, 0))
			end
		end
		if #partes > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
		-- poças: aparecem com o chão molhado, perto da câmera
		accPocas += dt
		if accPocas > 0.5 then
			accPocas = 0
			local umidade = workspace:GetAttribute("Umidade") :: number? or 0
			for _, p in pocas do
				if umidade < 0.05 then
					p.Transparency = 1
				else
					if (Vector2.new(p.Position.X - centro.X, p.Position.Z - centro.Z)).Magnitude > 70 then porPoca(p, centro) end
					p.Transparency = 1 - 0.7 * umidade
				end
			end
			if somChuva then
				abafa += (abafaAlvo - abafa) * 0.5
				if somChuva:GetAttribute("VolBase") then Audio.ajustar(somChuva, forca * 0.75 * abafa) else somChuva.Volume = forca * 0.6 * abafa end
			end
		end
		-- gotas escorrendo na tela (só sem teto em cima da câmera)
		accTela += dt
		if forca > 0.15 and accTela > 0.5 / forca then
			accTela = 0
			local teto = workspace:Raycast(centro, Vector3.new(0, 60, 0), filtro)
			abafaAlvo = if teto then 0.45 else 1
			if not teto then escorrer(telaGotas[math.random(1, #telaGotas)]) end
		end
	end)
	RunService:BindToRenderStep("TrovaoTremor", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
		if tremor <= 0 then return end
		tremor = math.max(0, tremor - dt * 1.5)
		local f = tremor * 0.02
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
	end)
end

return Chuva
