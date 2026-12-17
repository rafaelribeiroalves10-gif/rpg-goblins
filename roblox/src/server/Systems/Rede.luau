--!strict
-- Cria todos os RemoteEvents (lista em Shared/Remotes) e passa cada pedido por limite de frequência.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NOMES = require(ReplicatedStorage.Shared.Remotes)

local Rede = {}

local pasta = Instance.new("Folder")
pasta.Name = "Remotes"
local eventos: { [string]: RemoteEvent } = {}
for _, nome in NOMES do
	local ev = Instance.new("RemoteEvent")
	ev.Name = nome
	ev.Parent = pasta
	eventos[nome] = ev
end
pasta.Parent = ReplicatedStorage

-- handler só roda se o jogador não mandou o mesmo pedido há menos de `intervalo` segundos
function Rede.on(nome: string, intervalo: number, handler: (Player, ...any) -> ())
	local ev = eventos[nome]
	assert(ev, `Remote desconhecido: {nome}`)
	local ultimo: { [Player]: number } = {}
	ev.OnServerEvent:Connect(function(jogador: Player, ...: any)
		local agora = os.clock()
		local t = ultimo[jogador]
		if t and agora - t < intervalo then
			return
		end
		ultimo[jogador] = agora
		local ok, erro = (pcall :: any)(handler, jogador, ...)
		if not ok then
			warn(`[Rede] {nome} de {jogador.Name}: {erro}`)
		end
	end)
	Players.PlayerRemoving:Connect(function(j)
		ultimo[j] = nil
	end)
end

-- servidor -> um cliente
function Rede.para(jogador: Player, nome: string, ...: any)
	local ev = eventos[nome]
	assert(ev, `Remote desconhecido: {nome}`)
	ev:FireClient(jogador, ...)
end

-- servidor -> todos os clientes
function Rede.todos(nome: string, ...: any)
	local ev = eventos[nome]
	assert(ev, `Remote desconhecido: {nome}`)
	ev:FireAllClients(...)
end

return Rede
