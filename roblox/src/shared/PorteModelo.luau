--!strict
-- Onde cada arma pode ficar presa no corpo. Uma arma só fica guardada se o personagem tiver onde prender (ANCORAS):
--   faca: sempre, na bainha da perna esquerda (item inicial);
--   Glock: no cinto com suspensório (coldre de perna, direita);
--   pistola .40 e revólver: no colete ou no suspensório (coldres de peito);
--   granadas: no cinto ou no colete (penduradas no quadril);
--   fuzil e escopeta: na mochila (laterais) ou no colete (em X nas costas, bandoleira presa no colete);
--   machado: na mochila (atravessado por fora) ou no suspensório (em pé nas costas);
--   bazuca: só na mochila, em pé à direita; teleguiada: só na mochila, atravessada por fora;
--   sniper: em pé, à esquerda da mochila (por fora do fuzil) ou nas costas do colete;
--   escopeta de cano duplo: deitada na lombar, por baixo da mochila ou do colete;
--   metralhadora giratória: só na mochila (atravessada por fora, canos para cima à esquerda).
-- Sem onde prender, a arma fica presa na mão direita (sistema Porte).
-- Espaços:
--   * vagas (Vaga): espaço LOCAL do Torso em studs (+X = direita do personagem, +Y = cima, -Z = frente). O ponto
--     `ancora` (pixels do modelo da arma) vai em `pos`, a frente do modelo (+Z: cano/lâmina/cabeça) aponta para `frente`
--     e o topo do modelo (+Y) para `cima`.
--   * blocos de coldre etc.: pixels do TRONCO (x -4..4, y 0..12, z -2..2, frente = +Z, +X do pixel = esquerda).
--   * saque: ponto (espaço da HumanoidRootPart) aonde a mão direita vai pegar a arma.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local PorteModelo = {}

export type Vaga = { pos: Vector3, frente: Vector3, cima: Vector3, ancora: Vector3 }
export type Equip = { mochila: boolean, colete: boolean, cinto: boolean }

local hex = Color3.fromHex
local V = Vector3.new

-- onde cada arma pode prender, em ordem de preferência
PorteModelo.ANCORAS = {
	faca = { "sempre" },
	pistola = { "cinto" },
	pistola40 = { "colete", "cinto" },
	sucata = { "colete", "cinto" }, -- usa a vaga da .40 (coldre de peito)
	revolver = { "colete", "cinto" },
	granada = { "cinto", "colete" },
	fuzil = { "mochila", "colete" },
	ia2 = { "mochila", "colete" },
	escopeta = { "mochila", "colete" },
	dupla = { "mochila", "colete" },
	sniper = { "mochila", "colete" },
	machado = { "mochila", "cinto" },
	bazuca = { "mochila" },
	teleguiada = { "mochila" },
	giratoria = { "mochila" }, -- pesada demais para o colete: só atravessada na mochila
} :: { [string]: { string } }

PorteModelo.NOME_ANCORA = { cinto = "cinto com suspensório", colete = "colete", mochila = "mochila" } :: { [string]: string }

-- o que o personagem tem para prender coisas
function PorteModelo.equip(char: Model): Equip
	return {
		mochila = char:GetAttribute("Mochila") == true,
		colete = (char:GetAttribute("Colete") :: number? or 0) > 0,
		cinto = char:GetAttribute("Cinto") == true,
	}
end

-- onde a arma fica presa com esse equipamento (nil = em lugar nenhum: vai presa na mão)
function PorteModelo.ancora(tipo: string, e: Equip): string?
	local lista: { string } = PorteModelo.ANCORAS[tipo] or {}
	for _, a in lista do
		if a == "sempre" or (e :: any)[a] then return a end
	end
	return nil
end

-- armas grandes: no máximo Config.ARMAS_COSTAS delas guardadas ao mesmo tempo (o machado não conta)
PorteModelo.GRANDES = { fuzil = true, ia2 = true, escopeta = true, dupla = true, sniper = true, bazuca = true, teleguiada = true, giratoria = true } :: { [string]: boolean }

-- o ponto do corpo que a arma ocupa: duas armas com o mesmo lugar não cabem juntas
function PorteModelo.lugar(tipo: string, ancora: string): string
	if ancora == "mochila" and (tipo == "ia2" or tipo == "teleguiada" or tipo == "giratoria") then return "fora da mochila" end
	if tipo == "pistola40" or tipo == "sucata" then return "coldre de peito" end
	return tipo
end

-- texto "cinto ou colete" para os avisos
function PorteModelo.precisa(tipo: string): string
	local nomes = {}
	local lista: { string } = PorteModelo.ANCORAS[tipo] or {}
	for _, a in lista do table.insert(nomes, PorteModelo.NOME_ANCORA[a] or a) end
	return table.concat(nomes, " ou ")
