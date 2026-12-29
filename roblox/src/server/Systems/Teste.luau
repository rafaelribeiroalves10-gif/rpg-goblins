--!strict
-- Painel de teste da versão beta (o cliente abre com P). Só funciona com Config.BETA e para quem pode testar:
-- no Studio todo mundo; no servidor do Roblox só o dono do jogo e os UserIds de Config.TESTADORES.
-- Também guarda os últimos erros do servidor (ReplicatedStorage, atributo "ErrosServidor") para o painel mostrar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Itens = require(ReplicatedStorage.Shared.Itens)
local PredioModelo = require(ReplicatedStorage.Shared.PredioModelo)
local BairrosModelo = require(ReplicatedStorage.Shared.BairrosModelo)
local HospitalModelo = require(ReplicatedStorage.Shared.HospitalModelo)
local FabricaModelo = require(ReplicatedStorage.Shared.FabricaModelo)
local AvenidaModelo = require(ReplicatedStorage.Shared.AvenidaModelo)
local VilaModelo = require(ReplicatedStorage.Shared.VilaModelo)
local CentroModelo = require(ReplicatedStorage.Shared.CentroModelo)
local SupermercadoModelo = require(ReplicatedStorage.Shared.SupermercadoModelo)
local TravessasModelo = require(ReplicatedStorage.Shared.TravessasModelo)
local QuartelModelo = require(ReplicatedStorage.Shared.QuartelModelo)
local RuasModelo = require(ReplicatedStorage.Shared.RuasModelo)
local FavelaModelo = require(ReplicatedStorage.Shared.FavelaModelo)
local ZumbiModelo = require(ReplicatedStorage.Shared.ZumbiModelo)
local ChefesModelo = require(ReplicatedStorage.Shared.ChefesModelo)
local Ciclo = require(script.Parent.Ciclo)
local Terno = require(script.Parent.Terno)
local Rede = require(script.Parent.Rede)
local Inventario = require(script.Parent.Inventario)
local Porte = require(script.Parent.Porte)
local Coletes = require(script.Parent.Coletes)
local Mochilas = require(script.Parent.Mochilas)
local Cintos = require(script.Parent.Cintos)
local Sobrevivencia = require(script.Parent.Sobrevivencia)
local Vida = require(script.Parent.Vida)
local Infeccao = require(script.Parent.Infeccao)
local Zumbis = require(script.Parent.Zumbis)
local Carros = require(script.Parent.Carros)
local Tempo = require(script.Parent.Tempo)
local Combustivel = require(script.Parent.Combustivel)
local Genetica = require(script.Parent.Genetica)

local Teste = {}

local rng = Random.new()
local erros: { string } = {}

local function podeTestar(j: Player): boolean
	if not Config.BETA then return false end
	if RunService:IsStudio() then return true end
	if game.CreatorType == Enum.CreatorType.User and j.UserId == game.CreatorId then return true end
	return table.find(Config.TESTADORES, j.UserId) ~= nil
end

local function aviso(j: Player, texto: string) Rede.para(j, "AvisoInventario", texto) end

