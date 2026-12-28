--!strict
-- Relógio no topo da tela, a onda (quanto falta para ela, quantos zumbis restam, a vida do chefe) e os avisos grandes.
-- Visual do TemaUI: uma plaquinha de madeira só, com sol/lua, a hora e a onda; o tempo fica ao lado (PC) ou embaixo
-- (celular, onde a plaquinha vai na linha dos botões do Roblox). O aviso grande entra "estourando" em letra de pixels.
-- Conta a partir do topo da tela (IgnoreGuiInset): o HudSobrevivencia começa logo abaixo da plaquinha.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local TemaUI = require(script.Parent:WaitForChild("TemaUI") :: ModuleScript) :: any
local COR = TemaUI.COR

local HudCiclo = {}
local jogador = Players.LocalPlayer

local function texto(pai: Instance, props: { [string]: any }): TextLabel
	local t = TemaUI.titulo(pai, (props.TextSize :: number?) or 16, COR.papel, { TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center }) :: TextLabel
	for k, v in props do
		(t :: any)[k] = v
	end
	return t
end

function HudCiclo.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Ciclo"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = jogador:WaitForChild("PlayerGui")

	local topo = Instance.new("Frame")
	topo.BackgroundTransparency = 1
	topo.Size = UDim2.fromOffset(200, 34)
	topo.Parent = gui
	local placa = TemaUI.quadro(topo, "chapa", 0, 0, 0, 0) :: Frame
	placa.Size = UDim2.fromScale(1, 1)
	local sol, lua = TemaUI.icone(topo, "sol", UDim2.fromOffset(23, 17)), TemaUI.icone(topo, "lua", UDim2.fromOffset(23, 17))
	sol.ZIndex, lua.ZIndex = 2, 2
	local function naPlaca(x: number, larg: number, cor: Color3): TextLabel
		return TemaUI.tituloPapel(topo, 16, cor, { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, larg, 1, 0), TextWrapped = false, ZIndex = 2 })
	end
	local relogio = naPlaca(42, 60, COR.texto)
	local risco = TemaUI.bloco(topo, 98, 10, 2, 14, COR.ferrugem) :: Frame
	risco.ZIndex = 2
	local info = naPlaca(108, 400, COR.ferrugem)
	local tempoTxt = TemaUI.texto(topo, 13, Color3.fromRGB(223, 240, 244), { TextWrapped = false }) :: TextLabel
	local escTopo = 1
	local function arrumarTopo()
		local cel = TemaUI.celular()
		-- largura em passos de 8: não treme quando os segundos mudam
		topo.Size = UDim2.fromOffset(math.ceil((108 + TemaUI.largura(info.Text) + 12) / 8) * 8, 34)
		topo.AnchorPoint = Vector2.new(if cel then 0 else 0.5, 0)
		topo.Position = if cel then UDim2.fromOffset(math.max(112, GuiService.TopbarInset.Min.X + 8), 4) else UDim2.new(0.5, 0, 0, 8 * escTopo)
		tempoTxt.Position = if cel then UDim2.new(0, 6, 1, 2) else UDim2.new(1, 10, 0, 0)
		tempoTxt.Size = UDim2.fromOffset(300, if cel then 16 else 34)
	end
	TemaUI.escalar(topo, function(e: number)
		escTopo = e
		arrumarTopo()
	end)
	info:GetPropertyChangedSignal("Text"):Connect(arrumarTopo)
	local NOMES_TEMPO = { limpo = "CÉU LIMPO", nublado = "NUBLADO", chuva = "CHUVA", tempestade = "TEMPESTADE!", neblina = "NEBLINA" } :: { [string]: string }
	local aviso = texto(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = if TemaUI.celular() then UDim2.new(0.5, 0, 1, -117) else UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(if TemaUI.celular() then 640 else 860, 110), TextSize = if TemaUI.celular() then 22 else 50, TextTransparency = 1 })
	TemaUI.escalar(aviso)

	local function mostrar(msg: string, cor: Color3)
		aviso.Text = msg
		aviso.TextColor3 = cor
		TemaUI.estourar(aviso)
		task.delay(4, function()
			if aviso.Text == msg then TemaUI.sumir(aviso, 1.5) end
		end)
	end

	-- barra de vida do chefe da onda, embaixo das barras de status (celular: ao lado delas)
	local caixaChefe = Instance.new("Frame")
	caixaChefe.BackgroundTransparency = 1
	caixaChefe.AnchorPoint = Vector2.new(0.5, 0)
	caixaChefe.Size = UDim2.fromOffset(360, 80)
	caixaChefe.Parent = gui
	local largChefe = if TemaUI.celular() then 204 else 360
	local barraChefe = TemaUI.barra(caixaChefe, 0, 0, largChefe, "CHEFE DA ONDA", COR.vermelho, "zumbizinho", 28)
	local barraTerno = TemaUI.barra(caixaChefe, 0, 30, largChefe, "PACIENTE ZERO", COR.ferrugem, "pessoa", 28)
	-- o que ele mandou a horda fazer: dá para se preparar
	local ordemTxt = TemaUI.texto(caixaChefe, 13, Color3.fromRGB(255, 170, 140), { Position = UDim2.fromOffset(0, 60), Size = UDim2.fromOffset(largChefe, if TemaUI.celular() then 30 else 18), TextWrapped = TemaUI.celular(), TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Center }) :: TextLabel
	TemaUI.escalar(caixaChefe, function(e: number)
		local cel = TemaUI.celular()
		caixaChefe.Position = if cel then UDim2.new(0.5, 10, 0, 62) else UDim2.new(0.5, 0, 0, 136 * e)
		caixaChefe.Size = UDim2.fromOffset(largChefe, 80)
	end)
	barraChefe.caixa.Visible, barraTerno.caixa.Visible, ordemTxt.Visible = false, false, false

	-- os avisos grandes vêm do servidor (Systems/Ondas): "tipo|texto"
	local CORES = { alerta = Color3.fromRGB(240, 150, 50), comeca = Color3.fromRGB(230, 70, 55), leva = Color3.fromRGB(230, 110, 55),
		chefe = Color3.fromRGB(235, 45, 40), terno = Color3.fromRGB(225, 220, 210), limpa = Color3.fromRGB(130, 215, 110), sobreviveu = Color3.fromRGB(245, 205, 90) } :: { [string]: Color3 }
	workspace:GetAttributeChangedSignal("OndaAviso"):Connect(function()
		local bruto = workspace:GetAttribute("OndaAviso")
		if typeof(bruto) ~= "string" then return end
		local corte = string.find(bruto, "|", 1, true)
		if not corte then return end
		local tipo = string.sub(bruto, 1, corte - 1)
		mostrar(string.sub(bruto, corte + 1), CORES[tipo] or COR.papel)
		if tipo == "alerta" or tipo == "comeca" then Audio.tocar("onda_alarme", nil) end
		if tipo == "comeca" or tipo == "leva" or tipo == "chefe" then Audio.tocar("onda_urro", nil) end
	end)

	-- os últimos da onda brilham através das paredes, para não ficar caçando
	local brilhos: { [Instance]: Highlight } = {}
	local function destacar(quais: { Instance })
		for z, h in brilhos do
			if not table.find(quais, z) then
				h:Destroy()
				brilhos[z] = nil
			end
		end
		for _, z in quais do
			if brilhos[z] then continue end
			local h = Instance.new("Highlight")
			h.FillTransparency = 0.75
			h.FillColor, h.OutlineColor = Color3.fromRGB(230, 70, 55), Color3.fromRGB(255, 190, 90)
			h.Adornee = z
			h.Parent = gui
			brilhos[z] = h
		end
	end

	local acc = 0
	local noiteDesenhada: boolean? = nil
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		local h = Lighting.ClockTime
		local hh, mm = math.floor(h), math.floor((h % 1) * 60)
		local noite = workspace:GetAttribute("Noite") == true
		relogio.Text = string.format("%02d:%02d", hh, mm)
		if noiteDesenhada ~= noite then
			noiteDesenhada = noite
			sol.Visible, lua.Visible = not noite, noite
		end
		-- tempo (Systems/Tempo) e o vento
		local t = workspace:GetAttribute("Tempo") :: string? or "limpo"
		local v = Vector2.new(workspace:GetAttribute("VentoX") :: number? or 0, workspace:GetAttribute("VentoZ") :: number? or 0).Magnitude
		tempoTxt.Text = (NOMES_TEMPO[t] or "") .. (if v > 8 then string.format("  ·  VENTO %d KM/H", math.floor(v * 3)) else "")
		local onda = (workspace:GetAttribute("Onda") :: number?) or 0
		local restam = workspace:GetAttribute("OndaRestam") :: number?
		local vidaChefe, maxChefe, nomeChefe, terno = 0, 0, "", nil :: Humanoid?
		local ultimos: { Instance } = {}
		info.TextColor3 = COR.ferrugem
		if noite then
			local limpa = workspace:GetAttribute("OndaLimpa") == true
			info.Text = if limpa then `ONDA {onda} LIMPA - O SOL JÁ VEM` else `ONDA {onda} - RESTAM {restam or 0}`
			local poucos = restam ~= nil and restam <= Config.ONDA_DESTACA
			for _, z in CollectionService:GetTagged("Zumbi") do
				if not poucos or limpa or not z:GetAttribute("Horda") then continue end
				local hum = z:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then table.insert(ultimos, z) end
			end
		else
			-- preparação: quanto falta (em segundos de verdade) para a próxima onda, que vem às 18h30
			local falta = math.max(0, math.ceil((18.5 - h) / 12 * Config.DIA_SEGUNDOS))
			local proxima = ((workspace:GetAttribute("Horda") :: number?) or 0) + 1
			info.Text = string.format("ONDA %d EM %d:%02d", proxima, math.floor(falta / 60), falta % 60)
			if falta <= Config.ONDA_ALERTA then info.TextColor3 = if falta % 2 == 0 then COR.vermelho else COR.texto end
		end
		local mini: Instance? = nil
		for _, z in CollectionService:GetTagged("Zumbi") do
			local ehChefe, ehTerno = z:GetAttribute("Chefe"), z:GetAttribute("Terno")
			if not ehChefe and not ehTerno then continue end
			local hum = z:FindFirstChildOfClass("Humanoid")
			if not hum then continue end
			if ehTerno then
				if hum.Health > 0 then terno = hum end
			elseif z:GetAttribute("MiniChefe") then -- o que defende um lugar: só de perto e acordado, e nunca por cima do chefe da onda
				local corpo, meu = z:FindFirstChild("HumanoidRootPart"), Players.LocalPlayer.Character
				local raiz = meu and meu:FindFirstChild("HumanoidRootPart")
				if hum.Health > 0 and not z:GetAttribute("Dormindo") and corpo and corpo:IsA("BasePart") and raiz and raiz:IsA("BasePart") and (corpo.Position - raiz.Position).Magnitude < Config.MINICHEFE.BARRA then mini = z end
			elseif hum.Health > 0 then -- dois juntos (os gêmeos): soma
				vidaChefe += hum.Health
				maxChefe += hum.MaxHealth
				nomeChefe = tostring(z:GetAttribute("NomeChefe"))
			end
		end
		local hm = if mini and maxChefe == 0 then mini:FindFirstChildOfClass("Humanoid") else nil
		if mini and hm then vidaChefe, maxChefe, nomeChefe = hm.Health, hm.MaxHealth, tostring(mini:GetAttribute("NomeChefe")) end
		barraChefe.caixa.Visible = maxChefe > 0
		if maxChefe > 0 then
			barraChefe.texto.Text = nomeChefe
			barraChefe.definir(vidaChefe / maxChefe)
		end
		local mandou = workspace:GetAttribute("TernoOrdem")
		barraTerno.caixa.Visible = terno ~= nil
		ordemTxt.Visible = terno ~= nil and mandou ~= nil
		ordemTxt.Text = `ELE MANDOU: {mandou or ""}`
		if terno then barraTerno.definir(terno.Health / terno.MaxHealth) end
		destacar(ultimos)
	end)
end

return HudCiclo
