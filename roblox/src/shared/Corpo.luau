--!strict
-- O corpo dos personagens. Jogadores e zumbis são R15 em blocos (cotovelo, punho, joelho e tornozelo dobram) com as MESMAS medidas
-- do R6 quadrado de antes. As poses do jogo (PosesArma, AnimCorpo) continuam pensadas em "peças
-- inteiras": tronco 2x2x1, braço e perna 1x2x1, no nome e no espaço das partes do R6. Aqui isso vira R15:
--   * Corpo.ancora(char, "Torso" | "Right Arm" | ..., y): em qual parte de verdade soldar e o quadro da peça inteira nela;
--   * Corpo.vestir: cola caixas de roupa/equipamento, cortando no cotovelo e no joelho;
--   * Corpo.junta(char, nome): junta com C0/C1/Transform no espaço das peças inteiras; escrever no ombro resolve o braço todo
--     (a mão vai para a ponta pedida; mais perto que o braço esticado, o cotovelo dobra);
--   * Corpo.pisar / Corpo.coxa: pernas (pé fincado num ponto, ou ângulos de coxa e joelho).
local Types = require(script.Parent.Types)

local Corpo = {}

type V3 = Vector3
export type Segmento = { nome: string, y: number, alto: number } -- y: centro na peça inteira
local V = Vector3.new

-- peça inteira (R6) -> pedaços do R15, de cima para baixo
Corpo.SEGMENTOS = {
	Head = { { nome = "Head", y = 0, alto = 1.5 } },
	Torso = { { nome = "UpperTorso", y = 0.2, alto = 1.6 }, { nome = "LowerTorso", y = -0.8, alto = 0.4 } },
} :: { [string]: { Segmento } }
Corpo.TAMANHO = { Torso = V(2, 2, 1) } :: { [string]: V3 }
local NOME6: { [string]: string } = { Head = "Head", Torso = "Torso", UpperTorso = "Torso", LowerTorso = "Torso" }
for _, l in { "Left", "Right" } do
	Corpo.SEGMENTOS[l .. " Arm"] = { { nome = l .. "UpperArm", y = 0.5, alto = 1 }, { nome = l .. "LowerArm", y = -0.35, alto = 0.7 }, { nome = l .. "Hand", y = -0.85, alto = 0.3 } }
	Corpo.SEGMENTOS[l .. " Leg"] = { { nome = l .. "UpperLeg", y = 0.5, alto = 1 }, { nome = l .. "LowerLeg", y = -0.35, alto = 0.7 }, { nome = l .. "Foot", y = -0.85, alto = 0.3 } }
	for _, m in { l .. " Arm", l .. " Leg" } do
		Corpo.TAMANHO[m] = V(1, 2, 1)
		NOME6[m] = m
		for _, s in Corpo.SEGMENTOS[m] do NOME6[s.nome] = m end
	end
end

-- juntas do R15: nome, parte de cima, parte de baixo (dona da junta), ponto numa e na outra
Corpo.JUNTAS = {
	{ "Root", "HumanoidRootPart", "LowerTorso", V(0, -1, 0), V(0, -0.2, 0) },
	{ "Waist", "LowerTorso", "UpperTorso", V(0, 0.2, 0), V(0, -0.8, 0) },
	{ "Neck", "UpperTorso", "Head", V(0, 0.8, 0), V(0, -0.75, 0) }, -- o ponto na cabeça muda com o tamanho dela
} :: { { any } }
for _, l in { "Left", "Right" } do
	local x = if l == "Right" then 1 else -1
	for _, j in {
		{ l .. "Shoulder", "UpperTorso", l .. "UpperArm", V(x, 0.3, 0), V(-0.5 * x, 0, 0) },
		{ l .. "Elbow", l .. "UpperArm", l .. "LowerArm", V(0, -0.5, 0), V(0, 0.35, 0) },
		{ l .. "Wrist", l .. "LowerArm", l .. "Hand", V(0, -0.35, 0), V(0, 0.15, 0) },
		{ l .. "Hip", "LowerTorso", l .. "UpperLeg", V(0.5 * x, -0.2, 0), V(0, 0.5, 0) },
		{ l .. "Knee", l .. "UpperLeg", l .. "LowerLeg", V(0, -0.5, 0), V(0, 0.35, 0) },
		{ l .. "Ankle", l .. "LowerLeg", l .. "Foot", V(0, -0.35, 0), V(0, 0.15, 0) },
	} :: { { any } } do table.insert(Corpo.JUNTAS, j) end
