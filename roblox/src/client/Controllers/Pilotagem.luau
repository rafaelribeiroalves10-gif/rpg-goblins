--!strict
-- Pilotar a moto ou dirigir a viatura 4x4 e o caminhão (números CAMINHAO_*): W/S acelera/freia/ré, A/D curva (vem do VehicleSeat, funciona em
-- teclado, controle e celular), Shift freio de mão, E ou Espaço desce. O cliente sentado é dono da física e ajusta
-- as constraints. A viatura usa os números VIATURA_* (mais pesada: acelera e vira menos, não inclina nas curvas e
-- perde menos velocidade quando atropela).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local evBau = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Bau") :: RemoteEvent
local evAtropelou = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Atropelou") :: RemoteEvent

local Pilotagem = {}
local jogador = Players.LocalPlayer

local hud: ScreenGui, velTxt: TextLabel, dicaTxt: TextLabel, avisoTxt: TextLabel
local conexao: RBXScriptConnection? = nil
local impacto: number? = nil -- fator de perda de velocidade do último atropelo (o servidor avisa)
local atropelados = 0
local placar: TextLabel
local tAvisoAtropelo = 0
local tanqueTxt: TextLabel, tanqueCheio: Frame

local function criarHud()
	hud = Instance.new("ScreenGui")
	hud.Name = "Velocimetro"
	hud.ResetOnSpawn = false
	hud.Enabled = false
	hud.IgnoreGuiInset = true
	hud.DisplayOrder = 2 -- dirigindo no celular fica no lugar da munição
	hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local placa = TemaUI.quadro(hud, "chapa", 0, 0, 264, 78)
	velTxt = TemaUI.tituloPapel(placa, 30, nil, { Text = "0 km/h", Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(190, 28), TextWrapped = false })
	-- tanque: litros e barra
	TemaUI.icone(placa, "bomba", UDim2.fromOffset(24, 54))
	tanqueTxt = TemaUI.escrito(placa, 12, nil, { Position = UDim2.fromOffset(40, 38), Size = UDim2.fromOffset(216, 14), TextWrapped = false })
	TemaUI.quadro(placa, "trilho", 40, 53, 210, 14)
	tanqueCheio = TemaUI.bloco(placa, 42, 55, 206, 10, TemaUI.COR.ok)
	placar = TemaUI.titulo(placa, 18, Color3.fromRGB(214, 240, 170), { Text = "", Position = UDim2.fromOffset(2, -24), Size = UDim2.fromOffset(240, 20), TextWrapped = false })
	dicaTxt = TemaUI.texto(placa, 13, nil, { Position = UDim2.new(0, 2, 1, 4), Size = UDim2.fromOffset(620, 18), TextWrapped = false, Visible = UserInputService.KeyboardEnabled })
	dicaTxt.Text = "W acelera • S freia/ré • A/D curva • Shift freio • E ou Espaço desce"
	avisoTxt = TemaUI.titulo(hud, 28, nil, { Text = "", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(420, 40), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false })
	TemaUI.escalar(placa, function(e: number)
		local cel = TemaUI.celular()
		placa.AnchorPoint = Vector2.new(if cel then 1 else 0, if cel then 0 else 1)
		placar.Position = if cel then UDim2.new(0, 2, 1, 4) else UDim2.fromOffset(2, -24)
		placa.Position = if cel then UDim2.new(1, -8, 0, 160) else UDim2.new(0, 24 * e, 1, -34 * e)
	end)
	hud.Parent = jogador:WaitForChild("PlayerGui")
end

local function parar()
	if conexao then
		conexao:Disconnect()
		conexao = nil
	end
	ContextActionService:UnbindAction("DescerMoto")
	hud.Enabled = false
end

type Params = { max: number, acel: number, freio: number, re: number, giro: number, incl: number, pesada: boolean }
local MOTO: Params = {
	max = Config.MOTO_VEL_MAX, acel = Config.MOTO_ACEL, freio = Config.MOTO_FREIO, re = Config.MOTO_RE_MAX,
	giro = Config.MOTO_GIRO, incl = Config.MOTO_INCLINACAO, pesada = false,
}
local VIATURA: Params = {
	max = Config.VIATURA_VEL_MAX, acel = Config.VIATURA_ACEL, freio = Config.VIATURA_FREIO, re = Config.VIATURA_RE_MAX,
	giro = Config.VIATURA_GIRO, incl = 0, pesada = true,
}
local CAMINHAO: Params = {
	max = Config.CAMINHAO_VEL_MAX, acel = Config.CAMINHAO_ACEL, freio = Config.CAMINHAO_FREIO, re = Config.CAMINHAO_RE_MAX,
	giro = Config.CAMINHAO_GIRO, incl = 0, pesada = true,
}
local pesadaAtual = false

