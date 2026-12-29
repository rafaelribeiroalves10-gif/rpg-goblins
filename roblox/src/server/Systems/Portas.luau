--!strict
-- Tudo que abre e fecha no mapa: portas (de dobradiça, de correr, de enrolar) e móveis (gaveta, armário, tampa).
--   * E abre, E fecha. Porta de dobradiça abre para longe de quem mexeu; ninguém fecha a porta em cima de alguém.
--   * As folhas são soldadas numa dobradiça ancorada que gira ou corre; quem decide é o servidor.
--   * Porta fechada segura gente, tiro e zumbi. O caminho dos zumbis passa por ela (PathfindingModifier): ele empaca,
--     bate PORTA_BATIDAS vezes (PORTA_TRANCADA se alguém trancou por dentro, tecla T; abrir destranca) e arromba (Portas.empurrar, chamado pelo sistema Zumbis). Não morde através dela.
--   * Móvel com `tipo` tem coisa dentro (sistema Vasculhar) e fecha sozinho quando não tem ninguém por perto.
-- O som e o movimento são do cliente (Controllers/PortasSom), pelos atributos "Mexeu" e "Batida" do modelo e "Alvo" de
-- cada dobradiça: anda liso em qualquer aparelho. O servidor só põe a folha no lugar quando termina.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Moveis = require(ReplicatedStorage.Shared.MoveisModelo)
local Inventario = require(script.Parent.Inventario)
local Vasculhar = require(script.Parent.Vasculhar)

local Portas = {}

type Eixo = { p: Part, fechado: CFrame, abre: CFrame, contra: CFrame? }
type Coisa = {
	modelo: Model, eixos: { Eixo }, lado: CFrame, aberto: boolean, mexendo: boolean, porta: boolean,
	vao: { cf: CFrame, s: Vector3 }?, solidas: { Part }, aviso: ProximityPrompt, onde: Vector3,
	batidas: number, ultimaBatida: number, trancada: boolean, tranca: ProximityPrompt?,
	mudou: { (boolean) -> () }, abriu: (Player?) -> (), fechou: () -> (),
}
export type Controle = { nome: string, onde: Vector3, aviso: ProximityPrompt, aoMudar: ((boolean) -> ()) -> () }

local CELA = 32
local portas: { [string]: { Coisa } } = {} -- só as portas, por pedaço do mapa
local abertos: { [Coisa]: number } = {} -- móveis abertos (e desde quando)

local function cela(x: number, z: number): string return `{math.floor(x / CELA)},{math.floor(z / CELA)}` end
local function pertoDe(p: Vector3, raio: number, f: (Coisa) -> boolean): Coisa?
	for i = math.floor((p.X - raio) / CELA), math.floor((p.X + raio) / CELA) do
		for k = math.floor((p.Z - raio) / CELA), math.floor((p.Z + raio) / CELA) do
			local L = portas[`{i},{k}`]
			if not L then continue end
			for _, c in L do
				if (c.onde - p).Magnitude < raio + 6 and f(c) then return c end
			end
		end
	end
	return nil
end

local function vivo(j: Player): BasePart?
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	return if hum and hum.Health > 0 and raiz and raiz:IsA("BasePart") then raiz else nil
end

local function ligar(c: Coisa, sim: boolean) for _, p in c.solidas do p.CanCollide = sim end end

-- a folha aberta para este lado atravessaria parede ou móvel? (gente e meio-fio não contam)
local function tapado(c: Coisa, contra: boolean): boolean
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { c.modelo }
	op.RespectCanCollide = true
	for _, p in c.solidas do
		local solda = p:FindFirstChildOfClass("Weld")
		if not solda then continue end
		for _, e in c.eixos do
			if solda.Part0 ~= e.p then continue end
			local cf = e.fechado * (if contra and e.contra then e.contra else e.abre) * solda.C0
			local s = p.Size
			for _, outra in workspace:GetPartBoundsInBox(cf, Vector3.new(math.max(s.X - 0.4, 0.05), math.max(s.Y - 1.2, 0.05), math.max(s.Z - 0.4, 0.05)), op) do
				local dono = outra:FindFirstAncestorOfClass("Model")
				if not (dono and dono:FindFirstChildOfClass("Humanoid")) then return true end
			end
		end
	end
	return false
