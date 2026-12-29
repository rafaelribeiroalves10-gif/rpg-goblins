--!strict
-- Animações do corpo de TODOS os personagens (fora as das armas), em cima do que o Roblox e o EfeitosArma fazem:
--   bebendo: a mão direita leva a garrafa (ou a caneca do poço) até a boca e a cabeça inclina para trás;
--   comendo: cada comida do seu jeito (lata: puxa o anel e bebe o caldo; barra: desembrulha; maçã; bolacha), com
--            mordidas com tranco, mastigando e engolindo (a comida diminui a cada uma);
--   rolamento (tecla C): volta inteira para a frente em bola, arma junto ao peito, levanta com um passo;
--   deitado (tecla Z): de bruços, pernas abertas; rastejando alterna braços e pernas (armado: ver EfeitosArma);
--   cansado: parado e sem arma, curva o tronco com as mãos nas coxas, ofegando; andando ou armado, só inclina e
--            respira pesado. Sai fumacinha de respiração;
--   andando/correndo (todos): o corpo inclina para a frente com a velocidade e a aceleração (arranca: inclina mais;
--            freia: joga para trás), deita para dentro das curvas e para o lado do passo; as pernas ficam retas
--            (o quadril desfaz a inclinação); armado andando de lado/diagonal, as pernas giram para o lado do passo
--            (o tronco continua apontando a arma); no pouso de um pulo/queda o corpo desce e volta; correndo sem
--            arma, os braços balançam mais (ver Locomocao e NOTAS_JOGABILIDADE.md);
--   vasculhando um carro: debruçado para dentro pela porta, as duas mãos remexendo;
--   craftando (CraftReceita/CraftFim do servidor): na bancada, curvado sobre o tampo com o martelo na direita batendo
--            na peça que a esquerda segura (pausa para ajeitar a cada 4 golpes; faíscas ou serragem a cada batida);
--            sem bancada, as duas mãos na frente do peito puxando/amarrando (fiapos de pano);
--   sons e partículas das ações (mordida, gole, tampa, zíper, pano rasgando, martelo; migalhas, gotas, fiapos) pelo
--   Controllers/Audio e Controllers/Particulas, cada momento uma vez por ação;
--   se tratando: bandagem (braço esquerdo na frente e a mão direita dá voltas com o rolo, que vai acabando),
--                analgésico (frasco à boca e a cabeça joga para trás para engolir), kit (baixa a arma, abre o zíper,
--                injeta na coxa com tranco de dor, enfaixa o antebraço, puxa o nó com os dentes e respira aliviado);
--   enchendo um galão (Enchendo do servidor): põe no chão, pega o bico da bomba, enche, devolve, fecha e ergue (a conta é do
--             Shared/AnimGalao; galão, bico e mangueira são do Controllers/GalaoNaMao);
--   sangrando: gotas de sangue caem do corpo e mancham o chão (mais rápido quando é forte);
--   pouca vida: anda mancando (o corpo cai para um lado a cada passo);
--   infecção: antibiótico (cápsula à boca), soro (injeta no braço esquerdo), tosse (curva o corpo com a mão na
--             boca e solta gotinhas) e, no estágio terminal, tremedeira;
--   frio: fumacinha de respiração; frio forte: o corpo treme e, parado sem arma, abraça o próprio corpo;
--   calor forte: gotas de suor pingando da cabeça;
--   na metralhadora da viatura: em pé no meio do anel (pernas retas por cima do "sentado"), o corpo gira junto com a
--   arma, as mãos nas manoplas e a cabeça acompanhando a altura da mira;
--   dirigindo (viatura, caminhões, moto): as mãos no volante ou no guidão, acompanhando o giro, e os pés no assoalho ou
--   nas pedaleiras (contas em Shared/PosesVeiculo). Com arma na mão, a direita fica com ela e só a esquerda segura.
-- Chamado pelo EfeitosArma no fim de cada quadro (depois das poses de arma), com a lista de quem está posado.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: ModuleScript) :: any
local PorteModelo = require(Shared:WaitForChild("PorteModelo") :: ModuleScript) :: any
local PosesArma = require(Shared:WaitForChild("PosesArma") :: ModuleScript) :: any

local PosesVeiculo = require(Shared:WaitForChild("PosesVeiculo") :: ModuleScript) :: any

local AnimCorpo = {}

local rgb = Color3.fromRGB
local POSE0 = PosesArma.criar(0, Vector3.new(1.5, -1, 0), Vector3.new(-1.5, -1, 0)) -- de pé, braços caídos
local DESCANSO_D, DESCANSO_E = Vector3.new(1.5, -1, 0), Vector3.new(-1.5, -1, 0)
local BOCA = Vector3.new(0.2, 1.3, -0.75)
local PIVO_D, PIVO_E = Vector3.new(-0.5, 0.5, 0), Vector3.new(0.5, 0.5, 0)
local MetralhadoraModelo = require(Shared:WaitForChild("MetralhadoraModelo") :: ModuleScript) :: any
local Locomocao = require(script.Parent:WaitForChild("Locomocao") :: ModuleScript) :: any -- inclinação, pouso, giro
local Receitas = require(Shared:WaitForChild("Receitas") :: ModuleScript) :: any
local Audio = require(script.Parent:WaitForChild("Audio") :: ModuleScript) :: any
local TexturasMundo = require(script.Parent:WaitForChild("TexturasMundo") :: ModuleScript) :: any
local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any
local Corpo = require(Shared:WaitForChild("Corpo") :: ModuleScript) :: any -- R15 (e R6) por peças inteiras
local AnimGalao = require(Shared:WaitForChild("AnimGalao") :: ModuleScript) :: any
local GalaoNaMao = require(script.Parent:WaitForChild("GalaoNaMao") :: ModuleScript) :: any

local mexidos: { [Model]: boolean } = {}
local locoAnt: { [Model]: boolean } = {} -- quem a locomoção mexeu no quadro passado
local copos: { [Model]: BasePart } = {}
local ultimaFumaca: { [Model]: number } = {}
local ultimaGota: { [Model]: number } = {}
local tosseVista: { [Model]: number } = {}
local ultimoSuor: { [Model]: number } = {}

