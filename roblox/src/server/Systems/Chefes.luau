--!strict
-- Os poderes dos chefes das ondas (a lista deles: Shared/ChefesModelo). Quem faz o chefe andar, perseguir e bater é o
-- Systems/Zumbis; de tempos em tempos ele tenta um poder desta tabela. Todo golpe de área avisa antes: um círculo no chão
-- vai enchendo (remote "Poder", Controllers/Poderes) e só machuca quem ficou dentro quando encheu. Rolar também salva.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ChefesModelo = require(ReplicatedStorage.Shared.ChefesModelo)
local Zumbis = require(script.Parent.Zumbis)
local Armas = require(script.Parent.Armas)
local Coletes = require(script.Parent.Coletes)
local Rede = require(script.Parent.Rede)
local Rolamento = require(script.Parent.Rolamento)

local Chefes = {}

local Z = Zumbis.interno
local rng = Random.new()
type V3 = Vector3

-- mais zumbis no meio da luta: Systems/Ondas põe na conta da onda (fora dela, nascem soltos)
local reforco: ((V3, number) -> boolean)? = nil
function Chefes.definirReforco(f: (V3, number) -> boolean) reforco = f end

local function noChao(p: V3): V3 return Z.chao(p + Vector3.new(0, 1, 0)) end

-- machuca os jogadores a até `raio` de `pos` (parede no meio protege; rolando passa)
local function ferir(pos: V3, raio: number, dano: number, joga: number, cai: number, poca: boolean?)
	for _, a in Z.alvos() do
		local rel = (a :: BasePart).Position - pos
		local char = (a :: BasePart).Parent
		local h = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not char:IsA("Model") or not h or math.abs(rel.Y) > 7 or Vector2.new(rel.X, rel.Z).Magnitude > raio then continue end
		if not poca and Rolamento.invencivel(char) then continue end
		if Z.parede(pos + Vector3.new(0, 2, 0), a.Position) then continue end
		Coletes.dano(h, dano, "outro", nil, pos)
		if joga > 0 or cai > 0 then
			local plano = rel * Vector3.new(1, 0, 1)
			local dir = if plano.Magnitude > 0.1 then plano.Unit else Vector3.zero
			Z.empurrar(char, dir * joga + Vector3.new(0, joga * 0.45, 0), cai)
		end
	end
end
Chefes.ferir = ferir

-- o círculo aparece agora e estoura daqui a `atraso` s; `depois` roda na hora do estouro
local function area(e: any, pos: V3, raio: number, atraso: number, dano: number, joga: number, cai: number, cor: string, jeito: string, depois: (() -> ())?)
	Rede.todos("Poder", "area", pos, raio, atraso, cor, jeito)
	task.delay(atraso, function()
		if e.hum.Health <= 0 then return end
		ferir(pos, raio, dano, joga, cai)
		if depois then depois() end
	end)
end
-- fica no chão machucando quem pisa
local function poca(pos: V3, raio: number, dura: number, dano: number, cor: string)
	Rede.todos("Poder", "poca", pos, raio, dura, cor)
	task.spawn(function()
		for _ = 1, math.floor(dura / 0.5) do
			task.wait(0.5)
			ferir(pos, raio, dano, 0, 0, true)
		end
	end)
end
local function daqui(e: any, alto: number): V3
	return e.raiz.Position + e.raiz.CFrame.LookVector * e.tipo.escala + Vector3.new(0, alto * e.tipo.escala, 0)
end
-- onde o alvo vai estar daqui a `t` s (se continuar andando igual)
local function prever(a: BasePart, t: number): V3
	return noChao(a.Position + a.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * t)
end

-- cada poder: tenta usar e devolve true se começou. Recarga própria (segundos) na segunda tabela
type Poder = (Model, any, BasePart, number, { BasePart }, any) -> boolean
local PODERES: { [string]: Poder } = {}
local RECARGA: { [string]: number } = { pisao = 6, cuspe = 7, arremesso = 7, invocar = 22, fogo = 14, choque = 11, some = 10, regenera = 20, comando = 18, furia = 999 }

