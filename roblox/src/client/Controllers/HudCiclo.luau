--!strict
-- Relógio no topo da tela e os avisos grandes de "a horda está chegando" / "você sobreviveu".
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local HudCiclo = {}
local jogador = Players.LocalPlayer

local function texto(pai: Instance, props: { [string]: any }): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Arcade
	t.TextStrokeTransparency = 0.2
	t.TextColor3 = Color3.fromRGB(240, 226, 196)
	for k, v in props do
		(t :: any)[k] = v
	end
	t.Parent = pai
	return t
end

function HudCiclo.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Ciclo"
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")

	local relogio = texto(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(360, 30), TextSize = 26 })
	local info = texto(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(360, 20), TextSize = 16, TextColor3 = Color3.fromRGB(220, 120, 100) })
	local tempoTxt = texto(gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.fromOffset(360, 18), TextSize = 14, TextColor3 = Color3.fromRGB(170, 200, 225) })
	local NOMES_TEMPO = { limpo = "CÉU LIMPO", nublado = "NUBLADO", chuva = "CHUVA", tempestade = "TEMPESTADE!", neblina = "NEBLINA" } :: { [string]: string }
	local aviso = texto(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.fromOffset(700, 110), TextSize = 46, TextTransparency = 1, TextStrokeTransparency = 1 })

	local function mostrar(msg: string, cor: Color3)
		aviso.Text = msg
		aviso.TextColor3 = cor
		aviso.TextTransparency, aviso.TextStrokeTransparency = 0, 0.2
		task.delay(4, function()
			if aviso.Text == msg then
				TweenService:Create(aviso, TweenInfo.new(1.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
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
		relogio.Text = string.format("%s %02d:%02d", if noite then "LUA" else "SOL", hh, mm)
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