end

local function costas(colete: boolean): number return if colete then 1.02 else 0.5 end
local function frente(colete: boolean): number return if colete then -0.8 else -0.5 end
local function mochilaFora(colete: boolean): number return if colete then 2.2 else 1.66 end
local function mochilaMeio(colete: boolean): number return if colete then 1.57 else 1.03 end

-- vaga da arma presa em `ancora`
function PorteModelo.vaga(tipo: string, ancora: string, comColete: boolean): Vaga?
	if tipo == "sucata" then tipo = "pistola40" end -- caseira: mesma vaga da .40
	local zc, zf = costas(comColete), frente(comColete)
	if tipo == "faca" then
		return { pos = V(-1.15, -1.6, 0.03), frente = V(0, -1, 0), cima = V(0, 0, -1), ancora = V(0, 0, 0) }
	elseif tipo == "pistola" then
		return { pos = V(1.2, -1.25, 0), frente = V(0, -1, 0), cima = V(0, 0, -1), ancora = V(0, 5.6, 0) }
	elseif tipo == "pistola40" then
		return { pos = V(0.64, 0.3, zf - 0.19), frente = V(-1, 0, 0), cima = V(0, 1, 0), ancora = V(0, 5.6, 0) }
	elseif tipo == "revolver" then
		return { pos = V(-0.72, 0.55, zf - 0.21), frente = V(0, -1, 0), cima = V(-1, 0, 0), ancora = V(0, 5, 0) }
	elseif tipo == "fuzil" then
		if ancora == "mochila" then
			return { pos = V(-1.38, 0.2, mochilaMeio(comColete)), frente = V(0, 1, 0), cima = V(0, 0, 1), ancora = V(0, 0, 6) }
		end
		return { pos = V(0, 0.1, zc + 0.3), frente = V(0.42, 0.9, 0).Unit, cima = V(-0.9, 0.42, 0).Unit, ancora = V(0, 0, 6) }
	elseif tipo == "ia2" then
		-- mochila: atravessado por fora, cruzando o machado; colete: em pé no meio das costas, por cima do X
		if ancora == "mochila" then
			return { pos = V(0, 0.05, mochilaFora(comColete) + 0.32), frente = V(-0.4, 1, 0).Unit, cima = V(1, 0.4, 0).Unit, ancora = V(0, 0, 6) }
		end
		return { pos = V(0, 0.15, zc + 1.0), frente = V(0, 1, 0), cima = V(-1, 0, 0), ancora = V(0, 0, 6) }
	elseif tipo == "escopeta" then
		if ancora == "mochila" then
			return { pos = V(1.4, 0.1, mochilaMeio(comColete)), frente = V(0, 1, 0), cima = V(0, 0, 1), ancora = V(0, 0, 5) }
		end
		return { pos = V(0, 0, zc + 0.66), frente = V(-0.42, 0.9, 0).Unit, cima = V(0.9, 0.42, 0).Unit, ancora = V(0, 0, 5) }
	elseif tipo == "teleguiada" then
		return { pos = V(0, 0.45, mochilaFora(comColete) + 0.35), frente = V(0.55, 1, 0).Unit, cima = V(1, -0.55, 0).Unit, ancora = V(0, 0, 2) }
	elseif tipo == "bazuca" then
		return { pos = V(1.75, 0.35, mochilaMeio(comColete) + 0.1), frente = V(0, 1, 0), cima = V(0, 0, 1), ancora = V(0, 0, 2) }
	elseif tipo == "sniper" then
		return { pos = if ancora == "mochila" then V(-1.65, 0.3, mochilaMeio(comColete) + 0.1) else V(-0.55, 0.3, zc + 0.35), frente = V(0, 1, 0), cima = V(0, 0, 1), ancora = V(0, 0, 9) }
	elseif tipo == "dupla" then
		return { pos = V(0, -1.2, if comColete then 1.05 else 0.8), frente = V(-1, 0, 0), cima = V(0, 1, 0), ancora = V(0, 0, 4) }
	elseif tipo == "giratoria" then
		return { pos = V(0, 0.6, mochilaFora(comColete) + 0.35), frente = V(-0.55, 1, 0).Unit, cima = V(1, 0.55, 0).Unit, ancora = V(0, 0, 10) }
	elseif tipo == "machado" then
		if ancora == "mochila" then
			return { pos = V(0, 0, mochilaFora(comColete) + 0.1), frente = V(0.35, 1, 0).Unit, cima = V(-1, 0.35, 0).Unit, ancora = V(0, 0, 17) }
		end
		return { pos = V(-0.6, -0.4, zc + 0.1), frente = V(0, 1, 0), cima = V(1, 0, 0), ancora = V(0, 0, 17) }
	end
	return nil
