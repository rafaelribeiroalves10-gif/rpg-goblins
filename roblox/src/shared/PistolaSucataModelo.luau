--!strict
-- Pistola caseira de sucata ("sucateira"), feita no fim do mundo com o que sobrou: corpo de metalon soldado, cano de
-- cano galvanizado de água com uma luva rosqueada na boca e braçadeira, talas de madeira de caixote presas com fita
-- isolante, guarda-mato de vergalhão enferrujado, gatilho de chapa dobrada, porcas e cordões de solda aparentes,
-- carregador reaproveitado que sobra para fora do cabo (com puxador de fita prateada) e massa de mira de prego.
-- Pixels, frente = +Z (vira -Z no Roblox), mão em PEGA. Mesmo formato da PistolaModelo (dá para usar as mesmas
-- animações): partes corpo, ferrolho (o tubo de cima corre para trás ao atirar) e carregador (sai na recarga).
-- Medidas: ~19,8 px de comprimento x 14,6 px de altura; com SUCATA_ESCALA = 0,06 e grossura 1,6 na largura dá
-- ~1,19 x 0,88 x 0,27 studs (um pouco maior e mais bruta que a pistola de polímero, que tem 1,05 x 0,81 x 0,28).
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local PistolaSucataModelo = {}

PistolaSucataModelo.PEGA = Vector3.new(0, -4.4, -0.4) -- no alto do cabo, que fica dentro da mão: o ferrolho passa rente por cima (os dedos: PegadaModelo)
PistolaSucataModelo.CANO = Vector3.new(0, 5.35, 16.65) -- boca da luva do cano
PistolaSucataModelo.JANELA = Vector3.new(-1, 5.8, 4.5) -- janela de ejeção (lado direito de quem segura)
PistolaSucataModelo.CURSO_FERROLHO = 4 -- px que o tubo de cima recua
PistolaSucataModelo.CENTRO_CARREGADOR = Vector3.new(0, -3, -1.4)

local hex = Color3.fromHex
local METAL = Enum.Material.Metal
local MADEIRA = Enum.Material.Wood
local FITA = Enum.Material.Fabric
local FERRUGEM = Enum.Material.CorrodedMetal

