--!strict
-- Fogo das fogueiras no cliente (quem decide se está acesa é o servidor: Systems/Fogueiras, atributo "Fogo" 0..1).
--   Para cada Model com a tag "Fogueira": chamas em blocos Neon (FogueiraModelo.CHAMAS) que tremem e mudam de altura,
--   luz laranja piscando, fagulhas subindo e fumaça cinza levada pelo vento (VentoX/Z do workspace).
--   Atributo "Tamanho" (opcional) aumenta as chamas: o fogo das bombas do posto usa.
--   Apagada (Fogo = 0): só o brilho fraco da brasa, que vai sumindo. Longe da câmera (> 140 studs) não anima.
--   Acesa e perto: som de fogo crepitando em loop ("fogueira" em Shared/Sons, volume com o fogo) e brasas que
--   estalam, pulam para fora e caem apagando no chão (Particulas.brasa).
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FogueiraModelo = require(Shared:WaitForChild("FogueiraModelo") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any

local Fogueiras = {}

local LONGE = 140
local MAX_FAGULHAS = 10
local MAX_FUMACA = 8
local PERTO_SOM = 45

type Particula = { parte: BasePart, vida: number, dur: number, vel: Vector3, pos: Vector3, tam: number }
type Fogo = {
	modelo: Model,
	base: BasePart,
	chamas: { { partes: { BasePart }, a: number, l: number, x: number, z: number, fase: number } },
	luz: PointLight,
	fagulhas: { Particula },
	fumaca: { Particula },
	acumFag: number,
	acumFum: number,
	brilho: number,
	som: Sound?,
	proxBrasa: number,
}
local fogos: { [Model]: Fogo } = {}
local pasta: Folder

local function peca(tam: Vector3, cor: Color3, mat: Enum.Material, transp: number?): BasePart
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = tam
	p.Color = cor
	p.Material = mat
	p.Transparency = transp or 0
	p.Parent = pasta
	return p
end

local function adicionar(m: Instance)
	if not m:IsA("Model") or fogos[m] then return end
	local base = m:WaitForChild("Base", 10)
	if not base or not base:IsA("BasePart") or not m.Parent then return end
	local chamas = {}
	local e = m:GetAttribute("Tamanho") :: number? or 1 -- incêndio (bomba do posto): a mesma chama, maior
	for _, c in FogueiraModelo.CHAMAS do
		-- 3 andares afinando: embaixo quase branca, no meio a cor, em cima puxando pro vermelho
		local cores = { c.c:Lerp(Color3.fromRGB(255, 245, 200), 0.45), c.c, c.c:Lerp(Color3.fromRGB(200, 50, 20), 0.45) }
		local partes: { BasePart } = {}
		for k = 1, 3 do table.insert(partes, peca(Vector3.new(c.l, c.a / 3, c.l), cores[k], Enum.Material.Neon, 0.1)) end
		table.insert(chamas, { partes = partes, a = c.a * e, l = c.l * e, x = c.x * e, z = c.z * e, fase = math.random() * 10 })
	end
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 150, 70)
	luz.Range = 22
	luz.Shadows = true
	luz.Parent = base
	fogos[m] = { modelo = m, base = base, chamas = chamas, luz = luz, fagulhas = {}, fumaca = {}, acumFag = 0, acumFum = 0, brilho = 0, som = nil, proxBrasa = 0 }
end

local function remover(m: Instance)
	local f = fogos[m :: Model]
	if not f then return end
	for _, c in f.chamas do
		for _, p in c.partes do p:Destroy() end
	end
	for _, p in f.fagulhas do p.parte:Destroy() end
	for _, p in f.fumaca do p.parte:Destroy() end
	f.luz:Destroy()
	if f.som then f.som:Destroy() end
	fogos[m :: Model] = nil
end

local function passoParticulas(lista: { Particula }, dt: number, fumaca: boolean)
	for i = #lista, 1, -1 do
		local p = lista[i]
		p.vida += dt
		if p.vida >= p.dur then
			p.parte:Destroy()
			table.remove(lista, i)
		else
			local t = p.vida / p.dur
			p.pos += p.vel * dt
			if fumaca then
				local s = p.tam * (1 + t * 2.5)
				p.parte.Size = Vector3.new(s, s, s)
				p.parte.Transparency = 0.45 + t * 0.55
			else
				p.parte.Transparency = t
			end
			p.parte.CFrame = CFrame.new(p.pos) * CFrame.Angles(p.vida * 2, p.vida * 3, 0)
		end
	end
end