function PODERES.pisao(m, e, _alvo, dist, _alvos, def)
	local raio = 5 + 4 * e.tipo.escala
	if dist > raio then return false end
	Z.agir(m, e, "pisao", 1.5)
	Z.parar(e)
	area(e, noChao(e.raiz.Position), raio, 0.85, e.tipo.dano * 0.9, 30, 1.1, def.cor, "terra")
	return true
end

function PODERES.cuspe(m, e, alvo, dist, _alvos, def)
	if dist < 9 or dist > 75 or Z.parede(daqui(e, 1.5), alvo.Position) then return false end
	local n = Z.agir(m, e, "cuspe", 1.5)
	Z.parar(e)
	Z.virarPara(e, alvo.Position)
	task.delay(0.5, function()
		if not Z.vale(m, e, n) then return end
		for k = 0, 2 do -- um onde você está, os outros para onde você vai
			local p = prever(alvo, k * 0.7) + (if k == 0 then Vector3.zero else Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)))
			local t = 0.95 + k * 0.15
			Rede.todos("Poder", "voa", daqui(e, 1.5), p, t, def.cor, "gosma")
			area(e, p, 5, t, e.tipo.dano * 0.5, 0, 0, def.cor, "gosma", function() poca(p, 5, 4, 5, def.cor) end)
		end
	end)
	return true
end

function PODERES.arremesso(m, e, alvo, dist, _alvos, def)
	if dist < 14 or dist > 85 then return false end
	local bomba = def.onda == 75
	local n = Z.agir(m, e, "arremesso", 1.6)
	Z.parar(e)
	Z.virarPara(e, alvo.Position)
	task.delay(0.7, function()
		if not Z.vale(m, e, n) then return end
		local t = 0.8 + dist * 0.008
		local p = prever(alvo, t * 0.7)
		Rede.todos("Poder", "voa", daqui(e, 3), p, t, def.cor, if bomba then "bomba" else "pedra")
		area(e, p, 7, t, e.tipo.dano, 36, 0.9, def.cor, "terra", function()
			if bomba then Rede.todos("EfeitoExplosao", p, 9) end
		end)
	end)
	return true
end

function PODERES.invocar(m, e, _alvo, dist, _alvos, def)
	if dist > 90 or (e.invocou or 0) >= 4 then return false end
	e.invocou = (e.invocou or 0) + 1
	local n = Z.agir(m, e, "invoca", 1.8)
	Z.parar(e)
	m:SetAttribute("Acordou", workspace:GetServerTimeNow()) -- o urro
	task.delay(1, function()
		if not Z.vale(m, e, n) then return end
		for _ = 1, 3 + math.floor(def.onda / 25) do
			local a = rng:NextNumber(0, math.pi * 2)
			local p = noChao(e.raiz.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(5, 10))
			Rede.todos("Poder", "fumaca", p, def.cor)
			if not (reforco and reforco(p, def.onda)) then Zumbis.criar("andarilho", p, true) end
		end
	end)
	return true
end

-- corre pegando fogo e deixa um rastro
function PODERES.fogo(m, e, _alvo, dist, _alvos, def)
	if dist > 60 then return false end
	Z.agir(m, e, "invoca", 1)
	Z.parar(e)
	task.spawn(function()
		for _ = 1, 9 do
			task.wait(0.6)
			if e.hum.Health <= 0 or not m.Parent then return end
			poca(noChao(e.raiz.Position), 3.6, 3.5, 6, def.cor)
		end
	end)
	return true
end

-- raios caindo onde cada jogador está, três vezes: é só não ficar parado
function PODERES.choque(m, e, _alvo, dist, _alvos, def)
	if dist > 80 then return false end
	local n = Z.agir(m, e, "invoca", 1.6)
	Z.parar(e)
	task.spawn(function()
		for _ = 1, 3 do
			if not Z.vale(m, e, n) then return end
			for _, a in Z.alvos() do
				if (a.Position - e.raiz.Position).Magnitude < 90 then
					area(e, noChao(a.Position), 5, 0.85, e.tipo.dano * 0.55, 4, 0.5, def.cor, "raio")
				end
			end
			task.wait(0.5)
		end
	end)
	return true
