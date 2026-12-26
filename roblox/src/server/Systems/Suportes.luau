--!strict
-- Suportes que funcionam (arsenal e enfermaria do quartel):
--   * suporte de arma: vazio = "Pendurar" guarda ali a arma que está na mão; ocupado = "Pegar" leva ela. A arma fica
--     com as balas e os acessórios que tinha. Só entram as armas do jogo, cada uma no suporte em que cabe.
--   * prateleira de remédio: cada lugar é de um item de cura do inventário. E pega um, F guarda um.
-- Tudo é decidido no servidor. O que nasceu no suporte volta depois de um tempo; o que os jogadores guardam fica até
-- alguém pegar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Itens = require(ReplicatedStorage.Shared.Itens)
local Caixas = require(ServerScriptService.Server.Util.Caixas)
local Armas = require(script.Parent.Armas)
local Inventario = require(script.Parent.Inventario)
local Porte = require(script.Parent.Porte)

local Suportes = {}

local ACEITA: { [string]: { [string]: boolean } } = {
	pe = { fuzil = true, ia2 = true, escopeta = true, dupla = true, sniper = true, machado = true },
	gancho = { pistola = true, pistola40 = true, sucata = true, revolver = true },
	deitada = { bazuca = true, teleguiada = true, giratoria = true, sniper = true, fuzil = true, ia2 = true, escopeta = true, dupla = true },
}
local NOME: { [string]: string } = { pe = "Estante de fuzil", gancho = "Painel de pistolas", deitada = "Cavalete de arma pesada" }
local MAXIMO = 4 -- unidades por lugar na prateleira

local pasta: Folder? = nil
local function onde(): Folder
	if pasta then return pasta end
	local f = Instance.new("Folder")
	f.Name = "Suportes"
	f.Parent = workspace
	pasta = f
	return f
end

