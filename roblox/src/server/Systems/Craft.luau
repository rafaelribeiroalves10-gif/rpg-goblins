--!strict
-- Craft com sucata e pano (receitas em Shared/Receitas). Decidido NO SERVIDOR: confere se tem o material (e se está
-- na bancada quando a receita pede), espera o tempo da receita e só então gasta o material e entrega o resultado
-- (o que não couber cai no chão). A bancada de trabalho fica perto do nascimento; segurar E nela abre o craft.
-- Atributos no personagem enquanto faz: CraftReceita (id) e CraftFim (hora do servidor em que termina).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Itens = require(Shared.Itens)
local Receitas = require(Shared.Receitas)
local Types = require(Shared.Types)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Rede = require(script.Parent.Rede)
local Inventario = require(script.Parent.Inventario)
local Mochilas = require(script.Parent.Mochilas)
local Cintos = require(script.Parent.Cintos)

local Craft = {}

local hex = Color3.fromHex
local fazendo: { [Player]: boolean } = {}

-- bancada de trabalho em blocos (pixels de 0,1 stud, base no chão, frente = +Z)
function Craft.bancada(): { Types.Caixa }
	local L: { Types.Caixa } = {}
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: string, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = hex(c), mat = mat or Enum.Material.WoodPlanks })
	end
	local M = Enum.Material.Metal
	B(-16, 22, -7, 32, 2.2, 14, "#7a5a3a") -- tampo
	B(-16.1, 21.6, 6.8, 32.2, 0.6, 0.4, "#5e432a") -- borda gasta
	for _, x in { -15, 13 } do for _, z in { -6, 4 } do B(x, 0, z, 2, 22, 2, "#5e432a") end end -- pernas
	B(-15, 6, -6, 30, 1, 12, "#6b4e33") -- prateleira de baixo
	B(-12, 7, -4, 8, 2, 6, "#6f7378", M); B(-9, 9, -3, 3, 2, 3, "#7a3e1f", Enum.Material.CorrodedMetal) -- sucata guardada
	B(2, 7, -4, 9, 3, 7, "#a3473a", Enum.Material.Fabric); B(2.2, 10, -3.6, 8.6, 1.5, 6.4, "#5d6b7a", Enum.Material.Fabric) -- panos
	-- painel de ferramentas atrás
	B(-16, 24.2, -7.6, 32, 16, 1, "#5e432a")
	for i = 0, 6 do B(-14 + i * 4.4, 26, -6.62, 0.5, 0.5, 0.1, "#2a2a26", M) end -- furos
	B(-12, 28, -6.6, 1, 8, 0.5, "#8a8e93", M); B(-12.8, 35, -6.6, 2.6, 1.5, 0.5, "#8a8e93", M) -- chave inglesa
	B(-7, 29, -6.6, 0.8, 6, 0.5, "#b02a20", Enum.Material.Plastic); B(-5.6, 29, -6.6, 0.8, 6, 0.5, "#b02a20", Enum.Material.Plastic)
	B(-7.2, 34.6, -6.6, 2.4, 2, 0.5, "#3a3d41", M) -- alicate
	B(5, 27, -6.6, 1, 9, 0.5, "#8a5a32"); B(3.8, 35, -6.6, 3.4, 2, 0.6, "#3a3d41", M) -- martelo pendurado
	B(-4, 36.5, -6.55, 12, 3, 0.2, "#c9bf9f", Enum.Material.SmoothPlastic) -- plaquinha
	for i = 0, 6 do B(-3 + i * 1.5, 37.3, -6.4, 1, 1.4, 0.1, "#2a2a24", Enum.Material.SmoothPlastic) end -- letras em blocos
	-- em cima do tampo: morsa, martelo, serrote e um rolo de pano
	B(9, 24.2, 3, 5, 3, 3.5, "#3e5a7a", M); B(9.5, 27.2, 3.4, 4, 2, 0.8, "#2c2e2a", M); B(9.5, 27.2, 5.4, 4, 2, 0.8, "#2c2e2a", M)
	B(10.5, 25, 6.5, 2, 0.6, 3, "#8a8e93", M) -- cabo da morsa
	B(-6, 24.2, 1, 6, 0.8, 0.8, "#8a5a32"); B(-0.4, 24.2, 0.4, 1.6, 1.8, 2, "#3a3d41", M) -- martelo
	B(-13, 24.2, -3, 8, 0.25, 2.6, "#b9bec4", M); B(-15, 24.2, -3, 2, 0.6, 2.6, "#8a5a32") -- serrote
	B(1, 24.2, -5, 5, 2.2, 2.5, "#a3473a", Enum.Material.Fabric)
	-- lâmpada pendurada no painel
	B(-1, 40.2, -7, 2, 1, 5, "#2c2e2a", M); B(-0.6, 38.4, -3.2, 1.2, 1.8, 1.2, "#3a3d41", M)
	return L
