--!strict
-- As miudezas do mapa (maçaneta, garrafa, caco, papel, parafuso...) somem de longe: três em cada quatro peças são enfeite.
--   * Só neste cliente e só o desenho (LocalTransparencyModifier): a peça continua no lugar, e o streaming cuida dela
--     como sempre. Shared/Miudeza diz o que some; Config.MIUDEZA_LONGE, a que distância.
--   * O mapa fica numa grade de quadrados de CELA studs. Conta a distância da câmera até a BORDA do quadrado, então nada
--     some mais perto que o combinado, e o quadrado muda todo de uma vez (sem conferir peça por peça).
--   * Aos poucos: até MIUDEZA_POR_QUADRO peças por quadro, primeiro as que aparecem.
--   * Na luneta, o que está na frente conta como se estivesse mais perto.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Miudeza = require(Shared:WaitForChild("Miudeza") :: ModuleScript) :: any

local MiudezasMundo = {}

local CELA, PASSO, FOLGA = 32, 0.2, 1.1 -- FOLGA: só some 10% depois de onde aparece (na divisa não pisca)
local RAIOS: { number } = {}
do
	local k = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then Config.MIUDEZA_CELULAR else 1
	for n, r in Config.MIUDEZA_LONGE do RAIOS[n] = r * k end
end

type Balde = { pecas: { [BasePart]: true }, tem: boolean, quer: boolean, naFila: boolean }
type Cela = { x: number, z: number, baldes: { Balde } }
local celas: { [number]: Cela } = {}
local baldeDe: { [BasePart]: Balde } = {}
local chegando: { BasePart } = {} -- vieram pelo streaming e ainda não foram para a grade
local mostrar: { Balde }, esconder: { Balde } = {}, {}
local ligado = true

-- a câmera, lida uma vez por passo
local olhoX, olhoZ, frenteX, frenteZ, zoom = 0, 0, 0, -1, 1
local function lerCamera()
	local cam = workspace.CurrentCamera
	local p, l = cam.CFrame.Position, cam.CFrame.LookVector
	olhoX, olhoZ = p.X, p.Z
	local m = math.sqrt(l.X * l.X + l.Z * l.Z)
	if m > 0.05 then frenteX, frenteZ = l.X / m, l.Z / m end
	zoom = math.tan(math.rad(cam.FieldOfView) / 2) / math.tan(math.rad(35))
end

-- distância até a borda do quadrado, como se vê
local function distancia(c: Cela): number
	local dx = math.max(c.x - olhoX, 0, olhoX - c.x - CELA)
	local dz = math.max(c.z - olhoZ, 0, olhoZ - c.z - CELA)
	local d = math.sqrt(dx * dx + dz * dz)
	if zoom < 0.6 and d > 0 then
		local mx, mz = c.x + CELA / 2 - olhoX, c.z + CELA / 2 - olhoZ
		local lado = math.abs(mx * frenteZ - mz * frenteX) -- quanto o meio dele foge da linha da mira
		if mx * frenteX + mz * frenteZ > 0 and lado < CELA + d * zoom * 1.5 then return d * zoom end
	end
	return d
end

local function aparece(n: number, d: number, tem: boolean): boolean
	return not ligado or d < RAIOS[n] * (if tem then FOLGA else 1)
end

local function pintar(p: BasePart, sim: boolean)
	local v = if sim then 0 else 1
	if p.LocalTransparencyModifier ~= v then p.LocalTransparencyModifier = v end
end

local function guardar(p: BasePart)
	if baldeDe[p] or p.Transparency >= 1 or (p.Name :: string) == "Fixa" then return end
	if not p.Anchored and p.Name ~= "Folha" then return end -- o que anda fica de fora (folha de porta e gaveta entra)
	local n = Miudeza.nivel(p.Size, p.Material, p.CanCollide, (p.Name :: string) == "Letra")
	if not n then return end
	-- no posto e no caminhão-tanque, mangueira e bico mudam de lugar e de dono
	if p:FindFirstAncestor("BombasPosto") then return end
	local q = p.Position
	local x, z = math.floor(q.X / CELA), math.floor(q.Z / CELA)
	local k = (x + 4096) * 8192 + z + 4096
	local c = celas[k]
	if not c then
		local nova: Cela = { x = x * CELA, z = z * CELA, baldes = {} }
		local d = distancia(nova)
		for i = 1, #RAIOS do
			local sim = aparece(i, d, false)
			nova.baldes[i] = { pecas = {}, tem = sim, quer = sim, naFila = false }
		end
		celas[k] = nova
		c = nova
	end
	local b = c.baldes[n]
	b.pecas[p] = true
	baldeDe[p] = b
	pintar(p, b.tem) -- sempre: a mesma peça pode voltar pelo streaming ainda escondida
end

local function esquecer(d: Instance)
	local b = baldeDe[d :: any]
	if not b then return end
	b.pecas[d :: any] = nil
	baldeDe[d :: any] = nil
end

local function conferir()
	lerCamera()
	for _, c in celas do
		local d = distancia(c)
		for n, b in c.baldes do
			b.quer = aparece(n, d, b.tem)
			if b.quer ~= b.tem and not b.naFila then
				b.naFila = true
				table.insert(if b.quer then mostrar else esconder, b)
			end
		end
	end
end

local function andar()
	-- chegou pelo streaming: vai para a grade já do jeito certo
	for _ = 1, math.min(#chegando, 800) do
		local p = table.remove(chegando) :: BasePart
		if p:IsDescendantOf(workspace) then guardar(p) end
	end
	local resta = Config.MIUDEZA_POR_QUADRO
	while resta > 0 do
		local b = table.remove(mostrar) or table.remove(esconder)
		if not b then break end
		b.naFila = false
		resta -= 1
		if b.tem ~= b.quer then -- mudou de ideia enquanto esperava? então não faz nada
			b.tem = b.quer
			for p in b.pecas do
				pintar(p, b.tem)
				resta -= 1
			end
		end
	end
end

-- liga e desliga (painel de teste: para comparar o FPS)
function MiudezasMundo.alternar(): boolean
	ligado = not ligado
	return ligado
end

function MiudezasMundo.start()
	local f = workspace:WaitForChild("Predios")
	lerCamera()
	f.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then table.insert(chegando, d) end end)
	f.DescendantRemoving:Connect(esquecer)
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") then table.insert(chegando, d) end
	end
	local falta = 0
	RunService.Heartbeat:Connect(function(dt: number)
		falta -= dt
		if falta <= 0 then
			falta = PASSO
			conferir()
		end
		andar()
	end)
end

return MiudezasMundo
