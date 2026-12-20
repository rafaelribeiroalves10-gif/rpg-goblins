--!strict
-- Estado de movimento de TODOS os personagens (só leitura, nada aqui mexe em junta), atualizado uma vez por quadro
-- pelo EfeitosArma (Locomocao.passo) e lido por EfeitosArma (balanço/coice/arma baixa), AnimCorpo (inclinação,
-- pernas de lado, aterrissagem) e CameraOmbro (tranco do pouso):
--   vel/acel: velocidade e aceleração no espaço da HumanoidRootPart (x direita, z para trás), suavizadas — o
--             Humanoid acelera quase na hora, então a aceleração crua é um pico de 1 quadro;
--   giro: velocidade de giro (rad/s, + = anti-horário visto de cima), pela diferença do ângulo entre quadros (o
--         CameraOmbro gira a raiz direto no CFrame, sem velocidade angular);
--   pitch/rolo: inclinação do corpo (para a frente / para o lado) já suavizada; agacha: studs que o corpo desce no
--               pouso de um pulo/queda; fase: fase do passo (anda com a velocidade);
--   molas do coice do corpo (braços, tronco, giro e recuo), cutucadas a cada tiro (Locomocao.coice).
-- Molas: x'' = -w²·x - 2·z·w·x' (w = 2π·freq, z = amortecimento < 1: volta rápido com um tiquinho de passada).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: ModuleScript) :: any

local Locomocao = {}
Locomocao.tiroLocal = -9 -- os.clock() do último clique de tiro de quem joga (a arma sobe sem esperar a rede)

export type Mola = { x: number, v: number, w: number, z: number, pico: number }
export type Estado = {
	vel: Vector3, acel: Vector3, giro: number, yaw: number,
	pitch: number, rolo: number, agacha: number, fase: number,
	vyAnt: number, vyMin: number, caindo: boolean, pousoEm: number, pousoForca: number,
	braco: Mola, tronco: Mola, torce: Mola, recua: Mola,
}

-- quanto do impulso vira pico numa mola com amortecimento z (deslocamento máximo = v0 / w * fator)
local function fatorPico(z: number): number
	local r = math.sqrt(1 - z * z)
	return math.exp(-z / r * math.atan2(r, z))
end
function Locomocao.mola(freq: number, z: number): Mola
	return { x = 0, v = 0, w = 2 * math.pi * freq, z = z, pico = fatorPico(z) }
end
-- empurra a mola para o deslocamento máximo chegar perto de `pico` (somando com o que já está andando)
function Locomocao.empurra(m: Mola, pico: number)
	m.v += pico * m.w / m.pico
end
-- solução exata do oscilador amortecido para o passo dt (estável em qualquer fps, sem perder energia)
function Locomocao.passoMola(m: Mola, dt: number)
	if m.x == 0 and m.v == 0 then return end
	local a, wd = m.z * m.w, m.w * math.sqrt(1 - m.z * m.z)
	local ex, c, s = math.exp(-a * dt), math.cos(wd * dt), math.sin(wd * dt)
	local x, v = m.x, m.v
	m.x = ex * (x * c + (v + a * x) / wd * s)
	m.v = ex * (v * c - (m.w * m.w * x + a * v) / wd * s)
	if math.abs(m.x) < 1e-5 and math.abs(m.v) < 1e-4 then
		m.x, m.v = 0, 0
	end
end

local estados: { [Model]: Estado } = {}

local function novo(yaw: number): Estado
	return {
		vel = Vector3.zero, acel = Vector3.zero, giro = 0, yaw = yaw,
		pitch = 0, rolo = 0, agacha = 0, fase = 0,
		vyAnt = 0, vyMin = 0, caindo = false, pousoEm = -9, pousoForca = 0,
		braco = Locomocao.mola(Config.COICE_FREQ_BRACO, 0.55),
		tronco = Locomocao.mola(Config.COICE_FREQ_TRONCO, 0.6),
		torce = Locomocao.mola(Config.COICE_FREQ_TRONCO, 0.6),
		recua = Locomocao.mola(Config.COICE_FREQ_BRACO, 0.6),
	}
end

local function aprox(atual: number, alvo: number, tau: number, dt: number): number
	return atual + (alvo - atual) * (1 - math.exp(-dt / tau))
end

