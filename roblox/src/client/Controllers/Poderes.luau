--!strict
-- Desenha os poderes dos chefes e do homem de terno (remote "Poder"; quem decide o dano é o servidor):
--   area: círculo que enche até estourar · poca: mancha que fica no chão · voa: gosma, pedra ou bomba em arco
--   fumaca: sumiu/apareceu · cura: cruzes verdes · bala: tiro do Paciente Zero
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local ev = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Poder") :: RemoteEvent

local Poderes = {}
local LONGE = 260
local DEITADO = CFrame.Angles(0, 0, math.pi / 2) -- cilindro em pé vira disco no chão

local function peca(tam: Vector3, cf: CFrame, cor: Color3, transp: number, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = mat or Enum.Material.Neon
	p.Size, p.CFrame, p.Color, p.Transparency = tam, cf, cor, transp
	p.Parent = workspace
	return p
end
local function disco(pos: Vector3, raio: number, alto: number, cor: Color3, transp: number): Part
	local p = peca(Vector3.new(0.12, raio * 2, raio * 2), CFrame.new(pos + Vector3.new(0, alto, 0)) * DEITADO, cor, transp)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function tween(p: Instance, t: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	TweenService:Create(p, TweenInfo.new(t, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	Debris:AddItem(p, t + 0.05)
end
local function pedacos(pos: Vector3, cor: Color3, quantos: number, raio: number, alto: number, mat: Enum.Material?)
	for _ = 1, quantos do
		local a, s = math.random() * math.pi * 2, 0.4 + math.random() * 0.8
		local p = peca(Vector3.one * s, CFrame.new(pos), cor, 0, mat)
		local r = raio * (0.4 + math.random() * 0.6)
		tween(p, 0.5 + math.random() * 0.3, {
			CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * r, alto * math.random(), math.sin(a) * r)) * CFrame.Angles(math.random() * 4, math.random() * 4, 0),
			Size = Vector3.one * 0.1, Transparency = 0.6,
		})
	end
end

local FAZ: { [string]: (...any) -> () } = {}

function FAZ.area(pos: Vector3, raio: number, atraso: number, corHex: string, jeito: string)
	local cor = Color3.fromHex(corHex)
	local fundo = disco(pos, raio, 0.12, Color3.fromRGB(190, 30, 24), 0.72)
	local enche = disco(pos, 0.5, 0.2, cor, 0.45)
	TweenService:Create(enche, TweenInfo.new(atraso, Enum.EasingStyle.Linear), { Size = Vector3.new(0.12, raio * 2, raio * 2) }):Play()
	task.wait(atraso)
	fundo:Destroy()
	enche:Destroy()
	if jeito == "raio" then
		local p = peca(Vector3.new(0.9, 46, 0.9), CFrame.new(pos + Vector3.new(0, 23, 0)), cor, 0)
		tween(p, 0.3, { Size = Vector3.new(0.1, 46, 0.1), Transparency = 1 })
		pedacos(pos, cor, 8, raio, 3)
		Audio.tocar("impacto_metal", pos, { tom = 0.5 })
	elseif jeito == "gosma" then
		pedacos(pos, cor, 10, raio, 3)
		Audio.tocar("impacto_carne", pos, { tom = 0.6 })
	else
		pedacos(pos, Color3.fromRGB(120, 105, 85), 16, raio * 1.1, 7, Enum.Material.Slate)
		local onda = disco(pos, raio * 0.5, 0.2, cor, 0.3)
		tween(onda, 0.35, { Size = Vector3.new(0.12, raio * 2.4, raio * 2.4), Transparency = 1 })
		Audio.tocar("porta_batida", pos, { tom = 0.45 })
	end
end

function FAZ.poca(pos: Vector3, raio: number, dura: number, corHex: string)
	local cor = Color3.fromHex(corHex)
	local p = disco(pos, raio * 0.4, 0.1, cor, 0.35)
	TweenService:Create(p, TweenInfo.new(0.25), { Size = Vector3.new(0.12, raio * 2, raio * 2) }):Play()
	local fim = os.clock() + dura
	while os.clock() < fim do -- bolhas / labaredas subindo
		local a, r = math.random() * math.pi * 2, math.random() * raio * 0.8
		local b = peca(Vector3.one * (0.4 + math.random() * 0.5), CFrame.new(pos + Vector3.new(math.cos(a) * r, 0.2, math.sin(a) * r)), cor, 0.1)
		tween(b, 0.6, { CFrame = b.CFrame + Vector3.new(0, 2.2, 0), Size = Vector3.one * 0.1, Transparency = 0.8 })
		task.wait(0.16)
	end
	tween(p, 0.4, { Transparency = 1 })
end

function FAZ.voa(de: Vector3, ate: Vector3, tempo: number, corHex: string, forma: string)
	local pedra = forma ~= "gosma"
	local cor = if forma == "pedra" then Color3.fromRGB(125, 118, 108) else Color3.fromHex(corHex)
	local p = peca(Vector3.one * (if pedra then 2.6 else 1.4), CFrame.new(de), cor, 0, if pedra then Enum.Material.Concrete else nil)
	local alto = 5 + (ate - de).Magnitude * 0.16
	local t0 = os.clock()
	while os.clock() - t0 < tempo do
		local k = (os.clock() - t0) / tempo
		p.CFrame = CFrame.new(de:Lerp(ate, k) + Vector3.new(0, math.sin(k * math.pi) * alto, 0)) * CFrame.Angles(k * 9, k * 5, 0)
		RunService.PreRender:Wait()
	end
	p:Destroy()
end

function FAZ.fumaca(pos: Vector3, corHex: string)
	local cor = Color3.fromHex(corHex):Lerp(Color3.fromRGB(30, 30, 34), 0.55)
	for _ = 1, 12 do
		local p = peca(Vector3.one * (1 + math.random()), CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random() * 3 - 1, math.random() - 0.5) * 2), cor, 0.2, Enum.Material.SmoothPlastic)
		tween(p, 0.7 + math.random() * 0.4, { CFrame = p.CFrame + Vector3.new(math.random() * 6 - 3, math.random() * 4, math.random() * 6 - 3), Size = Vector3.one * 3, Transparency = 1 })
	end
	Audio.tocar("golpe_ar", pos, { tom = 0.5 })