end

-- granadas penduradas no quadril esquerdo, acima da bainha (uma vaga por granada, até 3 à mostra)
function PorteModelo.vagaGranada(i: number): Vaga
	return { pos = V(-1.28, -1.15, -0.3 + (i - 1) * 0.3), frente = V(0, 0, -1), cima = V(0, 1, 0), ancora = V(0, 1.5, 0) }
end

-- CFrame da arma guardada no espaço do Torso (antes da escala do modelo)
function PorteModelo.quadro(v: Vaga, esc: Vector3): CFrame
	local x = v.cima:Cross(v.frente)
	return CFrame.fromMatrix(v.pos, x, v.cima) * CFrame.new(-v.ancora * esc)
end

-- de onde a mão tira o kit e os remédios (mesmo espaço do saque)
function PorteModelo.ondeCura(e: Equip, lado: number): Vector3 -- lado: 1 = mão direita, -1 = esquerda
	if e.colete then return V(0.35 * lado, -0.2, frente(true) - 0.2) -- bolso da frente do colete
	elseif e.cinto then return V(0.6 * lado, -1, frente(false) - 0.2)
	elseif e.mochila then return V(0.7 * lado, 1.2, mochilaMeio(false) * 0.7) end
	return V(1.05 * lado, -1.15, -0.1) -- bolso da calça
end

-- para onde a mão direita vai no saque (espaço da HumanoidRootPart ≈ espaço do Torso)
function PorteModelo.saque(tipo: string, ancora: string, comColete: boolean): Vector3
	if tipo == "sucata" then tipo = "pistola40" end
	local zc, zf = costas(comColete), frente(comColete)
	if tipo == "faca" then return V(-0.6, -0.9, -0.3)
	elseif tipo == "pistola" then return V(1.15, -1.05, 0.25)
	elseif tipo == "pistola40" then return V(0.78, -0.05, zf - 0.15)
	elseif tipo == "revolver" then return V(-0.2, 0.8, zf - 0.2)
	elseif tipo == "granada" then return V(-1.25, -1.1, 0)
	elseif tipo == "fuzil" then return if ancora == "mochila" then V(-0.6, 1.3, mochilaMeio(comColete)) else V(0.75, 1.1, zc + 0.2)
	elseif tipo == "ia2" then return if ancora == "mochila" then V(0.4, 1.25, mochilaFora(comColete) + 0.3) else V(0.3, 1.3, zc + 0.9)
	elseif tipo == "escopeta" then return if ancora == "mochila" then V(1.2, 1.1, mochilaMeio(comColete)) else V(0.8, -0.6, zc + 0.3)
	elseif tipo == "teleguiada" then return V(0.3, 1.2, mochilaFora(comColete))
	elseif tipo == "bazuca" then return V(1.3, 1, mochilaMeio(comColete))
	elseif tipo == "sniper" then return if ancora == "mochila" then V(-0.6, 1.3, mochilaMeio(comColete)) else V(0.2, 1.2, zc + 0.2)
	elseif tipo == "dupla" then return V(1.05, -0.85, 0.7)
	elseif tipo == "giratoria" then return V(1.1, -0.3, mochilaFora(comColete) * 0.5) -- o cabo fica embaixo, à direita
	elseif tipo == "machado" then return V(-0.45, 1.15, zc + 0.3)
	end
	return V(1.5, -1, 0)
end

