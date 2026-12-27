--!strict
-- Avisos em volta da mira: X quando o tiro acerta (branco; amarelo se parou no colete; vermelho se derrubou), balas ao lado
-- da mira quando está acabando, arco vermelho de que lado veio o dano, zumbi derrubado no canto e o nome da arma sacada.
-- Tudo é criado uma vez e só aparece/some.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local ControleArmas = require(script.Parent:WaitForChild("ControleArmas") :: ModuleScript) :: any
local CameraOmbro = require(script.Parent:WaitForChild("CameraOmbro") :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local COR = TemaUI.COR
local BRANCO, AMARELO, VERMELHO = COR.papel, COR.alerta, Color3.fromRGB(255, 84, 70)

local AvisosCombate = {}
local jogador = Players.LocalPlayer
local NOME = { pistola = "GLOCK", pistola40 = "PISTOLA .40", sucata = "PISTOLA CASEIRA", revolver = "REVÓLVER", fuzil = "FUZIL AK", ia2 = "FUZIL 5,56",
	escopeta = "ESCOPETA", giratoria = "GIRATÓRIA", dupla = "CANO DUPLO", sniper = "SNIPER", bazuca = "BAZUCA", teleguiada = "TELEGUIADA",
	faca = "FACA", machado = "MACHADO", granada = "GRANADA" } :: { [string]: string }

local gui: ScreenGui
local xis: Frame
local pontos: { Frame } = {}
local xisAte, xisForca = 0, 0
type Arco = { quadro: Frame, origem: Vector3, ate: number, pecas: { Frame } }
local arcos: { Arco } = {}
local balas: TextLabel
local dica: Frame?
local nomeTxt: TextLabel
local nomeAte, trocas = 0, 0
type Placa = { quadro: Frame, nome: TextLabel, icone: GuiObject?, ate: number }
local placas: { Placa } = {}
local armaAntes: Tool? = nil

local function vazio(pai: Instance, w: number, h: number): Frame
	local f = TemaUI.bloco(pai, 0, 0, w, h, COR.papel) :: Frame
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	return f
end

local function criar()
	gui = Instance.new("ScreenGui")
	gui.Name = "AvisosCombate"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 6
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local cel = TemaUI.celular()
	xis = vazio(gui, 60, 60)
	xis.Visible = false
	for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		for k = 0, 3 do
			local fora = TemaUI.bloco(xis, 30 + s[1] * (13 + k * 3) - 2, 30 + s[2] * (13 + k * 3) - 2, 5, 5, COR.nanquim) :: Frame
			table.insert(pontos, TemaUI.bloco(fora, 1, 1, 3, 3, BRANCO))
		end
	end
	local R = if cel then 74 else 104
	for i = 1, 3 do -- três golpes de lados diferentes ao mesmo tempo
		local q = vazio(gui, 2 * R, 2 * R)
		q.Visible = false
		local pecas = {}
		for k = -7, 7 do -- o meio do arco fica em cima; o quadro gira para o lado certo
			local a, e = math.rad(k * 3.4), 9 - math.abs(k) * 0.7
			local p = TemaUI.bloco(q, R + math.sin(a) * R - e / 2, R - math.cos(a) * R - e / 2, e, e, COR.vida) :: Frame
			table.insert(pecas, p)
		end
		arcos[i] = { quadro = q, origem = Vector3.zero, ate = 0, pecas = pecas }
	end
	local meio = vazio(gui, 0, 0)
	balas = TemaUI.titulo(meio, 26, Color3.fromRGB(255, 176, 154), { Position = UDim2.fromOffset(34, 16), Size = UDim2.fromOffset(60, 30), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, Visible = false })
	if UserInputService.KeyboardEnabled then
		local d = vazio(meio, 0, 0)
		local t = TemaUI.quadro(d, "tecla", 34, 48, 18, 20)
		TemaUI.tituloPapel(t, 12, nil, { Text = "R", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
		TemaUI.texto(d, 13, COR.papel, { Text = "RECARREGA", Position = UDim2.fromOffset(58, 50), Size = UDim2.fromOffset(100, 16), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false })
		d.Visible = false
		dica = d
	end
	nomeTxt = TemaUI.texto(gui, 14, COR.papel, { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(300, 18), TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = false, Visible = false })
	TemaUI.escalar(nomeTxt, function(e: number) nomeTxt.Position = UDim2.new(0.5, 0, 1, -84 * e) end)
	for i = 1, if cel then 1 else 3 do
		local q = TemaUI.quadro(gui, "chapa", 0, 0, 190, 34) :: Frame
		q.Visible = false
		TemaUI.icone(q, "caveira", UDim2.fromOffset(24, 17))
		local n = TemaUI.tituloPapel(q, 14, nil, { Position = UDim2.fromOffset(86, 8), Size = UDim2.fromOffset(94, 18), TextWrapped = false }) :: TextLabel
		TemaUI.escalar(q, function(e: number)
			q.AnchorPoint = Vector2.new(1, 0)
			q.Position = UDim2.new(1, -8 * e, 0, if cel then 4 else (16 + (i - 1) * 38) * e)
		end)
		placas[i] = { quadro = q, nome = n, ate = 0 }
	end
	gui.Parent = jogador:WaitForChild("PlayerGui")
end

local function acertou(forca: number) -- 1 = carne, 2 = colete, 3 = derrubou
	local agora = os.clock()
	if agora < xisAte and forca < xisForca then return end -- o de derrubar não é apagado pelo tiro seguinte
	xisForca = forca
	xisAte = agora + (if forca == 3 then 0.35 else 0.15)
	local cor = if forca == 3 then VERMELHO elseif forca == 2 then AMARELO else BRANCO
	for _, p in pontos do p.BackgroundColor3 = cor end
	xis.Visible = true
end

local function levouDano(origem: Vector3)
	local melhor = arcos[1]
	for _, a in arcos do
		if a.ate > os.clock() and (a.origem - origem).Magnitude < 5 then -- o mesmo zumbi: renova
			melhor = a
			break
		end
		if a.ate < melhor.ate then melhor = a end
	end
	melhor.origem, melhor.ate = origem, os.clock() + 1.2
end

-- a largura vem antes do texto: se não couber, a letra cai para a fonte normal
local function escrever(p: Placa, txt: string)
	local w = math.min(TemaUI.largura(txt) + 4, 150)
	p.quadro.Size = UDim2.fromOffset(w + 98, 34)
	p.nome.Size = UDim2.fromOffset(w, 18)
	p.nome.Text = txt
end

local function derrubou(nome: string, arma: string)
	acertou(3)
	for i = #placas, 2, -1 do -- as antigas descem
		local de, para = placas[i - 1], placas[i]
		if de.ate <= os.clock() then continue end
		if para.icone then para.icone:Destroy() end
		para.icone, para.ate = de.icone, de.ate
		de.icone = nil
		if para.icone then para.icone.Parent = para.quadro end
		escrever(para, de.nome.Text)
	end
	local p = placas[1]
	if p.icone then p.icone:Destroy() end
	p.icone = TemaUI.icone(p.quadro, if NOME[arma] then "a_" .. arma else "balaFina", UDim2.fromOffset(60, 17))
	escrever(p, TemaUI.maiusculas(nome))
	p.ate = os.clock() + 2.5
end

local function quadro()
	local agora = os.clock()
	local livre = not CameraOmbro.telaAberta() -- inventário, menu...: nada por cima deles
	if gui.Enabled ~= livre then gui.Enabled = livre end
	if xis.Visible and agora >= xisAte then xis.Visible = false end
	for _, p in placas do
		local ver = agora < p.ate
		if p.quadro.Visible ~= ver then p.quadro.Visible = ver end
	end
	local cam = workspace.CurrentCamera
	for _, a in arcos do
		local falta = a.ate - agora
		if falta <= 0 then
			if a.quadro.Visible then a.quadro.Visible = false end
			continue
		end
		-- de frente = em cima; de trás = embaixo. Continua certo enquanto ele gira a câmera
		local d = cam.CFrame:VectorToObjectSpace(a.origem - cam.Focus.Position)
		a.quadro.Rotation = math.deg(math.atan2(d.X, -d.Z))
		for _, p in a.pecas do p.BackgroundTransparency = 1 - math.min(1, falta / 0.5) end
		a.quadro.Visible = true
	end
	local t = ControleArmas.arma()
	if t ~= armaAntes then
		armaAntes = t
		if t and UserInputService.KeyboardEnabled then
			trocas += 1
			local nome = NOME[t:GetAttribute("Tipo") :: string] or ""
			nomeTxt.Text = if trocas > 1 and trocas <= 5 then nome .. "  (Q VOLTA PARA A OUTRA)" else nome
			nomeAte = agora + 1.5
		end
	end
	local verNome = agora < nomeAte
	if nomeTxt.Visible ~= verNome then nomeTxt.Visible = verNome end
	local poucas, mun = false, 0
	if t and not t:GetAttribute("Melee") and not t:GetAttribute("Arremesso") and not t:GetAttribute("Recarregando") then
		mun = t:GetAttribute("Municao") :: number? or 0
		local cap = t:GetAttribute("Capacidade") :: number? or 1
		poucas = cap > 1 and mun <= cap * 0.3
	end
	if balas.Visible ~= poucas then balas.Visible = poucas end
	if dica and dica.Visible ~= poucas then dica.Visible = poucas end
	if poucas and balas.Text ~= tostring(mun) then balas.Text = tostring(mun) end
end

function AvisosCombate.start()
	criar()
	;(Remotes:WaitForChild("EfeitoTiro") :: RemoteEvent).OnClientEvent:Connect(function(quem: any, _, _, _, carne: any)
		if quem ~= jogador or typeof(carne) ~= "table" then return end
		if table.find(carne, true) then acertou(1) elseif table.find(carne, "colete") then acertou(2) end
	end)
	;(Remotes:WaitForChild("EfeitoGolpe") :: RemoteEvent).OnClientEvent:Connect(function(quem: any, _, _, pontosGolpe: any)
		if quem == jogador and typeof(pontosGolpe) == "table" and #pontosGolpe > 0 then acertou(1) end
	end)
	;(Remotes:WaitForChild("EfeitoMetralhadora") :: RemoteEvent).OnClientEvent:Connect(function(v: any, _, carne: any)
		local char = jogador.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local banco = hum and hum.SeatPart
		if carne and banco and banco.Name == "Atirador" and typeof(v) == "Instance" and banco:IsDescendantOf(v) then acertou(if carne == "colete" then 2 else 1) end
	end)
	;(Remotes:WaitForChild("Dano") :: RemoteEvent).OnClientEvent:Connect(function(origem: any)
		if typeof(origem) == "Vector3" then levouDano(origem) end
	end)
	;(Remotes:WaitForChild("Abate") :: RemoteEvent).OnClientEvent:Connect(function(nome: any, arma: any)
		if typeof(nome) == "string" and typeof(arma) == "string" then derrubou(nome, arma) end
	end)
	RunService.RenderStepped:Connect(quadro)
end

return AvisosCombate
