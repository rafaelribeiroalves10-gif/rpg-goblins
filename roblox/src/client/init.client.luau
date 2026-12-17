--!strict
-- ÚNICO LocalScript: carrega os controllers e roda init/start em duas fases.
local Controllers = script:WaitForChild("Controllers")

local carregados: { [string]: any } = {}
for _, filho in Controllers:GetChildren() do
	if filho:IsA("ModuleScript") then
		carregados[filho.Name] = (require :: any)(filho)
	end
end
for nome, c in carregados do
	if typeof(c.init) == "function" then
		local ok, erro = pcall(c.init)
		if not ok then warn(`[Cliente] init de {nome} falhou: {erro}`) end
	end
end
for _, c in carregados do
	if typeof(c.start) == "function" then
		task.spawn(c.start)
	end
end
