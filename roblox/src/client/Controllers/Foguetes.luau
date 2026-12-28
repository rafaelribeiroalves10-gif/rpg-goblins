--!strict
-- Foguetes da bazuca no ar (só o desenho; quem decide onde bate é o servidor): cada cliente anda o foguete pelo mesmo
-- caminho (BazucaModelo.posicao), girando em volta do eixo, com fogo no bocal, rastro de fumaça e o chiado do motor.
-- Remote "Foguete": (id, origem, direção, hora do servidor) quando sai; (id) quando acaba. O míssil teleguiado sai com
-- "guiado" no fim e recebe (id, posição, direção, hora, velocidade) 10x por segundo: aqui ele anda e vai se acertando.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local BazucaModelo = require(Shared:WaitForChild("BazucaModelo") :: ModuleScript) :: any
local GuiadaModelo = require(Shared:WaitForChild("GuiadaModelo") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local TexturasMundo = require(script.Parent:WaitForChild("TexturasMundo") :: ModuleScript) :: any

local Foguetes = {}

type Voo = { origem: Vector3, dir: Vector3, t0: number, peca: Part, modelo: Model, rastro: Vector3,
	guiado: boolean, som: Sound?, aceso: boolean, pos: Vector3, vel: number, sPos: Vector3, sDir: Vector3, sT: number }
local voando: { [number]: Voo } = {}
local acabados: { [number]: number } = {} -- fim que chegou antes do começo (rede)
local pasta: Folder

local function cubo(tam: number, cf: CFrame, cor: Color3, neon: boolean, transp: number, dur: number, fim: CFrame, tamFim: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = cor
	p.Transparency = transp
	p.Size = Vector3.one * tam
	p.CFrame = cf
	p.Parent = pasta
	TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.one * tamFim, CFrame = fim }):Play()
	task.delay(dur, function() p:Destroy() end)
end

local function criar(id: number, origem: Vector3, dir: Vector3, t0: number, guiado: boolean)
	local M = if guiado then GuiadaModelo else BazucaModelo
	local m = Instance.new("Model")
	m.Name = "Foguete"
	local base = Instance.new("Part")
	base.Size = Vector3.one * 0.2
	base.Transparency = 1
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.CFrame = CFrame.identity
	base.Parent = m
	m.PrimaryPart = base
	local esc = M.ESCALA
	for _, c in M.voando() do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = c.mat or Enum.Material.SmoothPlastic
		p.Color = c.c
		p.Size = c.s * esc
		-- +Z do modelo vira a frente (-Z) da base
		p.CFrame = CFrame.Angles(0, math.pi, 0) * CFrame.new((c.o + c.s / 2 - M.CENTRO_VOANDO) * esc)
		p.Parent = m
	end
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 170, 80)
	luz.Brightness = 5
	luz.Range = 18
	luz.Parent = base
	m:PivotTo(CFrame.lookAt(origem, origem + dir))
	m.Parent = pasta
	TexturasMundo.arma(m, if guiado then "teleguiada" else "bazuca")
	local s = Audio.loop("voo_foguete", base)
	if s then Audio.ajustar(s, if guiado then 0 else 1) end
	luz.Enabled = not guiado -- o míssil acende o motor depois de sair
	voando[id] = { origem = origem, dir = dir, t0 = t0, peca = base, modelo = m, rastro = origem,
		guiado = guiado, som = s, aceso = not guiado, pos = origem, vel = 40, sPos = origem, sDir = dir, sT = t0 }
end

local function acabar(id: number)
	local v = voando[id]
	if not v then
		acabados[id] = os.clock()
		return
	end
	voando[id] = nil
	v.modelo:Destroy()
end