-- o baú tampa a visão de trás: no caminhão a câmera não chega perto demais; descendo, volta ao normal
local ZOOM_MIN, ZOOM_MAX = jogador.CameraMinZoomDistance, jogador.CameraMaxZoomDistance
local longe = false
local function afastar(sim: boolean)
	if sim == longe then return end
	longe = sim
	if sim then
		jogador.CameraMinZoomDistance = Config.CAMINHAO_CAMERA
		return
	end
	jogador.CameraMinZoomDistance = ZOOM_MIN
	jogador.CameraMaxZoomDistance = 14 -- traz de volta e solta
	task.delay(0.2, function() if not longe then jogador.CameraMaxZoomDistance = ZOOM_MAX end end)
end

local VERDE, AMARELO, VERMELHO = TemaUI.COR.ok, TemaUI.COR.alerta, TemaUI.COR.vermelho
local function mostrarTanque(tem: number, tanque: number)
	local f = math.clamp(tem / math.max(tanque, 0.1), 0, 1)
	local cor = if f > 0.4 then VERDE elseif f > 0.15 then AMARELO else VERMELHO
	tanqueTxt.Text = if tem <= 0 then "SEM GASOLINA" else string.format("GASOLINA %.1f/%d L", tem, tanque)
	tanqueTxt.TextColor3 = if f > 0.15 then TemaUI.COR.texto else TemaUI.COR.ferrugem
	tanqueCheio.BackgroundColor3 = cor
	tanqueCheio.Size = UDim2.fromOffset(math.round(206 * f), 10)
end

