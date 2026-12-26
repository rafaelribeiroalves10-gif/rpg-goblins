--!strict
-- O homem de terno: o zumbi inteligente que comanda os outros (Systems/Terno). Corpo de zumbi comum, terno preto bem
-- passado, camisa branca, gravata vermelha, cabelo penteado e a mandíbula quebrada, pendurada torta de um lado só.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa
local TernoModelo = {}

local hex = Color3.fromHex

function TernoModelo.montar(): { partes: Types.Partes, pele: Color3, tronco: Color3, calca: Color3 }
	local P: Types.Partes = { cabeca = {}, tronco = {}, bracoE = {}, bracoD = {}, pernaE = {}, pernaD = {} }
	local pele, pano, claro, lapela = hex("#8f9c7c"), hex("#22242b"), hex("#2e313a"), hex("#17181d")
	local branco, gravata, gravataEsc, preto = hex("#e6e3da"), hex("#b01c22"), hex("#7e1218"), hex("#101113")
	local cab, sangue, boca, dente = hex("#1f1a17"), hex("#5a1712"), hex("#1a0a0a"), hex("#ded6b0")
	local function B(L: { Caixa }, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
	local H, T = P.cabeca, P.tronco

	-- cabelo penteado de lado, com risca
	B(H, -4.2, 7, -4.2, 8.4, 1.5, 8.5, cab); B(H, -4.2, 3.4, -4.3, 8.4, 4, 1.4, cab)
	B(H, -4.25, 4.6, -3.4, 0.4, 2.8, 5, cab); B(H, 3.85, 4.6, -3.4, 0.4, 2.8, 5, cab)
	B(H, -4.2, 8.4, 0.5, 5.6, 0.7, 3.9, cab); B(H, 1.6, 8.45, -3.6, 0.25, 0.12, 7.6, pele:Lerp(preto, 0.4))
	-- olhos calmos: pálpebra baixa e pupila acesa
	for _, x in { -2.6, 1 } do
		B(H, x, 4, 4, 1.6, 1.6, 0.08, hex("#e8e6d4")); B(H, x + 0.5, 4, 4.05, 0.7, 1.2, 0.08, hex("#c22a20")); B(H, x - 0.1, 5.2, 4.02, 1.8, 0.6, 0.14, pele:Lerp(preto, 0.35))
		B(H, x - 0.2, 6.3, 4, 2, 0.45, 0.12, cab)
	end
	B(H, -0.5, 2.8, 4, 1, 1.4, 0.4, pele:Lerp(preto, 0.12)) -- nariz
	-- mandíbula quebrada: a boca aberta escura e o queixo solto, caído para o lado esquerdo dele
	B(H, -2.8, -0.2, 3.4, 5.4, 2.4, 0.68, boca)
	for _, x in { -2.3, -1.1, 0.1, 1.3 } do B(H, x, 1.5, 4.05, 0.9, 0.7, 0.15, dente) end
	B(H, -3.4, -2, 0.6, 3.4, 1.2, 4, pele); B(H, -0.2, -3.4, 0.8, 3.2, 1.6, 3.8, pele) -- queixo em dois degraus: torto
	B(H, -3, -0.9, 4, 1, 0.8, 0.4, dente); B(H, -1.4, -0.9, 4, 0.9, 0.7, 0.4, dente); B(H, 0.6, -1.9, 4, 0.9, 0.8, 0.4, dente); B(H, 1.8, -1.9, 4, 0.8, 0.7, 0.4, dente)
	B(H, 3.2, -2.2, 0.8, 0.85, 4, 1.8, sangue); B(H, -4.05, -0.8, 1.2, 0.4, 2.6, 1.2, sangue) -- onde ela rasgou
	B(H, 3.4, -0.6, 1.4, 0.8, 1.8, 0.6, dente) -- o osso fora do lugar

	-- paletó fechado, camisa no V, gravata, lenço e botões
	B(T, -4.15, -1.4, -2.2, 8.3, 13.4, 4.4, pano); B(T, -4.25, -2.4, -2.3, 8.5, 1.1, 4.6, claro)
	B(T, -1.8, 6, 2.2, 3.6, 6, 0.1, branco); B(T, -1.2, 4.6, 2.2, 2.4, 1.6, 0.1, branco)
	B(T, -2.2, 11, -2.3, 4.4, 1.2, 4.7, branco) -- colarinho
	B(T, -0.75, 10, 2.3, 1.5, 1.4, 0.35, gravata); B(T, -0.6, 5.4, 2.3, 1.2, 4.8, 0.25, gravata); B(T, -0.8, 4, 2.3, 1.6, 1.8, 0.25, gravata); B(T, -0.6, 7.6, 2.55, 1.2, 0.4, 0.05, gravataEsc); B(T, -0.6, 5.9, 2.55, 1.2, 0.4, 0.05, gravataEsc)
	B(T, -3, 6.4, 2.2, 1.4, 5.6, 0.3, lapela); B(T, 1.6, 6.4, 2.2, 1.4, 5.6, 0.3, lapela); B(T, -2.2, 4.4, 2.2, 1.2, 2.4, 0.3, lapela); B(T, 1, 4.4, 2.2, 1.2, 2.4, 0.3, lapela)
	B(T, -0.35, 2.6, 2.2, 0.7, 0.7, 0.25, preto); B(T, -0.35, 0.8, 2.2, 0.7, 0.7, 0.25, preto)
	B(T, 2.2, 8, 2.45, 1.5, 0.35, 0.1, preto); B(T, 2.4, 8.2, 2.45, 1.1, 0.8, 0.12, gravata) -- lenço vermelho
	B(T, -3.6, 1, 2.2, 2, 0.4, 0.15, lapela); B(T, 1.6, 1, 2.2, 2, 0.4, 0.15, lapela)
	B(T, -0.15, -2.4, -2.36, 0.3, 4, 0.1, lapela) -- abertura de trás

	for _, l in { "E", "D" } do
		local L = P["braco" .. l]
		B(L, -2.12, -8.2, -2.12, 4.24, 10.3, 4.24, pano); B(L, -2.22, -8.9, -2.22, 4.44, 0.9, 4.44, branco) -- manga e punho da camisa
		B(L, -2.3, 0.6, -2.3, 4.6, 1.7, 4.6, claro) -- ombro estruturado
		B(L, 2.05, -7.8, -1.4, 0.2, 0.5, 0.5, preto); B(L, 2.05, -6.8, -1.4, 0.2, 0.5, 0.5, preto)
		if l == "D" then B(L, -2.2, -9.6, -2.2, 4.4, 0.7, 4.4, hex("#c9a23a"), Enum.Material.Metal) end -- relógio
		local Q = P["perna" .. l]
		B(Q, -2.06, -10.4, -2.06, 4.12, 12, 4.12, claro); B(Q, -0.15, -10, 2.05, 0.3, 10, 0.1, lapela) -- vinco
		B(Q, -2.2, -12, -2.2, 4.4, 1.8, 4.5, preto); B(Q, -2.1, -12, 2.2, 4.2, 1.2, 1.2, preto) -- sapato social
	end
	return { partes = P, pele = pele, tronco = pano, calca = claro }
end

return TernoModelo