end

function FAZ.cura(pos: Vector3)
	for _ = 1, 4 do
		local c = CFrame.new(pos + Vector3.new(math.random() * 6 - 3, math.random() * 3 - 1, math.random() * 6 - 3))
		for _, s in { Vector3.new(0.9, 0.3, 0.3), Vector3.new(0.3, 0.9, 0.3) } do
			local p = peca(s, c, Color3.fromRGB(90, 220, 120), 0)
			tween(p, 0.8, { CFrame = c + Vector3.new(0, 3, 0), Transparency = 1 })
		end
	end
end

function FAZ.bala(de: Vector3, ate: Vector3, carne: boolean, som: string?)
	local d = ate - de
	if d.Magnitude < 0.5 then return end
	local p = peca(Vector3.new(0.09, 0.09, d.Magnitude), CFrame.lookAt(de + d / 2, ate), Color3.fromRGB(255, 214, 120), 0.2)
	tween(p, 0.12, { Transparency = 1 })
	local clarao = peca(Vector3.one * 0.8, CFrame.new(de) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Color3.fromRGB(255, 190, 80), 0)
	tween(clarao, 0.08, { Size = Vector3.one * 0.1 })
	pedacos(ate, if carne then Color3.fromRGB(130, 22, 18) else Color3.fromRGB(150, 130, 100), 5, 1.4, 1, Enum.Material.SmoothPlastic)
	if som ~= "" then Audio.tocar(som or "tiro_pistola", de) end -- "" = os outros chumbos do mesmo tiro
	Audio.tocar(if carne then "impacto_carne" else "impacto_terra", ate)
end

function Poderes.start()
	ev.OnClientEvent:Connect(function(tipo: string, pos: any, ...: any)
		local f = FAZ[tipo]
		if not f or typeof(pos) ~= "Vector3" or (pos - workspace.CurrentCamera.CFrame.Position).Magnitude > LONGE then return end
		f(pos, ...)
	end)
end

return Poderes