local function iniciar(banco: VehicleSeat, moto: Model, hum: Humanoid, P: Params)
	parar()
	local raiz = moto.PrimaryPart
	if not raiz then return end
	local estab = raiz:FindFirstChild("Estabilizador") :: AlignOrientation?
	local motor = raiz:FindFirstChild("Motor") :: LinearVelocity?
	if not estab or not motor then return end
	local look = raiz.CFrame.LookVector
	local h = math.atan2(-look.X, -look.Z)
	local v, ester, incl, tBatida, tAviso = 0, 0, 0, 0, 0
	local proxFechar = 0
	pesadaAtual = P.pesada
	-- suspensão arcade: 4 raios para baixo (frente e trás, dos dois lados); obstáculo até DEGRAU de altura é subido
	-- (a frente olha um pouco adiante, conforme a velocidade, para começar a subir antes de encostar) e o veículo
	-- empina/desce acompanhando o chão. Mais alto que o DEGRAU: o raio começa dentro dele, não acha nada e é parede.
	local DEGRAU = if P.pesada then Config.VIATURA_DEGRAU else Config.MOTO_DEGRAU
	local tam = raiz.Size
	local meioC, meioL = tam.Z / 2, tam.X / 2 * 0.75
	local rp = RaycastParams.new()
	rp.IgnoreWater = true
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local proxFiltro = 0
	local function filtrar()
		local ignorar: { Instance } = { moto }
		for _, p in Players:GetPlayers() do
			if p.Character then table.insert(ignorar, p.Character) end
		end
		for _, nome in { "Zumbis", "Itens", "ArmasNoChao", "Granadas", "Carros", "Motos" } do
			local f = workspace:FindFirstChild(nome)
			if f then table.insert(ignorar, f) end
		end
		rp.FilterDescendantsInstances = ignorar
	end
	-- altura do chão num ponto (x de lado, z para trás no referencial do veículo, só com o giro h); nil = vão
	local function chao(x: number, z: number): number?
		local base = CFrame.new(raiz.Position) * CFrame.Angles(0, h, 0)
		local origem = (base * CFrame.new(x, -tam.Y / 2 + DEGRAU + 0.1, z)).Position
		local res = workspace:Raycast(origem, Vector3.new(0, -(DEGRAU + 5), 0), rp)
		return if res then res.Position.Y else nil
	end
	local function maior(a: number?, b: number?): number?
		if a and b then return math.max(a, b) end
		return a or b
	end
	local pitch = 0
	hud.Enabled = true

	ContextActionService:BindAction("DescerMoto", function(_, estado)
		if estado == Enum.UserInputState.Begin then
			hum.Jump = true
		end
		return Enum.ContextActionResult.Sink
	end, true, Enum.KeyCode.E, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle("DescerMoto", "Descer")

	conexao = RunService.Heartbeat:Connect(function(dt: number)
		local acel = banco.ThrottleFloat -- +1 W, -1 S
		local vira = banco.SteerFloat -- +1 direita
		local freio = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		local max = P.max
		-- tanque seco: a viatura não acelera; a moto vai empurrada no pé (freio e embalo continuam)
		local tem = moto:GetAttribute("Combustivel") :: number? or 1
		mostrarTanque(tem, moto:GetAttribute("Tanque") :: number? or 1)
		local carga = moto:GetAttribute("TanqueCarga") :: number? -- caminhão-tanque
		if carga then tanqueTxt.Text ..= string.format("  CARGA %d L", math.ceil(carga)) end
		if tem <= 0 and acel * v >= 0 and (P.pesada or math.abs(v) >= Config.MOTO_SEM_GASOLINA) then acel = 0 end
		-- baú aberto (Systems/Bau): está preso no lugar; acelerou, ele fecha e depois anda
		if moto:GetAttribute("BauAberto") then
			if acel ~= 0 and os.clock() > proxFechar then
				proxFechar = os.clock() + 1
				evBau:FireServer(moto, "fechar")
			end
			local l = raiz.CFrame.LookVector
			h, v, ester = math.atan2(-l.X, -l.Z), 0, 0
			motor.PlaneVelocity = Vector2.zero
			velTxt.Text = "0 km/h"
			avisoTxt.Text = "FECHANDO O BAÚ..."
			tAviso = 0.1
			return
		end
		-- pista molhada (Systems/Tempo): freia e acelera pior
		local molhada = workspace:GetAttribute("Umidade") :: number? or 0
		local fr, ac = P.freio * (1 - 0.35 * molhada), P.acel * (1 - 0.25 * molhada)
		if freio then
			v -= math.sign(v) * math.min(math.abs(v), fr * 1.4 * dt)
		elseif acel > 0 then
			v += (if v < 0 then fr else ac * (1 - v / (max * 1.07))) * acel * dt
		elseif acel < 0 then
			v = if v > 0 then math.max(0, v - fr * dt) else math.max(-P.re, v - 9 * dt)
		else
			v -= math.sign(v) * math.min(math.abs(v), (4 + 0.12 * math.abs(v)) * dt)
		end
		v = math.min(v, max)
		if impacto then -- atropelou: perde velocidade e não conta como batida
			v *= impacto
			impacto = nil
			tBatida = -0.3
		end
		ester += (vira - ester) * math.min(1, dt * 6)
		local av = math.abs(v)
		h -= ester * P.giro * (1 - 0.2 * molhada) * math.min(1, av / 10) * (1 - 0.45 * math.min(1, av / max)) * math.sign(v) * dt
		incl += (-ester * math.min(1, av / 24) * P.incl * math.sign(v) - incl) * math.min(1, dt * 5)
		local dir = Vector3.new(-math.sin(h), 0, -math.cos(h))

		-- ===== suspensão: subir lombada, meio-fio, poste caído, entulho, capô de carro =====
		if os.clock() > proxFiltro then
			proxFiltro = os.clock() + 1
			filtrar()
		end
		local adiante = math.clamp(math.abs(v) * 0.15, 0.6, 3)
		-- frente e trás; do lado para onde está indo, 3 amostras até "adiante" (poste fino não passa entre os raios)
		local zF = -meioC + 0.3 - (if v >= 0 then adiante else 0)
		local zT = meioC - 0.3 + (if v < 0 then adiante else 0)
		local yF: number?, yT: number? = nil, nil
		for k = 0, 2 do
			local zf = -meioC + 0.3 - (if v >= 0 then adiante * k / 2 else 0)
			local zt = meioC - 0.3 + (if v < 0 then adiante * k / 2 else 0)
			yF = maior(yF, maior(chao(-meioL, zf), chao(meioL, zf)))
			yT = maior(yT, maior(chao(-meioL, zt), chao(meioL, zt)))
		end
		local subindo = false
		if yF or yT then
			-- o meio do fundo vai para a média da frente e de trás (a inclinação faz cada ponta encostar na sua altura)
			local alvo = ((yF or yT or 0) + (yT or yF or 0)) / 2
			local fundo = raiz.Position.Y - tam.Y / 2
			if alvo > fundo + 0.04 then
				-- ergue: velocidade para cima proporcional ao degrau (sem tranco e sem voar)
				local vel = raiz.AssemblyLinearVelocity
				local vy = math.clamp((alvo - fundo) * 16, 0, 40)
				if vy > vel.Y then raiz.AssemblyLinearVelocity = Vector3.new(vel.X, vy, vel.Z) end
				subindo = alvo > fundo + 0.15
			end
			-- empina/abaixa o nariz conforme a diferença de altura entre frente e trás
			if yF and yT then
				local alvoP = math.clamp(math.atan2(yF - yT, zT - zF), -0.45, 0.45)
				pitch += (alvoP - pitch) * math.min(1, dt * 10)
			end
		else
			pitch += (0 - pitch) * math.min(1, dt * 2) -- no ar: volta devagar
		end
		estab.CFrame = CFrame.Angles(0, h, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, incl)
		motor.PlaneVelocity = Vector2.new(dir.X * v, dir.Z * v)

		-- bateu em algo: a velocidade real ficou muito abaixo da pedida
		local real = raiz.AssemblyLinearVelocity:Dot(dir * math.sign(v))
		if av > 12 and real < av * 0.35 and not subindo then
			tBatida += dt
			if tBatida > 0.08 then
				v = -v * 0.25
				tBatida = 0
				avisoTxt.Text = "BATEU!"
				tAviso = 1.2
			end
		else
			tBatida = 0
		end
		tAviso -= dt
		tAvisoAtropelo -= dt
		if tAvisoAtropelo > 0 then
			avisoTxt.Text = "ATROPELOU!"
		elseif tAviso <= 0 then
			avisoTxt.Text = ""
		end
		velTxt.Text = `{math.floor(av * Config.STUD_KMH + 0.5)} km/h`
	end)
end

local function aoPersonagem(char: Model)
	parar()
	afastar(false)
	local hum = char:WaitForChild("Humanoid") :: Humanoid
	hum.Died:Connect(parar)
	hum.Seated:Connect(function(ativo: boolean, assento: BasePart?)
		local carro = if ativo and assento then assento.Parent else nil
		afastar(carro ~= nil and carro:GetAttribute("Tipo") == "caminhao")
		if ativo and assento and assento:IsA("VehicleSeat") then
			local m = assento.Parent
			if m and m:IsA("Model") and CollectionService:HasTag(m, "Moto") then
				iniciar(assento, m, hum, MOTO)
			elseif m and m:IsA("Model") and CollectionService:HasTag(m, "Viatura") then
				iniciar(assento, m, hum, if m:GetAttribute("Tipo") == "caminhao" then CAMINHAO else VIATURA)
			end
		else
			parar()
		end
	end)
end

-- tranco na câmera ao atropelar
local function tranco(forca: number)
	local t0 = os.clock()
	local nome = "TrancoAtropelo"
	RunService:BindToRenderStep(nome, Enum.RenderPriority.Camera.Value + 1, function()
		local e = os.clock() - t0
		if e > 0.3 then
			RunService:UnbindFromRenderStep(nome)
			return
		end
		local f = (1 - e / 0.3) * forca
		workspace.CurrentCamera.CFrame *= CFrame.Angles((math.random() - 0.5) * 0.04 * f, (math.random() - 0.5) * 0.04 * f, 0)
	end)
end

function Pilotagem.start()
	criarHud()
	evAtropelou.OnClientEvent:Connect(function(morreu: boolean, tipo: string?)
		if not conexao then return end
		-- Brutamontes segura muito mais a moto; a viatura quase não sente
		local pesado = tipo == "brutamontes"
		impacto = if morreu then (if pesado then 0.55 else 0.85) else (if pesado then 0.3 else 0.6)
		if pesadaAtual then impacto = 1 - (1 - (impacto :: number)) * 0.3 end
		tranco(if pesado then 2 elseif pesadaAtual then 0.6 else 1)
		if morreu then
			atropelados += 1
			placar.Text = `ATROPELADOS: {atropelados}`
			tAvisoAtropelo = 1
		end
	end)
	jogador.CharacterAdded:Connect(aoPersonagem)
	if jogador.Character then aoPersonagem(jogador.Character) end
end

return Pilotagem
