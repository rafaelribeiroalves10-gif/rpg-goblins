--!strict
-- Rolamento (esquiva, tecla C no cliente): o cliente se desloca na hora (física dele) e avisa; aqui valida (vivo, no
-- chão, sem estar comendo/bebendo/se tratando, recarga, fôlego) e marca o atributo "Rolando" (hora do servidor) no
-- personagem — os clientes animam o rolamento e os zumbis não mordem entre ROLAR_INVENCIVEL[1] e [2] s.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Genetica = require(ReplicatedStorage.Shared.Genetica) -- bônus dos genes (sem gene: 1)
local Rede = require(script.Parent.Rede)
local Sobrevivencia = require(script.Parent.Sobrevivencia)

local Rolamento = {}

local proximo: { [Player]: number } = {}

-- o personagem está na janela de invencibilidade do rolamento?
function Rolamento.invencivel(char: Model): boolean
	local t0 = char:GetAttribute("Rolando") :: number?
	if not t0 then return false end
	local s = workspace:GetServerTimeNow() - t0
	local janela: { number } = Config.ROLAR_INVENCIVEL
	return s >= janela[1] and s <= janela[2]
end

local function rolar(j: Player, quando: any)
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum or hum.Health <= 0 or hum.Sit then return end
	if hum.FloorMaterial == Enum.Material.Air then return end -- no ar não rola
	if char:GetAttribute("Vasculhando") or char:GetAttribute("Deitado") or char:GetAttribute("Comendo") or char:GetAttribute("Bebendo") or char:GetAttribute("Curando") then return end
	local agora = os.clock()
	if agora < (proximo[j] or 0) then return end
	if not Sobrevivencia.gastarFolego(char, Config.ROLAR_FOLEGO * Genetica.fator(char, "rolar")) then
		Rede.para(j, "AvisoInventario", "SEM FÔLEGO PARA ROLAR")
		return
	end
	proximo[j] = agora + Config.ROLAR_TEMPO + Config.ROLAR_RECARGA - 0.1 -- folga para a rede
	-- usa a hora em que o cliente começou (se for plausível), para a animação não "voltar" quando o atributo replica
	local t0 = workspace:GetServerTimeNow()
	if typeof(quando) == "number" and quando == quando and quando <= t0 and quando >= t0 - 0.35 then t0 = quando end
	char:SetAttribute("Rolando", t0)
	local arma = char:FindFirstChildOfClass("Tool")
	if arma and arma:GetAttribute("Recarregando") then arma:SetAttribute("Recarregando", false) end -- rolar cancela a recarga
	task.delay(Config.ROLAR_TEMPO + 0.2, function()
		if char:GetAttribute("Rolando") == t0 then char:SetAttribute("Rolando", nil) end
	end)
end

function Rolamento.init()
	Rede.on("Rolar", 0.4, rolar)
	game:GetService("Players").PlayerRemoving:Connect(function(j) proximo[j] = nil end)
end

return Rolamento
