--!strict
-- Fumaça em pixels (cubinhos que crescem, sobem e somem), só visual e só no cliente:
--   * ESCAPAMENTO da moto e da viatura (Attachment "Escapamento" na Raiz, criado pelo servidor): com alguém no
--     volante o motor "liga" (soltando uma baforada escura) e solta fumacinha clara parada; acelerando, sai mais
--     rápida, maior e escura. Ela fica no ar onde saiu (o veículo vai embora e a fumaça fica para trás).
--   * CANO FUMEGANDO das armas de fogo: cada tiro (EfeitoTiro) esquenta a arma; quente, sai um fio de fumaça da boca do
--     cano (Attachment "Cano") subindo e balançando por alguns segundos — mais grosso depois de uma rajada.
-- Limitado a FUMACA_MAX cubinhos vivos e a quem está perto da câmera.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local evTiro = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EfeitoTiro") :: RemoteEvent

local Fumaca = {}

local FUMACA_MAX = 160 -- cubinhos vivos ao mesmo tempo
local RAIO_VEICULO, RAIO_ARMA = 170, 120

local pasta: Folder
local vivas = 0

-- um cubinho de fumaça: nasce em `pos`, anda `anda` enquanto cresce `cresce` vezes e some em `vida` s
local function cubinho(pos: Vector3, tam: number, cinza: number, transp: number, anda: Vector3, cresce: number, vida: number)
	if vivas >= FUMACA_MAX then return end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.one * tam
	p.Color = Color3.fromRGB(cinza, cinza - 2, cinza - 6) -- cinza levemente quente (poeira)
	p.Transparency = transp
	p.CFrame = CFrame.new(pos)
	p.Parent = pasta
	vivas += 1
	local info = TweenInfo.new(vida, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { Size = Vector3.one * tam * cresce, CFrame = CFrame.new(pos + anda) }):Play()
	TweenService:Create(p, TweenInfo.new(vida, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
	task.delay(vida, function()
		p:Destroy()
		vivas -= 1
	end)
end

local function sorte(a: number): number return (math.random() - 0.5) * 2 * a end

-- ===================== escapamento =====================
type Motor = { prox: number, vel: number, acel: number, ligado: boolean, bancos: { VehicleSeat }, busca: number }
local motores: { [Model]: Motor } = {}

local function bancosDe(m: Model): { VehicleSeat }
	local l: { VehicleSeat } = {}
	for _, d in m:GetDescendants() do
		if d:IsA("VehicleSeat") then table.insert(l, d) end
	end
	return l
end

local function baforada(pos: Vector3, tras: Vector3, grande: number, forca: number)
	-- forca 0 = parado (clara, fina), 1 = acelerando forte (escura, grossa)
	local tam = (0.22 + 0.16 * forca) * grande * (0.8 + math.random() * 0.4)
	local cinza = math.floor(165 - 95 * forca + sorte(10))
	local anda = tras * (1.2 + 2.5 * forca) + Vector3.new(sorte(0.4), 1.4 + math.random() * 0.8, sorte(0.4))
	cubinho(pos + Vector3.new(sorte(0.08), sorte(0.08), sorte(0.08)), tam, cinza, 0.3 - 0.15 * forca, anda, 3 + forca * 1.5, 1.1 + forca * 0.6)
end

local function escapamentos(dt: number, agora: number, olho: Vector3)
	for _, tag in { "Moto", "Viatura" } do
		for _, m in CollectionService:GetTagged(tag) do
			local grande = if m:GetAttribute("Tipo") == "caminhao" then 1.9 elseif tag == "Viatura" then 1.4 else 1
			if not m:IsA("Model") then continue end
			local raiz = m.PrimaryPart
			local esc = raiz and raiz:FindFirstChild("Escapamento")
			if not raiz or not esc or not esc:IsA("Attachment") then continue end
			local e = motores[m]
			if not e then
				e = { prox = 0, vel = 0, acel = 0, ligado = false, bancos = bancosDe(m), busca = agora + 2 }
				motores[m] = e
			end
			if agora > e.busca then -- com StreamingEnabled os bancos podem chegar depois
				e.busca = agora + 2
				e.bancos = bancosDe(m)
			end
			local ligado = false
			for _, b in e.bancos do
				if b.Occupant then ligado = true end
			end
			if m:GetAttribute("Combustivel") == 0 then ligado = false end -- tanque seco
			local vel = raiz.AssemblyLinearVelocity.Magnitude
			e.acel += ((vel - e.vel) / math.max(dt, 1 / 240) - e.acel) * math.min(1, dt * 6)
			e.vel = vel
			local perto = (esc.WorldPosition - olho).Magnitude < RAIO_VEICULO
			local tras = -raiz.CFrame.LookVector
			if ligado and not e.ligado and perto then -- deu partida: baforada escura
				for _ = 1, 6 do baforada(esc.WorldPosition, tras, grande, 0.9) end
			end
			e.ligado = ligado
			if not ligado or not perto or agora < e.prox then continue end
			local forca = math.clamp(e.acel / 12, 0, 1)
			if vel < 2 then forca *= 0.5 end
			e.prox = agora + (if forca > 0.3 then 0.06 elseif vel > 2 then 0.14 else 0.28)
			baforada(esc.WorldPosition, tras, grande, forca)
		end
	end
end

-- ===================== cano fumegando =====================
local calor: { [Tool]: number } = {}
local proxArma: { [Tool]: number } = {}
local CALOR_MAX = 6

local function canoDe(t: Tool): Attachment?
	local corpo = t:FindFirstChild("Corpo")
	local cano = corpo and corpo:FindFirstChild("Cano")
	return if cano and cano:IsA("Attachment") then cano else nil
end

local function canos(dt: number, agora: number, olho: Vector3)
	for t, c in calor do
		c -= dt * 0.55 -- esfria em ~(calor/0,55) s
		if c <= 0 or not t:IsDescendantOf(workspace) then
			calor[t] = nil
			proxArma[t] = nil
			continue
		end
		calor[t] = c
		local cano = canoDe(t)
		if not cano or agora < (proxArma[t] or 0) then continue end
		local pos = cano.WorldPosition
		if (pos - olho).Magnitude > RAIO_ARMA then continue end
		local k = math.clamp(c / CALOR_MAX, 0, 1)
		proxArma[t] = agora + 0.16 - 0.1 * k
		-- fio fino subindo e balançando (como fumaça de cano quente)
		local balanca = Vector3.new(math.sin(agora * 3.1) * 0.25, 0, math.cos(agora * 2.3) * 0.25)
		cubinho(pos, 0.06 + 0.07 * k, math.floor(200 + sorte(12)), 0.45 - 0.2 * k, Vector3.new(0, 1.1 + k, 0) + balanca, 2.6, 1.0 + 0.6 * k)
	end
end

function Fumaca.init()
	pasta = Instance.new("Folder")
	pasta.Name = "FumacaLocal"
	pasta.Parent = workspace
end

function Fumaca.start()
	evTiro.OnClientEvent:Connect(function(_atirador: Player, tool: Tool?)
		if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return end
		local tipo = tool:GetAttribute("Tipo")
		local esquenta = if tipo == "escopeta" or tipo == "dupla" or tipo == "sniper" then 2 elseif tipo == "bazuca" or tipo == "teleguiada" then 4 elseif tipo == "fuzil" or tipo == "ia2" then 0.8 elseif tipo == "giratoria" then 0.45 else 1
		calor[tool] = math.min(CALOR_MAX, (calor[tool] or 0) + esquenta)
		proxArma[tool] = os.clock() + 0.25 -- começa depois da fumaça do tiro
	end)
	for _, tag in { "Moto", "Viatura" } do
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
			motores[m :: Model] = nil
		end)
	end
	RunService.Heartbeat:Connect(function(dt: number)
		local agora = os.clock()
		local olho = workspace.CurrentCamera.CFrame.Position
		escapamentos(dt, agora, olho)
		canos(dt, agora, olho)
	end)
end

return Fumaca