-- coldres, bainha, alças e bandoleiras das armas presas (pixels do tronco).
-- `presas`: tipo -> onde está presa (só as que o personagem tem e estão no corpo)
function PorteModelo.montar(presas: { [string]: string }, comColete: boolean): Types.Partes
	local P: Types.Partes = { porte = {} }
	local L = P.porte
	local couro, couroEsc, preto, fita, metal = hex("#5a3d26"), hex("#3e2a1a"), hex("#1e1f1c"), hex("#3e4229"), hex("#7d7f78")
	local function B(x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = V(x, y, z), s = V(sx, sy, sz), c = c, mat = mat or Enum.Material.Fabric })
	end
	local dz = if comColete then 1.1 else 0 -- quanto a frente avança com colete (pixels)

	-- faca: bainha de couro na coxa esquerda (= +X do pixel), presa com duas tiras na perna (sempre)
	B(4.05, -10.2, -0.85, 1.12, 6.6, 1.5, couro, Enum.Material.Leather)
	B(4.02, -4.2, -0.89, 1.18, 0.6, 1.58, couroEsc, Enum.Material.Leather) -- boca
	B(4.15, -10.4, -0.4, 0.9, 0.3, 0.6, metal, Enum.Material.Metal) -- ponteira
	for _, y in { -4.6, -7.4 } do B(0.1, y, -2.1, 4.1, 0.5, 4.2, couroEsc, Enum.Material.Leather) end -- tiras em volta da coxa

	-- Glock: coldre de perna, direita (= -X do pixel), pendurado no cinto
	if presas.pistola then
		B(-5.0, -1.5, -0.3, 0.6, 1.6, 0.6, fita)
		B(-5.6, -8.4, -1.08, 1.6, 6.9, 2.16, preto, Enum.Material.Plastic)
		B(-5.65, -2.2, -1.12, 1.68, 0.7, 2.24, hex("#2b2d29"), Enum.Material.Plastic)
		B(-5.66, -1.75, 0.85, 1.7, 0.5, 1.1, preto)
		B(-5.66, -6.2, -1.2, 0.2, 0.9, 2.4, fita)
	end
	-- coldres de peito: no colete ou nas alças do suspensório
	if presas.pistola40 then
		B(-2.64, 6.7, 2.0 + dz, 4.66, 2.4, 1.56, couro, Enum.Material.Leather)
		B(-2.7, 8.6, 1.98 + dz, 0.5, 0.7, 1.66, couroEsc, Enum.Material.Leather)
	end
	if presas.revolver then
		B(2.05, 0.6, 2.0 + dz, 1.76, 8.1, 1.7, couro, Enum.Material.Leather)
		B(2.0, 8.1, 1.98 + dz, 1.86, 0.6, 1.78, couroEsc, Enum.Material.Leather)
		B(2.45, 8.6, 2.0 + dz, 0.9, 2.6, 0.3, couroEsc, Enum.Material.Leather)
	end
	-- granadas: tira com argolas no quadril esquerdo
	if presas.granada then
		B(4.2, -0.6, -1.6, 0.4, 1.4, 3.2, fita)
		for i = 0, 2 do B(4.55, -1.2, -1.35 + i * 1.2, 0.25, 0.6, 0.5, metal, Enum.Material.Metal) end
	end
	-- armas grandes
	local naMochila = presas.fuzil == "mochila" or presas.escopeta == "mochila" or presas.machado == "mochila" or presas.ia2 == "mochila" or presas.giratoria == "mochila" or presas.sniper == "mochila" or presas.bazuca == "mochila" or presas.teleguiada == "mochila"
	if naMochila then
		local zb = if comColete then -4.15 else -2
		for _, y in { 3.5, 9 } do
			if presas.bazuca == "mochila" then B(-7, y - 0.8, zb - 4.0, 2.6, 0.6, 3.2, fita) end
			if presas.sniper == "mochila" then B(4.6, y + 0.8, zb - 4.0, 2.4, 0.6, 3.2, fita) end
			if presas.fuzil == "mochila" then B(4.55, y, zb - 4.0, 1.4, 0.6, 3.2, fita) end
			if presas.escopeta == "mochila" then B(-5.95, y, zb - 4.0, 1.4, 0.6, 3.2, fita) end
		end
		if presas.machado == "mochila" then B(-1.2, 4.5, zb - 4.95, 0.6, 3, 0.25, fita) end
		if presas.ia2 == "mochila" then B(0.6, 6.5, zb - 4.95, 0.6, 3, 0.25, fita) end
		if presas.teleguiada == "mochila" then B(1.6, 2.5, zb - 4.95, 0.7, 3.5, 0.3, fita); B(-2.4, 8, zb - 4.95, 0.7, 3, 0.3, fita) end
		if presas.giratoria == "mochila" then B(-2.2, 2.5, zb - 4.95, 0.7, 3.5, 0.3, fita); B(1.6, 8.5, zb - 4.95, 0.7, 3, 0.3, fita) end
	end
	if presas.fuzil == "colete" or presas.escopeta == "colete" or presas.ia2 == "colete" or presas.sniper == "colete" then
		-- bandoleira presa nos ombros do colete
		B(1.6, 12.4, -2.4, 1, 0.4, 4.8, fita)
		B(-2.6, 12.4, -2.4, 1, 0.4, 4.8, fita)
	end
	if presas.dupla then -- duas alças penduradas na lombar
		local z = if comColete then -5.2 else -4.2
		for _, x in { -3.2, 2.2 } do
			B(x, -2.6, z, 0.7, 0.4, 2.2, couroEsc, Enum.Material.Leather); B(x, -2.6, z - 0.3, 0.7, 3.2, 0.4, couroEsc, Enum.Material.Leather)
		end
	end
	if presas.machado == "cinto" then
		B(-2.9, 2, -2.45, 0.9, 0.6, 0.5, couroEsc, Enum.Material.Leather) -- passador no suspensório
		B(-2.9, 9, -2.45, 0.9, 0.6, 0.5, couroEsc, Enum.Material.Leather)
	end
	return P
end

return PorteModelo