end

-- some na fumaça e aparece nas costas do alvo
function PODERES.some(m, e, alvo, dist, _alvos, def)
	if dist < 12 or dist > 80 or math.abs(alvo.Position.Y - e.raiz.Position.Y) > 9 then return false end
	local tras = alvo.Position - alvo.CFrame.LookVector * Vector3.new(1, 0, 1) * (4 + 2.5 * e.tipo.escala)
	if Z.parede(alvo.Position, tras) or Z.parede(e.raiz.Position, alvo.Position) then return false end
	Z.agir(m, e, "grito", 0.6)
	Rede.todos("Poder", "fumaca", e.raiz.Position, def.cor)
	local chao = noChao(tras)
	local p = chao + Vector3.new(0, 3 * e.tipo.escala + 0.2, 0)
	m:PivotTo(CFrame.lookAt(p, Vector3.new(alvo.Position.X, p.Y, alvo.Position.Z)))
	Rede.todos("Poder", "fumaca", p, def.cor)
	return true
end

-- para e se cura; um tranco (cambalear) interrompe
function PODERES.regenera(m, e, _alvo, dist)
	if e.hum.Health > e.hum.MaxHealth * 0.7 or dist < 10 or (e.curou or 0) >= 4 then return false end
	e.curou = (e.curou or 0) + 1
	local n = Z.agir(m, e, "invoca", 3)
	Z.parar(e)
	task.spawn(function()
		for _ = 1, 6 do
			task.wait(0.48)
			if not Z.vale(m, e, n) then return end
			e.hum.Health = math.min(e.hum.MaxHealth, e.hum.Health + e.hum.MaxHealth * 0.012)
			Rede.todos("Poder", "cura", e.raiz.Position)
		end
	end)
	return true
end

-- grita uma ordem: os zumbis em volta correm mais por uns segundos
function PODERES.comando(m, e)
	local perto = 0
	local ate = os.clock() + 9
	for outro, o in Z.vivos do
		if outro ~= m and o.horda and (o.raiz.Position - e.raiz.Position).Magnitude < 130 then
			o.animadoAte = ate
			perto += 1
		end
	end
	if perto == 0 then return false end
	Z.agir(m, e, "invoca", 1.2)
	Z.parar(e)
	m:SetAttribute("Acordou", workspace:GetServerTimeNow())
	return true
end

-- com menos da metade da vida, fica furioso até o fim: mais rápido e mais forte
function PODERES.furia(m, e, _alvo, _dist, _alvos, def)
	if e.furia or e.hum.Health > e.hum.MaxHealth * 0.45 then return false end
	e.furia = true
	e.tipo.dano *= 1.2
	m:SetAttribute("Furia", def.cor)
	Z.agir(m, e, "grito", 0.95)
	Z.parar(e)
	m:SetAttribute("Acordou", workspace:GetServerTimeNow())
	return true
end

function Chefes.init()
	Zumbis.definirPoderes(PODERES, RECARGA)
	Zumbis.aoNascerChefe(function(m: Model, e: any, def: ChefesModelo.Chefe)
		if table.find(def.poderes, "escudo") then m:SetAttribute("Escudo", true) end -- Systems/Coletes: tiro de frente quase não passa
		if table.find(def.poderes, "explode") then
			e.hum.Died:Connect(function() -- os explosivos dele: 1,6 s para correr
				local p = noChao(e.raiz.Position)
				Rede.todos("Poder", "area", p, 14, 1.6, def.cor, "terra")
				task.delay(1.6, function() Armas.explodir(p + Vector3.new(0, 1, 0), 14, Config.CHEFE_EXPLODE) end)
			end)
		end
	end)
end

return Chefes
