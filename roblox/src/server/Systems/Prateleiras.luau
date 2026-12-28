--!strict
-- Produtos na prateleira (supermercado): o que se vê na gôndola, na geladeira, no freezer, na banca e no açougue é item
-- de verdade. Cada lugar tem umas unidades do mesmo item; E leva uma, e ela some da prateleira. Lugar vazio enche de
-- novo depois de Config.PRODUTO_VOLTA s. O que fica atrás de porta só dá para pegar com ela aberta.
-- Os avisos ficam tão perto um do outro que quem escolhe qual aparece é a mira (Controllers/Prateleiras, etiqueta "Mirado").
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HospitalModelo = require(ReplicatedStorage.Shared.HospitalModelo)
local Itens = require(ReplicatedStorage.Shared.Itens)
local Inventario = require(script.Parent.Inventario)
local Portas = require(script.Parent.Portas)

local Prateleiras = {}

-- uma unidade parada na prateleira: só blocos ancorados, sem solda, sombra nem colisão
local function unidade(d: Itens.Item, cf: CFrame, esc: number, pai: Instance): Folder
	local a, b = Itens.medida(d.id)
	local q = cf * CFrame.new(-(a.X + b.X) / 2 * esc, -a.Y * esc, -(a.Z + b.Z) / 2 * esc)
	local f = Instance.new("Folder")
	f.Name = "Unidade"
	for _, cx in d.caixas() do
		local p = Instance.new("Part")
		p.Name = "Produto"
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Size = Vector3.new(math.max(cx.s.X * esc, 0.05), math.max(cx.s.Y * esc, 0.05), math.max(cx.s.Z * esc, 0.05))
		p.CFrame = q * CFrame.new((cx.o + cx.s / 2) * esc)
		p.Color, p.Material = cx.c, cx.mat or Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = f
	end
	f.Parent = pai
	return f
end

local function lugar(pai: Instance, v: HospitalModelo.Produto, quadro: CFrame, controles: { Portas.Controle })
	local d = Itens.POR_ID[v.id]
	if not d then
		warn(`[Prateleiras] não existe o item "{v.id}"`)
		return
	end
	local m = Instance.new("Model")
	m.Name = "Produto_" .. v.id
	local base = Instance.new("Part")
	base.Name = "Aviso"
	base.Anchored = true
	base.CanCollide, base.CanQuery, base.CanTouch = false, false, false
	base.Transparency = 1
	base.Size = Vector3.one * 0.2
	base.CFrame = quadro * v.cf * CFrame.new(0, 0.4, 0)
	base.Parent = m
	local total = if v.corte then v.corte else #v.vagas
	local n, livre = 0, true
	local mostrando: { Folder } = {}
	local aviso = Instance.new("ProximityPrompt")
	aviso.ObjectText = v.onde
	aviso.HoldDuration = if v.corte then 0.8 else 0.15
	aviso.MaxActivationDistance = 7
	aviso.RequiresLineOfSight = false
	local function atualizar()
		aviso.Enabled = livre and n > 0
		aviso.ActionText = (if v.corte then "Cortar" else "Pegar") .. ` {d.nome}` .. (if n > 1 then ` ({n})` else "")
	end
	local function encher()
		n = total
		if not v.corte then for _, cf in v.vagas do table.insert(mostrando, unidade(d, quadro * cf, v.esc, m)) end end
		atualizar()
	end
	aviso.Triggered:Connect(function(j: Player)
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if n <= 0 or not livre or not hum or hum.Health <= 0 or not raiz or not raiz:IsA("BasePart") then return end
		if (raiz.Position - base.Position).Magnitude > 13 then return end
		if Inventario.adicionar(j, v.id, 1) <= 0 then
			Inventario.aviso(j, "INVENTÁRIO CHEIO")
			return
		end
		n -= 1
		local f = table.remove(mostrando)
		if f then f:Destroy() end
		Inventario.aviso(j, `+1 {string.upper(d.nome)}`)
		atualizar()
		if n == 0 then task.delay(Config.PRODUTO_VOLTA, encher) end
	end)
	encher()
	aviso.Parent = base
	CollectionService:AddTag(aviso, "Mirado")
	m.Parent = pai
	local porta = v.porta
	if not porta then return end
	local perto: Portas.Controle?, dist = nil, 5
	for _, c in controles do
		local e = (c.onde - base.Position).Magnitude
		if c.nome == porta and e < dist then perto, dist = c, e end
	end
	if perto then perto.aoMudar(function(aberto: boolean) livre = aberto; atualizar() end) end
end

function Prateleiras.montar(pai: Instance, lista: { HospitalModelo.Produto }, controles: { Portas.Controle }, quadro: CFrame)
	for k, v in lista do
		if k % 25 == 0 then task.wait() end
		lugar(pai, v, quadro, controles)
	end
	for _, c in controles do CollectionService:AddTag(c.aviso, "Mirado") end -- as portas do lugar entram na mesma escolha
end

return Prateleiras