local function passo(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local agora = os.clock()
	local vento = Vector3.new(workspace:GetAttribute("VentoX") :: number? or 0, 0, workspace:GetAttribute("VentoZ") :: number? or 0)
	for m, f in fogos do
		if not m.Parent then
			remover(m)
			continue
		end
		local centro = f.base.Position - Vector3.new(0, 0.2, 0)
		local longe = (cam.CFrame.Position - centro).Magnitude > LONGE
		local fogo = m:GetAttribute("Fogo") :: number? or 0
		-- brilho segue o fogo devagar (acende e apaga sem pulo)
		f.brilho += (fogo - f.brilho) * math.min(1, dt * 2)
		local b = f.brilho
		-- chamas
		for i, c in f.chamas do
			if b < 0.05 or longe then
				for _, p in c.partes do p.Transparency = 1 end
			else
				local tremeA = 0.75 + 0.25 * math.sin(agora * (7 + i) + c.fase) + 0.12 * math.sin(agora * 17 + c.fase * 3)
				local alt = c.a * b * tremeA
				local larg = c.l * (0.7 + 0.3 * b) * (0.9 + 0.1 * math.sin(agora * 11 + c.fase))
				local inclina = CFrame.Angles(vento.Z * 0.02, 0, -vento.X * 0.02)
				local giro = CFrame.Angles(0, agora * (0.6 + i * 0.2) + c.fase, 0)
				local pe = CFrame.new(centro + Vector3.new(c.x, 0.6, c.z)) * inclina
				for k, p in c.partes do
					local h = alt / 3
					local ondula = math.sin(agora * 9 + c.fase + k * 1.7) * 0.08 * k -- a ponta balança mais
					p.Size = Vector3.new(larg * (1.12 - k * 0.27), h, larg * (1.12 - k * 0.27))
					p.CFrame = pe * CFrame.new(ondula, h * (k - 0.5), ondula * 0.6) * giro
					p.Transparency = 0.05 + (1 - b) * 0.4 + (k - 1) * 0.08
				end
			end
		end
		-- luz: pisca com o fogo; apagada fica só o brilho da brasa
		local pisca = 0.85 + 0.15 * math.sin(agora * 13) * math.sin(agora * 7.3)
		f.luz.Brightness = (0.25 + b * 2.2) * pisca * (if fogo > 0 or b > 0.02 then 1 else 0.4)
		f.luz.Range = 8 + 16 * b
		f.luz.Color = if b > 0.1 then Color3.fromRGB(255, 150, 70) else Color3.fromRGB(210, 80, 30)
		-- fagulhas e fumaça
		if not longe then
			if b > 0.1 then
				f.acumFag += dt * 6 * b
				while f.acumFag >= 1 and #f.fagulhas < MAX_FAGULHAS do
					f.acumFag -= 1
					local p = peca(Vector3.new(0.12, 0.12, 0.12), Color3.fromRGB(255, 190, 80), Enum.Material.Neon)
					local pos = centro + Vector3.new((math.random() - 0.5) * 1.4, 1, (math.random() - 0.5) * 1.4)
					local vel = Vector3.new((math.random() - 0.5) * 1.2, 3 + math.random() * 3, (math.random() - 0.5) * 1.2) + vento * 0.15
					table.insert(f.fagulhas, { parte = p, vida = 0, dur = 0.8 + math.random() * 1, vel = vel, pos = pos, tam = 0.12 })
				end
				f.acumFag = math.min(f.acumFag, 2)
			end
			-- fumaça: mais grossa logo depois de apagar (brasa) e com o fogo baixo
			local taxaFum = if b > 0.1 then 1.5 + (1 - b) * 1.5 elseif b > 0.01 then 2.5 else 0
			f.acumFum += dt * taxaFum
			while f.acumFum >= 1 and #f.fumaca < MAX_FUMACA do
				f.acumFum -= 1
				local cinza = 70 + math.random(0, 40)
				local tam = 0.5 + math.random() * 0.4
				local p = peca(Vector3.new(tam, tam, tam), Color3.fromRGB(cinza, cinza, cinza), Enum.Material.SmoothPlastic, 0.45)
				local pos = centro + Vector3.new((math.random() - 0.5) * 1, 2 + b * 1.5, (math.random() - 0.5) * 1)
				local vel = Vector3.new((math.random() - 0.5) * 0.4, 1.6 + math.random(), (math.random() - 0.5) * 0.4) + vento * 0.35
				table.insert(f.fumaca, { parte = p, vida = 0, dur = 3 + math.random() * 2, vel = vel, pos = pos, tam = tam })
			end
			f.acumFum = math.min(f.acumFum, 2)
		end
		-- som do fogo (só perto) e brasas estalando
		local dist = (cam.CFrame.Position - centro).Magnitude
		if b > 0.08 and dist < PERTO_SOM then
			if not f.som or not f.som.Parent then f.som = Audio.loop("fogueira", f.base) end
			if f.som then Audio.ajustar(f.som, 0.3 + 0.7 * b) end
			if agora > f.proxBrasa then
				f.proxBrasa = agora + (0.7 + math.random() * 2.2) / math.max(b, 0.3)
				Particulas.brasa(centro + Vector3.new((math.random() - 0.5) * 0.8, 0.7, (math.random() - 0.5) * 0.8))
				Audio.tocar("estalo_brasa", f.base)
			end
		elseif f.som then
			f.som:Destroy()
			f.som = nil
		end
		passoParticulas(f.fagulhas, dt, false)
		passoParticulas(f.fumaca, dt, true)
	end
end

function Fogueiras.start()
	pasta = Instance.new("Folder")
	pasta.Name = "FogoFogueiras"
	pasta.Parent = workspace
	CollectionService:GetInstanceAddedSignal("Fogueira"):Connect(function(m) task.spawn(adicionar, m) end)
	CollectionService:GetInstanceRemovedSignal("Fogueira"):Connect(remover)
	for _, m in CollectionService:GetTagged("Fogueira") do task.spawn(adicionar, m) end
	RunService.RenderStepped:Connect(passo)
end

return Fogueiras
