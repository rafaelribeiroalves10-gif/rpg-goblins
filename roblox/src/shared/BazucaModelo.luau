--!strict
-- Bazuca de ombro em blocos (desenho próprio, sem marca), no estilo dos lança-foguetes de tubo: tubo de aço, manta de
-- madeira contra o calor, boca traseira aberta em cone, dois cabos, mira do lado do rosto e a ogiva para fora na
-- frente. Pixels, frente = +Z (vira -Z no Roblox), +X = esquerda de quem segura; o eixo do tubo é x = 0, y = 0.
-- Partes: corpo (fixo); foguete (ogiva e haste, sai no tiro e entra pela frente na recarga); cao (gira em X em CAO).
-- BazucaModelo.voando() = o foguete inteiro com as aletas abertas; posicao() = o caminho dele (servidor e clientes).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local BazucaModelo = {}

BazucaModelo.ESCALA = 0.1
BazucaModelo.PEGA = Vector3.new(0, -7.6, 2) -- cabo de trás (mão direita)
BazucaModelo.MAO_E = Vector3.new(0, -4.6, 8.4) -- cabo da frente
BazucaModelo.CANO = Vector3.new(0, 0, 17) -- boca da frente
BazucaModelo.TRAS = Vector3.new(0, 0, -23) -- boca de trás (sopro)
BazucaModelo.CAO = Vector3.new(0, -2.6, -0.6)
BazucaModelo.BASE_FOGUETE = Vector3.new(0, 0, 17.4) -- onde a mão segura na recarga
BazucaModelo.CURSO_FOGUETE = 8 -- px que ele entra no tubo

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood
local OLIVA, OLIVA_ESC, LATAO, VERMELHO, ESCURO = hex("#4d5a2c"), hex("#38421f"), hex("#c9a23a"), hex("#a1302a"), hex("#17181a")

