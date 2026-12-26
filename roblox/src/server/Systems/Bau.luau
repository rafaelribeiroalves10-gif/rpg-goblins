--!strict
-- O baú do caminhão (Shared/CaminhaoModelo; quem põe o caminhão no mapa e cuida de dirigir é o sistema Viaturas).
--   * E atrás abre as portas e a rampa desce; dá para entrar a pé. Só abre parado, e aberto o caminhão fica preso no
--     lugar (Raiz ancorada). Sentou no volante ou acelerou: fecha sozinho e anda.
--   * F mexe na carga: BAU_ESPACOS espaços divididos por todo mundo do servidor (tela no cliente, Controllers/Bau).
--     A carga viaja com o caminhão e a pilha lá dentro cresce conforme enche.
-- Tudo é decidido aqui. O cliente lê os atributos "Carga" (JSON), "BauAberto" e manda pedidos pelo remote "Bau".
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local CaminhaoModelo = require(Shared.CaminhaoModelo)
local Config = require(Shared.Config)
local Itens = require(Shared.Itens)
local Pecas = require(ServerScriptService.Server.Util.Pecas)
local Inventario = require(script.Parent.Inventario)
local Rede = require(script.Parent.Rede)

local Bau = {}

export type Carga = { Inventario.Espaco }
type Coisa = {
	modelo: Model, raiz: BasePart, carga: Carga, montes: { { Part } }, solidas: { Part }, portas: Model, luz: PointLight,
	juntas: { { solda: Weld, base: CFrame, passos: { CFrame } } }, abrir: ProximityPrompt, mexer: { ProximityPrompt },
	aberto: boolean, mexendo: boolean,
}
local baus: { [Model]: Coisa } = {}

-- ===================== carga =====================
-- guarda até `qtd` de `id` (completa pilhas, depois espaços vazios); devolve o que não coube
local function por(carga: Carga, id: string, qtd: number): number
	local d = Itens.POR_ID[id]
	if not d then return qtd end
	for _, vazio in { false, true } do
		for _, e in carga do
			if qtd <= 0 then return 0 end
			if (if vazio then e.id == "" else e.id == id) and e.qtd < d.pilha then
				local n = math.min(qtd, d.pilha - e.qtd)
				e.id = id
				e.qtd += n
				qtd -= n
			end
		end
	end
	return qtd
end

local function publicar(b: Coisa)
	b.modelo:SetAttribute("Carga", HttpService:JSONEncode(b.carga))
	local usados = 0
	for _, e in b.carga do
		if e.id ~= "" then usados += 1 end
	end
	for k, monte in b.montes do
		local tem = usados > (k - 1) * Config.BAU_ESPACOS / #b.montes
		for _, p in monte do
			p.Transparency = if tem then 0 else 1
			p.CanCollide = tem and p:GetAttribute("Solida") == true
			p.CanQuery = p.CanCollide
		end
	end
end

local function guardar(j: Player, b: Coisa, i: number): boolean
	local id, qtd = Inventario.tirar(j, i)
	if not id then return true end
	local resto = por(b.carga, id, qtd)
	if resto > 0 then Inventario.adicionar(j, id, resto) end -- volta para o espaço de onde saiu
	return resto <= 0
end

local function pegar(j: Player, b: Coisa, i: number): boolean
	local e = b.carga[i]
	if not e or e.id == "" then return true end
	e.qtd -= Inventario.adicionar(j, e.id, e.qtd)
	if e.qtd <= 0 then e.id, e.qtd = "", 0 end
	return e.id == ""
end

-- ===================== portas e rampa =====================
local function perto(j: Player, b: Coisa): boolean
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 then return false end
	local rel = b.raiz.CFrame:PointToObjectSpace(char:GetPivot().Position)
	return math.abs(rel.X) < 10 and math.abs(rel.Y) < 14 and math.abs(rel.Z) < 24
end