local function suave(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- curva do pouso: desce rápido (POUSO_DESCE da duração) e volta devagar
local function curvaPouso(u: number): number
	local d = Config.POUSO_DESCE
	if u < 0 then return 0 end
	if u < d then return math.sin(u / d * math.pi / 2) end
	return 1 - suave((u - d) / (1 - d))
end

-- estado do personagem (nil se ainda não tem); o EfeitosArma chama passo() antes de qualquer leitura
function Locomocao.de(char: Model): Estado?
	return estados[char]
end

local function atualizar(char: Model, raiz: BasePart, hum: Humanoid, dt: number, agora: number)
	local look = raiz.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local e = estados[char]
	if not e then
		e = novo(yaw)
		estados[char] = e
	end
	-- giro (rad/s) pela diferença de ângulo, com volta em ±π
	local dy = yaw - e.yaw
	if dy > math.pi then dy -= 2 * math.pi elseif dy < -math.pi then dy += 2 * math.pi end
	e.yaw = yaw
	e.giro = aprox(e.giro, math.clamp(dy / math.max(dt, 1e-3), -12, 12), 0.08, dt)
	-- velocidade e aceleração no espaço da raiz (horizontal)
	local vm = raiz.AssemblyLinearVelocity
	local vLocal = raiz.CFrame:VectorToObjectSpace(Vector3.new(vm.X, 0, vm.Z))
	local antes = e.vel
	e.vel = antes:Lerp(vLocal, 1 - math.exp(-dt / 0.12))
	e.acel = e.acel:Lerp((e.vel - antes) / math.max(dt, 1e-3), 1 - math.exp(-dt / 0.1))
	local vh = e.vel.Magnitude
	local noChao = hum.FloorMaterial ~= Enum.Material.Air
	-- fase do passo: uma passada por ~1,1 s andando, mais rápida correndo
	e.fase = (e.fase + dt * 2 * math.pi * 0.9 * math.min(vh / Config.ANDAR_VEL, 1.6)) % (4 * math.pi)
	-- inclinação para a frente (velocidade + aceleração) e para o lado (curva + andar de lado)
	local frente = -e.vel.Z
	local base = Config.CORPO_INCLINA_ANDAR * math.clamp(frente / Config.ANDAR_VEL, -0.5, 1)
		+ Config.CORPO_INCLINA_CORRER * math.clamp((frente - Config.ANDAR_VEL) / (Config.CORRER_VEL - Config.ANDAR_VEL), 0, 1)
	local alvoP = base + Config.CORPO_INCLINA_ACEL * (-e.acel.Z)
	local rapidez = math.clamp(vh / Config.ANDAR_VEL, 0, 1.5)
	local alvoR = Config.CORPO_INCLINA_CURVA * e.giro * rapidez
		- Config.CORPO_INCLINA_ACEL * e.acel.X - Config.CORPO_INCLINA_LADO * math.clamp(e.vel.X / Config.ANDAR_VEL, -1, 1)
	if not noChao or hum.Sit then alvoP, alvoR = alvoP * 0.3, 0 end
	local m = Config.CORPO_INCLINA_MAX
	-- pitch: + para trás (como CFrame.Angles em X); inclinar para a frente é negativo
	e.pitch = aprox(e.pitch, -math.clamp(alvoP, -m * 0.5, m), 0.12, dt)
	e.rolo = aprox(e.rolo, math.clamp(alvoR, -m * 0.6, m * 0.6), 0.12, dt)
	-- pouso: caiu rápido (vy < -12) e parou de cair = pousou; força pela velocidade da queda
	local vy = vm.Y
	if vy < -12 and not hum.Sit then
		e.caindo = true
		e.vyMin = math.min(e.vyMin, vy)
	elseif e.caindo and vy > -3 then
		e.caindo = false
		e.pousoEm = agora
		e.pousoForca = math.clamp((-e.vyMin - 12) / 45, 0.25, 1)
		e.vyMin = 0
	end
	e.vyAnt = vy
	e.agacha = Config.POUSO_AGACHA * e.pousoForca * curvaPouso((agora - e.pousoEm) / Config.POUSO_TEMPO)
	for _, mo in { e.braco, e.tronco, e.torce, e.recua } do Locomocao.passoMola(mo, dt) end
end

-- um passo para todos os jogadores (chamado uma vez por quadro, antes das poses)
function Locomocao.passo(dt: number)
	dt = math.clamp(dt, 1 / 240, 0.1)
	local agora = os.clock()
	local vivos: { [Model]: boolean } = {}
	for _, j in Players:GetPlayers() do
		local char = j.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local raiz = char and char:FindFirstChild("HumanoidRootPart")
		if char and hum and raiz and raiz:IsA("BasePart") and hum.Health > 0 then
			atualizar(char, raiz, hum, dt, agora)
			vivos[char] = true
		end
	end
	for c in estados do
		if not vivos[c] then estados[c] = nil end
	end
end

-- coice no corpo de quem atirou: `forca` 1 = escopeta (os picos de Config.COICE_*), menor nas armas leves;
-- o tronco torce um pouco para um lado ou outro (sorteado) para não ficar mecânico
function Locomocao.coice(char: Model, forca: number)
	local e = estados[char]
	if not e or forca <= 0 then return end
	Locomocao.empurra(e.braco, Config.COICE_BRACO * forca)
	Locomocao.empurra(e.tronco, Config.COICE_TRONCO * forca)
	Locomocao.empurra(e.recua, Config.COICE_RECUA * forca)
	Locomocao.empurra(e.torce, Config.COICE_TORCE * forca * (if math.random() < 0.5 then -1 else 1))
end

return Locomocao
