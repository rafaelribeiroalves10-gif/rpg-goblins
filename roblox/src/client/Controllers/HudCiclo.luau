--!strict
-- Relógio no topo da tela, a onda (quanto falta para ela, quantos zumbis restam, a vida do chefe) e os avisos grandes.
-- Visual do TemaUI: o relógio é uma plaquinha de metal com rebites e um selo de sol/lua em blocos; o aviso grande
-- entra "estourando" em letra de quadrinho, meio torto. Encolhe no celular (UIScale).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = jogador:WaitForChild("PlayerGui")

	-- topo: plaquinha de metal do relógio e, embaixo dela, a info da noite e o tempo (tudo encolhe junto)
	local topo = Instance.new("Frame")
	topo.BackgroundTransparency = 1
	topo.AnchorPoint = Vector2.new(0.5, 0)
	topo.Position = UDim2.new(0.5, 0, 0, 6)
	topo.Size = UDim2.fromOffset(360, 76)
	topo.Parent = gui
	TemaUI.escalar(topo)
	local placa = TemaUI.painel(topo, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(168, 34) })
	local selo = TemaUI.selo(placa, -12, -3, 40, COR.alerta)
	selo.ZIndex = 2
	local astro = Instance.new("Frame") -- sol (amarelo com raios) ou lua (crescente), em blocos
	astro.BackgroundTransparency = 1
	astro.Size = UDim2.fromOffset(40, 40)
	astro.ZIndex = 2
	astro.Parent = selo
	local function desenharAstro(noite: boolean)
		for _, c in astro:GetChildren() do c:Destroy() end
		local function b(x: number, y: number, w: number, h: number, c: Color3)
			local f = TemaUI.bloco(astro, x, y, w, h, c)
			f.ZIndex = 3
		end
		if noite then
			selo.BackgroundColor3 = COR.aco
			b(13, 9, 12, 22, COR.papel); b(11, 13, 4, 14, COR.papel); b(19, 11, 9, 18, COR.aco); b(15, 12, 3, 3, COR.poeira)
		else
			selo.BackgroundColor3 = COR.alerta
			b(13, 13, 14, 14, COR.papel); b(15, 15, 6, 4, Color3.new(1, 1, 1))
			b(18, 5, 4, 5, COR.papel); b(18, 30, 4, 5, COR.papel); b(5, 18, 5, 4, COR.papel); b(30, 18, 5, 4, COR.papel)
		end
	end
	local noiteDesenhada: boolean? = nil
	local relogio = texto(placa, { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -30, 1, 0), TextSize = 24 })
	local info = texto(topo, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(360, 20), TextSize = 16, TextColor3 = COR.ferrugem })
	local tempoTxt = texto(topo, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(360, 18), TextSize = 14, TextColor3 = Color3.fromRGB(170, 200, 225) })
	tempoTxt.Font = TemaUI.FONTE
	local NOMES_TEMPO = { limpo = "CÉU LIMPO", nublado = "NUBLADO", chuva = "CHUVA", tempestade = "TEMPESTADE!", neblina = "NEBLINA" } :: { [string]: string }
	local aviso = texto(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromOffset(700, 110), TextSize = 50, TextTransparency = 1 })
	local sAviso = aviso:FindFirstChildOfClass("UIStroke")
	if sAviso then sAviso.Thickness = 4; sAviso.Transparency = 1 end
	TemaUI.escalar(aviso)

	local function mostrar(msg: string, cor: Color3)
		aviso.Text = msg
		aviso.TextColor3 = cor
		TemaUI.estourar(aviso)
		task.delay(4, function()
			if aviso.Text == msg then TemaUI.sumir(aviso, 1.5) end
		end)
	end

	-- barra de vida do chefe da onda, embaixo do relógio
	local caixaChefe = Instance.new("Frame")
	caixaChefe.BackgroundTransparency = 1
	caixaChefe.AnchorPoint = Vector2.new(0.5, 0)
	caixaChefe.Position = UDim2.new(0.5, 0, 0, 92)
	caixaChefe.Size = UDim2.fromOffset(380, 92)
	caixaChefe.Parent = gui
	TemaUI.escalar(caixaChefe)
	local barraChefe = TemaUI.barra(caixaChefe, 10, 2, 360, "CHEFE DA ONDA", COR.vermelho)
	local barraTerno = TemaUI.barra(caixaChefe, 10, 38, 360, "HOMEM DE TERNO", COR.ferrugem)
	-- o que ele mandou a horda fazer: dá para se preparar
	local ordemTxt = texto(caixaChefe, { Position = UDim2.fromOffset(10, 70), Size = UDim2.fromOffset(360, 18), TextSize = 14, TextColor3 = Color3.fromRGB(235, 120, 100) })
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
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.25 then return end
		acc = 0
		local h = Lighting.ClockTime
		local hh, mm = math.floor(h), math.floor((h % 1) * 60)
		local noite = workspace:GetAttribute("Noite") == true
		relogio.Text = string.format("%02d:%02d", hh, mm) -- sol/lua vai no selo
		if noiteDesenhada ~= noite then
			noiteDesenhada = noite
			desenharAstro(noite)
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
			if falta <= Config.ONDA_ALERTA then info.TextColor3 = if falta % 2 == 0 then COR.vermelho else COR.papel end
		end
		for _, z in CollectionService:GetTagged("Zumbi") do
			local ehChefe, ehTerno = z:GetAttribute("Chefe"), z:GetAttribute("Terno")
			if not ehChefe and not ehTerno then continue end
			local hum = z:FindFirstChildOfClass("Humanoid")
			if not hum then continue end
			if ehTerno then
				if hum.Health > 0 then terno = hum end
			elseif hum.Health > 0 then -- dois juntos (os gêmeos): soma
				vidaChefe += hum.Health
				maxChefe += hum.MaxHealth
				nomeChefe = tostring(z:GetAttribute("NomeChefe"))
			end
		end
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