local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Mexe numa junta EM CIMA do que já está nela neste quadro (Animator, pose de arma ou outro bloco). Se ninguém
-- reescreveu a junta desde o nosso último quadro (o Animator não anima toda junta), usa a base guardada: não acumula.
local baseJ: { [Motor6D]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local escritoJ: { [Motor6D]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local function sobre(j: any, mexe: (CFrame) -> CFrame)
	local atual = j.Transform
	local base = if escritoJ[j] == atual then baseJ[j] or atual else atual
	local novo = mexe(base)
	baseJ[j] = base
	escritoJ[j] = novo
	j.Transform = novo
end
-- rotação no espaço do Part0 (em volta da junta) escrita no espaço da junta (C0)
local function noC0(j: any, r: CFrame): CFrame
	local c = j.C0.Rotation
	return c:Inverse() * r * c
end

-- momentos de som/partícula das ações: cada chave acontece uma vez por ação (a ação é a hora em que começou)
local marcas: { [Model]: { inicio: number, feitas: { [string]: boolean } } } = {}
local function umaVez(char: Model, inicio: number, chave: string): boolean
	local m = marcas[char]
	if not m or m.inicio ~= inicio then
		local novo: { inicio: number, feitas: { [string]: boolean } } = { inicio = inicio, feitas = {} }
		marcas[char] = novo
		m = novo
	end
	local feitas = (m :: { inicio: number, feitas: { [string]: boolean } }).feitas
	if feitas[chave] then return false end
	feitas[chave] = true
	return true
end
-- ponta da mão (direita/esquerda) e boca no mundo, para pôr som e partícula no lugar certo
local function maoNoMundo(char: Model, lado: string): Vector3?
	local b, q = Corpo.mao(char, lado)
	return if b then (b.CFrame * q * CFrame.new(0, -1.05, 0)).Position else nil
end
local function bocaNoMundo(char: Model): Vector3?
	local c = char:FindFirstChild("Head")
	return if c and c:IsA("BasePart") then (c.CFrame * CFrame.new(0.15, -0.4, -0.85)).Position else nil
end

-- garrafa/caneca na mão direita enquanto bebe (só neste cliente)
-- ===================== poses-chave (rolamento, kit, comer) =====================
-- ângulos em graus; tronco: + inclina para a frente; pescoço: + olha para baixo; quadris: + coxa para a frente;
-- mãos: alvo no espaço do tronco (x direita, y cima, -z frente), como nas outras poses deste arquivo
local RAD = math.rad
local function tronco(pitch: number, dy: number?, giro: number?): CFrame
	return CFrame.new(0, dy or 0, 0) * CFrame.Angles(-RAD(pitch), RAD(giro or 0), 0)
end
local function pescoco(baixo: number, lado: number?, alturaCabeca: number): CFrame
	return CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-RAD(baixo), 0, RAD(lado or 0))
end
-- acha o trecho entre duas chaves e o quanto já andou nele (0..1)
local function trecho(chaves: { { number } }, s: number): (number, number)
	for i = 1, #chaves - 1 do
		if s < chaves[i + 1][1] then
			return i, math.clamp((s - chaves[i][1]) / (chaves[i + 1][1] - chaves[i][1]), 0, 1)
		end
	end
	return #chaves - 1, 1
end
local function mix(a: number, b: number, u: number): number return a + (b - a) * u end

-- ROLAMENTO (0,85 s): t, tronco (graus, gira 360 para a frente), desce (studs), pescoço, quadril D, quadril E,
-- mão D (x,y,z), mão E (x,y,z) — arma junto ao peito, corpo em bola no chão, levanta com um leve passo para trás
local ROLO: { { number } } = {
	{ 0.00, 0, 0, 0, 0, 0, 0.45, 0.25, -1.0, -0.3, 0.2, -1.0 },
	{ 0.08, 15, -0.3, 10, 20, -10, 0.4, 0.2, -0.9, -0.3, 0.15, -0.9 },
	{ 0.20, 70, -0.8, 35, 60, 30, 0.3, 0.05, -0.75, -0.3, 0.05, -0.75 },
	{ 0.32, 180, -1.6, 45, 110, 110, 0.25, -0.1, -0.65, -0.25, -0.1, -0.65 },
	{ 0.44, 270, -1.4, 40, 120, 115, 0.25, -0.1, -0.65, -0.25, -0.1, -0.65 },
	{ 0.54, 340, -1.0, 25, 80, 40, 0.35, 0.0, -0.8, -0.3, 0.0, -0.8 },
	{ 0.62, 370, -0.5, 10, 35, 10, 0.45, 0.2, -1.0, -0.3, 0.2, -1.0 },
	{ 0.75, 355, 0, -3, 5, 0, 0.45, 0.25, -1.05, -0.3, 0.2, -1.0 },
	{ 0.85, 360, 0, 0, 0, 0, 0.45, 0.25, -1.0, -0.3, 0.2, -1.0 },
}

-- KIT (desenhado para 5 s; esticado para o tempo do kit): t, tronco, pescoço, pescoço de lado, quadril E,
-- mão D, mão E — baixa a arma, abre o zíper (2 trancos), pega a seringa, injeta na coxa (tranco de dor), enfaixa o
-- antebraço esquerdo (voltas), puxa o nó com os dentes, alívio (olha para cima, expira)
local KIT: { { number } } = {
	{ 0.0, 0, 0, 0, 0, 1.5, -1, 0, -1.5, -1, 0 },
	{ 0.4, 5, 15, 0, 0, 1.0, -1.0, -0.3, -1.0, -1.0, -0.3 },
	{ 0.7, 8, 30, 0, 0, 0.15, -0.2, -0.95, -0.25, -0.3, -1.0 },
	{ 0.85, 8, 30, 0, 0, 0.45, -0.3, -0.9, -0.25, -0.3, -1.0 },
	{ 1.0, 8, 32, 0, 0, 0.15, -0.2, -0.95, -0.25, -0.3, -1.0 },
	{ 1.15, 8, 32, 0, 0, 0.45, -0.3, -0.9, -0.25, -0.3, -1.0 },
	{ 1.5, 12, 40, 10, 15, 0.25, -0.4, -0.9, -0.7, -0.7, -0.6 },
	{ 1.7, 15, 45, 0, 15, -0.45, -1.2, -0.55, -0.7, -0.7, -0.6 },
	{ 1.8, 8, 25, 0, 10, -0.45, -1.15, -0.55, -0.75, -0.6, -0.55 },
	{ 2.2, 10, 35, 15, 0, -0.05, -0.1, -1.0, -0.4, -0.2, -1.25 },
	{ 3.8, 10, 35, 15, 0, -0.05, -0.1, -1.0, -0.4, -0.2, -1.25 },
	{ 4.0, 5, 5, 0, 0, 0.1, 1.1, -0.7, -0.1, 1.0, -0.75 },
	{ 4.3, -6, -20, 0, 0, 0.7, -0.7, -0.45, -0.7, -0.7, -0.45 },
	{ 4.7, 4, 10, 0, 0, 1.2, -0.9, -0.2, -1.2, -0.9, -0.2 },
	{ 5.0, 0, 0, 0, 0, 1.5, -1, 0, -1.5, -1, 0 },
}

-- COMER: em que segundos são as mordidas de cada comida, e o que vem antes/depois
type PlanoComer = { mordidas: { number }, abrir: { number }?, desembrulhar: { number }?, beber: number?, rapido: boolean?, girar: boolean? }
local COMER: { [string]: PlanoComer } = {
	comida = { abrir = { 0.3, 1.0 }, mordidas = { 1.55, 2.55, 3.55 }, beber = 4.2 }, -- lata de feijão: puxa o anel, come, bebe o caldo
	barra = { desembrulhar = { 0.2, 0.8 }, mordidas = { 1.2, 2.0 } },
	maca = { mordidas = { 0.8, 1.6, 2.4 }, girar = true },
	bolacha = { mordidas = { 0.6, 1.15, 1.65 }, rapido = true },
}

-- ===================== deitado =====================
-- fatores que sobem/descem devagar (deitar leva DEITAR_DESCE s, levantar DEITAR_SOBE s; recarga deitado gira o
-- corpo de lado em ~0,25 s); idempotente no mesmo quadro (EfeitosArma e AnimCorpo perguntam os dois)
local DEITAR_DESCE, DEITAR_SOBE = 0.45, 0.35
type Fator = { f: number, t: number }
local fatDeitado: { [Model]: Fator } = {}
local fatRecarga: { [Model]: Fator } = {}
local function andar(tab: { [Model]: Fator }, char: Model, quer: boolean, sobe: number, desce: number): number
	local agora = os.clock()
	local d = tab[char]
	if not d then
		if not quer then return 0 end
		d = { f = 0, t = agora }
		tab[char] = d
	end
	local dt = math.min(agora - d.t, 0.1)
	d.t = agora
	d.f = if quer then math.min(1, d.f + dt / sobe) else math.max(0, d.f - dt / desce)
	if d.f <= 0 and not quer then tab[char] = nil end
	return suave(d.f)
end
-- 0 em pé, 1 deitado (com a transição suave)
function AnimCorpo.deitado(char: Model): number
	return andar(fatDeitado, char, char:GetAttribute("Deitado") ~= nil, DEITAR_DESCE, DEITAR_SOBE)
end
-- 0..1: o quanto está no meio de uma recarga deitado (vira de lado); EfeitosArma informa se a arma está recarregando
function AnimCorpo.recargaDeitado(char: Model, recarregando: boolean): number
	return andar(fatRecarga, char, recarregando, 0.25, 0.3)
end

local function copo(char: Model, de: string): BasePart?
	local c = copos[char]
	if c and c.Parent then return c end
	local braco, qMao = Corpo.mao(char, "Right")
	if not braco then return nil end
	local p = Instance.new("Part")
	p.Name = "Copo"
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if de == "caneca" then
		p.Size = Vector3.new(0.38, 0.34, 0.38)
		p.Color = rgb(154, 156, 150)
		p.Material = Enum.Material.Metal
	else
		p.Size = Vector3.new(0.3, 0.62, 0.3)
		p.Color = rgb(127, 180, 214)
		p.Material = Enum.Material.Glass
		local tampa = Instance.new("Part")
		tampa.Size = Vector3.new(0.18, 0.1, 0.18)
		tampa.Color = rgb(47, 95, 138)
		tampa.CanCollide, tampa.CanQuery, tampa.CanTouch, tampa.Massless = false, false, false, true
		local wt = Instance.new("Weld")
		wt.Part0, wt.Part1, wt.C0 = p, tampa, CFrame.new(0, 0.36, 0)
		wt.Parent = tampa
		tampa.Parent = p
	end
	local w = Instance.new("Weld")
	w.Part0 = braco
	w.Part1 = p
	w.C0 = qMao * CFrame.new(0, -1.05, -0.15) * CFrame.Angles(math.rad(-90), 0, 0) -- na palma, em pé quando o braço está esticado para a frente
	w.Parent = p
	p.Parent = char
	TexturasMundo.objeto(p)
	copos[char] = p
	return p
end

local function tirarCopo(char: Model)
	local c = copos[char]
	if c then c:Destroy() end
	copos[char] = nil
end

-- comida na mão direita (formato e cor de cada uma), só neste cliente
local COMIDAS: { [string]: { tam: Vector3, cor: Color3, mat: Enum.Material } } = {
	comida = { tam = Vector3.new(0.34, 0.42, 0.34), cor = rgb(181, 83, 42), mat = Enum.Material.Metal }, -- lata aberta
	barra = { tam = Vector3.new(0.14, 0.55, 0.26), cor = rgb(201, 162, 58), mat = Enum.Material.Plastic },
	maca = { tam = Vector3.new(0.3, 0.3, 0.3), cor = rgb(168, 48, 42), mat = Enum.Material.SmoothPlastic },
	pao = { tam = Vector3.new(0.3, 0.5, 0.26), cor = rgb(185, 127, 62), mat = Enum.Material.SmoothPlastic },
	macarrao = { tam = Vector3.new(0.4, 0.4, 0.14), cor = rgb(216, 166, 42), mat = Enum.Material.Plastic },
	sardinha = { tam = Vector3.new(0.42, 0.14, 0.3), cor = rgb(61, 110, 143), mat = Enum.Material.Metal },
	salgadinho = { tam = Vector3.new(0.36, 0.5, 0.16), cor = rgb(201, 80, 42), mat = Enum.Material.Plastic },
	chocolate = { tam = Vector3.new(0.26, 0.44, 0.1), cor = rgb(90, 52, 34), mat = Enum.Material.SmoothPlastic },
	banana = { tam = Vector3.new(0.18, 0.5, 0.18), cor = rgb(224, 188, 58), mat = Enum.Material.SmoothPlastic },
	laranja = { tam = Vector3.new(0.32, 0.32, 0.32), cor = rgb(217, 128, 42), mat = Enum.Material.SmoothPlastic },
	milho = { tam = Vector3.new(0.2, 0.55, 0.2), cor = rgb(224, 184, 58), mat = Enum.Material.SmoothPlastic },
	carne = { tam = Vector3.new(0.46, 0.34, 0.2), cor = rgb(168, 67, 58), mat = Enum.Material.SmoothPlastic },
	congelado = { tam = Vector3.new(0.5, 0.36, 0.16), cor = rgb(216, 138, 58), mat = Enum.Material.SmoothPlastic },
	sorvete = { tam = Vector3.new(0.36, 0.3, 0.36), cor = rgb(232, 220, 200), mat = Enum.Material.Plastic },
	bolacha = { tam = Vector3.new(0.3, 0.08, 0.3), cor = rgb(217, 180, 106), mat = Enum.Material.SmoothPlastic },
}
local comidas: { [Model]: { parte: BasePart, mordidas: number } } = {}

local function comidaNaMao(char: Model, id: string): { parte: BasePart, mordidas: number }?
	local c = comidas[char]
	if c and c.parte.Parent then return c end
	local braco, qMao = Corpo.mao(char, "Right")
	if not braco then return nil end
	local def = COMIDAS[id] or COMIDAS.comida
	local p = Instance.new("Part")
	p.Name = "Comida"
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.Size = def.tam
	p.Color = def.cor
	p.Material = def.mat
	local w = Instance.new("Weld")
	w.Part0 = braco
	w.Part1 = p
	w.C0 = qMao * CFrame.new(0, -1.1, -0.1) * CFrame.Angles(math.rad(-90), 0, 0)
	w.Parent = p
	p.Parent = char
	TexturasMundo.objeto(p)
	local novo: { parte: BasePart, mordidas: number } = { parte = p :: BasePart, mordidas = 0 }
	comidas[char] = novo
	return novo
end

local function tirarComida(char: Model)
	local c = comidas[char]
	if c then c.parte:Destroy() end
	comidas[char] = nil
end

-- migalhas caindo na mordida (cubinhos que caem e quicam no chão: Particulas)
local function migalhas(pos: Vector3, cor: Color3, char: Model, n: number)
	Particulas.migalhas(pos, cor, n, char)
end

-- fumacinha de respiração saindo da boca
local function respirar(cabeca: BasePart)
	local pos = (cabeca.CFrame * CFrame.new(0, -0.2, -0.95)).Position
	for _ = 1, 2 do
		local f = Instance.new("Part")
		f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = true, false, false, false, false
		f.Size = Vector3.one * (0.08 + math.random() * 0.06)
		f.Color = rgb(235, 235, 230)
		f.Transparency = 0.45
		f.CFrame = CFrame.new(pos + Vector3.new((math.random() - 0.5) * 0.15, 0, 0))
		f.Parent = workspace
		TweenService:Create(f, TweenInfo.new(0.9), {
			Transparency = 1, Size = f.Size * 2.5, CFrame = f.CFrame + cabeca.CFrame.LookVector * 0.6 + Vector3.new(0, 0.35, 0),
		}):Play()
		Debris:AddItem(f, 1)
	end
end

-- item de cura na mão (só neste cliente): rolo de bandagem / frasco de analgésico na direita, kit aberto na esquerda
local curas: { [Model]: { id: string, parte: BasePart } } = {}

local function peca(tam: Vector3, cor: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	p.Size = tam
	p.Color = cor
	p.Material = mat
	return p
end

local function grudar(base: BasePart, p: BasePart, c0: CFrame)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = base, p, c0
	w.Parent = p
	p.Parent = base
end

local function curaNaMao(char: Model, id: string): BasePart?
	local c = curas[char]
	if c and c.id == id and c.parte.Parent then return c.parte end
	if c then c.parte:Destroy() end
	curas[char] = nil
	local braco, qMao = Corpo.mao(char, if id == "kit" then "Left" else "Right")
	if not braco then return nil end
	local p: Part
	if id == "kit" then
		-- bolsa verde aberta, deitada na palma (em pé com o braço esticado para a frente), com a cruz branca
		p = peca(Vector3.new(1.1, 0.45, 0.8), rgb(46, 107, 69), Enum.Material.Fabric)
		grudar(braco, p, qMao * CFrame.new(0, -1.15, -0.28) * CFrame.Angles(math.rad(-90), 0, 0))
		grudar(p, peca(Vector3.new(0.12, 0.04, 0.5), rgb(242, 237, 224), Enum.Material.SmoothPlastic), CFrame.new(0, 0.24, 0))
		grudar(p, peca(Vector3.new(0.5, 0.04, 0.12), rgb(242, 237, 224), Enum.Material.SmoothPlastic), CFrame.new(0, 0.24, 0))
		grudar(p, peca(Vector3.new(1.1, 0.5, 0.06), rgb(36, 87, 58), Enum.Material.Fabric), CFrame.new(0, 0.42, 0.4) * CFrame.Angles(math.rad(-25), 0, 0)) -- tampa aberta
		grudar(p, peca(Vector3.new(0.3, 0.12, 0.3), rgb(233, 228, 214), Enum.Material.Fabric), CFrame.new(-0.25, 0.25, -0.15)) -- rolo de gaze
	elseif id == "antibiotico" then
		p = peca(Vector3.new(0.3, 0.04, 0.22), rgb(201, 205, 210), Enum.Material.Foil) -- cartela
		grudar(braco, p, qMao * CFrame.new(0, -1.06, -0.12))
		grudar(p, peca(Vector3.new(0.1, 0.05, 0.06), rgb(176, 42, 32), Enum.Material.SmoothPlastic), CFrame.new(-0.07, 0.04, 0))
	elseif id == "soro" then
		-- seringa apontando para a frente da mão (agulha para a frente)
		p = peca(Vector3.new(0.12, 0.12, 0.5), rgb(216, 230, 232), Enum.Material.Glass)
		p.Transparency = 0.55 -- tubo transparente: dá para ver o soro saindo
		grudar(braco, p, qMao * CFrame.new(0, -1.05, -0.2))
		grudar(p, peca(Vector3.new(0.09, 0.09, 0.36), rgb(94, 194, 106), Enum.Material.Neon), CFrame.new(0, 0, -0.02))
		grudar(p, peca(Vector3.new(0.12, 0.12, 0.14), rgb(232, 138, 42), Enum.Material.Plastic), CFrame.new(0, 0, 0.3))
		grudar(p, peca(Vector3.new(0.03, 0.03, 0.2), rgb(154, 160, 166), Enum.Material.Metal), CFrame.new(0, 0, -0.35))
	elseif id == "remedio" then
		p = peca(Vector3.new(0.2, 0.32, 0.2), rgb(217, 120, 42), Enum.Material.Glass)
		grudar(braco, p, qMao * CFrame.new(0, -1.05, -0.12) * CFrame.Angles(math.rad(-90), 0, 0))
		grudar(p, peca(Vector3.new(0.22, 0.08, 0.22), rgb(233, 228, 214), Enum.Material.Plastic), CFrame.new(0, 0.2, 0))
	else
		p = peca(Vector3.new(0.3, 0.3, 0.36), rgb(233, 228, 214), Enum.Material.Fabric) -- rolo de bandagem
		grudar(braco, p, qMao * CFrame.new(0, -1.08, -0.1))
	end
	p.Name = "Cura"
	TexturasMundo.objeto(p)
	curas[char] = { id = id, parte = p }
	return p
end

local function tirarCura(char: Model)
	local c = curas[char]
	if c then c.parte:Destroy() end
	curas[char] = nil
end

-- gota de sangue caindo de algum lugar do corpo e deixando uma mancha no chão (some devagar)
local filtroGota = RaycastParams.new()
filtroGota.IgnoreWater = true
filtroGota.FilterType = Enum.RaycastFilterType.Exclude
local function gota(char: Model)
	local nomes = { "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
	local y = (math.random() - 0.5) * 1.4
	local parte, q = Corpo.ancora(char, nomes[math.random(1, #nomes)], y)
	if not parte then return end
	local origem = (parte.CFrame * q * CFrame.new((math.random() - 0.5) * 0.8, y, (math.random() - 0.5) * 0.8)).Position
	filtroGota.FilterDescendantsInstances = { char }
	local res = workspace:Raycast(origem, Vector3.new(0, -8, 0), filtroGota)
	local chao = if res then res.Position else origem - Vector3.new(0, 3, 0)
	local g = peca(Vector3.new(0.09, 0.16, 0.09), rgb(120, 10, 10), Enum.Material.SmoothPlastic)
	g.Anchored = true
	g.CFrame = CFrame.new(origem)
	g.Parent = workspace
	local queda = math.sqrt(math.max(0.05, (origem.Y - chao.Y)) / 20)
	TweenService:Create(g, TweenInfo.new(queda, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(chao + Vector3.new(0, 0.08, 0)) }):Play()
	Debris:AddItem(g, queda + 0.05)
	task.delay(queda, function()
		local t = 0.25 + math.random() * 0.35
		local m = peca(Vector3.new(t, 0.03, t * (0.7 + math.random() * 0.6)), rgb(95, 8, 8), Enum.Material.SmoothPlastic)
		m.Anchored = true
		m.Name = "Sangue"
		m.CFrame = CFrame.new(chao + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, math.random() * math.pi, 0)
		m.Parent = workspace
		TweenService:Create(m, TweenInfo.new(12, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		Debris:AddItem(m, 12)
	end)
end

-- ===================== craftando =====================
-- martelo na mão direita (só neste cliente) enquanto faz uma receita de bancada
local martelos: { [Model]: BasePart } = {}
local function marteloNaMao(char: Model): BasePart?
	local m = martelos[char]
	if m and m.Parent then return m end
	local braco, qMao = Corpo.mao(char, "Right")
	if not braco then return nil end
	local cabo = peca(Vector3.new(0.1, 0.8, 0.1), rgb(138, 90, 50), Enum.Material.Wood) -- continua o braço, saindo do punho
	cabo.Name = "Martelo"
	grudar(braco, cabo, qMao * CFrame.new(0, -1.45, -0.05))
	grudar(cabo, peca(Vector3.new(0.16, 0.16, 0.42), rgb(58, 61, 65), Enum.Material.Metal), CFrame.new(0, -0.38, 0)) -- cabeça
	cabo.Parent = char
	TexturasMundo.objeto(cabo)
	martelos[char] = cabo
	return cabo
end
local function tirarMartelo(char: Model)
	local m = martelos[char]
	if m then m:Destroy() end
	martelos[char] = nil
end

-- do que é feita a receita (para o som e a partícula de cada batida)
local function materiais(r: any): (boolean, boolean, boolean)
	local sucata, pano, lenha = false, false, false
	for _, ing in (r and r.ingredientes or {}) :: { any } do
		if ing.id == "sucata" then sucata = true elseif ing.id == "pano" then pano = true elseif ing.id == "lenha" then lenha = true end
	end
	return sucata, pano, lenha
end

-- Na bancada: curvado sobre o tampo, a esquerda segura a peça e a direita bate com o martelo (sobe devagar, desce
-- rápido; a cada 4 golpes para e ajeita a peça); cada batida faz faísca (sucata) ou serragem e o som do martelo.
-- Sem bancada: as duas mãos na frente do peito puxando e amarrando (pano rasgando, fiapos).
-- Armado (posado) só soa, sem mexer no corpo. Devolve true se animou.
local RITMO = 0.5
local function craftar(char: Model, agoraServ: number, posado: boolean, alturaCabeca: number, jRaiz: any, jPesc: any, jD: any, jE: any): boolean
	local id = char:GetAttribute("CraftReceita") :: string?
	local fim = char:GetAttribute("CraftFim") :: number?
	if not id or not fim then
		tirarMartelo(char)
		return false
	end
	local r = Receitas.POR_ID[id]
	local T: number = if r then r.tempo else 3
	local inicio = fim - T
	local s = agoraServ - inicio
	if s < 0 or s > T + 0.3 then
		tirarMartelo(char)
		return false
	end
	local k = if s < 0.35 then suave(s / 0.35) elseif s < T - 0.35 then 1 else 1 - suave((s - (T - 0.35)) / 0.35)
	local sucata, pano, lenha = materiais(r)
	if r and r.bancada then
		local golpe = math.floor(s / RITMO)
		local fase = (s % RITMO) / RITMO
		local ajeita = golpe % 4 == 3
		local alto = if fase < 0.7 then suave(fase / 0.7) elseif fase < 0.85 then 1 - (fase - 0.7) / 0.15 else 0
		if ajeita then alto = 0.4 + 0.05 * math.sin(s * 12) end
		local bateu = not ajeita and fase >= 0.85 and s > 0.35 and s < T - 0.35 and umaVez(char, inicio, "g" .. golpe)
		if posado then
			tirarMartelo(char)
		else
			local maoD = Vector3.new(0.35, -0.6 + 0.9 * alto, -1.2 + 0.25 * alto)
			local maoE = Vector3.new(-0.3 + (if ajeita then math.sin(fase * math.pi) * 0.15 else 0), -0.62, -1.3)
			if bateu then maoD += Vector3.new(0, 0.04, 0) end -- tranco do martelo voltando
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, DESCANSO_D:Lerp(maoD, k)))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-1.5, -1, 0):Lerp(maoE, k)))
			local corpo = tronco((16 + 4 * alto) * k)
			jRaiz.Transform = PosesArma.transform(jRaiz, corpo)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum and hum.MoveDirection.Magnitude < 0.1 then Corpo.plantar(char, corpo, 0.2 * k) end
			jPesc.Transform = PosesArma.transform(jPesc, pescoco((26 + (if ajeita then 6 else 0)) * k, (if ajeita then 8 else 0) * k, alturaCabeca))
			marteloNaMao(char)
		end
		if bateu then
			local m = martelos[char]
			local onde = if m then (m.CFrame * CFrame.new(0, -0.38, 0)).Position else maoNoMundo(char, "Right")
			if onde then
				if sucata then
					Audio.tocar("martelo_metal", onde)
					Particulas.faiscas(onde, Vector3.yAxis, 5)
				else
					Audio.tocar("martelo_madeira", onde)
					Particulas.serragem(onde, 4)
				end
				if pano and golpe % 4 == 2 then Particulas.fiapos(onde, rgb(163, 71, 58), 2) end
			end
		end
		if ajeita and umaVez(char, inicio, "a" .. golpe) then -- ajeitando a peça: catraca/serrote de vez em quando
			local m = maoNoMundo(char, "Left")
			if m then Audio.tocar(if golpe % 8 == 3 then "serrote" else "catraca", m) end
			if m and not sucata then Particulas.serragem(m, 3) end
		end
		return not posado
	end
	-- sem bancada: puxa e amarra na frente do peito
	local puxa = math.abs(math.sin(s * math.pi / 0.6))
	local n = math.floor(s / 0.6)
	if s > 0.3 and s < T - 0.3 and umaVez(char, inicio, "p" .. n) then
		local m = maoNoMundo(char, "Right")
		if m then
			Audio.tocar(if pano and n % 2 == 0 then "rasgar_pano" else "catraca", m, { vol = 0.8 })
			if pano then Particulas.fiapos(m, rgb(233, 228, 214), 2) end
			if lenha then Particulas.serragem(m, 2) end
		end
	end
	tirarMartelo(char)
	if posado then return false end
	jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, DESCANSO_D:Lerp(Vector3.new(0.12 + 0.28 * puxa, -0.25, -0.9), k)))
	jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-1.5, -1, 0):Lerp(Vector3.new(-0.12 - 0.28 * puxa, -0.25 + 0.05 * puxa, -0.9), k)))
	jRaiz.Transform = PosesArma.transform(jRaiz, tronco((6 + 2 * puxa) * k))
	jPesc.Transform = PosesArma.transform(jPesc, pescoco(32 * k, 0, alturaCabeca))
	return true
