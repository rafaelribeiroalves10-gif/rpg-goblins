--!strict
-- Texturas dos jogadores: pele quase lisa, malha, jeans, couro e cabelo em mechas, tingidos com a cor escolhida por cada
-- um. Vale para o corpo (pasta Visual) e para as roupas achadas (pastas Roupa_...); colete, capacete, cinto e mochila são
-- do TexturasMundo. Qual peça leva qual textura: TexturasRegra.pessoa. O rosto continua liso.
--   * Só neste cliente: você sempre, e os outros mais perto da câmera (PESSOA_TEXTURA_MAX, no raio dos zumbis).
--   * Trocou de roupa ou de aparência: refaz na conferida seguinte.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local TexturasRegra = require(Shared:WaitForChild("TexturasRegra") :: ModuleScript) :: any
local TexturasMundo = require(script.Parent:WaitForChild("TexturasMundo") :: ModuleScript) :: any
local TexturasZumbi = require(script.Parent:WaitForChild("TexturasZumbi") :: ModuleScript) :: any

local TexturasPessoa = {}

local CELULAR = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local RAIO: number = Config.ZUMBI_TEXTURA_RAIO * (if CELULAR then 0.7 else 1)
local MAXIMO: number = if CELULAR then Config.PESSOA_TEXTURA_MAX_CELULAR else Config.PESSOA_TEXTURA_MAX
local PASSO, FACES_MAX = 0.3, 220 -- pessoa toda vestida usa umas 200

type Feito = { reg: any, marca: { any } }
local feitos: { [Model]: Feito } = {}

-- o que muda quando a pessoa troca de roupa ou de aparência: as pastas, quantas peças cada uma tem e as cores do corpo
local function marcaDe(m: Model): ({ any }, { Instance })
	local marca: { any }, pastas: { Instance } = {}, {}
	for _, f in m:GetChildren() do
		if f:IsA("Folder") and (f.Name == "Visual" or string.sub(f.Name, 1, 6) == "Roupa_") then
			table.insert(pastas, f)
			table.insert(marca, f)
			table.insert(marca, #f:GetChildren())
		end
	end
	for _, nome in { "Head", "UpperTorso", "LeftUpperLeg" } do
		local p = m:FindFirstChild(nome)
		table.insert(marca, if p and p:IsA("BasePart") then p.Color else false)
	end
	return marca, pastas
end

local function igual(a: { any }, b: { any }): boolean
	if #a ~= #b then return false end
	for i, v in a do
		if b[i] ~= v then return false end
	end
	return true
end

local function despir(m: Model)
	local f = feitos[m]
	if not f then return end
	feitos[m] = nil
	TexturasZumbi.soltar(f.reg)
end

local function cuidar(m: Model)
	local cabeca, torso = m:FindFirstChild("Head"), m:FindFirstChild("UpperTorso")
	if not cabeca or not cabeca:IsA("BasePart") or not torso or not torso:IsA("BasePart") or not m:FindFirstChild("Visual") then return end
	-- corpo escondido agora (luneta, câmera colada): espera, senão a textura nova ficaria escondida para sempre
	if cabeca.LocalTransparencyModifier > 0.5 then return end
	local marca, pastas = marcaDe(m)
	local f = feitos[m]
	if f and igual(f.marca, marca) then return end
	despir(m)
	local corpo, roupas = TexturasZumbi.separar(m, pastas)
	local pele, camisa = cabeca.Color, torso.Color
	local function escolha(s: Vector3, c: Color3, mat: Enum.Material, membro: string): string?
		return TexturasRegra.pessoa(s, c, mat, pele, camisa, membro)
	end
	feitos[m] = { reg = TexturasZumbi.vestir(corpo, roupas, escolha, m:GetScale(), FACES_MAX), marca = marca }
end

local function conferir()
	local olho = workspace.CurrentCamera.CFrame.Position
	local perto: { { m: Model, d: number } } = {}
	for _, j in Players:GetPlayers() do
		local m = j.Character
		local raiz = m and m:FindFirstChild("HumanoidRootPart")
		if not m or not m.Parent or not raiz or not raiz:IsA("BasePart") then continue end
		local d = if j == Players.LocalPlayer then 0 else (raiz.Position - olho).Magnitude * (if feitos[m] then 0.85 else 1)
		if d < RAIO then table.insert(perto, { m = m, d = d }) end
	end
	table.sort(perto, function(a, b) return a.d < b.d end)
	local fica: { [Model]: boolean } = {}
	for i = 1, math.min(MAXIMO, #perto) do fica[perto[i].m] = true end
	for m in feitos do
		if not fica[m] then despir(m) end
	end
	for m in fica do cuidar(m) end
end

function TexturasPessoa.start()
	if not TexturasMundo.imagem("pele_tinta") then return end -- sem API de imagem e sem ids: fica liso
	while true do
		local ok, erro = pcall(conferir :: any)
		if not ok then warn("[TexturasPessoa] " .. tostring(erro)) end
		task.wait(PASSO)
	end
end

return TexturasPessoa
