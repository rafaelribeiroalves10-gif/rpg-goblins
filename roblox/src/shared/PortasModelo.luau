--!strict
-- As portas do mapa, desenhadas fechadas e com o jeito de abrir (o sistema Portas põe no mapa e mexe).
-- `q` = canto do vão no chão, no meio da grossura da parede, com +X atravessando o vão. Medidas em studs.
--   porta: folha de dobradiça (uma ou duas), abre para longe de quem mexeu;  correr: duas folhas que deslizam para os
--   lados;  enrolar: porta de aço de loja, em gomos que sobem.
local Types = require(script.Parent.Types)
local Moveis = require(script.Parent.MoveisModelo)

local PortasModelo = {}

local hex = Color3.fromHex
local M = Enum.Material
local FERRO, FERRO_CL, CROMO, PRETO, BRANCO, VIDRO = hex("#3a3d41"), hex("#7d838a"), hex("#b4babf"), hex("#1c1d1f"), hex("#e2ddcf"), hex("#a9c4c8")
local VERMELHO, AMARELO = hex("#a83228"), hex("#d8a62a")

type Bloco = (x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3, mat: Enum.Material?, rx: number?, ry: number?, rz: number?) -> ()

-- estilos: madeira, hospital (visor e chapas), corta_fogo (barra antipânico), ferro, vidro, blindada, grade, zinco
local function desenhar(estilo: string, S: Bloco, V: Bloco, l: number, w: number, h: number, cor: Color3)
	local escuro = cor:Lerp(PRETO, 0.18)
	local m = l * w / 2 -- meio da folha
	local function dos2(f: (z: number) -> ()) f(-1); f(1) end
	if estilo == "vidro" then
		S(m, h / 2, 0, w - 0.1, h - 0.1, 0.12, VIDRO, M.Glass)
		for _, x in { 0.14, w - 0.14 } do V(l * x, h / 2, 0, 0.24, h, 0.26, cor, M.Metal) end; for _, y in { 0.18, h - 0.14 } do V(m, y, 0, w, 0.3, 0.26, cor, M.Metal) end
		dos2(function(z) V(l * (w - 0.42), h * 0.46, z * 0.24, 0.14, 1.8, 0.14, CROMO, M.Metal) end)
		return
	elseif estilo == "grade" then
		S(m, h * 0.24, 0, w, h * 0.44, 0.14, cor, M.Metal); for k = 0, math.max(2, math.floor(w / 0.6)) do V(l * (0.1 + k * (w - 0.2) / math.max(2, math.floor(w / 0.6))), h * 0.72, 0, 0.14, h * 0.54, 0.14, cor, M.Metal) end
		for _, y in { 0.12, h * 0.47, h - 0.12 } do V(m, y, 0, w, 0.24, 0.24, escuro, M.Metal) end; V(l * (w - 0.3), h * 0.44, 0, 0.5, 0.7, 0.4, FERRO, M.Metal)
		return
	end
	local grossa = if estilo == "blindada" then 0.8 else 0.28
	S(m, h / 2 + 0.04, 0, w - 0.06, h - 0.1, grossa, cor, if estilo == "madeira" then M.Wood elseif estilo == "zinco" then M.CorrodedMetal else M.Metal)
	for _, y in { 0.12, 0.5, 0.88 } do V(l * 0.06, h * y, 0, 0.2, 0.5, grossa + 0.12, FERRO, M.Metal) end
	if estilo == "madeira" then
		for _, y in { 0.27, 0.73 } do V(m, h * y, 0, w * 0.7, h * 0.34, 0.36, escuro, M.Wood); V(m, h * y, 0, w * 0.56, h * 0.27, 0.42, cor, M.Wood) end
		dos2(function(z) V(l * (w - 0.45), h * 0.46, z * 0.26, 0.5, 0.12, 0.14, CROMO, M.Metal); V(l * (w - 0.3), h * 0.46, z * 0.18, 0.24, 0.7, 0.06, CROMO, M.Metal) end)
	elseif estilo == "hospital" then
		V(l * w * 0.62, h * 0.72, 0, w * 0.3, h * 0.24, 0.34, FERRO, M.Metal); V(l * w * 0.62, h * 0.72, 0, w * 0.24, h * 0.2, 0.38, VIDRO, M.Glass) -- visor
		V(m, 0.7, 0, w - 0.2, 1.1, 0.34, CROMO, M.Metal) -- chapa que aguenta a maca
		dos2(function(z) V(l * (w - 0.5), h * 0.45, z * 0.24, 0.5, 1.5, 0.08, CROMO, M.Metal); V(l * (w - 0.5), h * 0.45, z * 0.34, 0.14, 0.9, 0.14, FERRO_CL, M.Metal) end)
	elseif estilo == "corta_fogo" then
		dos2(function(z) V(m, h * 0.42, z * 0.3, w * 0.8, 0.26, 0.18, BRANCO, M.Metal); V(m, h * 0.42, z * 0.22, w * 0.86, 0.5, 0.1, FERRO, M.Metal); V(m, h * 0.78, z * 0.16, w * 0.4, 0.7, 0.04, hex("#2f7a4a")); V(m, h * 0.78, z * 0.19, w * 0.24, 0.2, 0.04, BRANCO) end)
	elseif estilo == "blindada" then
		dos2(function(z)
			for _, y in { 0.18, 0.5, 0.82 } do V(m, h * y, z * 0.46, w, 0.5, 0.16, FERRO_CL, M.Metal) end
			for k = 0, 2 do V(l * w * 0.7, h * 0.5, z * 0.7, 1.9, 0.16, 0.16, CROMO, M.Metal, 0, 0, k * 60) end; V(l * w * 0.7, h * 0.5, z * 0.62, 0.5, 0.5, 0.3, FERRO, M.Metal)
			V(l * w * 0.28, h * 0.7, z * 0.42, w * 0.3, w * 0.3, 0.06, AMARELO); V(l * w * 0.28, h * 0.7, z * 0.46, 0.2, w * 0.2, 0.06, PRETO)
		end)
	else -- ferro e zinco
		for k = 1, 3 do V(l * w * k / 4, h / 2, 0, 0.14, h - 0.5, 0.36, escuro, M.Metal) end; for _, y in { 0.2, h * 0.52, h - 0.2 } do V(m, y, 0, w - 0.1, 0.24, 0.38, escuro, M.Metal) end
		dos2(function(z) V(l * (w - 0.34), h * 0.45, z * 0.24, 0.16, 0.7, 0.16, FERRO_CL, M.Metal) end)
	end
