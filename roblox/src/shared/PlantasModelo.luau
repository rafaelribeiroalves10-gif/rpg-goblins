--!strict
-- Árvores, arbusto e gramas do mapa.
--   ÁRVORES: "ipe" (ipê-amarelo, com pétala caída no chão), "mangueira" (copa larga e escura, raiz grossa, manga) e
--   "coqueiro" (tronco torto em anéis, folhas caindo, coco) e "flamboyant" (guarda-chuva baixo e largo, vermelho). Só o tronco colide.
--   ARBUSTO: moita redonda de folha com hibisco. Nada colide.
--   GRAMAS: "baixa" (moita curta), "capim" (alto, com espiga) e "flor" (mato de folha larga com florzinha). Nada colide.
-- Cada uma desenha numa Moveis.Lista, no quadro `q` (o pé no chão); `e` é o tamanho e `r` o sorteio, para nenhuma sair igual.
local Moveis = require(script.Parent.MoveisModelo)

local PlantasModelo = {}

type L = Moveis.Lista
type Sorteio = (number, number) -> number

PlantasModelo.ARVORES = { "ipe", "mangueira", "coqueiro", "flamboyant" }
PlantasModelo.GRAMAS = { "baixa", "capim", "flor" }

local hex = Color3.fromHex
local M = Enum.Material
local rad, sin, cos = math.rad, math.sin, math.cos
local pincel = Moveis.pincel
local BRANCO, AMARELO, ROXO = hex("#ece6d4"), hex("#f0c02e"), hex("#a878c0")