function PistolaSucataModelo.montar(): Types.Partes
	local P: Types.Partes = { corpo = {}, ferrolho = {}, carregador = {} }
	-- cores escolhidas para casar com as texturas de arma: aço escuro (aço oxidado), cano galvanizado #8d9198
	-- (aço escovado), madeira clara (madeira de coronha), #1c1c1e/#8d8d88 em tecido (fitas), vergalhão em CorrodedMetal
	local aco, acoEsc, solda = hex("#34322f"), hex("#1f1e1c"), hex("#4a4640")
	local galv, porca, madeira, veio = hex("#8d9198"), hex("#6d727a"), hex("#7a5530"), hex("#5c3f22")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat or METAL })
	end
	local C, F, M = P.corpo, P.ferrolho, P.carregador

	-- ===== corpo: armação de metalon, cano, luva, guarda-mato e cabo =====
	B(C, -1.3, 1.5, -3, 2.6, 2.5, 14, aco) -- tubo de baixo (armação), de z -3 a 11
	B(C, -1.32, 1.45, 3.2, 2.64, 0.2, 0.3, solda); B(C, -1.32, 3.8, -2.9, 2.64, 0.2, 13.8, solda) -- cordões de solda
	B(C, -0.75, 4.6, 4, 1.5, 1.5, 11.4, galv) -- cano galvanizado (entra no tubo de cima, que cobre a parte de trás)
	B(C, -0.4, 4, 10.3, 0.8, 0.6, 0.6, solda) -- calço soldado entre a armação e o cano
	B(C, -0.85, 4.5, 12.4, 1.7, 1.7, 0.5, porca); B(C, -0.15, 6.2, 12.5, 0.3, 0.35, 0.3, acoEsc) -- braçadeira e parafuso
	B(C, -0.95, 4.4, 15.2, 1.9, 1.9, 1.4, acoEsc) -- luva rosqueada na boca (leva a fuligem do cano)
	B(C, -0.5, 4.85, 16.6, 1, 1, 0.05, hex("#050505")) -- boca
	B(C, -0.12, 6.3, 14.6, 0.24, 0.7, 0.24, hex("#9aa0a8")) -- massa de mira: prego soldado
	B(C, -1.4, 1.4, 8.2, 2.8, 2.7, 1, hex("#8d8d88"), FITA) -- fita prateada segurando a frente
	B(C, 1.3, 2.1, 5.2, 0.05, 1.3, 2.2, hex("#7a3e1f"), FERRUGEM) -- ferrugem do lado esquerdo
	for _, z in { -1.5, 6 } do -- porcas dos parafusos que prendem o cabo e o tubo, dos dois lados
		B(C, -1.45, 2.3, z, 0.15, 0.9, 0.9, porca); B(C, 1.3, 2.3, z, 0.15, 0.9, 0.9, porca)
	end
	-- guarda-mato de vergalhão dobrado (enferrujado) e gatilho de chapa
	B(C, -0.35, -1.6, 0.6, 0.7, 0.6, 4.4, hex("#6e3b22"), FERRUGEM)
	B(C, -0.35, -1.6, 4.4, 0.7, 3.1, 0.6, hex("#6e3b22"), FERRUGEM)
	B(C, -0.25, -0.9, 1.9, 0.5, 2.4, 0.6, acoEsc); B(C, -0.25, -0.9, 1.5, 0.5, 0.5, 0.5, acoEsc) -- gatilho (curvinha embaixo)
	-- cabo: alma de metalon com talas de madeira de caixote e voltas de fita isolante; um passo para trás embaixo
	B(C, -0.9, -1.5, -2.6, 1.8, 3, 3.2, aco); B(C, -0.9, -5, -3.3, 1.8, 3.5, 3.2, aco)
	for _, x in { -1.35, 0.9 } do
		B(C, x, -1.6, -2.8, 0.45, 3, 3.3, madeira, MADEIRA); B(C, x, -4.9, -3.4, 0.45, 3.3, 3.3, madeira, MADEIRA)
		B(C, x + (if x < 0 then -0.02 else 0.43), -3.6, -3.1, 0.04, 0.25, 2.2, veio, MADEIRA) -- veio da madeira
	end
	B(C, -1.42, -2.3, -3.5, 2.84, 0.9, 3.5, hex("#1c1c1e"), FITA); B(C, -1.42, -4.4, -3.5, 2.84, 0.8, 3.4, hex("#1c1c1e"), FITA)
	B(C, -0.15, -5.6, -3.7, 0.3, 0.7, 0.3, hex("#8a8a82")) -- argola de arame para o cordão

	-- ===== ferrolho: tubo de metalon de cima, com manopla de porca soldada =====
	B(F, -1.4, 4, -3.5, 2.8, 3.2, 12.5, aco) -- de z -3,5 a 9 (o cano galvanizado sai pela frente)
	for i = 0, 2 do B(F, -1.45, 4.4, -3.1 + i * 0.8, 2.9, 2.4, 0.3, acoEsc) end -- riscos de esmeril para puxar
	B(F, -1.45, 5, 3, 0.05, 1.6, 3, hex("#0d0d0e")) -- janela de ejeção cortada na esmerilhadeira
	B(F, -0.6, 5.1, 3.2, 0.5, 0.55, 2.4, hex("#b08a3a")) -- cápsula aparecendo pela janela
	B(F, -2.3, 5.2, -2.6, 0.9, 1, 1.4, solda); B(F, -2.35, 5.45, -2.35, 0.06, 0.5, 0.9, porca) -- manopla (porca soldada, lado direito)
	B(F, -0.15, 7.2, -3, 0.3, 0.12, 11.5, solda) -- cordão de solda em cima
	B(F, -0.9, 7.2, -3.2, 0.55, 0.6, 0.6, acoEsc); B(F, 0.35, 7.2, -3.2, 0.55, 0.6, 0.6, acoEsc) -- alça de mira (duas lasquinhas)
	B(F, 1.42, 5.6, 4.5, 0.04, 1, 2.5, hex("#7a3e1f"), FERRUGEM)
	B(F, -1.42, 4.3, 6.5, 0.03, 0.3, 2, porca) -- risco de uso

	-- ===== carregador reaproveitado: maior que o cabo, sobra para fora embaixo =====
	B(M, -0.7, -6.5, -2.5, 1.4, 7, 2.2, hex("#3a3a38"))
	for _, y in { -5.6, -6.2 } do B(M, -0.72, y, -2.52, 1.44, 0.18, 2.24, acoEsc) end -- frisos da chapa
	B(M, -0.5, 0.5, -2.3, 1, 0.4, 2, hex("#c9a23a")) -- munição no topo
	B(M, -1, -7.1, -3, 2, 0.6, 3, acoEsc) -- base
	B(M, -0.3, -7.9, -2.2, 0.6, 0.8, 1.2, hex("#8d8d88"), FITA) -- puxador de fita prateada
	return P
end

return PistolaSucataModelo
