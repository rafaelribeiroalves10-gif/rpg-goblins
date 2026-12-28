--!strict
-- Partículas do que se mexe no mapa (cubinhos do Particulas, só neste cliente e só perto):
--   * rodas: terra levantada, água espirrada na chuva e borracha queimando na freada ou derrapando;
--   * zumbis: poeira ao nascer e ao correr, reboco caindo na escalada, baque ao cair morto e nuvem ao sumir de manhã;
--   * portas: pó ao abrir e lascas, faíscas ou cacos quando o zumbi bate;
--   * jogadores: rolar, deitar, rastejar, remexer gaveta e passo na rua molhada;
--   * no ar: folhas ao vento na rua, pó flutuando dentro de casa, vapor nos bueiros de noite; e o baque da caixa de suprimentos.
-- O enfeite só nasce se sobrar vaga (Particulas.sobra): tiro e golpe têm preferência. No celular, metade da frequência.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Particulas = require(script.Parent:WaitForChild("Particulas") :: ModuleScript) :: any

local ParticulasMundo = {}

local rgb = Color3.fromRGB
local LENTO = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 2 else 1
local M = Enum.Material
local TERRA: { [Enum.Material]: boolean } = { [M.Ground] = true, [M.Sand] = true, [M.Mud] = true, [M.Grass] = true, [M.LeafyGrass] = true }
local FOLHAS = { rgb(150, 112, 46), rgb(176, 138, 52), rgb(112, 118, 54), rgb(132, 84, 40) }

local function numero(i: Instance, nome: string): number return i:GetAttribute(nome) :: number? or 0 end
local function molhado(): boolean return numero(workspace, "Umidade") > 0.3 end

-- o chão embaixo de um ponto (sem contar o próprio modelo nem os cubinhos)
local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Exclude
local function chao(pos: Vector3, fundo: number, ignorar: Instance): RaycastResult?
	filtro.FilterDescendantsInstances = { ignorar }
	return workspace:Raycast(pos, Vector3.new(0, -fundo, 0), filtro)
end

-- pó da cor do chão de terra; no asfalto, cinza
local function corDoChao(r: RaycastResult): { Color3 }?
	if r.Instance.Name == "Chao" then return { rgb(142, 128, 98) } end -- no gramado, o que sobe é terra
	return if TERRA[r.Material] and r.Instance:IsA("BasePart") then { r.Instance.Color:Lerp(rgb(170, 150, 120), 0.55) } else nil
end

-- leque de água que a roda levanta
local AGUA = { rgb(196, 214, 224), rgb(160, 186, 200), rgb(222, 232, 238) }
local function respingo(pos: Vector3, forca: number, tras: Vector3)
	Particulas.emitir(pos, 3, {
		cores = AGUA, tam = { 0.12, 0.26 }, vel = tras * 4 * forca + Vector3.new(0, 4 + 5 * forca, 0), espalha = 1.5 + 2 * forca, gravidade = 24,
		vida = { 0.45, 0.8 }, transp = 0.3, chao = true, quica = 0,
	})
end

-- ===================== rodas =====================
local velAntes: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local function rodas(dt: number)
	for _, tag in { "Moto", "Viatura" } do
		for _, m in CollectionService:GetTagged(tag) do
			local raiz = if m:IsA("Model") then m.PrimaryPart else nil
			if not raiz or not Particulas.perto(raiz.Position, 80) then continue end
			local cf, vel = raiz.CFrame, raiz.AssemblyLinearVelocity
			local frente, lado = math.abs(vel:Dot(cf.LookVector)), math.abs(vel:Dot(cf.RightVector))
			local freou = ((velAntes[m] or frente) - frente) / dt > 28 and frente > 6
			velAntes[m] = frente
			if frente < 8 and lado < 6 then continue end
			local tras = cf.Position - cf.LookVector * raiz.Size.Z * 0.4
			local r = chao(tras, 7, m)
			if not r then continue end -- no ar
			for _, x in (if tag == "Moto" then { 0 } else { -1, 1 }) :: { number } do
				local p = r.Position + cf.RightVector * x * raiz.Size.X * 0.4 + Vector3.new(0, 0.15, 0)
				if freou or lado > 7 then
					Particulas.poeira(p, 2, 0.6, { rgb(205, 205, 205), rgb(170, 170, 172) }) -- borracha queimando
				elseif not Particulas.sobra() then
					continue
				elseif molhado() and not TERRA[r.Material] then
					respingo(p, math.min(1, frente / 60), -cf.LookVector)
				elseif TERRA[r.Material] then
					Particulas.poeira(p, 2, math.min(1, frente / 60), corDoChao(r))
				elseif frente > 35 then
					Particulas.poeira(p, 1, 0.2)
				end
			end
		end
	end
