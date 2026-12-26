--!strict
-- Tela da carga do caminhão (sistema Bau): em cima os espaços do baú, embaixo os do seu inventário. Clicar numa pilha
-- passa ela para o outro lado; PEGAR TUDO / GUARDAR TUDO. Fecha sozinha se o baú fechar ou você se afastar.
-- Só mostra: quem decide é o servidor (atributo "Carga" do caminhão e "Inventario" do Player).
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local Itens = require(Shared:WaitForChild("Itens") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR

local Bau = {}

local jogador = Players.LocalPlayer
local COLUNAS, PASSO, TAM = 10, 56, 50
local MEUS = Config.INVENTARIO_ESPACOS + Config.MOCHILA_ESPACOS + Config.CINTO_ESPACOS + 5 -- + bolsos das roupas

type Celula = { botao: TextButton, icone: Frame, qtd: TextLabel, id: string }
type Espaco = { id: string, qtd: number }

local evBau: RemoteEvent
local painel: Frame, dica: TextLabel
local cBau: { Celula }, cMeus: { Celula } = {}, {}
local atual: Model? = nil
local ligada: RBXScriptConnection? = nil

local function desenhar(f: Frame, id: string)
	for _, c in f:GetChildren() do c:Destroy() end
	local d = Itens.POR_ID[id]
	local k = f.Size.X.Offset / 16
	for _, r in if d then d.icone else {} do
		TemaUI.bloco(f, math.floor(r[1] * k), math.floor(r[2] * k), math.ceil(r[3] * k), math.ceil(r[4] * k), r[5])
	end
end

local function ler(json: any): { Espaco }
	local ok, r = pcall(function() return HttpService:JSONDecode(json or "[]") end)
	return if ok and typeof(r) == "table" then r :: { Espaco } else {}
end

local function encher(celulas: { Celula }, lista: { Espaco }): number
	local usados = 0
	for i, c in celulas do
		local e = lista[i]
		local id = if e then e.id else ""
		c.botao.Visible = e ~= nil
		if id ~= "" then usados += 1 end
		if id ~= c.id then
			c.id = id
			desenhar(c.icone, id)
		end
		c.qtd.Text = if e and e.qtd > 1 then tostring(e.qtd) else ""
	end
	return usados
end

local function atualizar()
	local m = atual
	if not m then return end
	local lista = ler(m:GetAttribute("Carga"))
	local usados = encher(cBau, lista)
	encher(cMeus, ler(jogador:GetAttribute("Inventario")))
	dica.Text = `{usados}/{#lista} ESPAÇOS. CLIQUE NUM ITEM PARA PASSAR PARA O OUTRO LADO.`
end

local function fechar()
	if ligada then ligada:Disconnect() end
	ligada, atual = nil, nil
	painel.Visible = false
end

local function abrir(m: any)
	if typeof(m) ~= "Instance" or not m:IsA("Model") then return end
	fechar()
	atual = m
	ligada = m:GetAttributeChangedSignal("Carga"):Connect(atualizar)
	atualizar()
	painel.Visible = true
	TemaUI.pular(painel, 0.92, 0.22)
end

local function criar()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BauCaminhao"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local linhasB, linhasM = math.ceil(Config.BAU_ESPACOS / COLUNAS), math.ceil(MEUS / COLUNAS)
	local yM = 66 + linhasB * PASSO + 44
	local larg, alt = COLUNAS * PASSO + 22, yM + linhasM * PASSO + 14
	painel = TemaUI.painel(nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(larg, alt), Visible = false }) :: Frame
	painel:SetAttribute("Tela", true) -- aberta: a câmera do ombro solta o cursor
	painel.Parent = gui
	TemaUI.escalar(painel, nil, Vector2.new(larg, alt))
	TemaUI.fita(painel, 34, -10)
	local titulo = TemaUI.titulo(painel, 20, COR.papel, { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(250, 24), TextWrapped = false }) :: TextLabel
	titulo.Text = "BAÚ DO CAMINHÃO"
	dica = TemaUI.texto(painel, 12, COR.apagado, { Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 16) }) :: TextLabel
	local meu = TemaUI.titulo(painel, 18, COR.papel, { Position = UDim2.fromOffset(14, yM - 34), Size = UDim2.fromOffset(250, 22), TextWrapped = false }) :: TextLabel
	meu.Text = "SEU INVENTÁRIO"
	local function botao(txt: string, cor: Color3, pos: UDim2, op: string)
		local b = TemaUI.botao(painel, txt, cor, { Size = UDim2.fromOffset(130, 28), Position = pos, TextSize = 14 }) :: TextButton
		b.MouseButton1Click:Connect(function() if atual then evBau:FireServer(atual, op) end end)
	end
	botao("PEGAR TUDO", COR.ok, UDim2.new(1, -180, 0, 8), "pegarTudo")
	botao("GUARDAR TUDO", COR.alerta, UDim2.new(1, -144, 0, yM - 38), "guardarTudo")
	local x = TemaUI.botao(painel, "X", COR.vermelho, { Size = UDim2.fromOffset(30, 28), Position = UDim2.new(1, -40, 0, 8), TextColor3 = COR.papel }) :: TextButton
	x.MouseButton1Click:Connect(fechar)
	local function grade(n: number, y0: number, op: string): { Celula }
		local r: { Celula } = {}
		for i = 1, n do
			local b = TemaUI.botao(painel, "", COR.buraco, {
				Size = UDim2.fromOffset(TAM, TAM), Position = UDim2.fromOffset(14 + ((i - 1) % COLUNAS) * PASSO, y0 + math.floor((i - 1) / COLUNAS) * PASSO),
			}) :: TextButton
			local ic = TemaUI.bloco(b, 5, 3, 40, 40, COR.buraco) :: Frame
			ic.BackgroundTransparency = 1
			local q = TemaUI.texto(b, 14, COR.papel, { Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, -4, 0, 16), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 }) :: TextLabel
			b.MouseButton1Click:Connect(function() if atual and r[i].id ~= "" then evBau:FireServer(atual, op, i) end end)
			r[i] = { botao = b, icone = ic, qtd = q, id = "" }
		end
		return r
	end
	cBau, cMeus = grade(Config.BAU_ESPACOS, 66, "pegar"), grade(MEUS, yM, "guardar")
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

function Bau.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	evBau = remotes:WaitForChild("Bau") :: RemoteEvent
	criar()
	;(remotes:WaitForChild("AbrirBau") :: RemoteEvent).OnClientEvent:Connect(abrir)
	jogador:GetAttributeChangedSignal("Inventario"):Connect(atualizar)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		local m = atual
		if not m then return end
		local char = jogador.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local longe = not char or not m.Parent or (char:GetPivot().Position - m:GetPivot().Position).Magnitude > 24
		if longe or not hum or hum.Health <= 0 or not m:GetAttribute("BauAberto") then fechar() end
	end)
end

return Bau
