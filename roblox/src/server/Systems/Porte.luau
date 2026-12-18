--!strict
-- Porte das armas: TODA arma fica no corpo quando não está na mão (nenhuma vai no inventário) — pistolas nos coldres,
-- faca na bainha, granadas penduradas no quadril, fuzil/escopeta/machado nas costas ou nas laterais da mochila.
-- O servidor monta os blocos (pasta "Porte" no personagem: "Coldres" + uma subpasta por arma + "Granadas");
-- cada cliente esconde localmente a arma que está na mão, no momento em que a mão pega nela (saque).
-- Remonta quando o personagem pega mochila ou põe/perde o colete, e as granadas quando muda a quantidade.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local PorteModelo = require(Shared.PorteModelo)
local GranadaModelo = require(Shared.GranadaModelo)
local Aparencia = require(Shared.Aparencia)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Personagens = require(script.Parent.Personagens)
local Armas = require(script.Parent.Armas)

local Porte = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local L = Aparencia.LIMITES.tronco
local TIPOS = { "escopeta", "pistola", "revolver", "fuzil", "faca", "machado", "pistola40" }
local granadasMostradas: { [Model]: number } = {}

local function estado(char: Model): (boolean, boolean)
	return char:GetAttribute("Mochila") == true, char:FindFirstChild("Colete") ~= nil
end

local function contarGranadas(j: Player, char: Model): number
	local lugares: { Instance } = { char }
	local bolsa = j:FindFirstChildOfClass("Backpack")
	if bolsa then table.insert(lugares, bolsa) end
	for _, lugar in lugares do
		for _, t in lugar:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("Tipo") == "granada" then return math.min(3, t:GetAttribute("Municao") :: number? or 0) end
		end
	end
	return 0
end

local function montarGranadas(j: Player, char: Model)
	local tronco = char:FindFirstChild("Torso")
	local pasta = char:FindFirstChild("Porte")
	if not tronco or not tronco:IsA("BasePart") or not pasta then return end
	local n = contarGranadas(j, char)
	granadasMostradas[char] = n
	local antigo = pasta:FindFirstChild("Granadas")
	if antigo then antigo:Destroy() end
	local g = Instance.new("Folder")
	g.Name = "Granadas"
	local esc = Vector3.one * Config.GRANADA_ESCALA
	local partes = GranadaModelo.montar()
	for i = 1, n do
		local sub = Instance.new("Folder")
		sub.Name = tostring(i)
		local quadro = tronco.CFrame * PorteModelo.quadro(PorteModelo.vagaGranada(i), esc)
		for _, cx in partes.corpo do Caixas.criar(cx, quadro, esc, tronco, sub) end
		for _, cx in partes.colher do Caixas.criar(cx, quadro, esc, tronco, sub) end
		sub.Parent = g
	end
	g.Parent = pasta
end

-- monta tudo: coldres/bainha/bandoleiras e cada arma na sua vaga
local function montar(j: Player, char: Model)
	local tronco = char:FindFirstChild("Torso")
	if not tronco or not tronco:IsA("BasePart") then return end
	local antigo = char:FindFirstChild("Porte")
	if antigo then antigo:Destroy() end
	local comMochila, comColete = estado(char)
	local pasta = Instance.new("Folder")
	pasta.Name = "Porte"
	local coldres = Instance.new("Folder")
	coldres.Name = "Coldres"
	local escT = tronco.Size / (L.max - L.min)
	local quadroT = tronco.CFrame * GIRO * CFrame.new(-(L.min + L.max) / 2 * escT)
	for _, cx in PorteModelo.montar(comMochila, comColete).porte do Caixas.criar(cx, quadroT, escT, tronco, coldres) end
	coldres.Parent = pasta
	for _, tipo in TIPOS do
		local d = Armas.DEFS[tipo]
		local v = PorteModelo.vaga(tipo, comMochila, comColete)
		if not d or not v then continue end
		local sub = Instance.new("Folder")
		sub.Name = tipo
		local quadro = tronco.CFrame * PorteModelo.quadro(v, d.esc)
		for _, lista in d.partes() do
			for _, cx in lista do Caixas.criar(cx, quadro, d.esc, tronco, sub) end
		end
		sub.Parent = pasta
	end
	pasta.Parent = char
	montarGranadas(j, char)
end

function Porte.init()
	Personagens.aoNascer(function(j: Player, char: Model)
		montar(j, char)
		char:GetAttributeChangedSignal("Mochila"):Connect(function() montar(j, char) end)
		char.ChildAdded:Connect(function(f) if f.Name == "Colete" then montar(j, char) end end)
		char.ChildRemoved:Connect(function(f) if f.Name == "Colete" and f.Parent == nil then montar(j, char) end end)
		char.Destroying:Connect(function() granadasMostradas[char] = nil end)
	end)
	-- granadas à mostra acompanham quantas tem no bolso
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, j in Players:GetPlayers() do
				local char = j.Character
				if char and char:FindFirstChild("Porte") and contarGranadas(j, char) ~= granadasMostradas[char] then
					montarGranadas(j, char)
				end
			end
		end
	end)
end

return Porte