local function ancora(nome: string, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.4
	p.CFrame = cf
	return p
end

local function aviso(pai: Instance, objeto: string, tecla: Enum.KeyCode, botao: Enum.KeyCode): ProximityPrompt
	local a = Instance.new("ProximityPrompt")
	a.ObjectText = objeto
	a.KeyboardKeyCode = tecla
	a.GamepadKeyCode = botao
	a.HoldDuration = 0.35
	a.MaxActivationDistance = 6
	a.RequiresLineOfSight = false
	a.Parent = pai
	return a
end

local function vivo(j: Player): boolean
	local hum = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

-- arma com a sombra do contorno: quadro do modelo (cano = +Z, em cima = +Y, grossura = X) para cada jeito de pendurar
local function quadroArma(cf: CFrame, tipo: string, jeito: string): CFrame
	local d = Armas.DEFS[tipo]
	local a, b = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, lista in d.partes() do
		for _, cx in lista do
			a = a:Min(cx.o * d.esc)
			b = b:Max((cx.o + cx.s) * d.esc)
		end
	end
	local m = (a + b) / 2
	if jeito == "pe" then -- coronha embaixo, cano para cima, de lado para quem olha
		return cf * CFrame.fromMatrix(Vector3.zero, Vector3.zAxis, Vector3.xAxis, Vector3.yAxis) * CFrame.new(-m.X, -m.Y, -a.Z)
	end
	local lado = CFrame.fromMatrix(Vector3.zero, -Vector3.zAxis, Vector3.yAxis, Vector3.xAxis)
	if jeito == "gancho" then return cf * lado * CFrame.new(-b.X - 0.1, -m.Y, -m.Z) end -- encostada no painel
	return cf * lado * CFrame.new(-m.X, -a.Y, -m.Z)
end

-- nasce: sorteia a arma que já vem ali (nil = começa vazio); espera = segundos até nascer outra se continuar vazio
function Suportes.arma(cf: CFrame, jeito: string, nasce: (() -> (string, number))?, espera: number)
	local base = ancora("Suporte_" .. jeito, cf * CFrame.new(0, if jeito == "pe" then 2 else 0, 0.4))
	local prompt = aviso(base, NOME[jeito], Enum.KeyCode.E, Enum.KeyCode.ButtonY)
	local tem: Porte.Guardada? = nil
	local blocos: Folder? = nil
	local vez = 0
	local function mostrar()
		if blocos then blocos:Destroy() end
		blocos = nil
		base:SetAttribute("Arma", if tem then tem.tipo else nil)
		if not tem then
			prompt.ActionText = "Pendurar a arma da mão"
			return
		end
		prompt.ActionText = `Pegar {Armas.DEFS[tem.tipo].nome}`
		local f = Instance.new("Folder")
		f.Name = "Arma"
		Porte.desenhar(tem.tipo, tem.acc, quadroArma(cf, tem.tipo, jeito), base, f)
		f.Parent = base
		blocos = f
	end
	local function nascer()
		if tem or not nasce then return end
		local tipo = nasce()
		if not ACEITA[jeito][tipo] then return end
		tem = { tipo = tipo, acc = {}, mun = nil }
		mostrar()
	end
	prompt.Triggered:Connect(function(j: Player)
		if not vivo(j) then return end
		local a = tem
		if a then
			if Porte.pegarArma(j, a.tipo, 1, a.acc, a.mun) <= 0 then return end -- sem lugar no corpo: o Porte já avisou
			tem = nil
			if nasce then
				vez += 1
				local minha = vez
				task.delay(espera, function() if vez == minha then nascer() end end)
			end
		else
			local g, motivo = Porte.entregar(j, ACEITA[jeito])
			if not g then
				Inventario.aviso(j, if motivo == "vazia" then "SEGURE UMA ARMA PARA PENDURAR" else "ESSA ARMA NÃO CABE AQUI")
				return
			end
			tem = g
			Inventario.aviso(j, `{string.upper(Armas.DEFS[g.tipo].nome)} PENDURADA`)
		end
		mostrar()
	end)
	nascer()
	mostrar()
	base.Parent = onde()
end

-- um lugar da prateleira, sempre do mesmo item; `nasce` = começa com 1 ou 2 e repõe 1 a cada `espera` s quando esvazia
-- devolve quem liga e desliga os avisos (armário com porta: só dá para mexer com ela aberta)
function Suportes.remedio(cf: CFrame, id: string, nasce: boolean, espera: number): (boolean) -> ()
	local d = Itens.POR_ID[id]
	if not d then return function() end end
	local livre = true
	local base = ancora("Prateleira_" .. id, cf * CFrame.new(0, 0.5, 0.5))
	local pegar = aviso(base, d.nome, Enum.KeyCode.E, Enum.KeyCode.ButtonY)
	local guardar = aviso(base, d.nome, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
	guardar.ActionText = "Guardar 1"
	guardar.UIOffset = Vector2.new(0, 72)
	-- um embaixo do outro: os dois aparecem juntos por serem de teclas diferentes
	local n = if nasce then math.random(1, 2) else 0
	local blocos: Folder? = nil
	-- largura do item em pixels, para as unidades caberem lado a lado
	local a, b = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, cx in d.caixas() do
		a = a:Min(cx.o)
		b = b:Max(cx.o + cx.s)
	end
	local tam = b - a
	local esc = math.min(d.escala * 1.2, 1 / tam.X, 1.4 / tam.Y, 0.62 / tam.Z)
	local function mostrar()
		if blocos then blocos:Destroy() end
		local f = Instance.new("Folder")
		f.Name = "Itens"
		for k = 1, n do -- 2 na frente e 2 atrás
			local x, z = if k % 2 == 1 then -0.55 else 0.55, if k <= 2 then 0.32 else -0.36
			local q = cf * CFrame.new(x, 0, z) * CFrame.new(-Vector3.new((a.X + b.X) / 2, a.Y, (a.Z + b.Z) / 2) * esc)
			for _, cx in d.caixas() do Caixas.criar(cx, q, Vector3.one * esc, base, f).Anchored = true end
		end
		f.Parent = base
		blocos = f
		base:SetAttribute("Quantos", n)
		pegar.Enabled = livre and n > 0
		guardar.Enabled = livre and n < MAXIMO
		pegar.ActionText = `Pegar 1 ({n})`
	end
	pegar.Triggered:Connect(function(j: Player)
		if n <= 0 or not vivo(j) then return end
		if Inventario.adicionar(j, id, 1) <= 0 then
			Inventario.aviso(j, "INVENTÁRIO CHEIO")
			return
		end
		n -= 1
		Inventario.aviso(j, `+1 {string.upper(d.nome)}`)
		mostrar()
		if n == 0 and nasce then
			task.delay(espera, function()
				if n > 0 then return end
				n = 1
				mostrar()
			end)
		end
	end)
	guardar.Triggered:Connect(function(j: Player)
		if n >= MAXIMO or not vivo(j) then return end
		if not Inventario.remover(j, id, 1) then
			Inventario.aviso(j, `VOCÊ NÃO TEM {string.upper(d.nome)}`)
			return
		end
		n += 1
		Inventario.aviso(j, `{string.upper(d.nome)} GUARDADO NA PRATELEIRA`)
		mostrar()
	end)
	mostrar()
	base.Parent = onde()
	return function(sim: boolean)
		livre = sim
		pegar.Enabled = sim and n > 0
		guardar.Enabled = sim and n < MAXIMO
	end
end

return Suportes