local function quadro(dt: number)
	local agora = workspace:GetServerTimeNow()
	for id, v in voando do
		local t = math.max(0, agora - v.t0)
		if t > (if v.guiado then Config.GUIADA_VIDA else Config.BAZUCA_VIDA) + 0.5 then
			acabar(id)
			continue
		end
		local p: Vector3, frente: Vector3
		if v.guiado then
			-- onde o servidor deve estar agora; o desenho corre para lá sem dar pulo
			local certo = v.sPos + v.sDir * v.vel * math.clamp(agora - v.sT, 0, 0.4)
			v.pos = (v.pos + v.dir * v.vel * dt):Lerp(certo, 1 - math.exp(-9 * dt))
			local d = v.dir:Lerp(v.sDir, 1 - math.exp(-12 * dt))
			if d.Magnitude > 0.05 then v.dir = d.Unit end
			p, frente = v.pos, v.dir
			if not v.aceso and t >= Config.GUIADA_MOTOR then
				v.aceso = true
				v.rastro = p
				local luz = v.peca:FindFirstChildOfClass("PointLight")
				if luz then luz.Enabled = true end
				if v.som then Audio.ajustar(v.som, 1) end
				Audio.tocar("motor_missil", p)
			end
		else
			p = BazucaModelo.posicao(v.origem, v.dir, t, Config.BAZUCA_VEL)
			frente = BazucaModelo.posicao(v.origem, v.dir, t + 0.03, Config.BAZUCA_VEL) - p
		end
		if frente.Magnitude < 0.01 then continue end
		local cf = CFrame.lookAt(p, p + frente) * CFrame.Angles(0, 0, if v.guiado then t * 2 else t * 9)
		v.modelo:PivotTo(cf)
		if not v.aceso then continue end
		-- rastro: um tufo a cada 1,6 stud percorrido (no máximo 5 por quadro) e fogo no bocal
		local bocal = (cf * CFrame.new(0, 0, 1)).Position
		local passo = bocal - v.rastro
		local n = math.min(5, math.floor(passo.Magnitude / 1.6))
		for i = 1, n do
			local q = v.rastro + passo * (i / n)
			local cinza = math.random(150, 205)
			local deriva = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5) * 1.6
			local giro = CFrame.Angles(math.random() * 3, math.random() * 3, 0)
			cubo(0.45 + math.random() * 0.3, CFrame.new(q) * giro, Color3.fromRGB(cinza, cinza - 4, cinza - 10), false, 0.15, 1.1 + math.random() * 0.7, CFrame.new(q + deriva) * giro, 1.5)
		end
		if n > 0 then v.rastro = bocal end
		local giroF = CFrame.Angles(math.random() * 3, math.random() * 3, 0)
		cubo(0.5, CFrame.new(bocal) * giroF, if math.random() < 0.5 then Color3.fromRGB(255, 220, 120) else Color3.fromRGB(255, 130, 40), true, 0, 0.12, CFrame.new(bocal - frente.Unit * 1.4) * giroF, 0.1)
	end
	for id, q in acabados do
		if os.clock() - q > 5 then acabados[id] = nil end
	end
end

function Foguetes.init()
	pasta = Instance.new("Folder")
	pasta.Name = "FoguetesLocais"
	pasta.Parent = workspace
end

function Foguetes.start()
	local ev = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Foguete") :: RemoteEvent
	ev.OnClientEvent:Connect(function(id: any, origem: any, dir: any, t0: any, extra: any)
		if typeof(id) ~= "number" then return end
		if typeof(origem) ~= "Vector3" then -- acabou
			acabar(id)
			return
		end
		if acabados[id] or typeof(dir) ~= "Vector3" or typeof(t0) ~= "number" then return end
		local v = voando[id]
		if v then -- notícia do míssil no ar
			if typeof(extra) == "number" then v.sPos, v.sDir, v.sT, v.vel = origem, dir, t0, extra end
			return
		end
		if typeof(extra) == "number" then return end -- entrou no meio do voo
		criar(id, origem, dir, t0, extra == "guiado")
	end)
	RunService.PreRender:Connect(quadro)
end

return Foguetes
