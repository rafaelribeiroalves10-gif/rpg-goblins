--!strict
-- Folha de peças em pixels da interface (tema "caderno de madeira"): tudo é desenhado aqui por código numa ÚNICA
-- EditableImage de 256x256 (256 KB), feita uma vez só e dividida por todas as telas: molduras de 9 fatias, botões
-- (normal/apertado/desligado), espaços de item, barras, etiquetas, abas, teclas, ícones e as letras.
-- 1 pixel do desenho = 2 pixels da tela (PX). Sem init/start: TemaUI e os controllers dão require nele.
-- Plano B: se a EditableImage falhar (permissão "Allow Mesh / Image APIs" desligada ou falta de memória), pronta()
-- devolve false, avisa UMA vez no console e as mesmas funções pintam Frames lisos com a mesma paleta e letra normal.
local AssetService = game:GetService("AssetService")

local FolhaUI = {}
local LADO = 256
local PX = 2
FolhaUI.PX = PX
FolhaUI.FONTE = Enum.Font.FredokaOne -- textos compridos e tudo que não tem letra na folha

-- ===== letras: maiúscula com 7 de altura, minúscula com 5; os acentos são montados por cima =====
local LETRAS = [[
A .##./#..#/#..#/####/#..#/#..#/#..#
B ###./#..#/#..#/###./#..#/#..#/###.
C .##./#..#/#.../#.../#.../#..#/.##.
D ###./#..#/#..#/#..#/#..#/#..#/###.
E ####/#.../#.../###./#.../#.../####
F ####/#.../#.../###./#.../#.../#...
G .###/#.../#.../#.##/#..#/#..#/.###
H #..#/#..#/#..#/####/#..#/#..#/#..#
I ###/.#./.#./.#./.#./.#./###
J ...#/...#/...#/...#/#..#/#..#/.##.
K #..#/#..#/#.#./##../#.#./#..#/#..#
L #.../#.../#.../#.../#.../#.../####
M #...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#
N #...#/##..#/##..#/#.#.#/#..##/#..##/#...#
O .##./#..#/#..#/#..#/#..#/#..#/.##.
P ###./#..#/#..#/###./#.../#.../#...
Q .##./#..#/#..#/#..#/#..#/#.##/.###
R ###./#..#/#..#/###./#.#./#..#/#..#
S .###/#.../#.../.##./...#/...#/###.
T #####/..#../..#../..#../..#../..#../..#..
U #..#/#..#/#..#/#..#/#..#/#..#/.##.
V #...#/#...#/#...#/#...#/.#.#./.#.#./..#..
W #...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#
X #...#/#...#/.#.#./..#../.#.#./#...#/#...#
Y #...#/#...#/.#.#./..#../..#../..#../..#..
Z ####/...#/..#./.##./.#../#.../####
a ..../..../.##./...#/.###/#..#/.###
b #.../#.../###./#..#/#..#/#..#/###.
c .../.../.##/#../#../#../.##
d ...#/...#/.###/#..#/#..#/#..#/.###
e ..../..../.##./#..#/####/#.../.###
f .##/#../###/#../#../#../#..
g ..../..../.###/#..#/#..#/#..#/.###/...#/.##.
h #.../#.../###./#..#/#..#/#..#/#..#
i #/./#/#/#/#/#
j .#/../.#/.#/.#/.#/.#/.#/#.
k #.../#.../#..#/#.#./##../#.#./#..#
l #./#./#./#./#./#./.#
m ...../...../####./#.#.#/#.#.#/#.#.#/#.#.#
n ..../..../###./#..#/#..#/#..#/#..#
o ..../..../.##./#..#/#..#/#..#/.##.
p ..../..../###./#..#/#..#/#..#/###./#.../#...
q ..../..../.###/#..#/#..#/#..#/.###/...#/...#
r .../.../#.#/##./#../#../#..
s .../.../.##/#../.#./..#/##.
t .#./.#./###/.#./.#./.#./..#
u ..../..../#..#/#..#/#..#/#..#/.###
v ...../...../#...#/#...#/.#.#./.#.#./..#..
w ...../...../#.#.#/#.#.#/#.#.#/#.#.#/.#.#.
x ..../..../#..#/#..#/.##./#..#/#..#
y ..../..../#..#/#..#/#..#/#..#/.###/...#/.##.
z ..../..../####/..#./.#../#.../####
0 .##./#..#/#..#/#..#/#..#/#..#/.##.
1 .#./##./.#./.#./.#./.#./###
2 .##./#..#/...#/..#./.#../#.../####
3 ###./...#/...#/.##./...#/...#/###.
4 ..#./.##./#.#./#.#./####/..#./..#.
5 ####/#.../###./...#/...#/#..#/.##.
6 .##./#.../#.../###./#..#/#..#/.##.
7 ####/...#/...#/..#./..#./.#../.#..
8 .##./#..#/#..#/.##./#..#/#..#/.##.
9 .##./#..#/#..#/.###/...#/...#/.##.
% #...#/#..#./...#./..#../.#.../.#..#/#...#
+ ...../..#../..#../#####/..#../..#../.....
- .../.../.../###/.../.../...
/ ..#/..#/.#./.#./.#./#../#..
( .#/#./#./#./#./#./.#
) #./.#/.#/.#/.#/.#/#.
. ./././././#/#
, ../../../../../.#/.#/#.
: ././#/././#/.
; ../../.#/../../.#/.#/#.
! #/#/#/#/#/./#
? .##./#..#/...#/..#./.#../..../.#..
' #/#/././././.
° .#./#.#/.#./.../.../.../...
· ./././#/././.
◀ ...#/..##/.###/####/.###/..##/...#
▶ #.../##../###./####/###./##../#...
]]
local ACENTOS = {
	a = { ".#", "#." }, g = { "#.", ".#" }, c = { ".#.", "#.#" }, t = { ".#.#", "#.#." },
} :: { [string]: { string } }
local ACENTUADAS = "ÁAa ÀAg ÂAc ÃAt ÉEa ÊEc ÍIa ÓOa ÔOc ÕOt ÚUa ÇC, áaa àag âac ãat éea êec íia óoa ôoc õot úua çc,"