end

-- ===================== encher galão =====================
local SONS_GALAO: { { any } } = { -- segundo, som, volume, tom
	{ AnimGalao.POE - 0.1, "impacto_metal", 0.6, 0.8 }, { AnimGalao.PEGA, "impacto_metal", 0.4, 1.5 }, { AnimGalao.ENCAIXA - 0.05, "impacto_metal", 0.5, 1.2 },
	{ AnimGalao.DEVOLVE, "impacto_metal", 0.5, 1.4 }, { AnimGalao.FECHA - 0.1, "abrir_garrafa", 1, 0.8 }, { AnimGalao.ERGUE + 0.1, "impacto_metal", 0.35, 0.7 },
}
local function encherGalao(char: Model, agoraServ: number, raiz: BasePart, alturaCabeca: number, jRaiz: any, jPesc: any, jD: any, jE: any): boolean
	local inicio = char:GetAttribute("Enchendo") :: number?
	local gal, berco = char:GetAttribute("EncheGalao") :: CFrame?, char:GetAttribute("EncheBerco") :: CFrame?
	local giro, saida = char:GetAttribute("EncheGiro") :: Vector3?, char:GetAttribute("EncheSaida") :: Vector3?
	if not inicio or not gal or not berco or not giro or not saida then return false end
	local lado = char:GetAttribute("EncheLado") :: number? or 1
	local s = math.max(0, agoraServ - inicio)
	local dentro = raiz.CFrame:Inverse()
	local q = AnimGalao.quadro(s, { lado = lado, galao = dentro * gal, berco = (dentro * berco).Position, giro = giro })
	jRaiz.Transform = PosesArma.transform(jRaiz, q.tronco)
	jPesc.Transform = PosesArma.transform(jPesc, pescoco(q.olha, 0, alturaCabeca))
	local maoD, maoE = q.trabalha, q.apoio
	if lado < 0 then maoD, maoE = maoE, maoD end
	jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
	jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
	Corpo.plantar(char, q.tronco, q.passo * lado) -- pés fincados: quem dobra é o joelho
	GalaoNaMao.mostrar(char, raiz.CFrame * q.galao, q.cheio, if q.bico then raiz.CFrame * q.bico else nil, q.enchendo, saida)
	for i, m in SONS_GALAO do
		if s >= m[1] and s < m[1] + 0.5 and umaVez(char, inicio, "g" .. i) then Audio.tocar(m[2], gal.Position, { vol = m[3], tom = m[4] }) end
	end
	return true