end

local function mudar(c: Coisa, quer: boolean, de: Vector3?, j: Player?)
	if c.mexendo or c.aberto == quer then return end
	c.mexendo, c.aberto = true, quer
	c.batidas = 0
	c.aviso.Enabled = false
	c.trancada = false
	local tr = c.tranca
	if tr then tr.Enabled = false end
	ligar(c, false) -- mexendo não empurra ninguém
	if not quer then c.fechou() end
	for _, f in c.mudou do f(quer) end
	local contra = de ~= nil and c.lado:PointToObjectSpace(de).Z < 0
	if quer and c.porta and c.eixos[1].contra and tapado(c, contra) and not tapado(c, not contra) then contra = not contra end
	local tempo = if c.porta then Config.PORTA_TEMPO else Config.MOVEL_TEMPO
	for _, e in c.eixos do
		local g = if contra and e.contra then e.contra else e.abre
		e.p:SetAttribute("Alvo", if quer then e.fechado * g else e.fechado)
	end
	c.modelo:SetAttribute("Tempo", tempo)
	c.modelo:SetAttribute("Aberto", quer)
	c.modelo:SetAttribute("Mexeu", workspace:GetServerTimeNow()) -- por último: é o que dispara o movimento no cliente
	if not c.porta then if quer then abertos[c] = os.clock() else abertos[c] = nil end end
	task.delay(tempo + 0.05, function()
		c.mexendo = false
		for _, e in c.eixos do e.p.CFrame = e.p:GetAttribute("Alvo") :: CFrame end
		ligar(c, true)
		if tr then tr.Enabled = not c.aberto; tr.ActionText = "Trancar" end
		c.aviso.ActionText = if c.aberto then "Fechar" else "Abrir"
		c.aviso.Enabled = true
		if quer then c.abriu(j) end
	end)
end

-- alguém (jogador vivo) no meio do vão?
local function noVao(c: Coisa): boolean
	local v = c.vao
	if not v then return false end
	for _, j in Players:GetPlayers() do
		local r = vivo(j)
		if r then
			local p = v.cf:PointToObjectSpace(r.Position)
			if math.abs(p.X) < v.s.X / 2 + 0.5 and math.abs(p.Y) < v.s.Y / 2 + 1 and math.abs(p.Z) < 1.3 then return true end
		end
	end
	return false
end