type Bloco = (number, number, number, number, number, number, Color3, Enum.Material?, number?, number?, number?, boolean?) -> ()
-- galho de um ponto ao outro
local function galho(B: Bloco, ax: number, ay: number, az: number, bx: number, by: number, bz: number, e: number, c: Color3)
	local dx, dy, dz = bx - ax, by - ay, bz - az
	local plano = math.sqrt(dx * dx + dz * dz)
	B((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, e, e, math.sqrt(plano * plano + dy * dy) + e * 0.5, c, M.Wood, -math.deg(math.atan2(dy, plano)), if plano < 0.01 then 0 else math.deg(math.atan2(dx, dz)), 0)
end

local function ipe(I: L, q: CFrame, e: number, r: Sorteio)
	local S, V = pincel(I, q)
	local casca, casca2 = hex("#6a5644"), hex("#54432f")
	local ouro = { hex("#f2c22c"), hex("#e2a81e"), hex("#f7d556") }
	local tx, tz = r(-0.9, 0.9) * e, r(-0.9, 0.9) * e -- o tronco entorta no meio
	galho(S, 0, -0.3, 0, tx, 5 * e, tz, 1.3 * e, casca); galho(S, tx, 5 * e, tz, tx * 0.4, 8.4 * e, tz * 0.4, 1.05 * e, casca)
	for k = 0, 2 do local a = rad(k * 120 + 20); galho(V, 0, 0.9 * e, 0, sin(a) * 1.3 * e, -0.1, cos(a) * 1.3 * e, 0.5 * e, casca2) end
	local a0 = r(0, 360)
	for k = 0, 4 do -- um galho para cada buquê
		local a, alto, raio = rad(a0 + k * 72), (10.4 + (k % 2) * 1.8) * e, (3.7 + (k % 2) * 0.7) * e
		local x, z = sin(a) * raio, cos(a) * raio
		galho(V, tx * 0.4, (7 + k % 2) * e, tz * 0.4, x * 0.85, alto - 0.6 * e, z * 0.85, 0.5 * e, casca2)
		V(x, alto + 0.6 * e, z, 4.2 * e, 2.5 * e, 4 * e, ouro[k % 3 + 1], M.Grass, r(-6, 6), r(0, 90), r(-6, 6))
		V(x * 1.12, alto + 1.9 * e, z * 1.12, 2.5 * e, 1.3 * e, 2.5 * e, ouro[(k + 2) % 3 + 1], M.Grass, 0, r(0, 90), 0)
	end
	V(0, 13.2 * e, 0, 4.8 * e, 2.7 * e, 4.8 * e, ouro[1], M.Grass, 0, r(0, 90), 0); V(0.4 * e, 14.8 * e, 0, 2.9 * e, 1.4 * e, 2.9 * e, ouro[3], M.Grass, 0, r(0, 90), 0); V(0, 11.4 * e, 0, 5 * e, 1.2 * e, 5 * e, ouro[2], M.Grass, 0, r(0, 90), 0)
	for _ = 1, 9 do local a, d = r(0, 6.28), r(1, 6) * e; V(sin(a) * d, 0.05, cos(a) * d, r(0.4, 1.3), 0.08, r(0.4, 1), ouro[math.floor(r(1, 3.99))], M.Grass, 0, r(0, 90), 0) end
end

local function mangueira(I: L, q: CFrame, e: number, r: Sorteio)
	local S, V = pincel(I, q)
	local casca, casca2 = hex("#5a4332"), hex("#463323")
	local folha = { hex("#3f6630"), hex("#4f7a38"), hex("#5f8c42"), hex("#34562a") }
	S(0, 2.9 * e, 0, 2.3 * e, 6.4 * e, 2.3 * e, casca, M.Wood, 0, 45, 0); V(0, 3.2 * e, 0, 2.15 * e, 7 * e, 2.15 * e, casca, M.Wood, 0, 8, 0)
	for k = 0, 4 do local a = rad(k * 72 + r(-12, 12)); galho(V, sin(a) * 0.6 * e, 1.7 * e, cos(a) * 0.6 * e, sin(a) * 2.7 * e, -0.15, cos(a) * 2.7 * e, 0.75 * e, casca2) end
	local a0 = r(0, 360)
	for k = 0, 3 do
		local a = rad(a0 + k * 90)
		local x, z = sin(a) * 4.4 * e, cos(a) * 4.4 * e
		galho(V, 0, 5.4 * e, 0, x * 0.8, 8.6 * e, z * 0.8, 0.95 * e, casca2)
		V(x, 9 * e, z, 6.2 * e, 3 * e, 6.2 * e, folha[1 + k % 2], M.Grass, r(-5, 5), r(0, 90), r(-5, 5)) -- saia da copa
		V(sin(a + 0.8) * 3.4 * e, 11.4 * e, cos(a + 0.8) * 3.4 * e, 5.2 * e, 3 * e, 5.2 * e, folha[2 + k % 2], M.Grass, 0, r(0, 90), 0)
		V(x * 1.35, 7.6 * e, z * 1.35, 2.8 * e, 1.8 * e, 2.8 * e, folha[4], M.Grass, 0, r(0, 90), 0)
		V(x * 1.2 + r(-1, 1) * e, 6.5 * e, z * 1.2 + r(-1, 1) * e, 0.08, 1.4 * e, 0.08, casca2, M.Wood)
		V(x * 1.2, 5.6 * e, z * 1.2, 0.65 * e, 0.9 * e, 0.6 * e, if k % 2 == 0 then hex("#d8862a") else hex("#b8a03a"), M.SmoothPlastic, 8, r(0, 90), 0) -- manga
	end
	V(0, 9.8 * e, 0, 6.4 * e, 3.6 * e, 6.4 * e, folha[4], M.Grass, 0, 20, 0); V(0, 13.2 * e, 0, 5.4 * e, 2.6 * e, 5.4 * e, folha[3], M.Grass, 0, r(0, 90), 0); V(0.6 * e, 14.7 * e, 0, 3 * e, 1.2 * e, 3 * e, folha[3]:Lerp(AMARELO, 0.12), M.Grass, 0, r(0, 90), 0)
	for _ = 1, 3 do V(r(-4.5, 4.5) * e, 0.3, r(-4.5, 4.5) * e, 0.6, 0.55, 0.8, hex("#c9762a"), M.SmoothPlastic, 0, r(0, 90), 0) end -- caídas
end

local function coqueiro(I: L, q: CFrame, e: number, r: Sorteio)
	local S, V = pincel(I, q)
	local casca, anel, folha, folha2 = hex("#93805f"), hex("#6f5d42"), hex("#5c8a3a"), hex("#76a348")
	local pende = r(2, 4.4) * e -- quanto o topo foge do pé
	local x, y = 0, -0.2
	V(0, 0.4 * e, 0, 2 * e, 1 * e, 2 * e, anel, M.Wood, 0, 20, 0)
	for k = 1, 6 do
		local f = k / 6
		local nx, ny = pende * f * f, 15.5 * e * f
		local g = (1.25 - 0.09 * k) * e
		galho(S, x, y, 0, nx, ny, 0, g, casca); V(nx, ny - 0.1, 0, g + 0.2, 0.28 * e, g + 0.2, anel, M.Wood, 0, 0, -math.deg(math.atan2(nx - x, ny - y)))
		x, y = nx, ny
	end
	local a0 = r(0, 45)
	for k = 0, 7 do -- cada folha: a talo sobe, abre e cai; franja nas duas partes de fora
		local a = rad(a0 + k * 45 + r(-8, 8))
		local sobe = (1.5 + (k % 2) * 0.9) * e
		local function p(d: number, h: number): (number, number, number) return x + sin(a) * d * e, y + h, cos(a) * d * e end
		local c = if k % 2 == 0 then folha else folha2
		local graus = math.deg(a)
		local ax, ay, az = p(0.2, 0.2); local bx, by, bz = p(2.6, sobe); local cx, cy, cz = p(5.2, sobe - 0.5 * e); local dx, dy, dz = p(7.2, sobe - 3 * e)
		local function pena(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, larg: number, cor: Color3)
			local pl = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
			local comp, incl = math.sqrt(pl * pl + (y1 - y0) ^ 2) + 0.3 * e, -math.deg(math.atan2(y1 - y0, pl))
			V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, larg, 0.2 * e, comp, cor, M.Grass, incl, graus, 0)
		end
		pena(ax, ay, az, bx, by, bz, 0.9 * e, c); pena(bx, by, bz, cx, cy, cz, 1.9 * e, c); pena(cx, cy, cz, dx, dy, dz, 1.3 * e, c:Lerp(hex("#a89a4a"), 0.25))
	end
	for k = 0, 3 do local a = k * 1.6 + 0.4; V(x + sin(a) * 0.95 * e, y - 0.5 * e, cos(a) * 0.95 * e, 0.95 * e, 1.05 * e, 0.95 * e, if k == 0 then hex("#7a5a34") else hex("#6d8a36"), M.SmoothPlastic, 0, k * 30, 0) end
	V(x, y + 0.5 * e, 0, 1 * e, 1.6 * e, 1 * e, folha2, M.Grass)
	V(r(1.5, 3), 0.4, r(-3, 3), 0.9, 0.8, 1, hex("#7a5a34"), M.SmoothPlastic, 0, r(0, 90), 0) -- coco no chão
	local b = r(0, 6.28); V(sin(b) * 3.4, 0.12, cos(b) * 3.4, 1.4, 0.14, 5.4 * e, hex("#9a8648"), M.Grass, 0, math.deg(b) + 60, 0) -- folha seca
