--!strict
-- Onde cada arma fica no corpo quando não está na mão (nenhuma arma vai no inventário), os coldres/bainha/bandoleiras
-- em blocos e para onde a mão vai buscar no saque.
--   Glock: coldre de perna (direita). Pistola .40: coldre de peito, deitada. Revólver: coldre de peito (esquerda),
--   em pé, cabo para o meio. Faca: bainha atravessada atrás do cinto, cabo para a direita. Granadas: penduradas no
--   quadril esquerdo. Fuzil, escopeta e machado: nas costas (fuzil e escopeta em X, machado em pé) ou, com mochila,
--   fuzil e escopeta em pé nas laterais da mochila e o machado preso atravessado por fora dela.
-- Espaços:
--   * vagas (VAGA): espaço LOCAL do Torso em studs (+X = direita do personagem, +Y = cima, -Z = frente). O ponto
--     `ancora` (pixels do modelo da arma) vai em `pos`, a frente do modelo (+Z: cano/lâmina/cabeça) aponta para `frente`
--     e o topo do modelo (+Y) para `cima`.
--   * blocos de coldre etc.: pixels do TRONCO (x -4..4, y 0..12, z -2..2, frente = +Z, +X do pixel = esquerda).
--   * SAQUE: ponto (espaço da HumanoidRootPart) aonde a mão direita vai pegar a arma.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local PorteModelo = {}

export type Vaga = { pos: Vector3, frente: Vector3, cima: Vector3, ancora: Vector3 }

local hex = Color3.fromHex
local V = Vector3.new

-- profundidade das costas (z local) e da frente: sem/com colete
local function costas(colete: boolean): number return if colete then 1.02 else 0.5 end
local function frente(colete: boolean): number return if colete then -0.8 else -0.5 end
-- lado de fora da mochila e o meio dela (z local), com e sem colete
local function mochilaFora(colete: boolean): number return if colete then 2.2 else 1.66 end
local function mochilaMeio(colete: boolean): number return if colete then 1.57 else 1.03 end

-- vaga de cada arma. `comMochila`/`comColete` mudam onde as armas grandes vão
function PorteModelo.vaga(tipo: string, comMochila: boolean, comColete: boolean): Vaga?
	local zc, zf = costas(comColete), frente(comColete)
	if tipo == "pistola" then
		return { pos = V(1.17, -1.25, 0), frente = V(0, -1, 0), cima = V(0, 0, -1), ancora = V(0, 5.6, 0) }
	elseif tipo == "pistola40" then
		return { pos = V(0.64, 0.3, zf - 0.12), frente = V(-1, 0, 0), cima = V(0, 1, 0), ancora = V(0, 5.6, 0) }
	elseif tipo == "revolver" then
		return { pos = V(-0.72, 0.55, zf - 0.16), frente = V(0, -1, 0), cima = V(-1, 0, 0), ancora = V(0, 5, 0) }
	elseif tipo == "faca" then
		return { pos = V(0.35, -0.98, 0.6), frente = V(-1, 0, 0), cima = V(0, 1, 0), ancora = V(0, 0, 0) }
	elseif tipo == "fuzil" then
		if comMochila then
			return { pos = V(-1.38, 0.2, mochilaMeio(comColete)), frente = V(0, 1, 0), cima = V(0, 0, 1), ancora = V(0, 0, 6) }
		end
		return { pos = V(0, 0.1, zc + 0.3), frente = V(0.42, 0.9, 0).Unit, cima = V(-0.9, 0.42, 0).Unit, ancora = V(0, 0, 6) }
	elseif tipo == "escopeta" then
		if comMochila then
			return { pos = V(1.4, 0.1, mochilaMeio(comColete)), frente = V(0, 1, 0), cima = V(0, 0, 1), ancora = V(0, 0, 5) }
		end
		return { pos = V(0, 0, zc + 0.66), frente = V(-0.42, 0.9, 0).Unit, cima = V(0.9, 0.42, 0).Unit, ancora = V(0, 0, 5) }
	elseif tipo == "machado" then
		if comMochila then
			return { pos = V(0, 0, mochilaFora(comColete) + 0.1), frente = V(0.35, 1, 0).Unit, cima = V(-1, 0.35, 0).Unit, ancora = V(0, 0, 17) }
		end
		return { pos = V(-0.6, -0.4, zc + 0.1), frente = V(0, 1, 0), cima = V(1, 0, 0), ancora = V(0, 0, 17) }
	end
	return nil
end

-- granadas penduradas no quadril esquerdo (uma vaga por granada, até 3 à mostra)
function PorteModelo.vagaGranada(i: number): Vaga
	return { pos = V(-1.28, -1.15, -0.3 + (i - 1) * 0.3), frente = V(0, 0, -1), cima = V(0, 1, 0), ancora = V(0, 1.5, 0) }
end

-- CFrame da arma guardada no espaço do Torso (antes da escala do modelo)
function PorteModelo.quadro(v: Vaga, esc: Vector3): CFrame
	local x = v.cima:Cross(v.frente)
	return CFrame.fromMatrix(v.pos, x, v.cima) * CFrame.new(-v.ancora * esc)
end

