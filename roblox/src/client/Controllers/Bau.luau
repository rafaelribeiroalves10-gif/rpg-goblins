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
local PASSO, TAM = 46, 44
local MEUS = Config.INVENTARIO_ESPACOS + Config.MOCHILA_ESPACOS + Config.CINTO_ESPACOS + 5 -- + bolsos das roupas

type Celula = { botao: TextButton, icone: Frame, qtd: TextLabel, id: string }
type Espaco = { id: string, qtd: number }

local evBau: RemoteEvent
local painel: Frame, dica: TextLabel
local cBau: { Celula }, cMeus: { Celula } = {}, {}
local atual: Model? = nil
local ligada: RBXScriptConnection? = nil

local function desenhar(f: Frame, id: string)
	local d = Itens.POR_ID[id]
	TemaUI.desenharItem(f, d and d.icone)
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
	gui.IgnoreGuiInset = true
	-- PC: o baú em cima (10 colunas) e o inventário embaixo. Celular: lado a lado (8 e 5 colunas), na altura toda
	local cel = TemaUI.celular()
	local colB, colM = if cel then 8 else 10, if cel then 5 else 10
	local linhasB, linhasM = math.ceil(Config.BAU_ESPACOS / colB), math.ceil(MEUS / colM)
	local yB = if cel then 64 else 50
	local xM, yM = if cel then 16 + colB * PASSO + 10 else 16, if cel then yB else yB + linhasB * PASSO + 46
	local larg = if cel then xM + colM * PASSO + 14 else 30 + colB * PASSO
	local alt = if cel then yB + linhasB * PASSO + 42 else yM + linhasM * PASSO + 38
	painel = TemaUI.painel(nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, if cel then 0 else 20), Size = UDim2.fromOffset(larg, alt), Visible = false }) :: Frame
	painel:SetAttribute("Tela", true) -- aberta: a câmera do ombro solta o cursor
	painel.Parent = gui
	TemaUI.escalar(painel, nil, Vector2.new(larg, alt))
	local x0 = if cel then 104 else 0 -- celular: desvia dos botões do Roblox, que ficam por cima do canto
	TemaUI.etiqueta(painel, "BAÚ DO CAMINHÃO", 20, { Position = UDim2.fromOffset(18 + x0, if cel then 20 else -12) })
	dica = TemaUI.escrito(painel, 12, COR.apagado, { Position = UDim2.new(0, 18, 1, if cel then -40 else -34), Size = if cel then UDim2.fromOffset(360, 26) else UDim2.new(1, -36, 0, 18) }) :: TextLabel
	TemaUI.tituloPapel(painel, 18, nil, { Text = "SEU INVENTÁRIO", Position = UDim2.fromOffset(xM + 2, if cel then yM + linhasM * PASSO + 6 else yM - 30), Size = UDim2.fromOffset(200, 20), TextWrapped = false })
	local function botao(txt: string, cor: Color3, pos: UDim2, op: string)
		local b = TemaUI.botao(painel, txt, cor, { Size = UDim2.fromOffset(if cel then 132 else 140, if cel then 44 else 32), Position = pos }) :: TextButton
		b.MouseButton1Click:Connect(function() if atual then evBau:FireServer(atual, op) end end)
	end
	botao("PEGAR TUDO", COR.ok, if cel then UDim2.fromOffset(300, 14) else UDim2.new(1, -206, 0, 12), "pegarTudo")
	botao("GUARDAR TUDO", COR.alerta, if cel then UDim2.fromOffset(436, 14) else UDim2.new(1, -156, 0, yM - 38), "guardarTudo")
	local x = TemaUI.fechar(painel, { Position = UDim2.new(1, -58, 0, if cel then 14 else 2) }) :: TextButton
	x.MouseButton1Click:Connect(fechar)
	local function grade(n: number, gx: number, gy: number, colunas: number, op: string): { Celula }
		local r: { Celula } = {}
		for i = 1, n do
			local b = TemaUI.espaco(painel, gx + ((i - 1) % colunas) * PASSO, gy + (i - 1) // colunas * PASSO, TAM) :: TextButton
			local ic = TemaUI.bloco(b, 6, 6, 32, 32, COR.buraco) :: Frame
			ic.BackgroundTransparency = 1
			local q = TemaUI.titulo(b, 16, COR.papel, { Position = UDim2.fromOffset(2, TAM - 22), Size = UDim2.fromOffset(TAM - 8, 18), TextXAlignment = Enum.TextXAlignment.Right, TextWrapped = false, ZIndex = 3 }) :: TextLabel
			b.MouseButton1Click:Connect(function() if atual and r[i].id ~= "" then evBau:FireServer(atual, op, i) end end)
			r[i] = { botao = b, icone = ic, qtd = q, id = "" }
		end
		return r
	end
	cBau, cMeus = grade(Config.BAU_ESPACOS, 16, yB, colB, "pegar"), grade(MEUS, xM, yM, colM, "guardar")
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