end

-- ===================== partes =====================
function Corpo.nome6(nome: string): string? return NOME6[nome] end -- "RightHand" -> "Right Arm"
function Corpo.r15(char: Instance): boolean return char:FindFirstChild("UpperTorso") ~= nil end

local function parte(char: Instance, nome: string): BasePart?
	local p = char:FindFirstChild(nome)
	return if p and p:IsA("BasePart") then p else nil
end
-- parte de verdade onde fica a altura `y` da peça inteira, e o quadro da peça inteira visto dela
function Corpo.ancora(char: Instance, nome: string, y: number?): (BasePart?, CFrame)
	local p6 = parte(char, nome)
	local segs = Corpo.SEGMENTOS[nome]
	if p6 or not segs then return p6, CFrame.identity end
	local s = segs[1]
	for _, t in segs do
		if (y or 1) < t.y + t.alto / 2 + 1e-4 then s = t end
	end
	return parte(char, s.nome), CFrame.new(0, -s.y, 0)
end
function Corpo.tronco(char: Instance): BasePart? return (Corpo.ancora(char, "Torso")) end
function Corpo.mao(char: Instance, lado: string): (BasePart?, CFrame) return Corpo.ancora(char, lado .. " Arm", -1) end
-- todos os pedaços de uma peça inteira (no R6, ela mesma)
function Corpo.pedacos(char: Instance, nome: string): { BasePart }
	local p6 = parte(char, nome)
	if p6 then return { p6 } end
	local r: { BasePart } = {}
	if not Corpo.SEGMENTOS[nome] then return r end
	for _, s in Corpo.SEGMENTOS[nome] do
		local p = parte(char, s.nome)
		if p then table.insert(r, p) end
	end
	return r
end

-- cola `lista` (pixels, frente = +Z) na peça inteira `nome`; mn..mx: limites dela em pixels. Caixa que passa do cotovelo ou
-- do joelho é cortada ali e, se dá a volta no membro, ganha um cilindro que tapa a dobra.
local GIRO = CFrame.Angles(0, math.pi, 0)
local function tamanho(p: BasePart, nome: string): V3 return if p.Name == nome then p.Size else Corpo.TAMANHO[nome] end
-- quadro de pixels da peça inteira, para o que é rígido e vai todo na mesma parte (colete, mochila)
function Corpo.quadro(char: Instance, nome: string, mn: V3, mx: V3): (BasePart?, CFrame, V3)
	local p, q = Corpo.ancora(char, nome)
	if not p then return nil, CFrame.identity, Vector3.one end
	local esc = tamanho(p, nome) / (mx - mn)
	return p, p.CFrame * q * GIRO * CFrame.new(-(mn + mx) / 2 * esc), esc