local feitas = 0
local function uma(pai: Instance, a: Moveis.Abre, quadro: CFrame): Controle
	local m = Instance.new("Model")
	m.Name = if a.porta then "Porta" else "Movel"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local eixos: { Eixo }, solidas: { Part } = {}, {}
	for _, f in a.folhas do
		local eixo = Instance.new("Part")
		eixo.Name = "Dobradica"
		eixo.Anchored = true
		eixo.CanCollide, eixo.CanQuery, eixo.CanTouch = false, false, false
		eixo.Transparency = 1
		eixo.Size = Vector3.one * 0.2
		eixo.CFrame = quadro * f.pivo
		if f.contra then eixo:SetAttribute("Treme", true) end -- zumbi batendo: a folha treme (no cliente)
		for _, b in f.pecas do
			local p = Instance.new("Part")
			p.Name = "Folha"
			p.Size = Vector3.new(math.max(b.s.X, 0.05), math.max(b.s.Y, 0.05), math.max(b.s.Z, 0.05))
			if b.cil then p.Shape = Enum.PartType.Cylinder end
			p.Color, p.Material = b.c, b.mat or Enum.Material.SmoothPlastic
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.CanCollide, p.CanTouch, p.Massless = b.solido, false, true
			local grande = b.solido or b.s.X * b.s.Y * b.s.Z > 1
			p.CanQuery, p.CastShadow = grande, grande
			p.CFrame = quadro * b.cf
			local solda = Instance.new("Weld")
			solda.Part0, solda.Part1 = eixo, p
			solda.C0 = f.pivo:ToObjectSpace(b.cf)
			solda.Parent = p
			p.Parent = m
			if b.solido then table.insert(solidas, p) end
		end
		table.insert(eixos, { p = eixo, fechado = eixo.CFrame, abre = f.abre, contra = f.contra })
		eixo.Parent = m
	end
	-- onde aparece o E: um ponto parado, no meio do vão ou na frente do móvel
	local base = Instance.new("Part")
	base.Name = "Aviso"
	base.Anchored = true
	base.CanCollide, base.CanQuery, base.CanTouch = false, false, false
	base.Transparency = 1
	base.Size = Vector3.one * 0.2
	base.CFrame = quadro * CFrame.new(a.aviso)
	local aviso = Instance.new("ProximityPrompt")
	aviso.ObjectText = a.nome
	aviso.ActionText = "Abrir"
	aviso.KeyboardKeyCode = Enum.KeyCode.E
	aviso.GamepadKeyCode = Enum.KeyCode.ButtonY
	aviso.HoldDuration = if a.porta then 0 else 0.25
	aviso.MaxActivationDistance = if a.porta then 7.5 else 6.5
	aviso.RequiresLineOfSight = false
	aviso.Parent = base
	base.Parent = m

	local abriu, fechou = function(_: Player?) end, function() end
	if a.tipo then abriu, fechou = Vasculhar.novo(a, quadro) end
	local c: Coisa = {
		modelo = m, eixos = eixos, lado = quadro * a.folhas[1].pivo, aberto = false, mexendo = false, porta = a.porta,
		vao = nil, solidas = solidas, aviso = aviso, onde = base.Position, batidas = 0, ultimaBatida = 0, trancada = false, tranca = nil,
		mudou = {}, abriu = abriu, fechou = fechou,
	}
	local v = a.vao
	if v then
		c.vao = { cf = quadro * v.cf, s = v.s }
		-- fechada, o caminho dos zumbis passa mesmo assim (eles arrombam)
		local passa = Instance.new("Part")
		passa.Name = "Passagem"
		passa.Anchored = true
		passa.CanCollide, passa.CanQuery, passa.CanTouch = false, false, false
		passa.Transparency = 1
		passa.Size = v.s
		passa.CFrame = quadro * v.cf
		local mod = Instance.new("PathfindingModifier")
		mod.PassThrough = true
		mod.Parent = passa
		passa.Parent = m
		local k = cela(base.Position.X, base.Position.Z)
		local L = portas[k]
		if L then table.insert(L, c) else portas[k] = { c } end
	end
	m:SetAttribute("Som", a.som)
	m:SetAttribute("Aberto", a.aberto == true)
	if a.aberto then
		c.aberto = true
		aviso.ActionText = "Fechar"
		for _, e in eixos do e.p.CFrame = e.fechado * e.abre end
		for _, d in m:GetChildren() do -- fora do mundo a solda não carrega a peça: põe cada uma no lugar
			local s = d:FindFirstChildOfClass("Weld")
			if s and s.Part0 and d:IsA("BasePart") then d.CFrame = s.Part0.CFrame * s.C0 end
		end
	end
	aviso.Triggered:Connect(function(j: Player)
		local raiz = vivo(j)
		if not raiz or c.mexendo or (raiz.Position - base.Position).Magnitude > 14 then return end
		if c.aberto and noVao(c) then
			Inventario.aviso(j, "TEM ALGUÉM NA PORTA")
			return
		end
		if a.tipo and not c.aberto then -- se debruça para mexer (a pose é do cliente, em AnimCorpo)
			local char = raiz.Parent
			local agora = workspace:GetServerTimeNow()
			if char then
				char:SetAttribute("Vasculhando", agora)
				task.delay(0.9, function() if char:GetAttribute("Vasculhando") == agora then char:SetAttribute("Vasculhando", nil) end end)
			end
		end
		mudar(c, not c.aberto, raiz.Position, j)
	end)
	if a.tranca and v then
		local b2 = base:Clone()
		b2:ClearAllChildren()
		b2.Name = "Tranca"
		b2.CFrame = quadro * v.cf * CFrame.new(0, 0.6, -1.4) -- do lado de dentro
		local tr = Instance.new("ProximityPrompt")
		tr.ObjectText, tr.ActionText = "Tranca", "Trancar"
		tr.KeyboardKeyCode, tr.GamepadKeyCode = Enum.KeyCode.T, Enum.KeyCode.DPadUp
		tr.HoldDuration, tr.MaxActivationDistance, tr.RequiresLineOfSight = 0.3, 6, false
		tr.UIOffset = Vector2.new(0, 70) -- embaixo do aviso de abrir
		tr.Enabled = not c.aberto
		tr.Parent = b2
		b2.Parent = m
		c.tranca = tr
		tr.Triggered:Connect(function(j: Player)
			local raiz = vivo(j)
			if not raiz or c.aberto or c.mexendo or (raiz.Position - base.Position).Magnitude > 12 then return end
			if v.cf and (quadro * v.cf):PointToObjectSpace(raiz.Position).Z > 0 then
				Inventario.aviso(j, "SÓ DÁ PARA TRANCAR POR DENTRO")
				return
			end
			c.trancada = not c.trancada
			c.batidas = 0
			tr.ActionText = if c.trancada then "Destrancar" else "Trancar"
			Inventario.aviso(j, if c.trancada then "PORTA TRANCADA: AGUENTA MAIS PANCADA" else "PORTA DESTRANCADA")
		end)
	end
	m.Parent = pai
	CollectionService:AddTag(m, "Abrivel")
	return { nome = a.nome, onde = base.Position, aviso = aviso, aoMudar = function(f: (boolean) -> ()) table.insert(c.mudou, f); f(c.aberto) end }