end

-- quem dirige: `seat` é o "Banco" do veículo; os apoios vêm prontos do servidor (Attachments no volante/garfo e na raiz)
local function dirigir(char: Model, raizC: BasePart, seat: BasePart): boolean
	local m = seat.Parent
	if not m or not m:IsA("Model") then return false end
	local raizV: BasePart? = m.PrimaryPart
	local gira = m:FindFirstChild("Volante") or m:FindFirstChild("Garfo")
	if not raizV or not gira then return false end
	local junta = gira:FindFirstChild("JVolante") or gira:FindFirstChild("JGarfo")
	local aD, aE, pD, pE = gira:FindFirstChild("MaoD"), gira:FindFirstChild("MaoE"), raizV:FindFirstChild("PeD"), raizV:FindFirstChild("PeE")
	if not junta or not junta:IsA("Motor6D") or not aD or not aD:IsA("Attachment") or not aE or not aE:IsA("Attachment") or not pD or not pD:IsA("Attachment") or not pE or not pE:IsA("Attachment") then return false end
	local jR, jN, jBD, jBE = Corpo.junta(char, "raiz"), Corpo.junta(char, "pescoco"), Corpo.junta(char, "ombroD"), Corpo.junta(char, "ombroE")
	if not jR or not jN or not jBD or not jBE then return false end
	local rel = raizC.CFrame:ToObjectSpace(raizV.CFrame) -- não muda enquanto está sentado
	local q = rel * junta.C0 * junta.Transform * junta.C1:Inverse()
	local moto = junta.Name == "JGarfo"
	local pose = PosesVeiculo.dirigir(q * aD.Position, q * aE.Position, if moto then math.rad(14) else 0, if moto then PosesVeiculo.MOTO_DESCE else 0)
	jR.Transform = PosesArma.transform(jR, pose.tronco)
	jN.Transform = PosesArma.transform(jN, pose.cabeca)
	jBE.Transform = PosesArma.transform(jBE, pose.bracoE)
	if not char:FindFirstChildOfClass("Tool") then jBD.Transform = PosesArma.transform(jBD, pose.bracoD) end
	Corpo.pisar(char, "Right", pose.tronco, rel * pD.Position)
	Corpo.pisar(char, "Left", pose.tronco, rel * pE.Position)
	return true