end

-- ===================== zumbis =====================
type Zumbi = { sinais: { RBXScriptConnection }, morto: boolean, ultimo: Vector3, prox: number }
local zumbis: { [Model]: Zumbi } = {}
local comecou = math.huge -- os que já estavam no mapa quando ele entrou não "nascem"
local TERRENO = { rgb(104, 82, 58), rgb(128, 104, 76), rgb(86, 68, 48) }

local function raizDe(m: Model): BasePart?
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function ligarZumbi(m: Instance)
	if not m:IsA("Model") or zumbis[m] then return end
	local z: Zumbi = { sinais = {}, morto = false, ultimo = m:GetPivot().Position, prox = 0 }
	zumbis[m] = z
	if os.clock() > comecou and m:GetAttribute("Horda") then -- brota do chão
		task.delay(0.1, function()
			local raiz = raizDe(m)
			if not raiz then return end
			local pe = raiz.Position - Vector3.new(0, 2.8, 0)
			for i = 1, 5 do -- em roda dos pés: no meio o corpo esconde
				local a = i * math.pi * 0.4
				local p = pe + Vector3.new(math.cos(a) * 1.5, 0.1, math.sin(a) * 1.5)
				Particulas.poeira(p, 1, 0.8, TERRENO)
				Particulas.lascas(p, nil, TERRENO[1], 1)
			end
		end)
	end
	task.spawn(function()
		local hum = m:WaitForChild("Humanoid", 10)
		if not hum or not hum:IsA("Humanoid") or zumbis[m] ~= z then return end
		if hum.Health <= 0 then z.morto = true end
		table.insert(z.sinais, hum.Died:Connect(function()
			if z.morto then return end
			z.morto = true
			task.delay(0.7, function() -- o corpo batendo no chão
				local raiz = raizDe(m)
				if raiz then Particulas.poeira(raiz.Position - Vector3.new(0, 0.6, 0), 5, 0.6) end
			end)
		end))
	end)
end

local function desligarZumbi(m: Instance)
	local z = zumbis[m :: any]
	if not z then return end
	for _, s in z.sinais do s:Disconnect() end
	zumbis[m :: any] = nil
	if not z.morto then Particulas.poeira(z.ultimo, 8, 0.9, { rgb(96, 104, 84), rgb(70, 76, 64) }) end -- sumiu vivo (amanheceu)
end

local function passosZumbis(agora: number)
	for m, z in zumbis do
		local raiz = raizDe(m)
		if not raiz then continue end
		z.ultimo = raiz.Position
		if z.morto or agora < z.prox or not Particulas.perto(z.ultimo, 60) then continue end
		z.prox = agora + (0.35 + math.random() * 0.25) * LENTO
		if m:GetAttribute("Escalando") then
			Particulas.migalhas(z.ultimo + raiz.CFrame.LookVector * 1.2, rgb(186, 172, 150), 3, m)
			continue
		end
		local v = raiz.AssemblyLinearVelocity
		local grande = m:GetAttribute("Chefe") or m:GetAttribute("Tipo") == "brutamontes"
		if Vector3.new(v.X, 0, v.Z).Magnitude < (if grande then 3 else 9) or not Particulas.sobra() then continue end
		local r = chao(z.ultimo, if grande then 9 else 5, m)
		if not r then continue end
		if molhado() and not TERRA[r.Material] then
			Particulas.gotas(r.Position + Vector3.new(0, 0.15, 0), 2, m)
		elseif grande or TERRA[r.Material] then
			Particulas.poeira(r.Position, if grande then 4 else 2, if grande then 0.6 else 0.3, corDoChao(r))
		end
	end
