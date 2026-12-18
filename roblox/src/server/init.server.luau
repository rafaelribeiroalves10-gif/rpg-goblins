--!strict
-- ÚNICO Script do servidor: carrega cada sistema e roda em duas fases (init de todos, depois start de todos).
local Systems = script:WaitForChild("Systems")

local carregados: { [string]: any } = {}
for _, filho in Systems:GetChildren() do
	if filho:IsA("ModuleScript") then
		carregados[filho.Name] = (require :: any)(filho)
	end
end
-- erros de init/start ficam guardados para o painel de teste da beta mostrar
local falhas: { string } = {}
local function falhou(texto: string)
	warn(texto)
	table.insert(falhas, texto)
	game:GetService("ReplicatedStorage"):SetAttribute("ErrosInit", table.concat(falhas, "\n"))
end
for nome, sistema in carregados do
	if typeof(sistema.init) == "function" then
		local ok, erro = pcall(sistema.init)
		if not ok then falhou(`[Servidor] init de {nome} falhou: {erro}`) end
	end
end
for nome, sistema in carregados do
	if typeof(sistema.start) == "function" then
		task.spawn(function()
			local ok, erro = pcall(sistema.start)
			if not ok then falhou(`[Servidor] start de {nome} falhou: {erro}`) end
		end)
	end
end