local function fazer(L: { Caixa })
	return function(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
end
-- "cilindro" de blocos: duas caixas cruzadas
local function tubo(B: any, r: number, z: number, comp: number, c: Color3, mat: Enum.Material)
	B(-r, -r * 0.62, z, 2 * r, r * 1.24, comp, c, mat)
	B(-r * 0.62, -r, z, r * 1.24, 2 * r, comp, c, mat)
end
local function ogiva(B: any)
	tubo(B, 1.3, 9, 8, hex("#4a4c52"), METAL) -- haste, dentro do tubo
	tubo(B, 1.9, 17, 1.6, hex("#4a4c52"), METAL)
	tubo(B, 2.9, 18.6, 2, OLIVA_ESC, METAL)
	tubo(B, 3.5, 20.6, 4.4, OLIVA, METAL)
	tubo(B, 3.75, 21.6, 0.9, LATAO, METAL) -- faixa amarela
	tubo(B, 2.7, 25, 2.4, OLIVA, METAL)
	tubo(B, 1.7, 27.4, 2, OLIVA_ESC, METAL)
	B(-0.6, -0.6, 29.4, 1.2, 1.2, 1.4, VERMELHO, METAL) -- espoleta
end

function BazucaModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, foguete = {}, cao = {} }
	local aco, acoClaro, prata = hex("#2e2f33"), hex("#4a4c52"), hex("#858990")
	local madeira, madeiraEsc, tala = hex("#6e4a2c"), hex("#4f3420"), hex("#3a2418")
	local B = fazer(P.corpo)
	-- tubo, manta de madeira com braçadeiras, anel da boca
	tubo(B, 2.2, -16, 33, aco, METAL)
	tubo(B, 2.75, -11, 9.5, madeira, MADEIRA)
	for _, z in { -9.6, -7.4, -5.2 } do tubo(B, 2.82, z, 0.4, madeiraEsc, MADEIRA) end
	tubo(B, 2.95, -11.8, 0.9, prata, METAL); tubo(B, 2.95, -1.6, 0.9, prata, METAL)
	tubo(B, 2.6, 15.4, 1.7, acoClaro, METAL)
	B(-1.4, -1.4, 17.05, 2.8, 2.8, 0.05, hex("#050505"))
	-- boca traseira em cone
	tubo(B, 2.6, -18, 2.2, aco, METAL); tubo(B, 3.2, -20, 2.1, aco, METAL); tubo(B, 3.9, -22.6, 2.7, acoClaro, METAL)
	B(-2.4, -2.4, -22.7, 4.8, 4.8, 0.05, hex("#050505"))
	-- cabo de trás com gatilho e guarda-mato; cabo da frente
	B(-0.8, -3, -0.4, 1.6, 0.9, 5, aco, METAL)
	B(-0.8, -7.4, 0.9, 1.6, 4.6, 2.2, tala, MADEIRA)
	B(-0.3, -5.1, 3, 0.6, 0.3, 2.6, aco, METAL); B(-0.3, -5.1, 5.5, 0.6, 2.2, 0.3, aco, METAL)
	B(-0.2, -4.3, 3.9, 0.4, 1.3, 0.4, acoClaro, METAL)
	B(-0.8, -3, 7, 1.6, 0.9, 2.8, aco, METAL)
	B(-0.8, -7, 7.4, 1.6, 4.2, 2, tala, MADEIRA)
	-- mira: alça de lâmina em cima e ótica curta do lado do rosto (+X)
	B(-0.25, 2.2, 11.5, 0.5, 1.9, 0.5, acoClaro, METAL); B(-0.7, 2.2, 1.6, 1.4, 1.2, 0.5, acoClaro, METAL)
	B(2.1, 0.6, 4, 1.2, 0.8, 3, aco, METAL)
	B(2.4, 1.2, 3, 1.8, 1.8, 5.4, hex("#1f2023"), Enum.Material.Plastic)
	B(2.6, 1.4, 8.4, 1.4, 1.4, 0.06, hex("#5a8fb0"), Enum.Material.Glass); B(2.6, 1.4, 2.94, 1.4, 1.4, 0.06, hex("#3a5f78"), Enum.Material.Glass)
	-- tiras, pano, estêncil e ferrugem
	B(-2.35, -2.35, 12.6, 4.7, 4.7, 1.1, OLIVA, Enum.Material.Fabric)
	B(-2.4, -2.4, -14.6, 4.8, 4.8, 1.2, hex("#8d8d88"), Enum.Material.Fabric)
	B(-0.35, -4.4, -13.9, 0.7, 2.2, 0.8, hex("#5a3d26"), Enum.Material.Leather)
	B(-2.24, -0.6, 1.5, 0.05, 1.1, 5, LATAO, METAL)
	B(2.18, -1, -15, 0.05, 1.3, 2.4, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
	ogiva(fazer(P.foguete))
	local K = fazer(P.cao)
	K(-0.35, -3.6, -1.6, 0.7, 1.5, 0.8, prata, METAL); K(-0.4, -3.9, -2.4, 0.8, 0.5, 1.2, acoClaro, METAL)
	return P
end

-- foguete voando: centro de massa perto de z = 18, aletas abertas atrás e o bocal aceso
BazucaModelo.CENTRO_VOANDO = Vector3.new(0, 0, 18)
function BazucaModelo.voando(): { Caixa }
	local L: { Caixa } = {}
	local B = fazer(L)
	ogiva(B)
	local prata = hex("#858990")
	B(-3.6, -0.15, 9, 7.2, 0.3, 2.6, prata, METAL); B(-0.15, -3.6, 9, 0.3, 7.2, 2.6, prata, METAL)
	B(-0.9, -0.9, 8.6, 1.8, 1.8, 0.4, ESCURO, METAL)
	return L
end

-- onde o foguete está `t` segundos depois de sair: arranca, embala em 0,5 s e cai um tiquinho
function BazucaModelo.posicao(origem: Vector3, dir: Vector3, t: number, velocidade: number): Vector3
	local v0 = velocidade * 0.4
	local a = (velocidade - v0) / 0.5
	local s = if t < 0.5 then v0 * t + 0.5 * a * t * t else v0 * 0.5 + 0.125 * a + velocidade * (t - 0.5)
	return origem + dir * s - Vector3.new(0, 1.5 * t * t, 0)
end

return BazucaModelo