end

-- ===================== portas, gavetas e tampas =====================
local portas: { [Instance]: { RBXScriptConnection } } = {}
local function ligarPorta(m: Instance)
	if portas[m] or not m:IsA("Model") then return end
	portas[m] = {
		m:GetAttributeChangedSignal("Mexeu"):Connect(function()
			local p = m:GetPivot().Position
			local som = m:GetAttribute("Som")
			if som == "enrolar" then Particulas.poeira(p, 5, 0.5) elseif m.Name == "Porta" then Particulas.poeira(p, 3, 0.2) else Particulas.poeira(p, 1, 0) end
		end),
		m:GetAttributeChangedSignal("Batida"):Connect(function()
			local meio, som = m:GetPivot(), m:GetAttribute("Som")
			local p = meio.Position + Vector3.new(0, 1, 0)
			if som == "madeira" then
				local v = m:GetExtentsSize()
				local fora = if v.X < v.Z then Vector3.xAxis else Vector3.zAxis -- a porta é fina: salta dos dois lados dela
				for _, s in { -1, 1 } do
					local q = p + fora * s * 0.6
					Particulas.lascas(q, fora * s, rgb(140, 98, 60), 4)
					Particulas.poeira(q, 1, 0.3)
				end
			elseif som == "vidro" then
				Particulas.lascas(p, nil, rgb(200, 226, 232), 4, 0.25)
			else
				Particulas.faiscas(p, nil, 4)
				Particulas.poeira(p, 2, 0.4)
			end
		end),
	}
end
local function desligarPorta(m: Instance)
	local sinais = portas[m]
	if not sinais then return end
	for _, s in sinais do s:Disconnect() end
	portas[m] = nil
end

-- ===================== jogadores =====================
type Pessoa = { rolou: any, deitou: any, prox: number }
local pessoas: { [Model]: Pessoa } = setmetatable({}, { __mode = "k" }) :: any
local function jogadores(agora: number)
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local raiz = char and raizDe(char)
		if not char or not raiz or not Particulas.perto(raiz.Position, 60) then continue end
		local e = pessoas[char]
		if not e then
			e = { rolou = char:GetAttribute("Rolando"), deitou = char:GetAttribute("Deitado"), prox = 0 }
			pessoas[char] = e
		end
		local pe = raiz.Position - Vector3.new(0, 2.8, 0)
		local rolou, deitou = char:GetAttribute("Rolando"), char:GetAttribute("Deitado")
		-- o servidor confirma com uma hora um pouco diferente: só conta quando muda de verdade
		if typeof(rolou) == "number" and (typeof(e.rolou) ~= "number" or rolou - e.rolou > 0.5) then Particulas.poeira(pe, 5, 0.5) end
		if deitou ~= nil and e.deitou == nil then Particulas.poeira(pe, 4, 0.4) end
		e.rolou, e.deitou = rolou, deitou
		if agora < e.prox then continue end
		local v = raiz.AssemblyLinearVelocity
		local anda = Vector3.new(v.X, 0, v.Z).Magnitude
		if char:GetAttribute("Vasculhando") then
			e.prox = agora + 0.3
			Particulas.poeira(raiz.Position + raiz.CFrame.LookVector * 1.8, 1, 0.05)
		elseif deitou and anda > 1 then
			e.prox = agora + 0.4 * LENTO
			Particulas.poeira(pe, 1, 0.2)
		elseif anda > 6 and molhado() then
			e.prox = agora + (if anda > 14 then 0.2 else 0.32) * LENTO
			local r = chao(raiz.Position, 5, char)
			if r and not TERRA[r.Material] and not workspace:Raycast(raiz.Position, Vector3.new(0, 40, 0), filtro) then Particulas.gotas(r.Position + Vector3.new(0, 0.15, 0), 2, char) end
		end
	end
