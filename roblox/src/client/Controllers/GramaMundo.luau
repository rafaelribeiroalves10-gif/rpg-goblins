--!strict
-- Grama em pé no gramado do mapa todo, só em volta da câmera (Shared/GramaModelo diz onde e como).
--   * As peças são deste cliente e reaproveitadas: o quadrado que fica para trás devolve as dele para o que aparece na
--     frente. Não colidem, não param bala nem raio, não fazem sombra e não passam pela rede.
--   * Um raio de cima para baixo confere se é o "Chao" mesmo: embaixo de telhado, entulho ou carro parado não nasce.
--   * Aos poucos: poucos quadrados por quadro, para não engasgar andando de moto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local GramaModelo = require(Shared:WaitForChild("GramaModelo") :: ModuleScript) :: any

local BairrosModelo = require(Shared:WaitForChild("BairrosModelo") :: ModuleScript) :: any

local GramaMundo = {}

local CELULAR = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local RAIO: number = if CELULAR then Config.GRAMA_RAIO_CELULAR else Config.GRAMA_RAIO
local QUANTAS: number = if CELULAR then Config.GRAMA_POR_CELA_CELULAR else Config.GRAMA_POR_CELA
local CELA: number = GramaModelo.CELA
local PASSO, FOLGA = 0.25, CELA -- FOLGA: só devolve um quadrado depois de onde nasce (não pisca na divisa)
local POR_QUADRO = if CELULAR then 3 else 5
local LONGE = CFrame.new(0, -400, 0) -- onde esperam as peças sem uso

type Cela = { x: number, z: number, pecas: { BasePart } }
local pasta: Folder
local celas: { [number]: Cela } = {}
local sobra: { BasePart } = {}
local fila: { Vector3 } = {} -- (x, 0, z) dos quadrados que faltam, o mais perto por último
local ligado = true
local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
filtro.IgnoreWater = true

local function chave(x: number, z: number): number return (x + 4096) * 8192 + z + 4096 end

local function peca(): BasePart
	local p = table.remove(sobra)
	if p then return p end
	local n = Instance.new("Part")
	n.Name = "Folhinha"
	n.Anchored = true
	n.CanCollide, n.CanQuery, n.CanTouch, n.CastShadow = false, false, false, false
	n.Material = Enum.Material.Grass
	n.TopSurface, n.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	n.Parent = pasta
	return n
end

local function devolver(k: number)
	local c = celas[k]
	if not c then return end
	celas[k] = nil
	for _, p in c.pecas do
		p.CFrame = LONGE
		table.insert(sobra, p)
	end
end

local function plantar(x: number, z: number)
	local c: Cela = { x = x, z = z, pecas = {} }
	for _, m in GramaModelo.cela(x, z, QUANTAS) do
		local achou = workspace:Raycast(m.p + Vector3.new(0, 60, 0), Vector3.new(0, -62, 0), filtro)
		if not achou then return end -- o chão ainda não chegou pelo streaming: tenta de novo no próximo passo
		if achou.Instance.Name ~= "Chao" then continue end
		for _, f in m.folhas do
			local p = peca()
			p.Size, p.Color, p.CFrame = f.s, f.c, f.cf
			table.insert(c.pecas, p)
		end
	end
	celas[chave(x, z)] = c
end

local function conferir()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local o = cam.CFrame.Position
	table.clear(fila)
	local vale = ligado and o.Y > -4 and o.Y < 90 -- no esgoto e lá do alto não precisa
	for k, c in celas do
		local d = Vector2.new((c.x + 0.5) * CELA - o.X, (c.z + 0.5) * CELA - o.Z).Magnitude
		if not vale or d > RAIO + FOLGA then devolver(k) end
	end
	if not vale then return end
	-- quem anda (gente, zumbi, veículo) não conta como teto
	local fora: { Instance } = {}
	for _, nome in { "Zumbis", "Motos", "Itens", "ArmasNoChao" } do
		local f = workspace:FindFirstChild(nome)
		if f then table.insert(fora, f) end
	end
	for _, j in game:GetService("Players"):GetPlayers() do if j.Character then table.insert(fora, j.Character) end end
	filtro.FilterDescendantsInstances = fora
	local cx, cz, n = math.floor(o.X / CELA), math.floor(o.Z / CELA), math.ceil(RAIO / CELA)
	for x = cx - n, cx + n do
		for z = cz - n, cz + n do
			if celas[chave(x, z)] then continue end
			local d = Vector2.new((x + 0.5) * CELA - o.X, (z + 0.5) * CELA - o.Z).Magnitude
			if d <= RAIO then table.insert(fila, Vector3.new(x, d, z)) end
		end
	end
	table.sort(fila, function(a, b) return a.Y > b.Y end)
end

-- liga e desliga (painel de teste: para comparar o FPS)
function GramaMundo.alternar(): boolean
	ligado = not ligado
	return ligado
end

function GramaMundo.start()
	if Config.MAPA_ESTILO ~= "escola" then return end
	pasta = Instance.new("Folder")
	pasta.Name = "GramaLocal"
	pasta.Parent = workspace
	task.spawn(function() -- a planta dos bairros, aos poucos: a grama e os ratos esperam por ela
		local desde = os.clock()
		BairrosModelo.preparar(function()
			if os.clock() - desde > (if CELULAR then 0.004 else 0.006) then task.wait(); desde = os.clock() end
		end)
	end)
	local falta = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if not BairrosModelo.pronto() then return end
		falta -= dt
		if falta <= 0 then
			falta = PASSO
			conferir()
		end
		for _ = 1, math.min(#fila, POR_QUADRO) do
			local q = table.remove(fila) :: Vector3
			plantar(q.X, q.Z)
		end
	end)
end

return GramaMundo