end

local function flamboyant(I: L, q: CFrame, e: number, r: Sorteio)
	local S, V = pincel(I, q)
	local casca, casca2 = hex("#7a6a58"), hex("#625342")
	local fogo, folha = { hex("#d8402a"), hex("#c22f22"), hex("#ea6236") }, { hex("#5c8a3a"), hex("#4a7431") }
	local tx, tz = r(-0.7, 0.7) * e, r(-0.7, 0.7) * e
	galho(S, 0, -0.3, 0, tx, 5.2 * e, tz, 1.6 * e, casca)
	for k = 0, 3 do local a = rad(k * 90 + r(-15, 15)); galho(V, 0, 1.3 * e, 0, sin(a) * 2 * e, -0.15, cos(a) * 2 * e, 0.6 * e, casca2) end
	local a0 = r(0, 360)
	for k = 0, 5 do -- os galhos abrem quase deitados e a copa fica fina e larga
		local a = rad(a0 + k * 60 + r(-8, 8))
		local raio, alto = (6 + (k % 2) * 1.1) * e, (9.2 - (k % 2) * 0.7) * e
		local x, z = tx + sin(a) * raio, tz + cos(a) * raio
		galho(V, tx, 4.9 * e, tz, tx + (x - tx) * 0.75, alto - 0.7 * e, tz + (z - tz) * 0.75, 0.6 * e, casca2)
		V(x, alto, z, 5.2 * e, 0.9 * e, 5 * e, folha[k % 2 + 1], M.Grass, r(-4, 4), r(0, 90), r(-4, 4)) -- verde por baixo
		V(x, alto + 0.95 * e, z, 4.9 * e, 1.2 * e, 4.7 * e, fogo[k % 3 + 1], M.Grass, r(-4, 4), r(0, 90), r(-4, 4))
		V(tx + (x - tx) * 1.3, alto - 0.5 * e, tz + (z - tz) * 1.3, 2.1 * e, 0.9 * e, 2.1 * e, fogo[(k + 1) % 3 + 1], M.Grass, 0, r(0, 90), 0)
	end
	V(tx, 9.7 * e, tz, 7.4 * e, 1.1 * e, 7.4 * e, folha[1], M.Grass, 0, r(0, 90), 0); V(tx, 10.9 * e, tz, 7 * e, 1.5 * e, 7 * e, fogo[1], M.Grass, 0, r(0, 90), 0); V(tx + 0.5 * e, 12 * e, tz, 3.8 * e, 0.9 * e, 3.8 * e, fogo[3], M.Grass, 0, r(0, 90), 0)
	for k = 0, 2 do local a = rad(a0 + 30 + k * 120); V(tx + sin(a) * 4.4 * e, 7.9 * e, tz + cos(a) * 4.4 * e, 0.3 * e, 1.9 * e, 0.12, hex("#5a3d28"), M.Wood, 6, math.deg(a), 0) end -- vagem
	for _ = 1, 8 do local a, d = r(0, 6.28), r(1, 7) * e; V(sin(a) * d, 0.05, cos(a) * d, r(0.4, 1.2), 0.08, r(0.4, 1), fogo[math.floor(r(1, 3.99))], M.Grass, 0, r(0, 90), 0) end