-- pontos para teleportar (um pouco acima do chão)
local function lugar(nome: string): Vector3?
	if nome == "nascimento" then return Vector3.new(0, 4, 0) end
	if Config.MAPA_ESTILO == "escola" then
		if nome == "bueiro" then return RuasModelo.ponto(1, 0, RuasModelo.BUEIROS[1], 4) end
		if nome == "esgoto" then return RuasModelo.ponto(1, 8, RuasModelo.BUEIROS[1] - 12, -14) end
		if nome == "esgotoAvenida" then return RuasModelo.ponto(1, 40, 132, -14) end
		if nome == "esgotoNinho" then return RuasModelo.ponto(2, 8, 420, -14) end
		local noQuartel = ({ quartel = Vector3.new(0, 4, -14), quartelPatio = Vector3.new(4, 4, 60), arsenal = Vector3.new(44, 4, 134), enfermaria = Vector3.new(-46, 4, 28), comando = Vector3.new(0, 4, 118) } :: { [string]: Vector3 })[nome]
		if noQuartel then
			local pos, giro = QuartelModelo.quadro()
			return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * noQuartel
		end
		local noHospital = ({ hospital = Vector3.new(-2, 4, -4), hospitalPS = Vector3.new(-37, 4, 47), hospitalUTI = Vector3.new(24, 16, 47), hospitalAla = Vector3.new(24, 28, 56), hospitalTelhado = Vector3.new(-4, 40, 54) } :: { [string]: Vector3 })[nome]
		if noHospital then
			local pos, giro = HospitalModelo.quadro()
			return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * noHospital
		end
		local naFabrica = ({ caminhao = Vector3.new(31, 4, 20), fabrica = Vector3.new(28, 4, -5), fabricaGalpao = Vector3.new(18, 4, 42), fabricaSala = Vector3.new(-50, 15, 66), fabricaTelhado = Vector3.new(36, 15, 56), fabricaPecas = Vector3.new(34, 4, 84) } :: { [string]: Vector3 })[nome]
		if naFabrica or nome == "ferroVelho" then
			local pos, giro = FabricaModelo.quadro(if naFabrica then "fabrica" else "ferrovelho")
			return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * (naFabrica or Vector3.new(0, 4, -5))
		end
		local naAvenida = ({ tanque = Vector3.new(-31, 4, 26), praca = Vector3.new(0, 4, 5), igreja = Vector3.new(0, 5, 39), sino = Vector3.new(-19.6, 28, 40), posto = Vector3.new(0, 4, 4) } :: { [string]: Vector3 })[nome]
		if naAvenida then
			local pos, giro = AvenidaModelo.quadro(if nome == "posto" or nome == "tanque" then "posto" else "praca")
			return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * naAvenida
		end
		local naVila = ({ vila = Vector3.new(0, 4, -4), caixaDagua = Vector3.new(3, 26, 64), campo = Vector3.new(0, 4, -4), clube = Vector3.new(0, 4, -4) } :: { [string]: Vector3 })[nome]
		if naVila then
			local pos, giro = VilaModelo.quadro(if nome == "caixaDagua" then "vila" else nome)
			return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * naVila
		end
		local noCentro = ({ escritorio = Vector3.new(0, 4, -4), escritorioBaias = Vector3.new(0, 16, 28), escritorioPresidencia = Vector3.new(9, 40, 24), escritorioTelhado = Vector3.new(-7, 52, 20), apartamentos = Vector3.new(-8, 4, -4), apartamentosPatio = Vector3.new(-8, 4, 38), blocoA = Vector3.new(-27, 4, 38), blocoB = Vector3.new(27, 4, 38), apartamentosTelhado = Vector3.new(-25, 46, 38) } :: { [string]: Vector3 })[nome]
		if noCentro then
			local pos, giro = CentroModelo.quadro(if string.sub(nome, 1, 10) == "escritorio" then "escritorio" else "apartamentos")
			return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * noCentro
		end
		local noMercado = ({ supermercado = Vector3.new(0, 4, 8), supermercadoAcougue = Vector3.new(-14, 4, 34), supermercadoDeposito = Vector3.new(22, 4, 61), supermercadoTelhado = Vector3.new(0, 19, 48) } :: { [string]: Vector3 })[nome]
		if noMercado then local pos, giro = SupermercadoModelo.quadro("supermercado"); return CFrame.new(pos) * CFrame.Angles(0, giro, 0) * noMercado end
		local naTravessa = TravessasModelo.ponto(nome) -- travessa1..6, travessaFora1..6, beco1..6, viela1..9
		if naTravessa then return naTravessa end
		if nome == "barreira" then return RuasModelo.ponto(6, 2, 592, 4) end
		if nome == "rio" then return RuasModelo.ponto(4, 22, 604, 4) end
		if nome == "rioOutroLado" then return RuasModelo.ponto(4, 0, 768, 4) end
		if nome == "bairrinho" then return CFrame.Angles(0, RuasModelo.giro(1) + math.pi / 6, 0) * Vector3.new(-66, 4, 409) end -- na porta de um sobrado do miolo
		if nome == "torres" then return CFrame.Angles(0, RuasModelo.giro(2) + math.pi / 6, 0) * Vector3.new(0, 4, 226 * math.cos(math.pi / 6)) end -- na rua menor de dentro, olhando os prédios falsos
		if nome == "parque" then return RuasModelo.ponto(2, -18, 365, 4) end
		if nome == "morroTopo" or nome == "dentroShopping" then
			for _, g in BairrosModelo.predios() do
				local q = CFrame.new(g.pos) * CFrame.Angles(0, g.giro, 0)
				if g.tipo == "favela" and nome == "morroTopo" then return q * Vector3.new(6, FavelaModelo.alturaEm(6, -12) + 4, -12) end
				if g.tipo == "shopping" and nome == "dentroShopping" then return q * Vector3.new(0, 4, 20) end
			end
		end
		if nome == "portao" then return Vector3.new(0, 4, 70) end
		if nome == "salas" then return Vector3.new(0, 18, -42) end -- corredor do 1º andar
		if nome == "torreVigia" then return Vector3.new(67, 17, 52) end
		if nome == "carro" then
			local v = Carros.maisPerto(Vector3.new(0, 0, 200))
			if v then return v.centro + Vector3.new(4.5, 4, 0) end
		end
		local i, onde = string.match(nome, "^rua(%d)(%a*)$")
		local n = tonumber(i)
		if n and n >= 1 and n <= 6 then return RuasModelo.ponto(n, 0, if onde == "fim" then RuasModelo.FIM - 40 else 175, 4) end
	end
	if nome == "centro" then return Vector3.new(48, 4, -42) end -- cruzamento da avenida
	if nome == "parque" then return Vector3.new(82, 4, 100) end
	if nome == "elevado" then return Vector3.new(-130, 18, -100) end -- em cima do elevado
	if nome == "embaixoElevado" then return Vector3.new(-125, 4, -30) end -- o acampamento embaixo
	if nome == "estrada" then return Vector3.new(360, 4, -60) end -- saída da cidade
	if nome == "carro" then -- do lado do carro abandonado mais perto do centro
		local v = Carros.maisPerto(Vector3.new(48, 0, -42))
		if v then return v.centro + (if v.eixoX then Vector3.new(0, 4, 4.5) else Vector3.new(4.5, 4, 0)) end
	end
	if nome == "viaduto" then return Vector3.new(340 + 280 * 1.5, 19, -50) end
	if nome == "pedagio" then return Vector3.new(340 + 470 * 1.5, 4, -50) end
	if nome == "favela" then return Vector3.new(FavelaModelo.RUA_X, 4, 330 + FavelaModelo.ENTRADA_Z - 20) end -- pé do morro
	if nome == "favelaTopo" then return Vector3.new(6, FavelaModelo.alturaEm(6, -12) + 4, 330 - 12) end -- campinho
	if nome == "fogueira" then return Config.FOGUEIRA_ACAMPAMENTO + Vector3.new(4, 4, 4) end
	if nome == "poco" then return Config.POCO_POS + Vector3.new(0, 4, 6) end
	if nome == "bancada" then return Config.BANCADA_POS + Vector3.new(0, 4, 5) end
	if nome == "viatura" then return Config.VIATURAS_NO_MAPA[1].pos + Vector3.new(9, 4, 0) end
	for _, l in PredioModelo.LUGARES do
		local t = PredioModelo.TIPOS[l.tipo]
		if nome == l.tipo then return l.pos + Vector3.new(0, 4, t.d / 2 + 8) end -- na calçada, de frente
		if nome == "telhado" and l.tipo == "p10" then return l.pos + Vector3.new(0, t.andares * PredioModelo.ANDAR + 4, 0) end
		if nome == "dentro" and l.tipo == "farmacia" then return l.pos + Vector3.new(0, 4, 4) end
		if nome == "hotel3" and l.tipo == "hotel" then return l.pos + Vector3.new(24, 32, -10) end -- terraço do 3º (em cima do entulho)
		if nome == "dentroTorre" and l.tipo == "torre" then return l.pos + Vector3.new(-52, 4, 0) end
	end
	return nil