end

type Opcoes = { dupla: boolean?, aberta: boolean?, nome: string?, tranca: boolean? }
local function vao(q: CFrame, w: number, h: number): { cf: CFrame, s: Vector3 } return { cf = q * CFrame.new(w / 2, h / 2, 0), s = Vector3.new(w, h, 1.4) } end
local function somDe(estilo: string): string return if estilo == "madeira" then "madeira" elseif estilo == "vidro" then "vidro" else "metal" end

function PortasModelo.porta(A: Moveis.Abres, q: CFrame, w: number, h: number, estilo: string, cor: Color3, op: Opcoes?)
	local o: Opcoes = op or {}
	local fs: { Moveis.Folha } = {}
	local wf = if o.dupla then w / 2 - 0.02 else w
	local lados: { number } = if o.dupla then { 1, -1 } else { 1 }
	for _, l in lados do
		local ang = CFrame.Angles(0, math.rad(l * 94), 0)
		local f, S, V = Moveis.folha(q * CFrame.new(if l > 0 then 0 else w, 0, 0), ang, ang:Inverse())
		desenhar(estilo, S, V, l, wf, h, cor)
		table.insert(fs, f)
	end
	table.insert(A, { nome = o.nome or (if estilo == "grade" then "Porta de grade" else "Porta"), porta = true, tranca = o.tranca, som = somDe(estilo), folhas = fs, aviso = q * Vector3.new(w / 2, 3.6, 0), aberto = o.aberta, vao = vao(q, w, h) })
end

-- vidro ou aço que corre para os lados
function PortasModelo.correr(A: Moveis.Abres, q: CFrame, w: number, h: number, estilo: string, cor: Color3, op: Opcoes?)
	local o: Opcoes = op or {}
	local fs: { Moveis.Folha } = {}
	for _, l in { 1, -1 } do
		local f, S, V = Moveis.folha(q * CFrame.new(if l > 0 then 0 else w, 0, 0), CFrame.new(-l * (w / 2 - 0.12), 0, 0))
		if estilo == "vidro" then desenhar("vidro", S, V, l, w / 2 - 0.02, h, cor)
		else S(l * w / 4, h / 2, 0, w / 2 - 0.02, h, 0.24, cor, M.Metal); for _, x in { 0.3, 0.7 } do V(l * w / 2 * x, h / 2, 0, 0.1, h, 0.28, cor:Lerp(PRETO, 0.25), M.Metal) end end
		table.insert(fs, f)
	end
	table.insert(A, { nome = o.nome or "Porta de correr", porta = true, som = somDe(estilo), folhas = fs, aviso = q * Vector3.new(w / 2, 3.6, 0), aberto = o.aberta, vao = vao(q, w, h) })