end

function AnimCorpo.aplicar(posados: { [Model]: boolean })
	local agora = os.clock()
	local agoraServ = workspace:GetServerTimeNow()
	local vistos: { [Model]: boolean } = {}
	local enchendo: { [Model]: boolean } = {}
	local loco: { [Model]: boolean } = {} -- só a locomoção mexeu (separado: o reset de quem parou de comer/beber continua)
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then continue end
		-- sangrando: gotas (forte, mais rápido), até em cima da moto
		local sangra = char:GetAttribute("Sangrando") :: number?
		if sangra and agora - (ultimaGota[char] or 0) > (if sangra >= 2 then 0.22 else 0.65) * (0.7 + math.random() * 0.6) then
			ultimaGota[char] = agora
			gota(char)
		end
		-- ===== na metralhadora da viatura (sentado num assento invisível, mas em pé no anel) =====
		local seat = hum.SeatPart
		if seat and seat.Name == "Atirador" then
			local raizA = char:FindFirstChild("HumanoidRootPart")
			local pasta = seat.Parent
			local arma = pasta and pasta:FindFirstChild("Arma")
			local giro = pasta and pasta:FindFirstChild("Giro")
			local jG = giro and giro:FindFirstChild("JGiro")
			local jR, jN = Corpo.junta(char, "raiz"), Corpo.junta(char, "pescoco")
			local jBD, jBE = Corpo.junta(char, "ombroD"), Corpo.junta(char, "ombroE")
			if raizA and raizA:IsA("BasePart") and arma and arma:IsA("BasePart") and jG and jG:IsA("Motor6D") and jR and jN and jBD and jBE then
				local _, yaw, _ = jG.Transform:ToEulerAnglesYXZ()
				local tronco = CFrame.Angles(0, yaw, 0)
				jR.Transform = PosesArma.transform(jR, tronco)
				for _, l in { "Right", "Left" } do Corpo.coxa(char, l, 0) end -- pernas retas: em pé
				local maoD = raizA.CFrame:PointToObjectSpace((arma.CFrame * CFrame.new(MetralhadoraModelo.MAO_D)).Position)
				local maoE = raizA.CFrame:PointToObjectSpace((arma.CFrame * CFrame.new(MetralhadoraModelo.MAO_E)).Position)
				local bD = PosesArma.braco((tronco * CFrame.new(1, 0.5, 0)).Position, maoD, PIVO_D)
				local bE = PosesArma.braco((tronco * CFrame.new(-1, 0.5, 0)).Position, maoE, PIVO_E)
				jBD.Transform = PosesArma.transform(jBD, tronco:Inverse() * bD)
				jBE.Transform = PosesArma.transform(jBE, tronco:Inverse() * bE)
				local px = select(1, (arma.CFrame - arma.Position):ToEulerAnglesYXZ())
				jN.Transform = PosesArma.transform(jN, CFrame.new(0, 1 + Config.CABECA_STUDS / 2, 0) * CFrame.Angles(-px * 0.5, 0, 0))
				vistos[char] = true
			end
			continue
		end
		if hum.Sit then
			local raizS = char:FindFirstChild("HumanoidRootPart")
			if seat and seat.Name == "Banco" and raizS and raizS:IsA("BasePart") and dirigir(char, raizS, seat) then vistos[char] = true end
			continue
		end
		local raiz = char:FindFirstChild("HumanoidRootPart")
		local jRaiz, jPesc = Corpo.junta(char, "raiz"), Corpo.junta(char, "pescoco")
		local jD, jE = Corpo.junta(char, "ombroD"), Corpo.junta(char, "ombroE")
		if not jRaiz or not jPesc or not jD or not jE then continue end
		local alturaCabeca = 1 + Config.CABECA_STUDS / 2
		local posado = posados[char] == true

		-- ===== rolamento (por cima de tudo, até da pose da arma) =====
		local rolouEm = char:GetAttribute("Rolando") :: number?
		local sr = if rolouEm then agoraServ - rolouEm else 99
		if sr >= 0 and sr < ROLO[#ROLO][1] then
			local i, u = trecho(ROLO, sr)
			local a, b = ROLO[i], ROLO[i + 1]
			-- no chão a rotação é quase linear (sem "flutuar"); nas pontas, suave
			local w = if a[1] >= 0.08 and b[1] <= 0.54 then u else suave(u)
			local function v(n: number): number return mix(a[n], b[n], w) end
			local dy = -math.sin(math.clamp(sr / 0.75, 0, 1) * math.pi) * 1.4 -- desce e sobe em sino
			jRaiz.Transform = PosesArma.transform(jRaiz, tronco(v(2), dy))
			jPesc.Transform = PosesArma.transform(jPesc, pescoco(v(4), 0, alturaCabeca))
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, Vector3.new(v(7), v(8), v(9))))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(v(10), v(11), v(12))))
			for l, c in { Right = v(5), Left = v(6) } :: { [string]: number } do Corpo.coxa(char, l, c, math.clamp(c * 1.2, 0, 125)) end -- encolhe os joelhos
			vistos[char] = true
			continue
		end
		local movendo = hum.MoveDirection.Magnitude > 0.1
		local bob = math.sin(agora * 7 + #j.Name) -- respiração (cada um num ritmo)

		-- ===== deitado (de bruços): pernas esticadas e abertas; rastejando, pernas e braços alternam e o corpo
		-- serpenteia; armado, o EfeitosArma já posou tronco/cabeça/braços (aqui só as pernas); recarregando deitado,
		-- o corpo vira de lado e a perna direita abre mais =====
		local fD = AnimCorpo.deitado(char)
		if fD > 0 and raiz and raiz:IsA("BasePart") then
			local vel = raiz.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			local rastejando = vel.Magnitude > 1
			local fase = agora * 5.5
			local passo = if rastejando then math.sin(fase) else 0
			local rec = fatRecarga[char]
			local kr = if rec and posado then suave(rec.f) else 0
			local estende = 6 * fD -- as pernas acompanham o tronco até ficarem retas no chão
			local puxaD, puxaE = math.max(0, passo), math.max(0, -passo) -- a perna que puxa abre e dobra o joelho
			Corpo.coxa(char, "Right", -estende, 28 * puxaD * fD, (9 + 22 * puxaD + 25 * kr) * fD)
			Corpo.coxa(char, "Left", -estende, 28 * puxaE * fD, (9 + 22 * puxaE) * fD)
			if not posado then
				local serpente = if rastejando then math.sin(fase) * RAD(7) else 0
				local respira = math.sin(agora * 2) * RAD(1)
				local corpo = CFrame.Angles(0, serpente, 0) * PosesArma.troncoDeitado(respira)
				jRaiz.Transform = PosesArma.transform(jRaiz, CFrame.identity:Lerp(corpo, fD))
				local cab = PosesArma.cabecaDeitado(1.35, -serpente, 0, alturaCabeca)
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0):Lerp(cab, fD))
				-- mãos no chão na frente do rosto (apoiado nos antebraços); rastejando, uma puxa de cada vez
				local alvoD = Vector3.new(0.75, 1.15 + 0.45 * passo, -0.1)
				local alvoE = Vector3.new(-0.75, 1.15 - 0.45 * passo, -0.1)
				jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, DESCANSO_D:Lerp(alvoD, fD)))
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-1.5, -1, 0):Lerp(alvoE, fD)))
			end
			vistos[char] = true
			continue
		end

		-- ===== bebendo: leva à boca, inclina o corpo para trás a cada gole (som de gole, gotinha escorrendo do canto
		-- da boca); a caneca do poço vai com as duas mãos; no fim solta o ar =====
		local inicio = char:GetAttribute("Bebendo") :: number?
		if inicio then
			local s = agoraServ - inicio
			local T = Config.BEBER_TEMPO
			local de = char:GetAttribute("BebendoDe") :: string? or "garrafa"
			local k = if s < 0.35 then suave(s / 0.35) elseif s < T - 0.35 then 1 else 1 - suave((s - (T - 0.35)) / 0.35)
			local mao = DESCANSO_D:Lerp(BOCA, k)
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, mao))
			if de == "caneca" then -- caneca: a esquerda ampara por baixo
				local maoE = Vector3.new(-1.5, -1, 0):Lerp(BOCA + Vector3.new(-0.3, -0.12, 0.05), k)
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
			end
			local fase = math.max(0, s - 0.35) * 9
			local bebendo = s > 0.35 and s < T - 0.35
			local gole = if bebendo then math.sin(fase) * 0.04 else 0 -- goladas
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.5 * k + gole, 0, 0))
			jRaiz.Transform = PosesArma.transform(jRaiz, tronco(-4 * k + gole * 30))
			local cp = copo(char, de)
			if de == "garrafa" and umaVez(char, inicio, "tampa") and cp then Audio.tocar("abrir_garrafa", cp) end
			local nGole = math.floor(fase / (2 * math.pi))
			if bebendo and umaVez(char, inicio, "gole" .. nGole) then
				local cab = char:FindFirstChild("Head")
				if cab and cab:IsA("BasePart") then Audio.tocar("gole", cab) end
				local boca = bocaNoMundo(char)
				if boca and math.random() < 0.6 then Particulas.gotas(boca, 2, char) end
			end
			if s > T - 0.3 and umaVez(char, inicio, "ah") then
				local cab = char:FindFirstChild("Head")
				if cab and cab:IsA("BasePart") then respirar(cab) end
			end
			vistos[char] = true
			continue
		end
		tirarCopo(char)

		-- ===== comendo: cada comida do seu jeito (lata: puxa o anel, 3 mordidas e bebe o caldo; barra: desembrulha;
		-- maçã: gira entre as mordidas; bolacha: mordidas rápidas com migalhas), mastigando e engolindo =====
		local inicioC = char:GetAttribute("Comendo") :: number?
		if inicioC then
			local s = agoraServ - inicioC
			local id = char:GetAttribute("ComendoQue") :: string? or "comida"
			local T = char:GetAttribute("ComerTempo") :: number? or Config.COMER_TEMPO
			local plano: PlanoComer = COMER[id] or { mordidas = { T * 0.35, T * 0.55, T * 0.75 } } :: PlanoComer
			local k = if s < 0.3 then suave(s / 0.3) elseif s < T - 0.3 then 1 else 1 - suave((s - (T - 0.3)) / 0.3)
			local segura = Vector3.new(0.2, 0.05, -0.95) -- comida na frente do peito
			local boca = Vector3.new(0.15, 1.15, -0.62)
			local ida, fica, volta = if plano.rapido then 0.18 else 0.25, if plano.rapido then 0.06 else 0.1, if plano.rapido then 0.3 else 0.35
			local naBoca, mordeu, mastigando = 0, 0, false
			local ultima = -99
			for _, tb in plano.mordidas do
				if s >= tb - ida and s < tb then naBoca = math.max(naBoca, suave((s - (tb - ida)) / ida))
				elseif s >= tb and s < tb + fica then naBoca = 1
				elseif s >= tb + fica and s < tb + fica + volta then naBoca = math.max(naBoca, 1 - suave((s - tb - fica) / volta)) end
				if s >= tb then
					mordeu += 1
					ultima = tb
				end
			end
			if s - ultima < 0.65 then mastigando = true end
			local maoD = segura
			if plano.girar then maoD += Vector3.new(math.sin(s * 5) * 0.08, 0, 0) end -- gira a maçã procurando onde morder
			maoD = maoD:Lerp(boca, naBoca)
			local cabecaBaixo = 12 * (1 - naBoca) + 6 * naBoca -- olha a comida; vai ao encontro da mão
			if s - ultima >= 0 and s - ultima < 0.08 then cabecaBaixo -= 8 end -- o tranco da mordida
			if mastigando then cabecaBaixo += math.sin((s - ultima) * 3 * 2 * math.pi) * 3 end
			if s - ultima > 0.6 and s - ultima < 0.75 then cabecaBaixo += 6 end -- engole
			local maoE = Vector3.new(-1.5, -1, 0):Lerp(Vector3.new(-0.55, -0.5, -0.7), 0.6)
			local abrir, desemb = plano.abrir, plano.desembrulhar
			if abrir and s >= abrir[1] - 0.2 and s < abrir[2] + 0.2 then -- puxa o anel da lata com a outra mão (2 trancos)
				local u = math.clamp((s - abrir[1]) / (abrir[2] - abrir[1]), 0, 1)
				maoE = Vector3.new(0.0, 0.3 + math.abs(math.sin(u * 2 * math.pi)) * 0.18, -0.95)
				cabecaBaixo = 30
				if s >= abrir[1] + 0.25 and umaVez(char, inicioC, "abrir") then
					local m = maoNoMundo(char, "Left")
					if m then Audio.tocar("abrir_lata", m) end
				end
			elseif desemb and s >= desemb[1] - 0.2 and s < desemb[2] + 0.2 then -- puxa a embalagem para baixo, 2 vezes
				local u = math.clamp((s - desemb[1]) / (desemb[2] - desemb[1]), 0, 1)
				maoE = Vector3.new(0.05, 0.1 - math.abs(math.sin(u * 2 * math.pi)) * 0.3, -0.9)
				cabecaBaixo = 28
				if s >= desemb[1] and umaVez(char, inicioC, "embalagem") then
					local m = maoNoMundo(char, "Left")
					if m then
						Audio.tocar("desembrulhar", m)
						Particulas.fiapos(m, rgb(201, 162, 58), 3) -- pedacinhos da embalagem
					end
				end
			end
			local inclina = 0
			if plano.beber and s >= plano.beber - 0.3 and s < plano.beber + 0.5 then -- bebe o caldo: lata inclinada, cabeça para trás
				local u = math.clamp((s - (plano.beber - 0.3)) / 0.3, 0, 1) * (1 - math.clamp((s - plano.beber - 0.2) / 0.3, 0, 1))
				maoD = maoD:Lerp(Vector3.new(0.1, 1.35, -0.5), suave(u))
				cabecaBaixo = mix(cabecaBaixo, -25, suave(u))
				inclina = -5 * u
				if s >= plano.beber and umaVez(char, inicioC, "caldo") then
					local cab = char:FindFirstChild("Head")
					if cab and cab:IsA("BasePart") then Audio.tocar("gole", cab, { tom = 0.9 }) end
					local bocaM = bocaNoMundo(char)
					if bocaM then Particulas.migalhas(bocaM, rgb(120, 62, 34), 3, char) end -- caldo pingando
				end
			end
			maoD = DESCANSO_D:Lerp(maoD, k)
			maoE = Vector3.new(-1.5, -1, 0):Lerp(maoE, k)
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
			local resp = math.sin(agora * 2 * math.pi / 3) * 1.2 -- respiração
			jPesc.Transform = PosesArma.transform(jPesc, pescoco(cabecaBaixo * k, 6 * k, alturaCabeca))
			jRaiz.Transform = PosesArma.transform(jRaiz, tronco((4 + inclina + resp) * k))
			local c = comidaNaMao(char, id)
			if c and mordeu > c.mordidas then -- deu mais uma mordida: a comida diminui e caem migalhas
				c.mordidas = mordeu
				c.parte.Size *= if id == "comida" then 0.9 else 0.72
				migalhas(c.parte.Position, c.parte.Color, char, if plano.rapido then 7 else 4) -- bolacha esfarela mais
				Audio.tocar(if id == "maca" then "mordida_maca" else "mordida", c.parte, { tom = if plano.rapido then 1.15 else 1 })
			end
			vistos[char] = true
			continue
		end
		tirarComida(char)

		-- ===== se tratando =====
		local inicioT = char:GetAttribute("Curando") :: number?
		local com = char:GetAttribute("CurandoCom") :: string?
		if inicioT and com then
			local s = agoraServ - inicioT - Config.CURA_PEGA
			local daEsq = com == "kit" -- a bolsa vai na mão esquerda; o resto, na direita
			local lugar = PorteModelo.ondeCura(PorteModelo.equip(char), if daEsq then -1 else 1)
			if s < 0 then -- primeiro tira do colete (cinto, mochila ou bolso): a mão vai até lá e o item aparece nela
				local u = suave(math.min((s + Config.CURA_PEGA) / (Config.CURA_PEGA * 0.7), 1))
				local mao = (if daEsq then DESCANSO_E else DESCANSO_D):Lerp(lugar, u)
				if daEsq then
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, DESCANSO_D))
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, mao))
				else
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, mao))
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, DESCANSO_E))
				end
				jRaiz.Transform = CFrame.identity
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.35 * u, 0, 0)) -- olha para o bolso
				if u >= 1 then
					curaNaMao(char, com)
					local m = maoNoMundo(char, if daEsq then "Left" else "Right")
					if m and umaVez(char, inicioT, "pega") then Audio.tocar("ziper", m, { vol = 0.6, tom = 1.3 }) end
				end
				vistos[char] = true
				continue
			end
			local sai = suave(math.min(s / 0.35, 1)) -- a mão do item sai do bolso, não do lado do corpo
			local T = char:GetAttribute("CuraTempo") :: number? or 3
			local k = if s < 0.3 then suave(s / 0.3) elseif s < T - 0.3 then 1 else 1 - suave((s - (T - 0.3)) / 0.3)
			local item = curaNaMao(char, com)
			-- sons e partículas de cada tratamento (uma vez cada momento)
			local cab = char:FindFirstChild("Head")
			local mundoD = maoNoMundo(char, "Right")
			if com == "remedio" or com == "antibiotico" then
				if s >= 0.15 and umaVez(char, inicioT, "frasco") and item then Audio.tocar("frasco", item) end
				if s >= T * 0.55 and umaVez(char, inicioT, "engole") and cab and cab:IsA("BasePart") then Audio.tocar("gole", cab, { vol = 0.6, tom = 1.1 }) end
			elseif com == "bandagem" then
				if s >= 0.1 and umaVez(char, inicioT, "rasga") and mundoD then Audio.tocar("rasgar_pano", mundoD) end
				if s >= 0.45 and umaVez(char, inicioT, "enrola") and mundoD then Audio.tocar("bandagem", mundoD) end
				if mundoD and umaVez(char, inicioT, "fiapo" .. math.floor(s / 0.7)) then Particulas.fiapos(mundoD, rgb(233, 228, 214), 2) end
			elseif com == "kit" then
				local tt = s * 5 / T -- fases da tabela KIT
				if tt >= 0.7 and umaVez(char, inicioT, "ziper1") and item then Audio.tocar("ziper", item) end
				if tt >= 1.0 and umaVez(char, inicioT, "ziper2") and item then Audio.tocar("ziper", item, { tom = 1.15 }) end
				if tt >= 2.2 and umaVez(char, inicioT, "rasga") and mundoD then Audio.tocar("rasgar_pano", mundoD) end
				if tt >= 2.4 and umaVez(char, inicioT, "enrola") and mundoD then Audio.tocar("bandagem", mundoD) end
				if tt >= 2.2 and tt < 3.8 and mundoD and umaVez(char, inicioT, "fiapo" .. math.floor(tt / 0.4)) then Particulas.fiapos(mundoD, rgb(233, 228, 214), 2) end
				if tt >= 4.3 and umaVez(char, inicioT, "alivio") and cab and cab:IsA("BasePart") then respirar(cab) end -- solta o ar, aliviado
			end
			if com == "remedio" or com == "antibiotico" then
				-- frasco à boca; no fim, a cabeça joga para trás para engolir
				local mao = DESCANSO_D:Lerp(Vector3.new(0.15, 1.2, -0.7), k)
				jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, lugar:Lerp(mao, sai)))
				local engole = suave((s - T * 0.45) / (T * 0.3)) * k
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.45 * engole, 0, 0))
			else
				local descansoE = Vector3.new(-1.5, -1, 0)
				if com == "soro" then
					-- braço esquerdo na frente; a mão direita leva a seringa até ele e aperta o êmbolo
					local maoE = descansoE:Lerp(Vector3.new(-0.2, -0.2, -1.15), k)
					local aperta = suave((s - T * 0.4) / (T * 0.25))
					local maoD = DESCANSO_D:Lerp(Vector3.new(0.35, 0.1 - aperta * 0.12, -1.05), k)
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, lugar:Lerp(maoD, sai)))
					if item then -- o soro vai entrando: o líquido some
						local liq = item:FindFirstChildWhichIsA("Part")
						if liq then liq.Transparency = math.clamp(aperta, 0, 0.9) end
					end
				elseif com == "kit" then
					-- bolsa aberta na esquerda; a direita vai até ela e volta aplicando no braço esquerdo
					local maoE = descansoE:Lerp(Vector3.new(-0.45, -0.35, -1.35), k)
					local vai = (math.sin(s * 4.5) + 1) / 2
					local maoD = DESCANSO_D:Lerp(Vector3.new(-0.3, -0.05, -1.25):Lerp(Vector3.new(-0.95, 0.15, -0.45), vai), k)
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
				else
					-- bandagem: antebraço esquerdo na frente, a mão direita dá voltas com o rolo
					local maoE = descansoE:Lerp(Vector3.new(-0.15, -0.15, -1.15), k)
					local a = s * 9
					local volta = Vector3.new(-0.05, -0.05 + math.sin(a) * 0.3, -1.05 + math.cos(a) * 0.3)
					jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
					jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, lugar:Lerp(DESCANSO_D:Lerp(volta, k), sai)))
					if item then -- o rolo vai acabando
						local resto = 1 - math.clamp(s / T, 0, 1) * 0.6
						item.Size = Vector3.new(0.3, 0.3, 0.36) * resto
					end
				end
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.4 * k, 0.15 * k, 0))
			end
			jRaiz.Transform = CFrame.identity
			if com == "kit" then -- kit de primeiros socorros: as fases da tabela KIT, esticadas para o tempo do kit
				local tt = math.clamp(s * 5 / T, 0, 5)
				local i, u = trecho(KIT, tt)
				local ka, kb = KIT[i], KIT[i + 1]
				local rapido = (ka[1] >= 1.6 and kb[1] <= 1.8) or (ka[1] >= 0.7 and kb[1] <= 1.15) -- agulhada e trancos do zíper
				local w = if rapido then 1 - (1 - u) * (1 - u) else suave(u)
				local function v(n: number): number return mix(ka[n], kb[n], w) end
				local maoD = Vector3.new(v(6), v(7), v(8))
				if tt >= 2.2 and tt < 3.8 then -- enfaixando: a mão direita dá voltas no antebraço esquerdo (uma a cada 0,5 s)
					local ang = (tt - 2.2) / 0.5 * 2 * math.pi
					maoD = Vector3.new(-0.4 + math.cos(ang) * 0.28, -0.2 + math.sin(ang) * 0.28, -1.15)
				end
				local periodo = if tt < 4.3 then 2.2 else 3.5 -- ofegante, depois mais calmo
				local resp = math.sin(agora * 2 * math.pi / periodo) * 1.5
				jRaiz.Transform = PosesArma.transform(jRaiz, tronco(v(2) + resp))
				jPesc.Transform = PosesArma.transform(jPesc, pescoco(v(3), v(4), alturaCabeca))
				jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, lugar:Lerp(Vector3.new(v(9), v(10), v(11)), sai)))
				Corpo.coxa(char, "Left", v(5), v(5)) -- levanta a coxa para a agulhada, joelho dobrado
			end
			vistos[char] = true
			continue
		end
		tirarCura(char)

		-- ===== enchendo um galão =====
		if not posado and raiz and raiz:IsA("BasePart") and encherGalao(char, agoraServ, raiz, alturaCabeca, jRaiz, jPesc, jD, jE) then
			vistos[char] = true
			enchendo[char] = true
			continue
		end

		-- ===== vasculhando um carro: debruçado para dentro pela porta, as duas mãos remexendo =====
		local inicioV = char:GetAttribute("Vasculhando") :: number?
		local sv = if inicioV then agoraServ - inicioV else 99
		if sv < 6 and not posado then
			local k = suave(math.min(sv / 0.45, 1))
			local mexe = math.sin(sv * 8)
			local mexe2 = math.sin(sv * 8 + 1.7)
			jRaiz.Transform = PosesArma.transform(jRaiz, CFrame.Angles(-0.6 * k, 0, 0))
			if not movendo then Corpo.plantar(char, CFrame.Angles(-0.6 * k, 0, 0), 0.25 * k) end
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.3 * k, 0.25 * mexe * k, 0))
			local maoD = DESCANSO_D:Lerp(Vector3.new(0.5 + mexe * 0.18, -0.55 + mexe2 * 0.12, -1.4), k)
			local maoE = Vector3.new(-1.5, -1, 0):Lerp(Vector3.new(-0.5 - mexe2 * 0.18, -0.5 + mexe * 0.12, -1.35), k)
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, maoD))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, maoE))
			if inicioV and umaVez(char, inicioV, "v" .. math.floor(sv / 1.6)) then -- remexendo: barulho de coisas e poeirinha
				local m = maoNoMundo(char, if math.random() < 0.5 then "Right" else "Left")
				if m then
					Audio.tocar("vasculhar", m)
					Particulas.poeira(m, 2, 0.15)
				end
			end
			vistos[char] = true
			continue
		end

		-- ===== craftando =====
		if craftar(char, agoraServ, posado, alturaCabeca, jRaiz, jPesc, jD, jE) then
			vistos[char] = true
			continue
		end

		-- ===== infecção: tosse e tremedeira =====
		local tosse = char:GetAttribute("Tosse") :: number?
		local st = if tosse then agoraServ - tosse else 99
		if st < 1.3 then
			local forte = 1 - suave(st / 1.3)
			local solavanco = math.abs(math.sin(st * 16)) * forte
			local curva = CFrame.Angles(-0.12 - 0.22 * solavanco, 0, 0)
			jRaiz.Transform = if posado then jRaiz.Transform * curva else PosesArma.transform(jRaiz, curva)
			jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(-0.25 * solavanco, 0, 0))
			if not posado then -- mão esquerda na boca
				local k = suave(math.min(st, 1.3 - st) / 0.25)
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-1.5, -1, 0):Lerp(Vector3.new(-0.15, 1.15, -0.7), k)))
			end
			local cabeca = char:FindFirstChild("Head")
			if tosse and tosseVista[char] ~= tosse and cabeca and cabeca:IsA("BasePart") then
				tosseVista[char] = tosse
				for _ = 1, 6 do -- gotinhas escuras saindo da boca
					local f = peca(Vector3.one * (0.05 + math.random() * 0.05), rgb(70, 90, 50), Enum.Material.SmoothPlastic)
					f.Anchored = true
					local boca = (cabeca.CFrame * CFrame.new(0, -0.3, -0.85)).Position
					f.CFrame = CFrame.new(boca)
					f.Parent = workspace
					local alvo = boca + cabeca.CFrame.LookVector * (0.8 + math.random() * 0.8) + Vector3.new((math.random() - 0.5) * 0.6, -1.2 - math.random(), (math.random() - 0.5) * 0.6)
					TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(alvo), Transparency = 1 }):Play()
					Debris:AddItem(f, 0.6)
				end
			end
			vistos[char] = true
		end
		if (char:GetAttribute("Infeccao") :: number? or 0) >= 90 then -- terminal: tremendo
			local tr = CFrame.Angles((math.random() - 0.5) * 0.05, (math.random() - 0.5) * 0.04, (math.random() - 0.5) * 0.05)
			jRaiz.Transform = if posado or vistos[char] then jRaiz.Transform * tr else PosesArma.transform(jRaiz, tr)
			vistos[char] = true
		end

		-- ===== frio e calor =====
		local frioN = char:GetAttribute("Frio") :: number? or 0
		local calorN = char:GetAttribute("Calor") :: number? or 0
		local cabecaC = char:FindFirstChild("Head")
		if frioN > 0 and cabecaC and cabecaC:IsA("BasePart") and agora - (ultimaFumaca[char] or 0) > 1.3 then
			ultimaFumaca[char] = agora
			respirar(cabecaC)
		end
		if frioN >= 2 then
			local tr = CFrame.Angles((math.random() - 0.5) * 0.03, 0, (math.random() - 0.5) * 0.05)
			jRaiz.Transform = if posado or vistos[char] then jRaiz.Transform * tr else PosesArma.transform(jRaiz, tr)
			if not posado and not movendo then -- abraçando o corpo para esquentar
				local esfrega = math.sin(agora * 14) * 0.08
				jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, Vector3.new(-0.55, 0.05 + esfrega, -0.65)))
				jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(0.55, 0.15 - esfrega, -0.6)))
			end
			vistos[char] = true
		end
		-- perto da fogueira, parado e de mãos livres: mãos estendidas pro fogo, esfregando de vez em quando
		if char:GetAttribute("Aquecendo") and not posado and not movendo then
			local esfrega = math.max(0, math.sin(agora * 0.9)) * math.sin(agora * 16) * 0.12
			jD.Transform = PosesArma.transform(jD, PosesArma.bracoDireitoPara(POSE0, Vector3.new(0.35 + esfrega, -0.15, -1.55)))
			jE.Transform = PosesArma.transform(jE, PosesArma.bracoEsquerdoPara(POSE0, Vector3.new(-0.35 + esfrega, -0.1, -1.55)))
			vistos[char] = true
		end
		-- molhado fora da chuva: pingando dos braços e da roupa
		local mo = char:GetAttribute("Molhado") :: number? or 0
		if mo > 30 and (workspace:GetAttribute("Chuva") :: number? or 0) < 0.1 and agora - (ultimoSuor[char] or 0) > 1.2 - mo / 100 then
			ultimoSuor[char] = agora
			local de = maoNoMundo(char, if math.random() < 0.5 then "Left" else "Right")
			if de then
				local g = Instance.new("Part")
				g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
				g.Size = Vector3.new(0.06, 0.1, 0.06)
				g.Color = rgb(170, 195, 215)
				g.Transparency = 0.3
				g.CFrame = CFrame.new(de)
				g.Parent = workspace
				TweenService:Create(g, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(de - Vector3.new(0, 2.5, 0)), Transparency = 1 }):Play()
				Debris:AddItem(g, 0.55)
			end
		end
		if calorN >= 2 and cabecaC and cabecaC:IsA("BasePart") and agora - (ultimoSuor[char] or 0) > 0.6 then
			ultimoSuor[char] = agora
			local g = Instance.new("Part")
			g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
			g.Size = Vector3.new(0.07, 0.12, 0.07)
			g.Color = rgb(190, 225, 240)
			g.Material = Enum.Material.Glass
			g.Transparency = 0.2
			local de = (cabecaC.CFrame * CFrame.new((math.random() - 0.5) * 1.4, 0.3, (math.random() - 0.5) * 1.4)).Position
			g.CFrame = CFrame.new(de)
			g.Parent = workspace
			TweenService:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(de - Vector3.new(0, 2.5, 0)), Transparency = 1 }):Play()
			Debris:AddItem(g, 0.75)
		end

		-- ===== pouca vida: mancando =====
		if hum.Health < Config.VIDA_MANCANDO and movendo then
			local passo = math.sin(agora * 5.5)
			local manca = CFrame.new(0, -math.max(0, passo) * 0.18, 0) * CFrame.Angles(-0.12, 0, passo * 0.09)
			jRaiz.Transform = if posado then jRaiz.Transform * manca else PosesArma.transform(jRaiz, manca)
			vistos[char] = true
		end

		-- ===== cansado =====
		if char:GetAttribute("Cansado") then
			local cabeca = char:FindFirstChild("Head")
			if cabeca and cabeca:IsA("BasePart") and agora - (ultimaFumaca[char] or 0) > 0.5 then
				ultimaFumaca[char] = agora
				respirar(cabeca)
			end
			if not posado and not movendo then
				-- mãos nas coxas, tronco curvado subindo e descendo com a respiração
				local tronco = CFrame.new(0, -0.15 + bob * 0.03, -0.1) * CFrame.Angles(-0.45 + bob * 0.05, 0, 0)
				local ombroD = (tronco * CFrame.new(1, 0.5, 0)).Position
				local ombroE = (tronco * CFrame.new(-1, 0.5, 0)).Position
				jRaiz.Transform = PosesArma.transform(jRaiz, tronco)
				Corpo.plantar(char, tronco)
				jD.Transform = PosesArma.transform(jD, tronco:Inverse() * PosesArma.braco(ombroD, Vector3.new(0.55, -1.9, -0.6), PIVO_D))
				jE.Transform = PosesArma.transform(jE, tronco:Inverse() * PosesArma.braco(ombroE, Vector3.new(-0.55, -1.9, -0.6), PIVO_E))
				jPesc.Transform = PosesArma.transform(jPesc, CFrame.new(0, alturaCabeca, 0) * CFrame.Angles(0.35 + bob * 0.06, 0, 0))
			else
				-- andando ou armado: só inclina e respira pesado
				local inclina = CFrame.Angles(-0.18 + bob * 0.04, 0, 0)
				jRaiz.Transform = if posado then jRaiz.Transform * inclina else PosesArma.transform(jRaiz, inclina)
			end
			vistos[char] = true
		end
		local cansadoParado = char:GetAttribute("Cansado") and not posado and not movendo

		-- ===== andando / correndo / pouso (todos, armados ou não) =====
		-- corpo: inclina para a frente em volta do quadril (pitch), deita para o lado em volta dos pés (rolo) e desce
		-- no pouso; o quadril desfaz o pitch (pernas retas) e, armado andando de lado, gira as pernas para o passo
		local L = Locomocao.de(char)
		if L and not cansadoParado and raiz and raiz:IsA("BasePart") then
			-- acabou de sair de outro bloco (comer, beber, vasculhar...): volta ao normal antes de inclinar
			if mexidos[char] and not vistos[char] and not posado then
				Corpo.soltar(char)
			end
			local ag = L.agacha
			local pitch = L.pitch - ag * 0.5 -- no pouso o tronco também vai um pouco para a frente
			local corpo = CFrame.new(0, -3, 0) * CFrame.Angles(0, 0, L.rolo) * CFrame.new(0, 3 - ag, 0)
				* CFrame.new(0, -1, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 1, 0)
			local qT = CFrame.identity -- giro do tronco (espaço da raiz) antes da inclinação
			sobre(jRaiz, function(b)
				qT = (jRaiz.C0 * b * jRaiz.C1:Inverse()).Rotation
				return jRaiz.C0:Inverse() * corpo * jRaiz.C0 * b
			end)
			-- lado do passo (só armado, quando o corpo aponta para um lado e anda para outro): ângulo entre a frente do
			-- tronco e a direção do movimento, dobrado para ±90° (andar de costas usa a mesma linha)
			local vh = L.vel.Magnitude
			local pernas = 0
			if posado and vh > 2 then
				local f = qT.LookVector
				local ang = math.atan2(-L.vel.X, -L.vel.Z) - math.atan2(-f.X, -f.Z)
				ang = (ang + math.pi) % (2 * math.pi) - math.pi
				if ang > math.pi / 2 then ang -= math.pi elseif ang < -math.pi / 2 then ang += math.pi end
				pernas = math.clamp(ang, -Config.PERNAS_LADO_MAX, Config.PERNAS_LADO_MAX) * math.clamp((vh - 2) / 6, 0, 1)
			end
			local qD, qE = Corpo.junta(char, "quadrilD"), Corpo.junta(char, "quadrilE")
			local a = if ag > 0.01 then math.acos(math.clamp(1 - ag / 2, 0.2, 1)) else 0 -- pouso: coxa para a frente
			-- o pitch foi em volta do X da raiz; no espaço do tronco (que pode estar girado na pose de tiro) é este
			local desfaz = qT:Inverse() * CFrame.Angles(-pitch, 0, 0) * qT * CFrame.Angles(0, pernas, 0)
			if qD then sobre(qD, function(b) return noC0(qD, desfaz) * CFrame.Angles(a, 0, 0) * b end) end
			if qE then sobre(qE, function(b) return noC0(qE, desfaz) * CFrame.Angles(a, 0, 0) * b end) end
			-- correndo sem arma: os braços do Animate balançam mais
			if not posado and movendo and char:GetAttribute("Correndo") then
				local amp = 1 + 0.3 * math.clamp((vh - Config.ANDAR_VEL) / (Config.CORRER_VEL - Config.ANDAR_VEL), 0, 1)
				for _, n in { "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow" } do
					local jb = Corpo.real(char, n)
					sobre(jb, function(b)
						local eixo, a = b:ToAxisAngle()
						return if a > 1e-4 then CFrame.new(b.Position) * CFrame.fromAxisAngle(eixo, a * amp) else b
					end)
				end
			end
			-- pouso: o corpo desceu `ag`; coxa para a frente e joelho dobrado deixam os pés no chão
			if a > 0 then
				for _, l in { "Right", "Left" } do
					for n, g in { Knee = -2 * a, Ankle = a } :: { [string]: number } do
						local jp = Corpo.real(char, l .. n)
						if jp then sobre(jp, function(b) return CFrame.Angles(g, 0, 0) * b end) end
					end
				end
			end
			loco[char] = true
		end
	end
	-- quem parou de beber/correr/ofegar volta ao normal (o que está posado o EfeitosArma já cuida)
	local sairam: { [Model]: boolean } = table.clone(mexidos)
	for char in locoAnt do sairam[char] = true end
	for char in sairam do
		if not vistos[char] then
			tirarCopo(char)
			tirarComida(char)
			tirarCura(char)
			tirarMartelo(char)
			marcas[char] = nil
			if not posados[char] and not loco[char] then
				Corpo.soltar(char)
			end
		end
	end
	GalaoNaMao.limpar(enchendo)
	mexidos = vistos
	locoAnt = loco
end

return AnimCorpo