-- ===== ícones: cada letra é uma cor de PAL =====
local PAL = { k = "#2a1a1a", r = "#d9443c", R = "#a1302a", p = "#ff9a90", w = "#fff6e4", o = "#c9743a", O = "#96502a", b = "#4f9ad6", B = "#2f6ea8", c = "#bfe4f8", g = "#7fae3e", G = "#4f7a2b", y = "#f6c453", Y = "#c98524", s = "#8d98a3", S = "#5b6876", m = "#a8763f", M = "#74492a", l = "#e79a8c", L = "#c46a5e", z = "#9fce7a", Z = "#6fa052", n = "#e8dfc8", h = "#f0a83a" } :: { [string]: string }
local ICONES = {
	vida = ".kk.kk./kprkrrk/krrrrrk/krrrrRk/.krrRk./..kRk../...k...",
	fome = "..kkkk./.kohook/.kooook/.kooOk./kwkkk../wwk..../.w.....",
	sede = "...k.../..kbk../.kcbbk./kcbbbbk/kbbbbBk/.kbBBk./..kkk..",
	folego = "...k.../.kkskk./klkskLk/kllsLLk/kllkLLk/klk.kLk/.k...k.",
	temp = "..kkk../..kwk../..krk../..krk../.krrrk./.krrRk./..kkk..",
	sol = ".....y...../..y..y..y../...yyyyy.../..yywwyyy../..ywwyyyy../yyyyyyyyyyy/..yyyyyyY../..yyyyyYY../...yyYYY.../..y..y..y../.....y.....",
	mochila = "....kkk..../...kMMMk.../..kkkkkkk../.kmmmmmmmk./.kmhhhhhmk./.kmmmkmmmk./kMmkkykkmMk/kMkmmmmmkMk/kMkmmmmmkMk/.kkmmmmmkk./..kkkkkkk..",
	martelo = "..kkkkkk.../.kssssswk../.kSSSSSSk../..kkkmkkk../....kmk..../....kmk..../....kmk..../....kmk..../....kMk..../....kkk....",
	arma = ".........../kkkkkkkkkkk/ksssssssssk/kSSSSSSSSSk/.kkSkkkkkk./.kMMk.k..../.kMMkk...../kMMk......./kMMk......./kkkk.......",
	roupa = ".kk.....kk./kbbkkkkkbbk/kbbbBBBbbbk/kbbbbbbbbbk/.kkbbbbbkk./..kbbbbbk../..kbbbbbk../..kbbbbBk../..kbBBBBk../..kkkkkkk..",
	fechar = "kk...kk/kkk.kkk/.kkkkk./..kkk../.kkkkk./kkk.kkk/kk...kk",
	cad = "..kkkk../.ks..sk./.ks..sk./kkkkkkkk/kyyyyyyk/kyykkyyk/kyykkyYk/kYYYYYYk/kkkkkkkk",
	cadA = "..kkkk../.ks..sk./.ks...../kkkkkkkk/knnnnnnk/knnkknnk/knnkknnk/knnnnnnk/kkkkkkkk",
	dado = ".kkkkkkk./kwwwwwwwk/kwkwwwkwk/kwwwwwwwk/kwwwkwwwk/kwwwwwwwk/kwkwwwkwk/kwwwwwwwk/.kkkkkkk.",
	balaFina = "ko/oo/yY/yY/yY/yY/YY",
	bala = ".o./ooo/yyY/yyY/yyY/yyY/YYY",
	pessoa = "..kkkkk../.kMMMMMk./.kMlllMk./.klklklk./.klllllk./..kkkkk../.kbbbbbk./kbbbbbbbk/kkkkkkkkk",
	dna = "kr...bk/.kr.bk./..kkk../.kb.rk./kb...rk/kb...rk/.kb.rk./..kkk../.kr.bk./kr...bk",
	zumbi = ".....kk.kk......./....kgGkGgk....../.....kkGkk......./...kkkkGkkkkk..../..kzzzzzzzzzzk.../.kzzzzzzzzzzzzk../.kzzzzzzzzzzzZk../.kzwwkzzzkwwzZk../.kzwkkzzzkkwzZk../.kzwwkzzzkwwzZk../.kllzzzkkzzllZk../.kzzzzzzzzzzzZk../.kzzkkkkkkkzzZk../.kzzzwkkwkzzzZk../..kZZZZZZZZZZk.../...kkkkkkkkkk....",
	molhado = "..kkkk../.kwwwwk./kwwwwwwk/.kkkkkk./.b..b..b/b..b..b./..b..b..",
	infec = ".k.kk.k./k.kggk.k/.kgzggk./kgzkggGk/kggggkGk/.kgkGGk./k.kGGk.k/.k.kk.k.",
	colete = ".kk...kk./kggk.kggk/kgggkgggk/kgzgggGGk/kgkkgkkGk/kgyygyyGk/kggggGGGk/kgggGGGGk/.kkkkkkk.",
	capacete = "...kkkk.../..kggggk../.kgzggggk./kgzggggGGk/kgggggGGGk/kkkkkkkkkk/.kY....Yk./..kYYYYk..",
	lua = "...kkkk..../..kwwk...../.kwyk....../kwyk......./kwyk......./kwyyk....../kwyyyk...k./.kwyyykkyk./.kwyyyyyyk./..kkyyykk../....kkk....",
	moto = ".....kkk....../......krk...../.kkk..krrkk.../..krrrrrrkyk../.kkrrRRrrkk.../kwwkSSSSkwwk../wkkwkSSkwkkw../wkkwkkkkwkkw../kwwk....kwwk..",
	bomba = ".kkkkk.../.kcccckk./.kcccck.k/.kkkkkk.k/.krrrrkkk/.krwrrkk./.krrrrk../.krrRRk../kkkkkkkk.",
	tracos = "kkkkkkkkk/kkkkkkkkk/........./kkkkkkkkk/kkkkkkkkk/........./kkkkkkkkk/kkkkkkkkk",
	cartucho = "rrrr/rrRR/rrRR/rrRR/rrRR/yyyy/yYYY",
	granada = "..kkk./..kYkk/.kgggk/kgzggGk/kggggGk/kggGGGk/.kkkkk.",
	caixa = "kkkkkkkkkkk/kmmmmmmmmmk/kMkkkkkkkMk/kmmmmmmmmmk/kmmhkykhmmk/kmmmkkkmmmk/kMMMMMMMMMk/kkkkkkkkkkk",
	zumbizinho = ".kkkkkk./kzzzzzzk/kzwkwkzk/kzkkkkzk/kzzkkzzk/kzwkkwzk/kZZZZZZk/.kkkkkk.",
	-- armas da barra de troca (a_ + tipo) e curas (c_ + id)
	a_fuzil = "............k.../ooo.kkkkkkookkkk/oooOSSSSSSooS.../oo..kkkkkkk...../.....ok.kk....../.....o...kk.....",
	a_ia2 = ".....kkkkk....../kk..k....kk...k./kkkkSSSSSSSkkkkk/kkkkkkkkkkkk..../kk...kk.kk....../.....k..kk......",
	a_sniper = ".....kkkkkk...../......k..k....../ooo.kkkkkkkkkkkk/oooooSSSSSoo..../oo..ok.kk.......",
	a_escopeta = ".......kkkkkkkkk/ooo.SSSSSkkkkkkk/oooooSSSSkoooo../oo..ok..........",
	a_dupla = ".....kkkkkkkkkkk/oo..kSSSSSSSSSSS/oooookkkkkkkkkkk/oooo.k.ooooo...../oo..............",
	a_giratoria = ".....kkkk......./....kk..kk....../..kkkkkkkkSSSSSk/kkkSSSSSkkkkkkkk/kkkSSSSSkSSSSSSk/..kkkkkkkkkkkkkk/...yyk........../...yy...........",
	a_bazuca = ".............GG./k...........GGGG/kkoooookkkkkGggG/kkoooookkkkkGggG/k....o..o...GGGG/.....o..o....GG.",
	a_teleguiada = "....kkk........./kGGGGGGGGGGGGGGk/kggggggggggggGGk/kGGGGGGGGGGGGGGk/.....kk..kk...../.....k...k......",
	a_pistola = "kkkkkkkkkk/kSSSSSSSSk/kkkkkkkkkk/.kkk.k..../.kkkkk..../kkk......./kkk.......",
	a_pistola40 = "ssssssssss/sSSSSSSSSs/kkkkkkkkkk/.kkk.k..../.kkkkk..../kkk......./kkk.......",
	a_sucata = "kSSSSSSSSk/kSSokkSkkk/kkkkkkkk../.ook.k..../.ookkk..../oo......../oo........",
	a_revolver = "...kkkkkkkk/..kSSkSSSSk/.kkSSkkkkkk/.ok..k...../oOk.k....../oO........./oO.........",
	a_faca = "....k........./oOokSsssssss../ooOkSSSSSSSss./....k.........",
	a_machado = "..........kkk../.........krrrk./ooooooooookrrsk/OOOOOOOOOOkrrsk/.........krrrk./..........kkk..",
	a_granada = "..kkk./..kYkk/.kgggk/kgzggGk/kggggGk/kggGGGk/.kkkkk.",
	-- botões do celular e avisos de combate
	recarga = "...kkkk..k/..kwwwwkkk/.kwwkkwwwk/kwwk..kwwk/kwk..kkkkk/kwk......./kwwk..kkk./.kwwkkwwk./..kwwwwk../...kkkk...",
	rolar = "...kkkk.../..kwwwwk../.kwkkkkwk./kwk.kk.kwk/kwk.kwk.kk/kwk.kwwkk./.kwk.kkkwk/..kwkkkwwk/...kwwwwk./....kkkk..",
	deitar = "kkk........./kwwk......../kwwkkkkkkkk./.kkwwwwwwwwk/..kwwwwwwwwk/...kkkkkkkk.",
	tiro = ".....k...../..k.kyk.k../.kykyyykyk./..kywwwyk../kkywwwwwykk/kyywwwwwyyk/kkywwwwwykk/..kywwwyk../.kykyyykyk./..k.kyk.k../.....k.....",
	caveira = "..kkkkk../.kwwwwwk./kwwwwwwwk/kwkkwkkwk/kwkkwkkwk/kwwwkwwwk/.kwwwwwk./.kwkwkwk./..kkkkk..",
	c_kit = "...kkkkk.../...k...k.../kkkkkkkkkkk/kggggwggggk/kgggwwwgggk/kggggwggGGk/kgggGGGGGGk/kkkkkkkkkkk",
	c_bandagem = ".kkkkkkk../kwwwwwwnk./kwwrrwwnk./kwrrrrwnkk/kwwrrwwnwk/kwwwwwwnwk/.kkkkkkkk.",
	c_remedio = ".kkkkk./.kwnwk./kkkkkkk/khoooOk/kwwrwnk/kwrrrnk/kwwrwnk/khoooOk/.kkkkk.",
	alvo = "...k.../...k.../......./kk.r.kk/......./...k.../...k...",
} :: { [string]: string }

