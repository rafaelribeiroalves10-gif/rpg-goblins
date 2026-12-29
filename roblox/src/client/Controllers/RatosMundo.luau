--!strict
-- Ratos que atravessam correndo: de uma boca de lobo à outra na rua, de um buraco ao outro nas vielas e nos canos do esgoto
-- (rotas no Shared/DrenagemModelo e no BairrosModelo.tocas).
--   São deste cliente, só enfeite: não colidem, não param bala e não passam pela rede. Poucos por vez e só perto da câmera.
--   Param para farejar no meio do caminho; com gente perto, disparam.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local BairrosModelo = require(Shared:WaitForChild("BairrosModelo") :: ModuleScript) :: any
local DrenagemModelo = require(Shared:WaitForChild("DrenagemModelo") :: ModuleScript) :: any

local TexturasMundo = require(script.Parent:WaitForChild("TexturasMundo") :: ModuleScript) :: any
local TexturasRegra = require(Shared:WaitForChild("TexturasRegra") :: ModuleScript) :: any

local RatosMundo = {}

local CELULAR = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local QUANTOS: number = if CELULAR then Config.RATOS_CELULAR else Config.RATOS
local LONGE = CFrame.new(0, -420, 0)
local CORES = { Color3.fromHex("#4a4440"), Color3.fromHex("#5e5046"), Color3.fromHex("#38353a") }
local ROSA = Color3.fromHex("#b98a86")
-- frente = -Z, chão em y = 0: corpo, cabeça, orelhas, focinho e rabo
local PECAS = {
	{ s = Vector3.new(0.5, 0.42, 0.95), c = CFrame.new(0, 0.3, 0.05) },
	{ s = Vector3.new(0.36, 0.32, 0.42), c = CFrame.new(0, 0.32, -0.58) },
	{ s = Vector3.new(0.52, 0.18, 0.08), c = CFrame.new(0, 0.52, -0.46), rosa = true },
	{ s = Vector3.new(0.14, 0.12, 0.1), c = CFrame.new(0, 0.28, -0.83), rosa = true },
	{ s = Vector3.new(0.08, 0.08, 0.9), c = CFrame.new(0, 0.2, 0.95), rosa = true, rabo = true },
}

-- faces com desenho em cada peça (na mesma ordem); a cara, com o olho, estica nos dois lados da cabeça
local F = Enum.NormalId
local FACES: { { [Enum.NormalId]: string } } = {
	{ [F.Top] = "rato_pelo_tinta", [F.Left] = "rato_pelo_tinta", [F.Right] = "rato_pelo_tinta", [F.Back] = "rato_pelo_tinta", [F.Front] = "rato_pelo_tinta" },
	{ [F.Top] = "rato_pelo_tinta", [F.Left] = "rato_cara_tinta", [F.Right] = "rato_cara_tinta", [F.Front] = "rato_pelo_tinta" },
	{ [F.Front] = "rato_rabo_tinta", [F.Back] = "rato_rabo_tinta" },
	{},
	{ [F.Top] = "rato_rabo_tinta", [F.Left] = "rato_rabo_tinta", [F.Right] = "rato_rabo_tinta" },
}
local function vestir(p: BasePart, faces: { [Enum.NormalId]: string })
	for face, nome in faces do
		local img = TexturasMundo.imagem(nome)
		if not img then return end -- sem imagem (API desligada): fica liso
		local studs = TexturasRegra.NEUTRAS[nome]
		local cara = nome == "rato_cara_tinta"
		local t = TexturasMundo.textura(p, face, img, if cara then p.Size.Z else studs, if cara then p.Size.Y else studs, 0)
		t.Color3 = TexturasMundo.tinta(nome, p.Color)
	end
end

type Rato = { pecas: { BasePart }, rota: { Vector3 }?, comp: number, andou: number, vel: number, espera: number, para: number, lado: number, t: number }
local ratos: { Rato } = {}
local rotas: { { Vector3 } } = {}

local function esconder(r: Rato)
	r.rota = nil
	for _, p in r.pecas do p.CFrame = LONGE end
end

-- ponto e direção a `d` studs do começo
local function em(rota: { Vector3 }, d: number): (Vector3, Vector3)
	for k = 1, #rota - 1 do
		local a, b = rota[k], rota[k + 1]
		local l = (b - a).Magnitude
		if d <= l or k == #rota - 1 then return a:Lerp(b, math.clamp(d / l, 0, 1)), (b - a).Unit end
		d -= l
	end
	return rota[1], Vector3.zAxis
end