local function mudar(b: Coisa, quer: boolean, j: Player?)
	if b.mexendo or b.aberto == quer then return end
	if quer and b.raiz.AssemblyLinearVelocity.Magnitude > 3 then
		if j then Inventario.aviso(j, "PARE O CAMINHÃO PARA ABRIR O BAÚ") end
		return
	end
	b.mexendo, b.aberto = true, quer
	b.abrir.Enabled = false
	for _, p in b.mexer do p.Enabled = false end
	if quer then
		b.modelo:SetAttribute("BauAberto", true)
		pcall(b.raiz.SetNetworkOwner, b.raiz, nil)
		b.raiz.Anchored = true
	end
	b.portas:SetAttribute("Aberto", quer)
	b.portas:SetAttribute("Mexeu", workspace:GetServerTimeNow())
	for _, p in b.solidas do p.CanCollide = false end -- mexendo não empurra ninguém
	local t = Config.BAU_TEMPO / 2
	task.spawn(function()
		local ordem: { number } = if quer then { 2, 3 } else { 2, 1 }
		for _, k in ordem do
			for _, x in b.juntas do
				TweenService:Create(x.solda, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { C0 = x.base * x.passos[k] }):Play()
			end
			task.wait(t + 0.05)
		end
		if not b.modelo.Parent then return end
		for _, p in b.solidas do p.CanCollide = true end
		b.luz.Enabled = quer
		b.mexendo = false
		b.abrir.ActionText = if quer then "Fechar o baú" else "Abrir o baú"
		b.abrir.Enabled = true
		for _, p in b.mexer do p.Enabled = quer end
		local banco = b.modelo:FindFirstChild("Banco")
		local hum = if banco and banco:IsA("VehicleSeat") then banco.Occupant else nil
		if not quer then
			b.raiz.Anchored = false
			local quem = if hum then Players:GetPlayerFromCharacter(hum.Parent) else nil
			pcall(b.raiz.SetNetworkOwner, b.raiz, quem) -- volta para quem está no volante
			b.modelo:SetAttribute("BauAberto", nil)
		end
	end)
end

-- alguém sentou no volante (sistema Viaturas)
function Bau.fechar(modelo: Model)
	local b = baus[modelo]
	if b then mudar(b, false, nil) end
end

function Bau.carga(modelo: Model): Carga?
	local b = baus[modelo]
	return if b then b.carga else nil
end