end

-- porta de aço de loja: os gomos sobem e ficam empilhados em cima
function PortasModelo.enrolar(A: Moveis.Abres, q: CFrame, w: number, h: number, cor: Color3, op: Opcoes?)
	local o: Opcoes = op or {}
	local fs: { Moveis.Folha } = {}
	local n = 8
	local g = h / n
	for k = 0, n - 1 do
		local f, S, V = Moveis.folha(q * CFrame.new(w / 2, (k + 0.5) * g, 0), CFrame.new(0, (n - 1 - k) * g, (k % 4) * 0.02))
		S(0, 0, 0, w - 0.06, g - 0.03, 0.2, if k % 2 == 0 then cor else cor:Lerp(PRETO, 0.07), M.CorrodedMetal); V(0, g / 2 - 0.05, 0, w - 0.06, 0.1, 0.3, cor:Lerp(PRETO, 0.3), M.Metal)
		if k == 0 then V(0, -g / 2 + 0.12, 0, w, 0.24, 0.4, FERRO, M.Metal); for _, z in { -0.26, 0.26 } do V(0, 0, z, 0.9, 0.14, 0.14, FERRO, M.Metal) end; for _, x in { -w * 0.4, w * 0.4 } do V(x, 0, 0, 0.3, 0.3, 0.36, VERMELHO, M.Metal) end end
		table.insert(fs, f)
	end
	table.insert(A, { nome = o.nome or "Porta de enrolar", porta = true, som = "enrolar", folhas = fs, aviso = q * Vector3.new(w / 2, 3, 0), aberto = o.aberta, vao = vao(q, w, h) })
end

-- enfeite fino pintado na parede (mancha, pichação, rodapé, caco de vidro) que passa por cima de um vão de porta: recorta
-- o pedaço de dentro do vão, senão ele fica flutuando quando a porta abre. Vale para paredes retas (eixo X ou Z)
function PortasModelo.limparVaos(visual: { Types.Caixa }, abrir: Moveis.Abres)
	for _, a in abrir do
		local v = a.vao
		if not v then continue end
		local c, meia = v.cf.Position, v.s / 2
		local emX = math.abs((v.cf * CFrame.new(1, 0, 0)).Position.X - c.X) > 0.5
		for i = #visual, 1, -1 do
			local b = visual[i]
			local grossa = if emX then b.s.Z else b.s.X
			if grossa > 0.4 then continue end
			local n = if emX then b.o.Z + b.s.Z / 2 - c.Z else b.o.X + b.s.X / 2 - c.X
			if math.abs(n) > 0.75 then continue end
			local a0 = if emX then b.o.X else b.o.Z
			local a1 = a0 + (if emX then b.s.X else b.s.Z)
			local y0, y1 = b.o.Y, b.o.Y + b.s.Y
			local v0, v1 = (if emX then c.X else c.Z) - meia.X, (if emX then c.X else c.Z) + meia.X
			local t0, t1 = c.Y - meia.Y, c.Y + meia.Y
			if a1 <= v0 + 0.1 or a0 >= v1 - 0.1 or y1 <= t0 + 0.12 or y0 >= t1 - 0.1 then continue end
			table.remove(visual, i)
			local function sobra(p0: number, p1: number, h0: number, h1: number)
				if p1 - p0 < 0.1 or h1 - h0 < 0.1 then return end
				table.insert(visual, { o = if emX then Vector3.new(p0, h0, b.o.Z) else Vector3.new(b.o.X, h0, p0), s = if emX then Vector3.new(p1 - p0, h1 - h0, b.s.Z) else Vector3.new(b.s.X, h1 - h0, p1 - p0), c = b.c, mat = b.mat })
			end
			sobra(a0, v0, y0, y1); sobra(v1, a1, y0, y1)
			sobra(math.max(a0, v0), math.min(a1, v1), t1, y1)
		end
	end
end

return PortasModelo
