--!strict
-- Os dedos fechados em volta das armas. A mão do personagem é um bloco; aqui saem o polegar, os dedos em volta do cabo e o
-- indicador no gatilho (mão direita), e a mão esquerda segurando a telha ou o cabo da frente.
-- Em STUDS, com a origem no ponto da pegada (ponta do braço direito) e a frente em +Z, no mesmo quadro da arma.
local Types = require(script.Parent.Types)
local Corpo = require(script.Parent.Corpo)
type Caixa = Types.Caixa
type V3 = Vector3
local PegadaModelo = {}

local GIRO = CFrame.Angles(0, math.pi, 0)
local PRETO, BRANCO = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

-- mão direita num cabo em pé. fino: meia largura do cabo; sobe: altura dos três dedos; gy, gz: onde o indicador entra no gatilho
type Cabo = { fino: number, sobe: number, gy: number, gz: number, k: number } -- k: aumenta tudo, dedos juntos
local CURTA: Cabo = { fino = 0.137, sobe = 0, gy = 0.11, gz = 0.22, k = 1.27 }
local CABOS: { [string]: Cabo } = {
	pistola = CURTA, pistola40 = CURTA, sucata = CURTA, revolver = { fino = 0.083, sobe = 0, gy = 0.11, gz = 0.21, k = 1.27 },
	escopeta = { fino = 0.146, sobe = 0.17, gy = 0.295, gz = 0.35, k = 1.15 }, dupla = { fino = 0.143, sobe = 0.17, gy = 0.29, gz = 0.28, k = 1.15 },
	sniper = { fino = 0.13, sobe = 0.17, gy = 0.29, gz = 0.25, k = 1.13 },
	fuzil = { fino = 0.129, sobe = 0.195, gy = 0.337, gz = 0.215, k = 1.18 }, ia2 = { fino = 0.129, sobe = 0.153, gy = 0.275, gz = 0.215, k = 1.18 },
	giratoria = { fino = 0.095, sobe = 0.22, gy = 0.37, gz = 0.25, k = 1 },
	bazuca = { fino = 0.08, sobe = 0.2, gy = 0.34, gz = 0.2, k = 1.12 }, teleguiada = { fino = 0.085, sobe = 0.2, gy = 0.34, gz = 0.24, k = 1 },
}
-- cabo que continua o braço (faca, machado, chave inglesa): meia largura, meia altura e a largura de cada dedo
local VARAS: { [string]: V3 } = {
	faca = Vector3.new(0.104, 0.081, 0.128), machado = Vector3.new(0.119, 0.096, 0.15), chave = Vector3.new(0.085, 0.109, 0.137),
}
-- mão esquerda por baixo da telha: meia largura dela, altura do fundo e até onde os dedos vão para a frente
local TELHAS: { [string]: V3 } = {
	escopeta = Vector3.new(0.2, 0.498, 1.42), dupla = Vector3.new(0.248, 0.541, 1.42), sniper = Vector3.new(0.195, 0.476, 1.42),
	fuzil = Vector3.new(0.211, 0.588, 1.42), ia2 = Vector3.new(0.227, 0.51, 1.42),
}
-- mão esquerda num cabo em pé na frente: meia largura, altura do dedo de cima e meio do cabo para a frente
local FRENTES: { [string]: V3 } = {
	giratoria = Vector3.new(0.082, 0.28, 1.05), bazuca = Vector3.new(0.092, 0.29, 0.59), teleguiada = Vector3.new(0.082, 0.26, 0.64),
}

type Por = (x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3) -> ()
local function lista(k: number?): ({ Caixa }, Por)
	local L: { Caixa } = {}
	local e = k or 1
	return L, function(x, y, z, sx, sy, sz, c)
		table.insert(L, { o = Vector3.new(x, y, z) * e, s = Vector3.new(sx, sy, sz) * e, c = c })
	end
end
-- quatro dedos fechados num cabo que corre em +Z, a partir de z0, com o polegar por cima
local function emVara(B: Por, v: V3, z0: number, pele: Color3, sombra: Color3)
	local x, y, w = v.X + 0.09, v.Y + 0.09, v.Z
	for i = 0, 3 do
		local menos = if i == 3 then 0.02 else 0 -- o mindinho é mais fino
		B(-x + menos, -y + menos, z0 + i * w, (x - menos) * 2, (y - menos) * 2, w - 0.015, pele)
		B(-x + 0.025, -y + 0.025, z0 + (i + 1) * w - 0.015, (x - 0.025) * 2, (y - 0.025) * 2, 0.015, sombra)
	end
	B(-0.07, y - 0.01, z0 - 0.02, 0.14, 0.09, w * 2.7, pele)
	B(-0.045, y + 0.075, z0 + w * 1.9, 0.09, 0.012, 0.09, pele:Lerp(BRANCO, 0.25)) -- unha
end

