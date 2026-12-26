--!strict
-- Granada de mão "abacaxi" em blocos: corpo verde-oliva em gomos, espoleta de metal, colher (alavanca) do lado de fora
-- da mão e argola com pino do lado de dentro (a mão esquerda puxa). Pixels, frente = +Z, cima = +Y.
-- Partes: corpo, colher (sai voando no arremesso) e argola (puxada antes de jogar).
-- Também a conta do arremesso (mesma no servidor e na mira do cliente).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local GranadaModelo = {}

GranadaModelo.PEGA = Vector3.new(0, 0, -2.2) -- ponta da mão (a granada fica no punho)
GranadaModelo.CENTRO = Vector3.new(0, 1.5, 0) -- centro do volume (para a granada solta no mundo)
GranadaModelo.SOLTURA = Vector3.new(0.6, 1.3, -1.3) -- onde ela sai da mão no arremesso (espaço da HumanoidRootPart)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal

function GranadaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, colher = {}, argola = {} }
	local oliva, olivaClaro, sulco = hex("#4d5a2c"), hex("#64733a"), hex("#2b3318")
	local aco, acoClaro, acoEsc = hex("#6f7378"), hex("#9aa0a6"), hex("#3a3d41")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local C, K, A = P.corpo, P.colher, P.argola

	-- ===== corpo em gomos (o "abacaxi") =====
	B(C, -3.5, -4.5, -3.5, 7, 8.5, 7, sulco) -- miolo escuro: vira os sulcos entre os gomos
	for linha = 0, 3 do
		local y = -4.2 + linha * 2.05
		for col = 0, 2 do
			local p = -3.25 + col * 2.25
			local c = if (linha + col) % 3 == 0 then olivaClaro else oliva -- tinta gasta em alguns gomos
			B(C, p, y, 3.5, 2, 1.8, 0.6, c); B(C, p, y, -4.1, 2, 1.8, 0.6, c) -- frente e trás
			B(C, 3.5, y, p, 0.6, 1.8, 2, c); B(C, -4.1, y, p, 0.6, 1.8, 2, c) -- lados
		end
		B(C, 3.1, y + 0.2, 3.1, 0.7, 1.4, 0.7, oliva); B(C, -3.8, y + 0.2, 3.1, 0.7, 1.4, 0.7, oliva) -- quinas arredondando
		B(C, 3.1, y + 0.2, -3.8, 0.7, 1.4, 0.7, oliva); B(C, -3.8, y + 0.2, -3.8, 0.7, 1.4, 0.7, oliva)
	end
	B(C, -2.8, 4, -2.8, 5.6, 0.8, 5.6, oliva) -- ombro de cima
	B(C, -2.8, -5.2, -2.8, 5.6, 0.8, 5.6, oliva) -- fundo
	B(C, -1, -5.6, -1, 2, 0.4, 2, acoEsc) -- bujão do fundo
	B(C, 4.08, -2.1, -1.5, 0.06, 0.6, 1.2, hex("#7a3e1f"), Enum.Material.CorrodedMetal) -- ferrugem
	B(C, -1.5, 0, 4.12, 1.4, 0.5, 0.06, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	B(C, -4.13, 1.9, 1, 0.06, 0.8, 0.9, hex("#8a9358")) -- tinta descascada

	-- ===== espoleta =====
	B(C, -1.3, 4.8, -1.3, 2.6, 1, 2.6, hex("#c9a23a"), METAL) -- pescoço com faixa amarela (carga explosiva)
	B(C, -1.6, 5.8, -1.6, 3.2, 2.3, 3.2, aco, METAL)
	B(C, -1.1, 8.1, -1.1, 2.2, 0.5, 2.2, acoClaro, METAL) -- percussor

	-- ===== colher (lado de fora da mão, -X) =====
	local colher = hex("#7d7a52")
	B(K, -2.3, 8.6, -0.9, 3.1, 0.45, 1.8, colher, METAL) -- dobra por cima da espoleta
	B(K, -2.3, 5.8, -0.9, 0.45, 3.25, 1.8, colher, METAL) -- desce colada na espoleta
	B(K, -3.3, 4.6, -0.9, 1.45, 1.2, 1.8, colher, METAL) -- abre em degraus por cima do ombro
	B(K, -4.6, 3.6, -0.9, 1.75, 1.2, 1.8, colher, METAL)
	B(K, -4.6, -2.4, -0.9, 0.45, 6.6, 1.8, colher, METAL) -- encostada no corpo
	B(K, -2.4, 6.4, -1.1, 0.25, 1.4, 2.2, hex("#3a3d41"), METAL) -- dobradiça
	B(K, -4.65, -2.4, -0.6, 0.06, 0.8, 1.2, hex("#5a5838"), METAL) -- pontinha gasta

	-- ===== argola e pino (lado de dentro, +X) =====
	local argola = hex("#b9b29a")
	B(A, 1.5, 6.75, -0.25, 1.7, 0.45, 0.5, acoClaro, METAL) -- pino atravessando a espoleta
	B(A, 3.1, 8.1, -1.4, 0.35, 0.35, 2.8, argola, METAL)
	B(A, 3.1, 5.4, -1.4, 0.35, 0.35, 2.8, argola, METAL)
	B(A, 3.1, 5.4, -1.4, 0.35, 3.05, 0.35, argola, METAL)
	B(A, 3.1, 5.4, 1.05, 0.35, 3.05, 0.35, argola, METAL)
	return P
end

-- velocidade inicial para a granada sair de `origem` e cair em `alvo` (limitado a `alcance` studs na horizontal).
-- Arremesso em arco: quanto mais longe, mais alto e mais demorado. Devolve (velocidade, alvo usado, tempo de voo).
function GranadaModelo.arremesso(origem: Vector3, alvo: Vector3, gravidade: number, alcance: number): (Vector3, Vector3, number)
	local d = alvo - origem
	local h = Vector3.new(d.X, 0, d.Z)
	local dist = h.Magnitude
	if dist > alcance then
		d = h.Unit * alcance + Vector3.new(0, math.clamp(d.Y, -alcance, 10), 0)
		dist = alcance
	end
	d = Vector3.new(d.X, math.clamp(d.Y, -60, 25), d.Z)
	local t = 0.25 + dist / 70
	local v = d / t + Vector3.new(0, 0.5 * gravidade * t, 0)
	return v, origem + d, t
end

return GranadaModelo