end

-- uma lâmina: sai do pé inclinada `t` graus para o lado `a`
local function lamina(V: Bloco, x: number, z: number, h: number, larg: number, a: number, t: number, c: Color3)
	local s = sin(rad(t))
	V(x + sin(a) * s * h / 2, cos(rad(t)) * h / 2 - 0.05, z + cos(a) * s * h / 2, larg, h, 0.12, c, M.Grass, t, math.deg(a), 0)
end
local function baixa(I: L, q: CFrame, e: number, r: Sorteio)
	local _, V = pincel(I, q)
	local c = { hex("#6f8f3c"), hex("#84a548"), hex("#5b7a34") }
	V(0, 0.05, 0, 2.6 * e, 0.12, 2.2 * e, c[3], M.Grass, 0, r(0, 90), 0)
	for k = 0, 7 do local a = k * 0.785 + r(-0.3, 0.3); local d = (0.3 + (k % 3) * 0.35) * e; lamina(V, sin(a) * d, cos(a) * d, r(0.7, 1.35) * e, 0.36 * e, a, r(8, 32), c[k % 3 + 1]) end
end
local function capim(I: L, q: CFrame, e: number, r: Sorteio)
	local _, V = pincel(I, q)
	local c = { hex("#a39a4e"), hex("#8a8f42"), hex("#bcae62") }
	for k = 0, 6 do -- cada folha tem a ponta dobrada para fora
		local a, t, h = k * 0.9 + r(-0.3, 0.3), r(6, 18), r(2, 3.1) * e
		local cor = c[k % 3 + 1]
		lamina(V, sin(a) * 0.25, cos(a) * 0.25, h, 0.3 * e, a, t, cor)
		local px, py = 0.25 + sin(rad(t)) * h, cos(rad(t)) * h
		local d = px + 0.45 * e
		V(sin(a) * d, py + 0.12 * e, cos(a) * d, 0.26 * e, 1.1 * e, 0.12, cor:Lerp(BRANCO, 0.12), M.Grass, 62, math.deg(a), 0)
	end
	for k = 0, 1 do local a, h = r(0, 6.28), r(3.4, 4.2) * e; lamina(V, 0, 0, h, 0.12, a, 5, c[2]); V(sin(a) * h * 0.087, h, cos(a) * h * 0.087, 0.34 * e, 1.1 * e, 0.34 * e, if k == 0 then hex("#c9a86a") else hex("#b08a5a"), M.Fabric, 5, math.deg(a), 0) end