end

-- ===================== no ar =====================
local function noAr()
	local cam = workspace.CurrentCamera
	if not cam or not Particulas.sobra() then return end
	local olho = cam.CFrame.Position
	if olho.Y < -5 then return end -- esgoto: só os pingos (Controllers/Esgoto)
	local char = Players.LocalPlayer.Character
	filtro.FilterDescendantsInstances = if char then { char } else {}
	local a, d = math.random() * math.pi * 2, 4 + math.random() * 18
	local lugar = olho + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
	if workspace:Raycast(olho, Vector3.new(0, 40, 0), filtro) then -- embaixo de teto: pó parado na luz
		if workspace:Raycast(olho, (lugar - olho) * 0.5, filtro) then return end
		Particulas.emitir(olho + (lugar - olho) * 0.45 + Vector3.new(0, math.random() * 3 - 1.5, 0), 1, {
			cores = { rgb(226, 214, 186) }, tam = { 0.03, 0.05 }, vel = Vector3.new(0, 0.08, 0), espalha = 0.25, gravidade = 0.05, vida = { 3, 5 }, transp = 0.35,
		})
	elseif numero(workspace, "Chuva") < 0.1 then
		local vento = Vector3.new(numero(workspace, "VentoX"), 0, numero(workspace, "VentoZ"))
		if math.random() > 0.25 + vento.Magnitude / 12 then return end -- sem vento, quase nada
		Particulas.emitir(lugar + Vector3.new(0, 3 + math.random() * 5, 0) - vento * 0.8, 1, {
			cores = FOLHAS, tam = { 0.12, 0.2 }, vel = vento * 0.9 + Vector3.new(0, -0.8, 0), espalha = 0.8, gravidade = 0.7, vida = { 3, 4.5 }, chao = true, quica = 0,
		})
	end
end

local function bueiros()
	local f = workspace:FindFirstChild("Bueiros")
	local hora = game:GetService("Lighting").ClockTime
	if not f or (hora > 7 and hora < 18) or not Particulas.sobra() then return end
	for _, m in f:GetChildren() do
		if not m:IsA("Model") then continue end
		local p = m:GetPivot().Position
		if Particulas.perto(p, 60) and math.random() < 0.7 then Particulas.vapor(p + Vector3.new(math.random() - 0.5, 0.3, math.random() - 0.5), 1) end
	end
end

function ParticulasMundo.start()
	comecou = os.clock() + 3
	for _, l in { { "Zumbi", ligarZumbi, desligarZumbi }, { "Abrivel", ligarPorta, desligarPorta } } :: { { any } } do
		CollectionService:GetInstanceAddedSignal(l[1]):Connect(l[2])
		CollectionService:GetInstanceRemovedSignal(l[1]):Connect(l[3])
		for _, m in CollectionService:GetTagged(l[1]) do l[2](m) end
	end
	workspace.ChildRemoved:Connect(function(m)
		if m.Name ~= "CaixaCaindo" or not m:IsA("Model") then return end
		local p = m:GetPivot().Position
		Particulas.poeira(p, 12, 1)
		Particulas.lascas(p, nil, TERRENO[2], 6)
	end)
	local acc, proxAr, proxVapor = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		local passou, agora = acc, os.clock()
		acc = 0
		rodas(passou)
		passosZumbis(agora)
		jogadores(agora)
		if agora > proxAr then
			proxAr = agora + 0.3 * LENTO
			noAr()
		end
		if agora > proxVapor then
			proxVapor = agora + 0.5 * LENTO
			bueiros()
		end
	end)
end

return ParticulasMundo
