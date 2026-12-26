--!strict
-- A mão fechada em volta do cabo das armas curtas: o polegar, os três dedos na frente do cabo e o indicador no gatilho.
-- Em STUDS, com a origem no ponto da pegada (ponta do braço) e a frente em +Z, no mesmo quadro da arma. A cor é a da mão.
local Types = require(script.Parent.Types)
type Caixa = Types.Caixa
local PegadaModelo = {}

PegadaModelo.ARMAS = { pistola = true, pistola40 = true, sucata = true, revolver = true } :: { [string]: boolean }

-- `apoio`: com a outra mão fechada por cima (jogador); sem, é a pegada de uma mão só (o homem de terno)
function PegadaModelo.dedos(tipo: string, pele: Color3): { Caixa }
	local L: { Caixa } = {}
	if not PegadaModelo.ARMAS[tipo] then return L end
	local fino = if tipo == "revolver" then 0.08 else 0.13 -- meia largura do cabo
	local sombra = pele:Lerp(Color3.new(0, 0, 0), 0.22)
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c })
	end
	local l = fino + 0.13
	for i = 0, 2 do -- médio, anelar e mindinho dando a volta (cada um um pouco mais curto)
		local y, frente = -0.06 - i * 0.16, 0.27 - i * 0.025
		B(-l, y, -0.12, l * 2 - 0.02, 0.145, frente + 0.12, pele)
		B(-l + 0.02, y - 0.015, -0.12, l * 2 - 0.06, 0.015, frente + 0.08, sombra) -- vão entre os dedos
		B(l - 0.02, y + 0.02, 0, 0.03, 0.1, frente - 0.12, sombra) -- a ponta do dedo encostando na palma
	end
	-- indicador: estica pelo lado direito e entra no guarda-mato
	B(-fino - 0.12, 0.11, -0.1, 0.12, 0.13, 0.38, pele)
	B(-fino - 0.12, 0.11, 0.22, fino + 0.14, 0.12, 0.1, pele)
	-- polegar: deitado do lado esquerdo, embaixo do ferrolho
	B(fino, 0.17, -0.2, 0.13, 0.15, 0.5, pele)
	B(fino + 0.125, 0.2, 0.17, 0.012, 0.09, 0.1, pele:Lerp(Color3.new(1, 1, 1), 0.25)) -- unha
	return L
end

return PegadaModelo