-- para onde a mão direita vai no saque (espaço da HumanoidRootPart ≈ espaço do Torso)
function PorteModelo.saque(tipo: string, comMochila: boolean, comColete: boolean): Vector3
	local zc, zf = costas(comColete), frente(comColete)
	if tipo == "pistola" then return V(1.15, -1.05, 0.25)
	elseif tipo == "pistola40" then return V(0.78, -0.05, zf - 0.15)
	elseif tipo == "revolver" then return V(-0.2, 0.8, zf - 0.2)
	elseif tipo == "faca" then return V(0.85, -0.95, zc + 0.15)
	elseif tipo == "granada" then return V(-1.25, -1.1, 0)
	elseif tipo == "fuzil" then return if comMochila then V(-0.6, 1.3, mochilaMeio(comColete)) else V(0.75, 1.1, zc + 0.2)
	elseif tipo == "escopeta" then return if comMochila then V(1.2, 1.1, mochilaMeio(comColete)) else V(0.8, -0.6, zc + 0.3)
	elseif tipo == "machado" then return V(-0.45, 1.15, zc + 0.3)
	end
	return V(1.5, -1, 0)
end

-- coldres, bainha, alças das granadas e bandoleiras (pixels do tronco)
function PorteModelo.montar(comMochila: boolean, comColete: boolean): Types.Partes
	local P: Types.Partes = { porte = {} }
	local L = P.porte
	local couro, couroEsc, preto, fita, metal = hex("#5a3d26"), hex("#3e2a1a"), hex("#1e1f1c"), hex("#3e4229"), hex("#7d7f78")
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = V(x, y, z), s = V(sx, sy, sz), c = c, mat = mat or Enum.Material.Fabric })
	end
	local dz = if comColete then 1.1 else 0 -- quanto a frente avança com colete (pixels)

	-- cinto de couro simples (os coldres penduram nele; o cinto de guarnição cobre ele)
	B(-4.2, 0.2, -2.2, 8.4, 0.8, 4.4, couro, Enum.Material.Leather)
	B(-0.6, 0.25, 2.18, 1.2, 0.7, 0.1, metal, Enum.Material.Metal)

	-- Glock: coldre de perna, direita (= -X do pixel)
	B(-5.0, -1.5, -0.3, 0.6, 1.6, 0.6, fita)
	B(-5.26, -6.9, -0.84, 1.16, 5.4, 1.68, preto, Enum.Material.Plastic)
	B(-5.3, -2.2, -0.88, 1.24, 0.7, 1.76, hex("#2b2d29"), Enum.Material.Plastic)
	B(-5.32, -1.75, 0.6, 1.28, 0.5, 1.1, preto)
	B(-5.3, -5.6, -1.1, 0.2, 0.9, 2.2, fita)

	-- Pistola .40: coldre de peito deitado (o cano aponta para a esquerda do personagem)
	B(-2.64, 7.0, 2.0 + dz, 3.76, 1.85, 1.0, couro, Enum.Material.Leather)
	B(-2.7, 8.5, 1.98 + dz, 0.5, 0.6, 1.1, couroEsc, Enum.Material.Leather) -- tira de retenção
	if not comColete then
		B(-4.3, 8.15, -2.3, 8.6, 0.5, 4.6, couroEsc, Enum.Material.Leather) -- tira em volta do peito
	end

	-- Revólver: coldre de peito em pé, esquerda (= +X do pixel)
	B(2.2, 2.1, 2.0 + dz, 1.36, 6.6, 1.28, couro, Enum.Material.Leather)
	B(2.15, 8.0, 1.98 + dz, 1.46, 0.6, 1.36, couroEsc, Enum.Material.Leather)
	B(2.45, 8.6, 2.0 + dz, 0.9, 2.6, 0.3, couroEsc, Enum.Material.Leather) -- alça subindo

	-- Faca: bainha atravessada atrás do cinto, cabo para a direita (= -X do pixel)
	B(-1.48, -0.6, -2.9, 3.36, 1.45, 0.9, preto, Enum.Material.Leather)
	B(1.8, -0.4, -2.95, 0.3, 1.05, 1.0, metal, Enum.Material.Metal) -- ponteira

	-- Granadas: tira com argolas no quadril esquerdo
	B(4.2, -0.6, -1.6, 0.4, 1.4, 3.2, fita)
	for i = 0, 2 do B(4.55, -1.2, -1.35 + i * 1.2, 0.25, 0.6, 0.5, metal, Enum.Material.Metal) end

	if comMochila then
		-- fuzil e escopeta presos nas laterais da mochila (duas tiras de cada lado); machado por fora dela
		local zb = if comColete then -4.15 else -2
		for _, y in { 3.5, 9 } do
			B(4.55, y, zb - 4.0, 1.4, 0.6, 3.2, fita); B(-5.95, y, zb - 4.0, 1.4, 0.6, 3.2, fita)
		end
		B(-1.2, 4.5, zb - 4.95, 0.6, 3, 0.25, fita)
	else
		-- bandoleiras das armas grandes: uma cruzando o peito (sem colete) e a alça que passa no ombro
		if not comColete then
			for i = 0, 5 do B(2.6 - i * 1.25, 10.6 - i * 1.7, 2.0, 1.4, 1.9, 0.25, fita) end
		end
		B(1.6, 12.4, -2.4, 1, 0.4, 4.8, fita) -- por cima do ombro esquerdo
		B(-2.6, 12.4, -2.4, 1, 0.4, 4.8, fita) -- e do direito
	end
	return P
end

return PorteModelo