-- põe portas, rampa, luz, pilha e avisos num caminhão recém-montado. web = sistema do modelo; carga = a do que sumiu
function Bau.montar(modelo: Model, raiz: BasePart, web: CFrame, mod: CaminhaoModelo.Modelo, antiga: Carga?)
	local portas = Instance.new("Model")
	portas.Name = "Bau"
	portas:SetAttribute("Som", "metal")
	portas:SetAttribute("Aberto", false)
	portas.Parent = modelo
	local juntas: { { solda: Weld, base: CFrame, passos: { CFrame } } }, solidas: { Part } = {}, {}
	for _, f in mod.folhas do
		local eixo = Instance.new("Part")
		eixo.Name = "Dobradica"
		eixo.Size = Vector3.one * 0.2
		eixo.Transparency = 1
		eixo.CanCollide, eixo.CanQuery, eixo.CanTouch, eixo.Massless = false, false, false, true
		eixo.CFrame = web * f.pivo * f.passos[1]
		eixo.Parent = portas
		local solda = Instance.new("Weld")
		solda.Part0, solda.Part1 = raiz, eixo
		local base = raiz.CFrame:ToObjectSpace(web * f.pivo)
		solda.C0 = base * f.passos[1]
		solda.Parent = eixo
		for _, p in Pecas.soldar(f.pecas, eixo.CFrame, eixo, portas) do
			if p.CanCollide then table.insert(solidas, p) end
		end
		table.insert(juntas, { solda = solda, base = base, passos = f.passos })
	end
	portas.PrimaryPart = portas:FindFirstChild("Dobradica") :: BasePart -- o som sai daqui
	CollectionService:AddTag(portas, "Abrivel")

	local montes: { { Part } } = {}
	local pilha = Instance.new("Folder")
	pilha.Name = "Pilha"
	pilha.Parent = modelo
	for _, lista in mod.carga do
		local ps = Pecas.soldar(lista, web, raiz, pilha)
		for _, p in ps do p:SetAttribute("Solida", p.CanCollide) end
		table.insert(montes, ps)
	end

	local function ponto(nome: string, p: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = nome
		a.Position = raiz.CFrame:PointToObjectSpace((web * CFrame.new(p)).Position)
		a.Parent = raiz
		return a
	end
	local function aviso(onde: Attachment, texto: string, tecla: Enum.KeyCode, pad: Enum.KeyCode, y: number): ProximityPrompt
		local pr = Instance.new("ProximityPrompt")
		pr.ObjectText = "Baú do caminhão"
		pr.ActionText = texto
		pr.KeyboardKeyCode, pr.GamepadKeyCode = tecla, pad
		pr.UIOffset = Vector2.new(0, y)
		pr.HoldDuration = 0.2
		pr.MaxActivationDistance = 9
		pr.RequiresLineOfSight = false
		pr.Parent = onde
		return pr
	end
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 236, 190)
	luz.Range, luz.Brightness, luz.Enabled = 16, 1.2, false
	luz.Parent = ponto("LuzBau", CaminhaoModelo.LUZ)
	local tras = ponto("Traseira", CaminhaoModelo.TRASEIRA)
	local abrir = aviso(tras, "Abrir o baú", Enum.KeyCode.E, Enum.KeyCode.ButtonY, 0)
	local mexer = {
		aviso(tras, "Mexer na carga", Enum.KeyCode.F, Enum.KeyCode.ButtonX, 60),
		aviso(ponto("Pilha", CaminhaoModelo.PILHA), "Mexer na carga", Enum.KeyCode.F, Enum.KeyCode.ButtonX, 0),
	}

	local carga: Carga = antiga or {}
	while #carga < Config.BAU_ESPACOS do table.insert(carga, { id = "", qtd = 0 }) end
	local b: Coisa = {
		modelo = modelo, raiz = raiz, carga = carga, montes = montes, solidas = solidas, portas = portas, luz = luz,
		juntas = juntas, abrir = abrir, mexer = mexer, aberto = false, mexendo = false,
	}
	if not antiga then
		for _, x in Config.BAU_CARGA do por(carga, x.id, x.qtd) end
	end
	baus[modelo] = b
	modelo.Destroying:Connect(function() baus[modelo] = nil end)
	publicar(b)
	abrir.Triggered:Connect(function(j: Player)
		if perto(j, b) then mudar(b, not b.aberto, j) end
	end)
	for _, p in mexer do
		p.Enabled = false
		p.Triggered:Connect(function(j: Player)
			if b.aberto and perto(j, b) then Rede.para(j, "AbrirBau", modelo) end
		end)
	end
end

function Bau.init()
	Rede.on("Bau", 0.1, function(j: Player, modelo: any, op: any, i: any)
		local b = if typeof(modelo) == "Instance" and modelo:IsA("Model") then baus[modelo] else nil
		if not b or not perto(j, b) then return end
		if op == "fechar" then -- acelerou com o baú aberto
			local banco = b.modelo:FindFirstChild("Banco")
			local hum = if banco and banco:IsA("VehicleSeat") then banco.Occupant else nil
			if hum and hum.Parent == j.Character then mudar(b, false, j) end
			return
		end
		if not b.aberto or b.mexendo then return end
		local coube = true
		if op == "guardar" and typeof(i) == "number" then
			coube = guardar(j, b, i)
		elseif op == "pegar" and typeof(i) == "number" then
			coube = pegar(j, b, i)
		elseif op == "guardarTudo" then
			for k = 1, Inventario.espacos(j.Character) do coube = guardar(j, b, k) and coube end
		elseif op == "pegarTudo" then
			for k = 1, #b.carga do coube = pegar(j, b, k) and coube end
		else
			return
		end
		if not coube then Inventario.aviso(j, if op == "guardar" or op == "guardarTudo" then "BAÚ CHEIO" else "INVENTÁRIO CHEIO") end
		publicar(b)
	end)
end

return Bau