function PegadaModelo.dedos(tipo: string, pele: Color3): { Caixa }
	local L, B = lista(if CABOS[tipo] then CABOS[tipo].k elseif tipo == "granada" then 1.18 else 1)
	local sombra = pele:Lerp(PRETO, 0.22)
	if VARAS[tipo] then
		emVara(B, VARAS[tipo], 0, pele, sombra)
		return L
	end
	if tipo == "granada" then -- os dedos abraçam por um lado e o polegar segura a colher do outro
		for i = 0, 2 do
			local y = -0.27 + i * 0.165
			B(0.3, y, -0.1, 0.12, 0.145, 0.62, pele); B(0.02, y, 0.44, 0.3, 0.145, 0.1, pele)
			B(0.31, y + 0.145, -0.1, 0.1, 0.02, 0.6, sombra)
		end
		B(-0.44, 0.02, -0.1, 0.12, 0.16, 0.46, pele)
		B(-0.45, 0.05, 0.24, 0.012, 0.1, 0.09, pele:Lerp(BRANCO, 0.25))
		return L
	end
	local a = CABOS[tipo]
	if not a then return L end
	local fino = a.fino
	local l = fino + 0.13
	for i = 0, 2 do -- médio, anelar e mindinho dando a volta (cada um um pouco mais curto)
		local y, frente = a.sobe - 0.06 - i * 0.16, 0.27 - i * 0.025
		B(-l, y, -0.12, l * 2 - 0.02, 0.145, frente + 0.12, pele)
		B(-l + 0.02, y - 0.015, -0.12, l * 2 - 0.06, 0.015, frente + 0.08, sombra) -- vão entre os dedos
		B(l - 0.02, y + 0.02, 0, 0.03, 0.1, frente - 0.12, sombra) -- a ponta do dedo encostando na palma
	end
	-- indicador: estica pelo lado direito e entra no guarda-mato
	B(-fino - 0.12, a.gy, -0.1, 0.12, 0.13, a.gz + 0.16, pele)
	B(-fino - 0.12, a.gy, a.gz, fino + 0.14, 0.12, 0.1, pele)
	-- polegar: deitado do lado esquerdo, embaixo do ferrolho
	B(fino, a.gy + 0.06, -0.2, 0.13, 0.15, 0.5, pele)
	B(fino + 0.125, a.gy + 0.09, 0.17, 0.012, 0.09, 0.1, pele:Lerp(BRANCO, 0.25)) -- unha
	return L
end

-- dedos da mão esquerda, no mesmo quadro da arma; `longe`: a distância entre as mãos no machado
function PegadaModelo.dedosEsquerda(tipo: string, pele: Color3, longe: number): { Caixa }
	local L, B = lista()
	local sombra = pele:Lerp(PRETO, 0.22)
	local t, f = TELHAS[tipo], FRENTES[tipo]
	if tipo == "machado" then
		emVara(B, VARAS.machado, longe + 0.27, pele, sombra)
	elseif t then
		local w, y = t.X, t.Y
		for i = 0, 3 do -- por baixo e subindo pelo lado direito da arma
			local z, alto = t.Z - (i + 1) * 0.15, if i == 0 or i == 3 then 0.2 else 0.24
			B(-w - 0.11, y - 0.12, z, w + 0.45, 0.115, 0.135, pele)
			B(-w - 0.11, y - 0.005, z, 0.105, alto, 0.135, pele)
			B(-w - 0.095, y - 0.1, z + 0.135, 0.09, alto + 0.07, 0.015, sombra)
		end
		B(w + 0.005, y - 0.1, t.Z - 0.52, 0.12, 0.3, 0.17, pele) -- polegar do lado esquerdo, apontando para a frente
		B(w + 0.005, y + 0.07, t.Z - 0.4, 0.12, 0.13, 0.3, pele)
		B(w + 0.12, y + 0.095, t.Z - 0.21, 0.012, 0.08, 0.09, pele:Lerp(BRANCO, 0.25))
	elseif f then
		local l = f.X + 0.12
		for i = 0, 3 do
			local y, menos = f.Y - i * 0.155, if i == 3 then 0.03 else 0
			B(-l, y, f.Z - 0.2, l * 2, 0.14, 0.42 - menos, pele)
			B(-l + 0.02, y - 0.015, f.Z - 0.2, l * 2 - 0.04, 0.015, 0.38 - menos, sombra)
		end
		B(l - 0.02, f.Y - 0.46, f.Z - 0.2, 0.24, 0.6, 0.2, pele) -- a palma, até a mão
		B(-l + 0.03, f.Y + 0.145, f.Z - 0.22, 0.13, 0.13, 0.36, pele) -- polegar por cima
	end
	return L
end

-- da mão esquerda (a parte) para o quadro da arma, na pose de segurar: os dedos ficam presos nela e vão junto na recarga
function PegadaModelo.naMaoEsquerda(pose: any, grip: CFrame): CFrame
	local _, _, d = Corpo.dobrarBraco(pose.bracoDireito, 1)
	local _, _, e = Corpo.dobrarBraco(pose.bracoEsquerdo, -1)
	return e:Inverse() * d * CFrame.new(0, -0.15, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * grip:Inverse() * GIRO
end

return PegadaModelo