end
local function flor(I: L, q: CFrame, e: number, r: Sorteio)
	local _, V = pincel(I, q)
	local c = { hex("#4f8040"), hex("#64964a") }
	local petala = ({ BRANCO, AMARELO, ROXO })[math.floor(r(1, 3.99))]
	for k = 0, 5 do local a = k * 1.05 + r(-0.2, 0.2); lamina(V, sin(a) * 0.15, cos(a) * 0.15, r(1, 1.6) * e, 0.75 * e, a, r(42, 62), c[k % 2 + 1]) end
	for k = 0, 2 do
		local a, h = k * 2.1 + r(-0.4, 0.4), r(1.4, 2.3) * e
		local x, z = sin(a) * 0.6 * e, cos(a) * 0.6 * e
		V(x, h / 2, z, 0.12, h, 0.12, c[1], M.Grass); V(x, h, z, 0.75 * e, 0.16, 0.3 * e, petala, M.SmoothPlastic, 0, k * 25, 0); V(x, h, z, 0.3 * e, 0.16, 0.75 * e, petala, M.SmoothPlastic, 0, k * 25, 0); V(x, h + 0.1, z, 0.28 * e, 0.16, 0.28 * e, if petala == AMARELO then hex("#a8602a") else AMARELO, M.SmoothPlastic, 0, k * 25, 0)
	end
end

function PlantasModelo.arbusto(I: L, q: CFrame, e: number, r: Sorteio)
	local _, V = pincel(I, q)
	local c = { hex("#4c7a38"), hex("#5f9042"), hex("#3c642e"), hex("#79a650") }
	local petala = if r(0, 1) < 0.5 then hex("#d8506a") else hex("#ece6d4")
	V(0, 1.1 * e, 0, 2.7 * e, 2.2 * e, 2.7 * e, c[1], M.Grass, 0, r(0, 90), 0); V(0, 2.3 * e, 0, 1.9 * e, 1 * e, 1.9 * e, c[2], M.Grass, 0, r(0, 90), 0); V(0.2 * e, 2.9 * e, 0, 1 * e, 0.6 * e, 1 * e, c[4], M.Grass, 0, r(0, 90), 0)
	local a0 = r(0, 6.28)
	for k = 0, 4 do
		local a = a0 + k * 1.257 + r(-0.15, 0.15)
		local x, z = sin(a) * 1.45 * e, cos(a) * 1.45 * e
		V(x, 0.7 * e, z, 1.6 * e, 1.5 * e, 1.6 * e, c[k % 3 + 1], M.Grass, r(-8, 8), r(0, 90), r(-8, 8))
		V(x * 0.9, 1.6 * e, z * 0.9, 0.95 * e, 0.6 * e, 0.95 * e, c[k % 2 * 2 + 2], M.Grass, 0, r(0, 90), 0)
		if k < 4 then -- flor aberta para fora, com o miolo comprido
			local d, y, g = (if k % 2 == 0 then 2.2 else 1.5) * e, (if k % 2 == 0 then 1.1 else 2.1) * e, math.deg(a)
			V(sin(a) * d, y, cos(a) * d, 0.8 * e, 0.34 * e, 0.16, petala, M.SmoothPlastic, 0, g, 0); V(sin(a) * d, y, cos(a) * d, 0.34 * e, 0.8 * e, 0.16, petala, M.SmoothPlastic, 0, g, 0)
			V(sin(a) * (d + 0.18), y, cos(a) * (d + 0.18), 0.2 * e, 0.2 * e, 0.4, AMARELO, M.SmoothPlastic, 0, g, 0)
		end
	end
end
function PlantasModelo.arvore(I: L, q: CFrame, tipo: string, e: number, r: Sorteio)
	if tipo == "ipe" then ipe(I, q, e, r) elseif tipo == "mangueira" then mangueira(I, q, e, r) elseif tipo == "flamboyant" then flamboyant(I, q, e, r) else coqueiro(I, q, e, r) end
end
function PlantasModelo.grama(I: L, q: CFrame, tipo: string, e: number, r: Sorteio)
	if tipo == "baixa" then baixa(I, q, e, r) elseif tipo == "capim" then capim(I, q, e, r) else flor(I, q, e, r) end
end

return PlantasModelo
