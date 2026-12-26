--!strict
-- Dia e noite: avança o relógio do Lighting, escurece o céu à noite e conta as noites (cada uma é uma onda: Systems/Ondas).
-- Outros sistemas leem Ciclo.estado(); os clientes leem os atributos "Noite" e "Horda" do workspace.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Ciclo = {}

export type Estado = { noite: boolean, horda: number, escuro: number }
local estado: Estado = { noite = false, horda = 0, escuro = 0 }

local AMANHECER, ANOITECER = 6.5, 18.5

function Ciclo.estado(): Estado
	return estado
end

-- onda limpa: o resto da noite passa `f` vezes mais rápido (volta ao normal quando amanhece)
local rapido = 1
function Ciclo.acelerar(f: number)
	rapido = f
end
-- painel de teste: a próxima noite vai ser a onda `n`
function Ciclo.proximaOnda(n: number)
	estado.horda = n - 1
	workspace:SetAttribute("Horda", estado.horda)
end

local function ehNoite(h: number): boolean
	return h >= ANOITECER or h < AMANHECER
end

-- 0 de dia, 1 no meio da noite, com transição de ~1h no entardecer e no amanhecer
local function escuridao(h: number): number
	if h >= AMANHECER + 1 and h <= ANOITECER - 1 then return 0 end
	if h > ANOITECER - 1 and h < ANOITECER + 0.5 then return (h - (ANOITECER - 1)) / 1.5 end
	if h > AMANHECER - 0.5 and h < AMANHECER + 1 then return 1 - (h - (AMANHECER - 0.5)) / 1.5 end
	return 1
end

function Ciclo.start()
	Lighting.ClockTime = Config.HORA_INICIAL
	-- cores de dia (as que o Mapa deixou) e de noite
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local dia = {
		brilho = Lighting.Brightness, amb = Lighting.Ambient, ext = Lighting.OutdoorAmbient,
		atmCor = if atm then atm.Color else Color3.new(), atmDec = if atm then atm.Decay else Color3.new(),
		tint = if cc then cc.TintColor else Color3.new(1, 1, 1),
		dens = if atm then atm.Density else 0.4, haze = if atm then atm.Haze else 2,
	}
	local CINZA = Color3.fromRGB(150, 150, 155)
	local noite = {
		brilho = 0.6, amb = Color3.fromRGB(22, 24, 34), ext = Color3.fromRGB(42, 48, 72),
		atmCor = Color3.fromRGB(52, 54, 72), atmDec = Color3.fromRGB(30, 30, 44), tint = Color3.fromRGB(190, 205, 255),
	}
	workspace:SetAttribute("Noite", false)
	workspace:SetAttribute("Horda", 0)

	local ultimo = os.clock()
	while true do
		task.wait(0.25)
		local agora = os.clock()
		local dt = agora - ultimo
		ultimo = agora
		local h = Lighting.ClockTime
		-- de dia anda 12h em DIA_SEGUNDOS; de noite 12h em NOITE_SEGUNDOS
		local horasPorSeg = 12 / (if ehNoite(h) then Config.NOITE_SEGUNDOS else Config.DIA_SEGUNDOS)
		h = (h + dt * horasPorSeg * (if ehNoite(h) then rapido else 1)) % 24
		Lighting.ClockTime = h

		local k = escuridao(h)
		estado.escuro = k
		-- tempo (Systems/Tempo): nuvem escurece e acinzenta, neblina engrossa a atmosfera
		local nuvem = workspace:GetAttribute("Nuvem") :: number? or 0
		local neb = workspace:GetAttribute("Neblina") :: number? or 0
		Lighting.Brightness = (dia.brilho + (noite.brilho - dia.brilho) * k) * (1 - 0.45 * nuvem)
		Lighting.Ambient = dia.amb:Lerp(noite.amb, k):Lerp(CINZA:Lerp(noite.amb, k), nuvem * 0.4)
		Lighting.OutdoorAmbient = dia.ext:Lerp(noite.ext, k):Lerp(CINZA:Lerp(noite.ext, k), nuvem * 0.5)
		if atm then
			atm.Color = dia.atmCor:Lerp(noite.atmCor, k):Lerp(CINZA:Lerp(noite.atmCor, k), math.max(nuvem * 0.6, neb * 0.8))
			atm.Decay = dia.atmDec:Lerp(noite.atmDec, k)
			atm.Density = dia.dens + 0.1 * nuvem + 0.38 * neb
			atm.Haze = dia.haze + 1.5 * nuvem + 4 * neb
		end
		if cc then cc.TintColor = dia.tint:Lerp(noite.tint, k) end

		local n = ehNoite(h)
		if n ~= estado.noite then
			estado.noite = n
			rapido = 1
			if n then estado.horda += 1 end
			workspace:SetAttribute("Horda", estado.horda)
			workspace:SetAttribute("Noite", n)
		end
	end
end

return Ciclo