end

local ARMAS: { string } = { "pistola", "pistola40", "sucata", "revolver", "fuzil", "ia2", "escopeta", "machado", "granada", "giratoria", "dupla", "sniper", "bazuca", "teleguiada" }

local function comando(j: Player, cmd: any, arg: any)
	if typeof(cmd) ~= "string" or not podeTestar(j) then return end
	local char = j.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hum or not raiz or not raiz:IsA("BasePart") then return end
	if cmd == "item" and typeof(arg) == "string" and Itens.POR_ID[arg] then
		local d = Itens.POR_ID[arg]
		local n = Inventario.adicionar(j, arg, if d.calibre then d.pilha else math.min(d.pilha, 3))
		aviso(j, if n > 0 then `+{n} {string.upper(d.nome)}` else "INVENTÁRIO CHEIO")
	elseif cmd == "arma" and typeof(arg) == "string" then
		local lista: { string } = if arg == "todas" then ARMAS else { arg }
		for _, tipo in lista do
			Porte.pegarArma(j, tipo, if tipo == "granada" then 3 else 1)
			local cal = (Config.MUNICAO :: { [string]: string })[tipo]
			if cal then Inventario.adicionar(j, cal, Itens.POR_ID[cal].pilha) end
		end
	elseif cmd == "vestir" then
		if arg == "colete" or arg == "capacete" then
			Coletes.vestirTeste(char, arg)
		elseif arg == "mochila" then
			Mochilas.vestir(j, char)
		elseif arg == "cinto" then
			Cintos.vestir(j, char)
		elseif arg == "tudo" then
			Coletes.vestirTeste(char, "colete"); Coletes.vestirTeste(char, "capacete")
			Mochilas.vestir(j, char); Cintos.vestir(j, char)
		end
		task.delay(0.2, Porte.atualizar, j) -- arma presa na mão: agora tem onde prender
	elseif cmd == "curar" then
		Vida.curarTudo(char)
		Infeccao.definir(char, 0)
		Sobrevivencia.definir(char, 100, 100, 100)
		aviso(j, "TUDO CURADO")
	elseif cmd == "dano" and typeof(arg) == "number" then
		hum:TakeDamage(math.clamp(arg, 1, 200))
	elseif cmd == "sangrar" and typeof(arg) == "number" then
		Vida.sangrar(char, arg)
	elseif cmd == "infectar" and typeof(arg) == "number" then
		Infeccao.definir(char, arg)
	elseif cmd == "fome" then
		Sobrevivencia.definir(char, 10, 10, nil)
		aviso(j, "FOME E SEDE EM 10")
	elseif cmd == "genes" and typeof(arg) == "number" then
		if arg > 0 then Genetica.darRolagens(j, 5, "PAINEL DE TESTE") else Genetica.limpar(j) end
	elseif cmd == "cansar" then
		Sobrevivencia.definir(char, nil, nil, 0)
	elseif cmd == "deus" then
		local ff = char:FindFirstChild("ModoDeus")
		if ff then
			ff:Destroy()
			aviso(j, "MODO DEUS DESLIGADO")
		else
			local novo = Instance.new("ForceField")
			novo.Name = "ModoDeus"
			novo.Visible = false
			novo.Parent = char
			aviso(j, "MODO DEUS: NÃO TOMA DANO")
		end
	elseif cmd == "ir" and typeof(arg) == "string" then
		local p = lugar(arg)
		if p then
			hum.Sit = false
			char:PivotTo(CFrame.new(p))
		end
	elseif cmd == "tanque" then
		if not Combustivel.teste(raiz.Position, arg == "cheio") then aviso(j, "NENHUM VEÍCULO PERTO") end
	elseif cmd == "tempo" and typeof(arg) == "string" then
		Tempo.forcar(arg)
		aviso(j, `TEMPO: {string.upper(arg)} (MUDA AOS POUCOS)`)
	elseif cmd == "hora" and typeof(arg) == "number" then
		Lighting.ClockTime = math.clamp(arg, 0, 23.9) -- o Ciclo continua daqui
	elseif cmd == "onda" and typeof(arg) == "number" then -- anoitece em ~10 s, já nessa onda
		Ciclo.proximaOnda(math.clamp(math.floor(arg), 1, 100))
		Lighting.ClockTime = 18.17
	elseif cmd == "zumbis" and typeof(arg) == "number" then
		local tipos = { "andarilho", "operario", "corredor", "brutamontes" }
		for _ = 1, math.clamp(arg, 1, 15) do
			local a = rng:NextNumber(0, math.pi * 2)
			local p = raiz.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(22, 34)
			Zumbis.criar(tipos[rng:NextInteger(1, #tipos)], Vector3.new(p.X, 0, p.Z), false)
		end
	elseif cmd == "chefe" and typeof(arg) == "number" then -- um chefe das ondas na frente do jogador, a qualquer hora
		local id = ChefesModelo.id(math.floor(arg))
		if not ZumbiModelo.TIPOS[id] then return end
		local p = raiz.Position + raiz.CFrame.LookVector * 40
		Zumbis.criar(id, Vector3.new(p.X, 0, p.Z), true)
	elseif cmd == "terno_ataca" then
		Terno.atacarJa()
	elseif cmd == "terno" then
		local p = raiz.Position + raiz.CFrame.LookVector * 40
		Terno.teste(Vector3.new(p.X, 0, p.Z), 5)
	elseif cmd == "brutamontes" then
		local p = raiz.Position + raiz.CFrame.LookVector * 25
		Zumbis.criar("brutamontes", Vector3.new(p.X, 0, p.Z), false)
	elseif cmd == "obstaculos" then -- pista de teste da suspensão: do mais baixo ao muro (que tem que bloquear)
		local antiga = workspace:FindFirstChild("TesteObstaculos")
		if antiga then antiga:Destroy() end
		local pasta = Instance.new("Folder")
		pasta.Name = "TesteObstaculos"
		local frente = raiz.CFrame.LookVector * Vector3.new(1, 0, 1)
		frente = if frente.Magnitude > 0.01 then frente.Unit else Vector3.new(0, 0, -1)
		local chao = raiz.Position - Vector3.new(0, 3, 0)
		local base = CFrame.lookAt(chao, chao + frente)
		local function obst(d: number, tam: Vector3, cor: Color3, nome: string)
			local p = Instance.new("Part")
			p.Name = nome
			p.Anchored = true
			p.Size = tam
			p.Color = cor
			p.Material = Enum.Material.Concrete
			p.CFrame = base * CFrame.new(0, tam.Y / 2, -d)
			p.Parent = pasta
		end
		obst(20, Vector3.new(14, 0.4, 2.6), Color3.fromRGB(201, 162, 58), "Lombada")
		obst(40, Vector3.new(14, 0.4, 12), Color3.fromRGB(154, 148, 138), "MeioFio")
		obst(64, Vector3.new(14, 0.6, 0.6), Color3.fromRGB(93, 96, 100), "PosteCaido")
		obst(84, Vector3.new(6, 1.2, 3), Color3.fromRGB(141, 135, 125), "Entulho")
		obst(104, Vector3.new(5, 2, 4), Color3.fromRGB(122, 90, 58), "Caixote")
		obst(130, Vector3.new(14, 3.5, 1), Color3.fromRGB(184, 160, 122), "Muro")
		pasta.Parent = workspace
		task.delay(180, function() pasta:Destroy() end)
		aviso(j, "PISTA DE OBSTÁCULOS NA SUA FRENTE (O MURO TEM QUE BLOQUEAR)")
	elseif cmd == "alarme" then -- dispara o alarme do carro mais perto
		if not Carros.alarmePerto(raiz.Position) then aviso(j, "NENHUM CARRO PERTO (IR PARA → CARRO)") end
	elseif cmd == "ninhos" then
		Zumbis.encherNinhos()
		aviso(j, "NINHOS CHEIOS: CHEGUE PERTO DE UMA RUÍNA")
	elseif cmd == "esconderijo" then -- um esconderijo de ruína grande na sua frente (como se tivesse limpo o ninho)
		local p = raiz.Position + raiz.CFrame.LookVector * 6
		Inventario.esconderijo(Vector3.new(p.X, raiz.Position.Y - 3, p.Z), true)
	elseif cmd == "matarZumbis" then
		local pasta = workspace:FindFirstChild("Zumbis")
		if pasta then
			for _, m in pasta:GetChildren() do
				local h = m:FindFirstChildOfClass("Humanoid")
				if h then h.Health = 0 end
			end
		end
	elseif cmd == "loot" then
		for k = 1, 6 do
			local id, qtd = Itens.sortear(rng)
			local a = k / 6 * math.pi * 2
			Inventario.largarNoChao(raiz.Position + Vector3.new(math.cos(a) * 5, -2.5, math.sin(a) * 5), id, qtd)
		end
	end
end

local function guardarErro(texto: string)
	table.insert(erros, 1, string.sub(texto, 1, 220))
	if #erros > 12 then table.remove(erros) end
	ReplicatedStorage:SetAttribute("ErrosServidor", table.concat(erros, "\n"))
end

function Teste.init()
	ReplicatedStorage:SetAttribute("Versao", Config.VERSAO)
	if not Config.BETA then return end
	Rede.on("Teste", 0.1, comando)
	ScriptContext.Error:Connect(function(msg: string, pilha: string)
		local linha = string.match(pilha, "[^\n]+") or ""
		guardarErro(`{msg} ({linha})`)
	end)
	local function marcar(j: Player)
		j:SetAttribute("Testador", podeTestar(j))
	end
	Players.PlayerAdded:Connect(marcar)
	for _, j in Players:GetPlayers() do marcar(j) end
end

-- quanto tem no mapa (o painel mostra; ajuda a ver se algum sistema não montou nada)
function Teste.start()
	if not Config.BETA then return end
	task.wait(5)
	local function contar(nome: string): number
		local f = workspace:FindFirstChild(nome)
		return if f then #f:GetChildren() else -1
	end
	ReplicatedStorage:SetAttribute("Diagnostico", `itens no chão {contar("Itens")} · prédios {contar("Predios")} · zumbis {contar("Zumbis")} · tipos de zumbi {#ZumbiModelo.SORTEIO}`)
end

return Teste
