--!strict
-- Relógio no topo da tela e os avisos grandes de "a horda está chegando" / "você sobreviveu".
-- Visual do TemaUI: o relógio é uma plaquinha de metal com rebites e um selo de sol/lua em blocos; o aviso grande
-- entra "estourando" em letra de quadrinho, meio torto. Encolhe no celular (UIScale).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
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

	workspace:GetAttributeChangedSignal("Noite"):Connect(function()
		local h = (workspace:GetAttribute("Horda") :: number?) or 0
		if workspace:GetAttribute("Noite") then
			mostrar(`NOITE {h}\nA HORDA ESTÁ CHEGANDO`, Color3.fromRGB(230, 70, 55))
		elseif h > 0 then
			mostrar(`AMANHECEU\nVOCÊ SOBREVIVEU À NOITE {h}`, Color3.fromRGB(245, 205, 90))
		end
	end)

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
		if noite then
			local n = 0
			for _, z in CollectionService:GetTagged("Zumbi") do
				if z:GetAttribute("Horda") then
					local hum = z:FindFirstChildOfClass("Humanoid")
					if hum and hum.Health > 0 then n += 1 end
				end
			end
			info.Text = `NOITE {(workspace:GetAttribute("Horda") :: number?) or 0} - HORDA: {n} ZUMBIS`
		else
			-- quanto falta para escurecer (18h30)
			local falta = (18.5 - h) % 24
			info.Text = if falta < 3 then string.format("ANOITECE EM %dh%02d", math.floor(falta), math.floor((falta % 1) * 60)) else ""
		end
	end)
end

return HudCiclo