end

-- põe no mapa tudo que um modelo tem de abrir; devolve os controles na mesma ordem
function Portas.montar(pai: Instance, lista: Moveis.Abres?, quadro: CFrame): { Controle }
	local r: { Controle } = {}
	for _, a in lista or {} :: Moveis.Abres do
		feitas += 1
		if feitas % 60 == 0 then task.wait() end
		table.insert(r, uma(pai, a, quadro))
	end
	return r
end

-- zumbi empacado em `pos`: se for numa porta fechada, bate nela; na última batida ela abre para dentro
function Portas.empurrar(pos: Vector3)
	local agora = os.clock()
	local c = pertoDe(pos, 4, function(x: Coisa): boolean
		local v = x.vao
		if not v or x.aberto or x.mexendo then return false end
		local p = v.cf:PointToObjectSpace(pos)
		return math.abs(p.X) < v.s.X / 2 + 1.5 and math.abs(p.Y) < v.s.Y / 2 + 2 and math.abs(p.Z) < 4
	end)
	if not c or agora - c.ultimaBatida < 0.7 then return end
	if agora - c.ultimaBatida > 8 then c.batidas = 0 end
	c.ultimaBatida = agora
	c.batidas += 1
	c.modelo:SetAttribute("Batida", agora)
	if c.batidas >= (if c.trancada then Config.PORTA_TRANCADA else Config.PORTA_BATIDAS) then
		mudar(c, true, pos)
		return
	end
end

-- tem porta fechada entre os dois pontos? (zumbi não morde através dela)
function Portas.entre(a: Vector3, b: Vector3): boolean
	return pertoDe(a, 6, function(x: Coisa): boolean
		local v = x.vao
		if not v or x.aberto then return false end
		local p, q = v.cf:PointToObjectSpace(a), v.cf:PointToObjectSpace(b)
		if p.Z * q.Z >= 0 then return false end
		local m = p:Lerp(q, p.Z / (p.Z - q.Z))
		return math.abs(m.X) < v.s.X / 2 + 0.6 and math.abs(m.Y) < v.s.Y / 2 + 1
	end) ~= nil
end

function Portas.start()
	while true do -- móvel esquecido aberto fecha sozinho
		task.wait(5)
		local agora = os.clock()
		for c, desde in table.clone(abertos) do
			if agora - desde < Config.MOVEL_FECHA then continue end
			local alguem = false
			for _, j in Players:GetPlayers() do
				local r = vivo(j)
				if r and (r.Position - c.onde).Magnitude < 16 then alguem = true end
			end
			if not alguem then mudar(c, false) end
		end
	end
end

return Portas