end

local function naBancada(char: Model): boolean
	local raiz = char:FindFirstChild("HumanoidRootPart")
	return raiz ~= nil and raiz:IsA("BasePart") and (raiz.Position - Config.BANCADA_POS).Magnitude <= Config.BANCADA_DISTANCIA
end

local function nomeDe(id: string): string
	local d = Itens.POR_ID[id]
	return if d then string.upper(d.nome) else string.upper(id)
end

-- confere tudo; devolve o motivo se não der
local function problema(j: Player, char: Model, r: Receitas.Receita): string?
	if r.bancada and not naBancada(char) then return "PRECISA ESTAR NA BANCADA" end
	for _, ing in r.ingredientes do
		local tem = Inventario.contar(j, ing.id)
		if tem < ing.qtd then return `FALTA {ing.qtd - tem} {nomeDe(ing.id)}` end
	end
	if r.resultado == "mochila" and char:GetAttribute("Mochila") then return "VOCÊ JÁ TEM UMA MOCHILA" end
	if r.resultado == "cinto" and char:GetAttribute("Cinto") then return "VOCÊ JÁ ESTÁ DE CINTO" end
	return nil
end

local function craftar(j: Player, id: any)
	if typeof(id) ~= "string" then return end
	local r = Receitas.POR_ID[id]
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not r or not char or not hum or hum.Health <= 0 then return end
	if fazendo[j] then
		Inventario.aviso(j, "JÁ ESTÁ FAZENDO OUTRA COISA")
		return
	end
	local erro = problema(j, char, r)
	if erro then
		Inventario.aviso(j, erro)
		return
	end
	fazendo[j] = true
	char:SetAttribute("CraftReceita", r.id)
	char:SetAttribute("CraftFim", workspace:GetServerTimeNow() + r.tempo)
	task.delay(r.tempo, function()
		fazendo[j] = nil
		char:SetAttribute("CraftReceita", nil)
		char:SetAttribute("CraftFim", nil)
		if j.Character ~= char or hum.Health <= 0 then return end
		local erroFim = problema(j, char, r) -- saiu da bancada ou largou material no meio
		if erroFim then
			Inventario.aviso(j, "NÃO DEU: " .. erroFim)
			return
		end
		for _, ing in r.ingredientes do Inventario.remover(j, ing.id, ing.qtd) end
		if r.resultado == "mochila" then
			Mochilas.vestir(j, char)
		elseif r.resultado == "cinto" then
			Cintos.vestir(j, char)
		else
			local coube = Inventario.adicionar(j, r.resultado, r.qtd)
			if coube < r.qtd then
				local raiz = char:FindFirstChild("HumanoidRootPart")
				if raiz and raiz:IsA("BasePart") then
					Inventario.largarNoChao(raiz.Position + raiz.CFrame.LookVector * 3, r.resultado, r.qtd - coube)
				end
				Inventario.aviso(j, "NÃO COUBE: FICOU NO CHÃO")
			end
		end
		Inventario.aviso(j, `FEITO: {string.upper(r.nome)}`)
	end)
end

local function criarBancada()
	local base = Instance.new("Part")
	base.Name = "Bancada"
	base.Anchored = true
	base.Size = Vector3.new(3.2, 2.4, 1.6)
	base.Transparency = 1
	base.CFrame = CFrame.lookAt(Config.BANCADA_POS + Vector3.new(0, 1.2, 0), Vector3.new(0, 1.2, 0))
	-- frente do modelo (+Z) virada para o nascimento
	local quadro = base.CFrame * CFrame.new(0, -1.2, 0) * CFrame.Angles(0, math.pi, 0)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = base
	for _, cx in Craft.bancada() do Caixas.criar(cx, quadro, Vector3.one * 0.1, base, visual).Anchored = true end
	-- lâmpada acesa
	local lampada = Instance.new("Part")
	lampada.Name = "Lampada"
	lampada.Anchored = true
	lampada.CanCollide = false
	lampada.Size = Vector3.new(0.12, 0.15, 0.12)
	lampada.Material = Enum.Material.Neon
	lampada.Color = hex("#ffd27a")
	lampada.CFrame = quadro * CFrame.new(0, 3.93, -0.26)
	lampada.Parent = base
	local luz = Instance.new("PointLight")
	luz.Color = hex("#ffcc88")
	luz.Range = 14
	luz.Brightness = 1.4
	luz.Parent = lampada
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Usar bancada"
	prompt.ObjectText = "Craft com sucata e pano"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(j: Player) Rede.para(j, "AbrirCraft") end)
	base.Parent = workspace -- o nome "Bancada" liga as texturas (TexturasMundo)
end

function Craft.init()
	Rede.on("Craftar", 0.3, craftar)
	game:GetService("Players").PlayerRemoving:Connect(function(j) fazendo[j] = nil end)
end

function Craft.start()
	criarBancada()
end

return Craft