type Letra = { w: number, p: { { number } } } -- p: pixels {x, y}, y = 0 no topo da maiúscula
type Peca = { x: number, y: number, w: number, h: number, corte: Rect? }
local letras: { [string]: Letra } = {}
local pecas: { [string]: Peca } = {}
local conteudo: any = nil
local tentou = false

local function lerLetras()
	for linha in string.gmatch(LETRAS, "[^\n]+") do
		local ch, d = string.match(linha, "^(%S+) (%S+)$")
		if not ch or not d then continue end
		local p, y, w = {}, 0, 0
		for l in string.gmatch(d, "[^/]+") do
			w = #l
			for x = 1, #l do if string.sub(l, x, x) == "#" then table.insert(p, { x - 1, y }) end end
			y += 1
		end
		letras[ch] = { w = w, p = p }
	end
	letras[" "] = { w = 3, p = {} }
	for item in string.gmatch(ACENTUADAS, "%S+") do
		local ch, base, ac = string.sub(item, 1, 2), string.sub(item, 3, 3), string.sub(item, 4, 4)
		local b = letras[base]
		local p, w = {}, b.w
		for _, q in b.p do if not (base == "i" and q[2] == 0) then table.insert(p, { q[1], q[2] }) end end
		if ac == "," then
			table.insert(p, { w // 2, 7 })
			table.insert(p, { w // 2 - 1, 8 })
		else
			local a = ACENTOS[ac]
			local d = math.ceil((w - #a[1]) / 2 - 0.5)
			if d < 0 then
				for _, q in p do q[1] -= d end
				w -= d
				d = 0
			end
			local topo = if base == string.upper(base) then -3 else -1
			for i, l in a do
				for x = 1, #l do if string.sub(l, x, x) == "#" then table.insert(p, { d + x - 1, topo + i - 1 }) end end
			end
		end
		letras[ch] = { w = w, p = p }
	end
end
lerLetras()

-- ===== a paleta e o desenho de cada peça =====
local CT, PERG = "#3b2219", "#f4e1b6"
local BOTOES = { -- claro, base, escuro
	ouro = { "#ffe08a", "#f2b840", "#c98524" }, verde = { "#c2dc7e", "#8fb84c", "#5f8a31" }, papel = { "#fff0c8", "#e9cc94", "#b98a50" },
	verm = { "#f59a80", "#d9553f", "#a1302a" }, off = { "#d9cdb4", "#bfae90", "#94846a" },
} :: { [string]: { string } }
FolhaUI.BOTOES = BOTOES
local TITULO = { "#fff3b8", "#ffd45e", "#f0a83a", "#cf7a28" }
-- cor lisa do plano B: fundo e contorno
local LISO = {
	painel = { PERG, "#96592d" }, cartao = { "#fbeecb", "#b98a50" }, cartaoSel = { "#fbeecb", "#f2b840" }, fundo = { "#ead09c", "#b98a50" },
	espaco = { "#e3c58d", "#b98a50" }, espacoSel = { "#e3c58d", "#f2b840" }, espacoTranca = { "#cdb27d", "#b98a50" }, chapa = { PERG, "#96592d" },
	etiqueta = { "#d9553f", CT }, tecla = { "#fff6dc", CT }, abaSim = { PERG, CT }, abaNao = { "#bf7f41", CT }, abaSimL = { PERG, CT }, abaNaoL = { "#bf7f41", CT }, trilho = { "#6d4024", CT },
	selo = { "#fbeecb", CT }, seloCrit = { "#fbeecb", "#d9553f" }, tinta = { "#ffffff", CT },
} :: { [string]: { string } }
for n, c in BOTOES do
	LISO["bt_" .. n] = { c[2], CT }
	LISO["bt_" .. n .. "_a"] = { c[3], CT }
end

type Pinta = (x: number, y: number, w: number, h: number, cor: string) -> ()
-- retângulo com os cantos cortados em degraus
local function rc(r: Pinta, x: number, y: number, w: number, h: number, cor: string, n: number)
	for i = 0, n - 1 do
		local d = n - i
		r(x + d, y + i, w - 2 * d, 1, cor)
		r(x + d, y + h - 1 - i, w - 2 * d, 1, cor)
	end
	r(x, y + n, w, h - 2 * n, cor)
end

type Desenho = { nome: string, w: number, h: number, corte: Rect?, d: (Pinta) -> () }
local function desenhos(): { Desenho }
	local L: { Desenho } = {}
	-- e, t, d, b: quanto fica sem esticar de cada lado
	local function peca(nome: string, w: number, h: number, e: number, t: number, d: number, b: number, f: (Pinta) -> ())
		table.insert(L, { nome = nome, w = w, h = h, corte = Rect.new(e, t, w - d, h - b), d = f })
	end
	peca("painel", 17, 17, 7, 7, 7, 7, function(r)
		rc(r, 0, 0, 17, 17, CT, 2); rc(r, 1, 1, 15, 15, "#96592d", 1)
		r(2, 1, 13, 1, "#dda35c"); r(1, 2, 1, 13, "#bf7f41"); r(2, 15, 13, 1, "#6d4024"); r(15, 2, 1, 13, "#6d4024"); r(2, 3, 13, 1, "#6d4024")
		r(4, 4, 9, 9, CT); r(5, 5, 7, 7, PERG); r(5, 5, 7, 1, "#e6cb95"); r(5, 5, 1, 7, "#e6cb95")
		for _, a in { { 1, 1 }, { 11, 1 }, { 1, 11 }, { 11, 11 } } do
			rc(r, a[1], a[2], 5, 5, CT, 1)
			r(a[1] + 1, a[2] + 1, 3, 3, "#f2b840"); r(a[1] + 1, a[2] + 1, 2, 1, "#fff0b0"); r(a[1] + 3, a[2] + 3, 1, 1, "#c98524")
		end
	end)
	for nome, borda in { cartao = "#b98a50", cartaoSel = "#f2b840" } :: { [string]: string } do
		peca(nome, 7, 7, 3, 3, 3, 3, function(r)
			rc(r, 0, 0, 7, 7, borda, 1); r(1, 1, 5, 5, "#fbeecb"); r(1, 5, 5, 1, "#e6cb95")
			if nome == "cartaoSel" then r(1, 1, 5, 1, borda); r(1, 5, 5, 1, borda); r(1, 1, 1, 5, borda); r(5, 1, 1, 5, borda) end
		end)
	end
	peca("fundo", 5, 5, 2, 2, 2, 2, function(r) rc(r, 0, 0, 5, 5, "#b98a50", 1); r(1, 1, 3, 3, "#ead09c") end)
	for cor, c in BOTOES do
		peca("bt_" .. cor, 9, 12, 3, 4, 3, 5, function(r)
			rc(r, 0, 0, 9, 12, CT, 2); r(1, 8, 7, 2, c[3]); r(2, 10, 5, 1, c[3])
			rc(r, 1, 1, 7, 8, c[2], 1); r(2, 1, 5, 1, c[1]); r(1, 2, 1, 6, c[1])
		end)
		peca("bt_" .. cor .. "_a", 9, 12, 3, 6, 3, 4, function(r)
			rc(r, 0, 2, 9, 10, CT, 2); rc(r, 1, 3, 7, 8, c[3], 1)
		end)
	end
	for _, nome in { "espaco", "espacoSel", "espacoTranca" } do
		peca(nome, 9, 9, 4, 4, 4, 4, function(r)
			local tr, sel = nome == "espacoTranca", nome == "espacoSel"
			local sombra = if tr then "#b89a64" else "#cfa968"
			rc(r, 0, 0, 9, 9, if sel then CT else "#b98a50", 1)
			r(1, 1, 7, 7, if tr then "#cdb27d" else "#e3c58d"); r(1, 1, 7, 1, sombra); r(1, 1, 1, 7, sombra)
			if not tr then r(1, 7, 7, 1, "#fbeecb") end
			if sel then r(1, 1, 7, 2, "#f2b840"); r(1, 6, 7, 2, "#f2b840"); r(1, 1, 2, 7, "#f2b840"); r(6, 1, 2, 7, "#f2b840") end
		end)
	end
	peca("trilho", 5, 8, 2, 2, 2, 2, function(r) rc(r, 0, 0, 5, 8, CT, 1); r(1, 1, 3, 6, "#6d4024") end)
	for nome, borda in { selo = CT, seloCrit = "#d9553f" } :: { [string]: string } do
		peca(nome, 13, 12, 4, 4, 4, 4, function(r) rc(r, 0, 0, 13, 12, borda, 2); rc(r, 1, 1, 11, 10, "#fbeecb", 1) end)
	end
	peca("chapa", 11, 11, 4, 4, 4, 4, function(r)
		rc(r, 0, 0, 11, 11, CT, 2); rc(r, 1, 1, 9, 9, "#96592d", 1); r(2, 1, 7, 1, "#dda35c"); r(2, 9, 7, 1, "#6d4024"); rc(r, 3, 3, 5, 5, PERG, 1)
	end)
	peca("etiqueta", 7, 7, 3, 3, 3, 3, function(r) rc(r, 0, 0, 7, 7, CT, 1); r(1, 1, 5, 5, "#d9553f"); r(1, 1, 5, 1, "#f59a80"); r(1, 5, 5, 1, "#a1302a") end)
	peca("tecla", 5, 7, 2, 2, 2, 3, function(r) rc(r, 0, 0, 5, 7, CT, 1); r(1, 1, 3, 4, "#fff6dc"); r(1, 5, 3, 1, "#c9a872") end)
	for nome, c in { abaSim = { PERG, "#fff6dc" }, abaNao = { "#bf7f41", "#dda35c" } } :: { [string]: { string } } do -- sem borda embaixo: encosta no painel
		peca(nome, 7, 8, 3, 3, 3, 1, function(r)
			r(2, 0, 3, 1, CT); r(1, 1, 5, 1, CT); r(0, 2, 7, 6, CT); r(2, 1, 3, 1, c[2]); r(1, 2, 5, 6, c[1])
		end)
		peca(nome .. "L", 8, 7, 3, 3, 1, 3, function(r) -- deitada: encosta no lado esquerdo do painel
			r(0, 2, 1, 3, CT); r(1, 1, 1, 5, CT); r(2, 0, 6, 7, CT); r(1, 2, 1, 3, c[1]); r(2, 1, 6, 5, c[1]); r(2, 1, 6, 1, c[2])
		end)
	end
	-- moldura branca por dentro: pinta com ImageColor3 (raridades, amostras de cor)
	peca("tinta", 5, 5, 2, 2, 2, 2, function(r) rc(r, 0, 0, 5, 5, CT, 1); r(1, 1, 3, 3, "#ffffff") end)
	-- ícones
	for nome, d in ICONES do
		local linhas = string.split(d, "/")
		local w = 0
		for _, l in linhas do w = math.max(w, #l) end
		table.insert(L, { nome = "ic_" .. nome, w = w, h = #linhas, d = function(r)
			for y, l in linhas do
				for x = 1, #l do
					local c = PAL[string.sub(l, x, x)]
					if c then r(x - 1, y - 1, 1, 1, c) end
				end
			end
		end })
	end
	-- letras: "l_" branca, "c_" branca com contorno (o contorno fica escuro mesmo pintada). Caixa: -3 a 8 de altura
	for ch, g in letras do
		if g.w == 0 or ch == " " then continue end
		table.insert(L, { nome = "l_" .. ch, w = g.w, h = 12, d = function(r) for _, q in g.p do r(q[1], q[2] + 3, 1, 1, "#ffffff") end end })
		table.insert(L, { nome = "c_" .. ch, w = g.w + 2, h = 14, d = function(r)
			for _, q in g.p do r(q[1], q[2] + 3, 3, 3, CT) end
			for _, q in g.p do r(q[1] + 1, q[2] + 4, 1, 1, "#ffffff") end
		end })
	end
	return L
end

-- letreiro do jogo: a letra de 7 pixels aumentada 3 ou 4 vezes alisando os degraus (Scale3x / Scale2x duas vezes)
type Mapa = { { number } }
local function aumentar(m: Mapa, f: number): Mapa
	local h, w = #m, #m[1]
	local function q(y: number, x: number): number return if m[y] then m[y][x] or 0 else 0 end
	local o: Mapa = {}
	for y = 1, h * f do o[y] = table.create(w * f, 0) end
	for y = 1, h do
		for x = 1, w do
			local e, b, d, l, k = q(y, x), q(y - 1, x), q(y, x - 1), q(y, x + 1), q(y + 1, x)
			local r = table.create(9, e)
			if b ~= k and d ~= l then
				if f == 2 then
					r = { if d == b then d else e, if b == l then l else e, if d == k then d else e, if k == l then l else e }
				else
					local A, C, G, I = q(y - 1, x - 1), q(y - 1, x + 1), q(y + 1, x - 1), q(y + 1, x + 1)
					r = { if d == b then d else e, if (d == b and e ~= C) or (b == l and e ~= A) then b else e, if b == l then l else e,
						if (d == b and e ~= G) or (d == k and e ~= A) then d else e, e, if (b == l and e ~= I) or (k == l and e ~= C) then l else e,
						if d == k then d else e, if (d == k and e ~= I) or (k == l and e ~= G) then k else e, if k == l then l else e }
				end
			end
			for i = 0, f * f - 1 do o[(y - 1) * f + i // f + 1][(x - 1) * f + i % f + 1] = r[i + 1] end
		end
	end
	return o
end

local function letreiro(nome: string, txt: string, f: number): Desenho
	local W = FolhaUI.largura(txt)
	local m: Mapa = {}
	for y = 1, 7 do m[y] = table.create(W, 0) end
	local cx, retos = 0, {}
	for _, cod in utf8.codes(txt) do
		local ch = utf8.char(cod)
		local g = letras[ch]
		for _, q in g.p do m[q[2] + 1][cx + q[1] + 1] = 1 end
		if string.find("DFEBPR", ch, 1, true) then table.insert(retos, cx) end
		cx += g.w + 1
	end
	m = if f == 4 then aumentar(aumentar(m, 2), 2) else aumentar(m, 3)
	for _, x in retos do -- cantos retos: o D não vira O
		for j = 1, f do for i = 1, f do m[j][x * f + i] = 1; m[6 * f + j][x * f + i] = 1 end end
	end
	return { nome = nome, w = W * f + 5, h = 7 * f + 5, d = function(r)
		for y, l in m do for x, v in l do if v == 1 then r(x - 1, y, 5, 5, CT); r(x, y - 1, 3, 1, CT) end end end
		for y, l in m do
			for x, v in l do
				if v ~= 1 then continue end
				local k = (y - 1) / (7 * f)
				local topo = y == 1 or m[y - 1][x] ~= 1
				r(x + 1, y + 1, 1, 1, if topo then TITULO[1] elseif k < 0.5 then TITULO[2] elseif k < 0.8 then TITULO[3] else TITULO[4])
			end
		end
	end }
end

-- arruma as peças em prateleiras (mais altas primeiro) com 1 pixel de folga e pinta no buffer
local function pintar(): buffer
	local L = desenhos()
	for _, t in { { "fim", "FIM DO" }, { "mundo", "MUNDO" } } do
		table.insert(L, letreiro("titulo_" .. t[1], t[2], 4))
		table.insert(L, letreiro("titulo_" .. t[1] .. "_p", t[2], 3))
	end
	table.sort(L, function(a, b) return if a.h ~= b.h then a.h > b.h else a.nome < b.nome end)
	local b = buffer.create(LADO * LADO * 4)
	local cores: { [string]: number } = {}
	local x0, y0, alt = 1, 1, 0
	for _, p in L do
		if x0 + p.w + 1 > LADO then
			x0, y0, alt = 1, y0 + alt + 1, 0
		end
		alt = math.max(alt, p.h)
		assert(y0 + p.h < LADO, "folha da interface cheia")
		local ox, oy = x0, y0
		p.d(function(x, y, w, h, cor)
			local v = cores[cor]
			if not v then
				local c = Color3.fromHex(cor)
				v = math.round(c.R * 255) + math.round(c.G * 255) * 256 + math.round(c.B * 255) * 65536 + 4278190080
				cores[cor] = v
			end
			for j = math.max(y, 0), math.min(y + h, p.h) - 1 do
				for i = math.max(x, 0), math.min(x + w, p.w) - 1 do buffer.writeu32(b, ((oy + j) * LADO + ox + i) * 4, v) end
			end
		end)
		pecas[p.nome] = { x = ox, y = oy, w = p.w, h = p.h, corte = p.corte }
		x0 += p.w + 1
	end
	return b
end

-- a folha existe? (na primeira chamada desenha; se falhar uma vez, não tenta de novo)
function FolhaUI.pronta(): boolean
	if tentou then return conteudo ~= nil end
	tentou = true
	local ok, erro = pcall(function()
		local tam = Vector2.new(LADO, LADO)
		local img = (AssetService :: any):CreateEditableImage({ Size = tam })
		if not img then error("sem memória para a folha") end
		img:WritePixelsBuffer(Vector2.zero, tam, pintar())
		conteudo = (Content :: any).fromObject(img)
	end)
	if not ok then
		conteudo = nil
		warn(`[FolhaUI] interface em cor lisa: {erro}`)
	end
	return conteudo ~= nil
end

function FolhaUI.liso(nome: string): (Color3, Color3)
	local c = LISO[nome] or LISO.fundo
	return Color3.fromHex(c[1]), Color3.fromHex(c[2])
end

local function apontar(i: ImageLabel, nome: string)
	local p = pecas[nome]
	if not p then return end
	i.ImageRectOffset = Vector2.new(p.x, p.y)
	i.ImageRectSize = Vector2.new(p.w, p.h)
	if p.corte then i.SliceCenter = p.corte end
end

local function imagem(nome: string, pai: Instance?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	i.ResampleMode = Enum.ResamplerMode.Pixelated
	local img = i :: any
	img.ImageContent = conteudo
	apontar(i, nome)
	i.Parent = pai
	return i
end

-- veste `g` com uma peça de 9 fatias (filho "Pele", atrás dos outros filhos). Chamar de novo troca a peça.
function FolhaUI.vestir(g: GuiObject, nome: string, cor: Color3?)
	if not FolhaUI.pronta() then
		local fundo, borda = FolhaUI.liso(nome)
		g.BackgroundColor3 = cor or fundo
		g.BackgroundTransparency = 0
		g.BorderSizePixel = 0
		local s = g:FindFirstChild("PeleLisa") :: UIStroke?
		if not s then
			local novo = Instance.new("UIStroke")
			novo.Name = "PeleLisa"
			novo.Thickness = 2
			novo.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			novo.Parent = g
			s = novo
		end
		(s :: UIStroke).Color = borda
		return
	end
	local p = g:FindFirstChild("Pele") :: ImageLabel?
	if not p then
		local novo = imagem(nome)
		novo.Name = "Pele"
		novo.Size = UDim2.fromScale(1, 1)
		novo.ZIndex = 0
		novo.ScaleType = Enum.ScaleType.Slice
		novo.SliceScale = PX
		novo.Parent = g
		g.BackgroundTransparency = 1
		p = novo
	else
		apontar(p, nome)
	end
	if cor then (p :: ImageLabel).ImageColor3 = cor end
end

-- mede um texto em pixels do desenho; nil se alguma letra não existe na folha
function FolhaUI.medir(txt: string): number?
	local w = -1
	for _, cod in utf8.codes(txt) do
		local g = letras[utf8.char(cod)]
		if not g then return nil end
		w += g.w + 1
	end
	return math.max(w, 0)
end
function FolhaUI.largura(txt: string): number return FolhaUI.medir(txt) or 6 * (utf8.len(txt) or #txt) end

function FolhaUI.tamanhoIcone(nome: string, px: number?): Vector2
	local d = ICONES[nome]
	if not d then return Vector2.zero end
	local linhas, w = string.split(d, "/"), 0
	for _, l in linhas do w = math.max(w, #l) end
	return Vector2.new(w, #linhas) * (px or PX)
end

-- ícone centrado no ponto `pos`. No plano B são Frames, um por trecho da mesma cor
function FolhaUI.icone(pai: Instance, nome: string, pos: UDim2, px: number?): GuiObject
	local e = px or PX
	local tam = FolhaUI.tamanhoIcone(nome, e)
	local g: GuiObject
	if FolhaUI.pronta() then
		g = imagem("ic_" .. nome)
	else
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		for y, l in string.split(ICONES[nome] or "", "/") do
			local x = 1
			while x <= #l do
				local c, n = string.sub(l, x, x), 1
				while string.sub(l, x + n, x + n) == c do n += 1 end
				if PAL[c] then
					local q = Instance.new("Frame")
					q.BorderSizePixel = 0
					q.Position = UDim2.fromOffset((x - 1) * e, (y - 1) * e)
					q.Size = UDim2.fromOffset(n * e, e)
					q.BackgroundColor3 = Color3.fromHex(PAL[c])
					q.Parent = f
				end
				x += n
			end
		end
		g = f
	end
	g.Name = "Icone"
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = pos
	g.Size = UDim2.fromOffset(tam.X, tam.Y)
	g.Parent = pai
	return g
end

-- letreiro "FIM DO" / "MUNDO" (peca "titulo_fim", "titulo_mundo", com "_p" para o menor); nil no plano B
function FolhaUI.letreiro(pai: Instance, nome: string): ImageLabel?
	if not FolhaUI.pronta() then return nil end
	local i = imagem("titulo_" .. nome, pai)
	local p = pecas["titulo_" .. nome]
	i.Size = UDim2.fromOffset(p.w * PX, p.h * PX)
	return i
end

local function escalaDe(g: Instance): number
	local s, i = 1, g :: Instance?
	while i and i:IsA("GuiObject") do
		local u = i:FindFirstChildOfClass("UIScale")
		if u and u.Scale > 0 then s *= u.Scale end
		i = i.Parent
	end
	return s
end

local function quebrar(txt: string, larg: number): { string }
	local r = {}
	for _, par in string.split(txt, "\n") do
		local l = ""
		for _, p in string.split(par, " ") do
			local n = if l == "" then p else l .. " " .. p
			if l ~= "" and FolhaUI.largura(n) > larg then
				table.insert(r, l)
				l = p
			else
				l = n
			end
		end
		table.insert(r, l)
	end
	return r
end

-- Escreve o .Text de um TextLabel/TextButton com as letras da folha e acompanha Text, TextColor3, TextTransparency e
-- tamanho. O texto continua na propriedade (MaxVisibleGraphemes = 0 só esconde a letra normal). As peças são
-- reaproveitadas: mudar o texto nunca destrói nada e só cria se ele ficar mais comprido que todos os anteriores.
-- Letra que não existe, ou texto que não cabe na largura: cai na fonte normal, num TextLabel filho.
-- `normalSempre`: letra normal mesmo com a folha (painéis com centenas de botões). Atributos lidos: "Icone" (nome do ícone antes do texto) e "Apertado" (desce 2 pixels do desenho).
local PASSO_LINHA = 11
function FolhaUI.letras(t: TextLabel | TextButton, px: number?, contorno: boolean?, dy: number?, normalSempre: boolean?)
	local e = px or PX
	local g = t :: any
	local cheia = FolhaUI.pronta() and not normalSempre
	g.Font = FolhaUI.FONTE
	g.TextSize = 8 * e
	local caixa = Instance.new("Frame")
	caixa.Name = "Letras"
	caixa.BackgroundTransparency = 1
	caixa.ZIndex = 2
	caixa.Parent = t
	g.MaxVisibleGraphemes = 0
	local pool: { ImageLabel } = {}
	local usados = 0
	local normal: TextLabel? = nil
	local traco: UIStroke? = nil
	local icone: GuiObject? = nil
	local nomeIcone = ""

	local function pintarCor()
		local cor, tr = g.TextColor3, g.TextTransparency
		for i = 1, usados do
			pool[i].ImageColor3 = cor
			pool[i].ImageTransparency = tr
		end
		if normal then
			normal.TextColor3 = cor
			normal.TextTransparency = tr
			if traco then traco.Transparency = tr end
		end
	end

	local function arrumar()
		local txt: string = g.Text
		local quer = t:GetAttribute("Icone") or ""
		if quer ~= nomeIcone then
			if icone then icone:Destroy() end
			nomeIcone = quer :: string
			icone = if nomeIcone ~= "" then FolhaUI.icone(caixa, nomeIcone, UDim2.new(), e) else nil
		end
		local tamIc = if icone then FolhaUI.tamanhoIcone(nomeIcone, e) else Vector2.zero
		local vao = if icone and txt ~= "" then 3 * e else 0
		-- largura disponível (0 = ainda não sei)
		local S: UDim2 = g.Size
		local larg = if S.X.Scale == 0 then S.X.Offset else math.round(g.AbsoluteSize.X / escalaDe(t))
		if g.AutomaticSize ~= Enum.AutomaticSize.None then larg = 0 end
		local cabe = if larg > 0 then larg - tamIc.X - vao else math.huge
		local linhas: { string } = if cheia then (if g.TextWrapped and larg > 0 then quebrar(txt, cabe // e) else string.split(txt, "\n")) else {}
		local maior, serve = 0, cheia
		for _, l in linhas do
			local w = FolhaUI.medir(l)
			if not w then serve = false; break end
			maior = math.max(maior, w)
		end
		if maior * e > cabe + 2 then serve = false end
		local alt = if serve then ((#linhas - 1) * PASSO_LINHA + 7) * e else tamIc.Y
		local xa: Enum.TextXAlignment, ya: Enum.TextYAlignment = g.TextXAlignment, g.TextYAlignment
		local ax = if xa == Enum.TextXAlignment.Left then 0 elseif xa == Enum.TextXAlignment.Right then 1 else 0.5
		local ay = if ya == Enum.TextYAlignment.Top then 0 elseif ya == Enum.TextYAlignment.Bottom then 1 else 0.5
		local desce = (dy or 0) * e + (if t:GetAttribute("Apertado") then 3 * e else 0)
		local n = 0
		if serve then
			local W = maior * e + tamIc.X + vao
			caixa.AnchorPoint = Vector2.new(ax, ay)
			caixa.Position = UDim2.new(ax, 0, ay, (if ay == 0 then 3 * e elseif ay == 1 then -2 * e else 0) + desce)
			caixa.Size = UDim2.fromOffset(W, alt)
			local pre, folga = if contorno then "c_" else "l_", if contorno then 1 else 0
			for i, l in linhas do
				local x = tamIc.X // e + vao // e + math.floor((maior - FolhaUI.largura(l)) * ax)
				local y = (i - 1) * PASSO_LINHA
				for _, cod in utf8.codes(l) do
					local ch = utf8.char(cod)
					local L = letras[ch]
					if ch ~= " " then
						n += 1
						local im = pool[n]
						if not im then
							im = imagem(pre .. ch, caixa)
							pool[n] = im
						else
							apontar(im, pre .. ch)
							im.Visible = true
						end
						im.Position = UDim2.fromOffset((x - folga) * e, (y - 3 - folga) * e)
						im.Size = UDim2.fromOffset((L.w + 2 * folga) * e, (12 + 2 * folga) * e)
					end
					x += L.w + 1
				end
			end
		else
			caixa.AnchorPoint = Vector2.zero
			caixa.Position = UDim2.fromOffset(0, desce)
			caixa.Size = UDim2.fromScale(1, 1)
			if not normal then
				local novo = Instance.new("TextLabel")
				novo.Name = "Normal"
				novo.BackgroundTransparency = 1
				novo.Font = FolhaUI.FONTE
				novo.TextScaled = true
				novo.ZIndex = 2
				local lim = Instance.new("UITextSizeConstraint")
				lim.MaxTextSize = if normalSempre then 12 else 8 * e
				lim.MinTextSize = 8
				lim.Parent = novo
				if contorno then
					local s = Instance.new("UIStroke")
					s.Color = Color3.fromHex(CT)
					s.Thickness = 1.5
					s.Parent = novo
					traco = s
				end
				novo.Parent = caixa
				normal = novo
			end
			local nl = normal :: TextLabel
			nl.Text = txt
			nl.TextWrapped = g.TextWrapped
			nl.TextXAlignment = xa
			nl.TextYAlignment = ya
			local mx, my = if t:IsA("TextButton") then 6 else 0, if t:IsA("TextButton") then 4 else 0 -- botão: longe da borda
			nl.Position = UDim2.fromOffset(tamIc.X + vao + mx, my - (dy or 0))
			nl.Size = UDim2.new(1, -tamIc.X - vao - 2 * mx, 1, -2 * my)
		end
		for i = n + 1, usados do pool[i].Visible = false end
		usados = n
		if normal then normal.Visible = not serve end
		if icone then
			icone.Position = if serve or txt == ""
				then UDim2.new(if txt == "" and not serve then 0.5 else 0, if txt == "" and not serve then 0 else tamIc.X // 2, 0.5, 0)
				else UDim2.new(0, tamIc.X // 2 + 4, 0.5, 0)
		end
		pintarCor()
	end
	arrumar()
	for _, prop in { "Text", "TextXAlignment", "Size" } do t:GetPropertyChangedSignal(prop):Connect(arrumar) end
	for _, prop in { "TextColor3", "TextTransparency" } do t:GetPropertyChangedSignal(prop):Connect(pintarCor) end
	for _, a in { "Icone", "Apertado" } do t:GetAttributeChangedSignal(a):Connect(arrumar) end
	if g.Size.X.Scale ~= 0 then t:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrumar) end
end

return FolhaUI
