--!strict
-- ÚNICO Script do servidor: carrega cada sistema e roda em duas fases (init de todos, depois start de todos).
local Systems = script:WaitForChild("Systems")

local carregados: { [string]: any } = {}
for _, filho in Systems:GetChildren() do
	if filho:IsA("ModuleScript") then
		carregados[filho.Name] = (require :: any)(filho)
	end
end
for nome, sistema in carregados do
	if typeof(sistema.init) == "function" then
		local ok, erro = pcall(sistema.init)
		if not ok then warn(`[Servidor] init de {nome} falhou: {erro}`) end
	end
end
for _, sistema in carregados do
	if typeof(sistema.start) == "function" then
		task.spawn(sistema.start)
	end
end