local function soltar(o: Vector3)
	local livres: { Rato } = {}
	for _, r in ratos do if not r.rota then table.insert(livres, r) end end
	if #livres == 0 then return end
	local perto: { { Vector3 } } = {}
	for _, q in rotas do
		local m = (q[1] + q[#q]) / 2
		if math.abs(m.Y - o.Y) < 14 and (m - o).Magnitude < Config.RATOS_RAIO then table.insert(perto, q) end
	end
	if #perto == 0 then return end
	local q = perto[math.random(#perto)]
	if math.random() < 0.5 then -- de lá para cá
		local v = {}
		for k = #q, 1, -1 do table.insert(v, q[k]) end
		q = v
	end
	local comp = 0
	for k = 1, #q - 1 do comp += (q[k + 1] - q[k]).Magnitude end
	for k = 1, math.min(#livres, if math.random() < 0.35 then math.random(2, 3) else 1) do -- às vezes vão em fila
		local r = livres[k]
		r.rota, r.comp, r.andou = q, comp, 0
		r.vel, r.espera = 9 + math.random() * 5, (k - 1) * (0.25 + math.random() * 0.3)
		r.para = if math.random() < 0.5 then comp * (0.25 + math.random() * 0.5) else math.huge
		r.lado, r.t = (math.random() - 0.5) * 0.7, math.random() * 6
	end
end

function RatosMundo.start()
	if Config.MAPA_ESTILO ~= "escola" then return end
	local pasta = Instance.new("Folder")
	pasta.Name = "RatosLocal"
	pasta.Parent = workspace
	for k = 1, QUANTOS do
		local pecas: { BasePart } = {}
		for n, d in PECAS do
			local p = Instance.new("Part")
			p.Name = "Rato"
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			p.Size, p.CFrame = d.s, LONGE
			p.Color = if d.rosa then ROSA else CORES[k % #CORES + 1]
			p.Material = Enum.Material.SmoothPlastic
			vestir(p, FACES[n])
			p.Parent = pasta
			table.insert(pecas, p)
		end
		table.insert(ratos, { pecas = pecas, rota = nil, comp = 0, andou = 0, vel = 0, espera = 0, para = 0, lado = 0, t = 0 })
	end
	task.spawn(function()
		for _, q in DrenagemModelo.rotas() do table.insert(rotas, q) end
		while not BairrosModelo.pronto() do task.wait(0.5) end -- quem prepara é o GramaMundo
		for _, q in BairrosModelo.tocas() do table.insert(rotas, q) end
	end)
	local falta = 2
	RunService.Heartbeat:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local o = cam.CFrame.Position
		falta -= dt
		if falta <= 0 then
			falta = 0.8 + math.random() * 2.2
			soltar(o)
		end
		local char = Players.LocalPlayer.Character
		local eu = char and char.PrimaryPart
		local partes: { BasePart }, quadros: { CFrame } = {}, {}
		for _, r in ratos do
			local rota = r.rota
			if not rota then continue end
			if r.espera > 0 then r.espera -= dt; if r.andou == 0 then continue end end -- ainda dentro do buraco, ou farejando
			local p, dir = em(rota, r.andou)
			local susto = eu ~= nil and ((eu :: BasePart).Position - p).Magnitude < 11
			if susto then r.espera, r.para = 0, math.huge end
			local anda = r.espera <= 0
			if anda then
				r.andou += (if susto then 21 else r.vel) * dt
				if r.andou >= r.para then r.para = math.huge; r.espera = 0.5 + math.random() * 0.9 end
				if r.andou >= r.comp then esconder(r); continue end
			end
			r.t += dt * (if anda then r.vel * 2.2 else 9)
			-- ziguezague que some perto dos buracos
			local folga = math.min(1, r.andou / 3, (r.comp - r.andou) / 3)
			local lado = dir:Cross(Vector3.yAxis) * (r.lado + math.sin(r.andou * 0.7) * 0.35) * folga
			local q = CFrame.lookAt(p + lado, p + lado + dir) * CFrame.new(0, if anda then math.abs(math.sin(r.t)) * 0.08 else 0, 0)
				* CFrame.Angles(if anda then math.sin(r.t) * 0.07 else 0.12 + math.sin(r.t) * 0.04, 0, 0) -- parado, ergue o focinho
			for k, d in PECAS do
				table.insert(partes, r.pecas[k])
				table.insert(quadros, q * (if d.rabo then CFrame.new(0, 0, 0.5) * CFrame.Angles(0, math.sin(r.t * 0.6) * 0.45, 0) * CFrame.new(0, 0, -0.5) * d.c else d.c))
			end
		end
		if #partes > 0 then workspace:BulkMoveTo(partes, quadros, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
end

return RatosMundo