end
export type Criar = (cx: Types.Caixa, quadro: CFrame, esc: V3, ancora: BasePart, pai: Instance) -> Part
function Corpo.vestir(char: Instance, nome: string, lista: { Types.Caixa }, mn: V3, mx: V3, pai: Instance, criar: Criar)
	local p1, q1 = Corpo.ancora(char, nome)
	if not p1 then return end
	local esc = tamanho(p1, nome) / (mx - mn)
	local dentro = GIRO * CFrame.new(-(mn + mx) / 2 * esc)
	local segs = Corpo.SEGMENTOS[nome]
	if not segs or p1.Name == nome then
		for _, cx in lista do criar(cx, p1.CFrame * q1 * dentro, esc, p1, pai) end
		return
	end
	local meio = (mn.Y + mx.Y) / 2
	for _, cx in lista do
		local baixo, cima = (cx.o.Y - meio) * esc.Y, (cx.o.Y + cx.s.Y - meio) * esc.Y
		if cx.mao then -- segurado na mão: não corta no cotovelo
			local p = parte(char, segs[#segs].nome)
			if p then criar(cx, p.CFrame * CFrame.new(0, -segs[#segs].y, 0) * dentro, esc, p, pai) end
			continue
		end
		if nome == "Torso" then -- na cintura não corta: vai inteira para o lado onde está o meio dela
			local p, q = Corpo.ancora(char, nome, (baixo + cima) / 2)
			if p then criar(cx, p.CFrame * q * dentro, esc, p, pai) end
			continue
		end
		for i, s in segs do
			local p = parte(char, s.nome)
			local topo, fundo = if i == 1 then math.huge else s.y + s.alto / 2, if i == #segs then -math.huge else s.y - s.alto / 2
			local a, b = math.max(baixo, fundo), math.min(cima, topo)
			if not p or b - a < 1e-3 then continue end
			local quadro = p.CFrame * CFrame.new(0, -s.y, 0) * dentro
			criar({ o = V(cx.o.X, a / esc.Y + meio, cx.o.Z), s = V(cx.s.X, (b - a) / esc.Y, cx.s.Z), c = cx.c, mat = cx.mat }, quadro, esc, p, pai)
			if i == 2 and cima > topo + 0.05 and cx.s.Z * esc.Z > 0.95 and cx.s.X * esc.X > 0.9 then
				local d = cx.s.Z * 0.98
				local c = criar({ o = V(cx.o.X + 0.02, topo / esc.Y + meio - d * esc.Z / esc.Y / 2, cx.o.Z + cx.s.Z / 2 - d / 2), s = V(cx.s.X - 0.04, d * esc.Z / esc.Y, d), c = cx.c, mat = cx.mat }, quadro, esc, p, pai)
				c.Shape = Enum.PartType.Cylinder
			end
		end
	end
end

-- ===================== contas (sem Instance) =====================
local BRACO, ANTE = 0.5, 1 -- do ombro ao cotovelo e do cotovelo à ponta da mão, na linha do meio do braço
local COXA, CANELA, PE = 1, 0.7, 0.3
Corpo.ALCANCE = math.sqrt(0.25 + 1.5 * 1.5)

local function eixo(cf: CFrame, v: V3): V3 return cf * v - cf.Position end
local function quadro(pos: V3, x: V3, y: V3): CFrame return CFrame.fromMatrix(pos, x, y, x:Cross(y)) end

-- braço: `rel` = tronco -> braço inteiro (a ponta (0,-1,0) é onde a mão vai; o giro é o da mão). Devolve no espaço do tronco o
-- meio do braço de cima, do antebraço e da mão. `deitado` (0..1): cotovelo para o lado, senão ele entra no chão.
function Corpo.dobrarBraco(rel: CFrame, lado: number, deitado: number?): (CFrame, CFrame, CFrame)
	local ombro = V(lado, 0.5, 0)
	local ponta = rel * V(0, -1, 0)
	local d = ponta - ombro
	local D = d.Magnitude
	if D < 0.8 then -- perto demais: encosta o que der
		d = if D > 1e-3 then d.Unit * 0.8 else V(0, 0, -0.8)
		D = 0.8
	elseif D > Corpo.ALCANCE then
		d = d.Unit * Corpo.ALCANCE
		D = Corpo.ALCANCE
	end
	ponta = ombro + d
	local u = d / D
	-- X do braço = eixo da dobra: o meio do braço passa a 0,5 do ombro, e a mão fica no plano dele
	local rx = eixo(rel, V(1, 0, 0))
	local m = rx - u * rx:Dot(u)
	m = if m.Magnitude > 0.05 then m.Unit else (V(0, 1, 0):Cross(u) * -1 + V(1e-3, 0, 0)).Unit
	local sobra = math.clamp((Corpo.ALCANCE - D) / 0.5, 0, 1) -- quanto mais dobrado, mais o cotovelo abre para fora
	local d1 = deitado or 0
	local abre = -lado * (0.45 * sobra * (1 - d1) + 1.35 * d1)
	m = m * math.cos(abre) + u:Cross(m) * math.sin(abre)
	local c = 0.5 * lado / D
	local x = u * c + m * math.sqrt(math.max(0, 1 - c * c))
	local C = ombro + x * (0.5 * lado)
	local t = ponta - C
	local h = math.clamp(t.Magnitude, ANTE - BRACO + 0.01, BRACO + ANTE)
	local baixo = t.Unit
	local frente = x:Cross(baixo)
	local ca = math.clamp((BRACO * BRACO + h * h - ANTE * ANTE) / (2 * BRACO * h), -1, 1)
	local dir = baixo * ca - frente * math.sqrt(1 - ca * ca)
	local E = C + dir * BRACO
	local dir2 = (ponta - E).Unit
	return quadro(C, x, dir * -1), quadro(E + dir2 * 0.35, x, dir2 * -1), CFrame.new(ponta) * (rel - rel.Position) * CFrame.new(0, 0.15, 0)
end

-- perna: quadril em `quadril`, sola em `sola` (mesmo espaço), joelho para `frente`, pé plano. Meio da coxa, da canela e do pé.
function Corpo.dobrarPerna(quadril: V3, sola: V3, frente: V3): (CFrame, CFrame, CFrame)
	local torno = sola + V(0, PE, 0)
	local d = torno - quadril
	local h = math.clamp(d.Magnitude, 0.45, COXA + CANELA)
	local baixo = if d.Magnitude > 1e-3 then d.Unit else V(0, -1, 0)
	local f = frente - baixo * frente:Dot(baixo)
	f = if f.Magnitude > 0.05 then f.Unit else V(0, 1, 0)
	local x = baixo:Cross(f)
	local ca = math.clamp((COXA * COXA + h * h - CANELA * CANELA) / (2 * COXA * h), -1, 1)
	local dir = baixo * ca + f * math.sqrt(1 - ca * ca)
	local J = quadril + dir * COXA
	local T = quadril + baixo * h
	local dir2 = (T - J).Unit
	local z = V(frente.X, 0, frente.Z).Unit * -1
	return quadro(quadril + dir * 0.5, x, dir * -1), quadro(J + dir2 * 0.35, x, dir2 * -1), quadro(T - V(0, 0.15, 0), V(0, 1, 0):Cross(z), V(0, 1, 0))
end

-- ===================== juntas (cliente) =====================
type Reais = { [string]: Motor6D }
local reais: { [Instance]: Reais } = {} -- limpas quando o personagem é destruído
local proxies: { [Instance]: { [string]: any } } = {}

local function reaisDe(char: Instance): Reais?
	local r = reais[char]
	if r then return r end
	local novo: Reais = {}
	for _, j in Corpo.JUNTAS do
		local p = char:FindFirstChild(j[3])
		local m = p and p:FindFirstChild(j[1])
		if not m or not m:IsA("Motor6D") then return nil end -- ainda chegando (streaming) ou não é R15
		novo[j[1]] = m
	end
	reais[char] = novo
	char.Destroying:Once(function()
		reais[char] = nil
		proxies[char] = nil
	end)
	return novo
end
local function por(m: Motor6D, cima: CFrame, baixo: CFrame) -- quadros da parte de cima e da de baixo, no mesmo espaço
	m.Transform = m.C0:Inverse() * cima:Inverse() * baixo * m.C1
end
local MEIO_CIMA, MEIO_BAIXO = CFrame.new(0, 0.2, 0), CFrame.new(0, -0.8, 0) -- UpperTorso e LowerTorso na peça inteira

local function porBraco(r: Reais, l: string, rel: CFrame, deitado: number)
	local a, b, c = Corpo.dobrarBraco(rel, if l == "Right" then 1 else -1, deitado)
	r.Waist.Transform = CFrame.identity -- a pose conta com o tronco inteiriço
	por(r[l .. "Shoulder"], MEIO_CIMA, a)
	por(r[l .. "Elbow"], a, b)
	por(r[l .. "Wrist"], b, c)
end

-- nomes: raiz, pescoco, ombroD, ombroE, quadrilD, quadrilE. C0 * Transform * C1^-1 = peça inteira de cima -> de baixo.
-- No ombro, Transform só se escreve (é o que resolve o braço); nas outras, é o Transform da junta de verdade.
local REAL: { [string]: string } = { raiz = "Root", pescoco = "Neck", quadrilD = "RightHip", quadrilE = "LeftHip" }
function Corpo.junta(char: Instance?, nome: string): any
	if not char then return nil end
	local ja = proxies[char]
	if ja and ja[nome] then return ja[nome] end
	local r = reaisDe(char)
	if not r then return nil end
	local fixo: { [string]: any } = {}
	local ler: () -> CFrame, escrever: (CFrame) -> ()
	if REAL[nome] then
		local m = r[REAL[nome]]
		fixo.C0 = if nome == "raiz" then m.C0 elseif nome == "pescoco" then MEIO_CIMA * m.C0 else MEIO_BAIXO * m.C0
		fixo.C1 = if nome == "raiz" then CFrame.new(0, -0.8, 0) * m.C1 else m.C1
		ler = function() return m.Transform end
		escrever = function(t) m.Transform = t end
	else
		local l, x = if nome == "ombroD" then "Right" else "Left", if nome == "ombroD" then 1 else -1
		local c0, c1 = CFrame.new(x, 0.5, 0), CFrame.new(-0.5 * x, 0.5, 0)
		fixo.C0, fixo.C1 = c0, c1
		local ultimo = CFrame.identity
		ler = function() return ultimo end
		escrever = function(t)
			ultimo = t
			-- o quanto o tronco está deitado (a raiz é sempre escrita antes dos braços)
			local cima = (r.Root.C0 * r.Root.Transform * r.Root.C1:Inverse()).UpVector
			porBraco(r, l, c0 * t * c1:Inverse(), math.clamp((-cima.Z - 0.85) / 0.12, 0, 1))
		end
	end
	local p = setmetatable({}, {
		__index = function(_, k) return if k == "Transform" then ler() else fixo[k] end,
		__newindex = function(_, k, v) if k == "Transform" then escrever(v) end end,
	})
	local tab = proxies[char] or {}
	tab[nome] = p
	proxies[char] = tab
	return p
end

-- ângulos em graus: coxa para a frente, joelho dobrado (canela para trás), perna aberta para fora
function Corpo.coxa(char: Instance, l: string, frente: number, joelho: number?, abre: number?)
	local r = reaisDe(char)
	if not r then return end
	local x = if l == "Right" then 1 else -1
	r[l .. "Hip"].Transform = CFrame.Angles(math.rad(frente), 0, 0) * CFrame.Angles(0, 0, math.rad(abre or 0) * x)
	r[l .. "Knee"].Transform = CFrame.Angles(-math.rad(joelho or 0), 0, 0)
	r[l .. "Ankle"].Transform = CFrame.identity
end

-- pé fincado: `sola` no espaço da raiz (o chão é y = -3); `tronco`: raiz -> tronco inteiro
function Corpo.pisar(char: Instance, l: string, tronco: CFrame, sola: V3)
	local r = reaisDe(char)
	if not r then return end
	local x = if l == "Right" then 1 else -1
	local a, b, c = Corpo.dobrarPerna(tronco * V(0.5 * x, -1, 0), sola, V(0, 0, -1))
	por(r[l .. "Hip"], tronco * MEIO_BAIXO, a)
	por(r[l .. "Knee"], a, b)
	por(r[l .. "Ankle"], b, c)
end
-- os dois pés no chão, separados `passo` para a frente e para trás (positivo: o direito atrás)
function Corpo.plantar(char: Instance, tronco: CFrame, passo: number?)
	Corpo.pisar(char, "Right", tronco, V(0.5, -3, passo or 0))
	Corpo.pisar(char, "Left", tronco, V(-0.5, -3, -(passo or 0)))
end
-- junta de verdade (para mexer em cima da animação do Roblox): "RightShoulder", "LeftElbow"...
function Corpo.real(char: Instance, nome: string): Motor6D?
	local r = reaisDe(char)
	return r and r[nome]
end
-- larga tudo: volta para a animação do Roblox
function Corpo.soltar(char: Instance)
	local r = reaisDe(char)
	if not r then return end
	for _, m in r do m.Transform = CFrame.identity end
end

return Corpo
