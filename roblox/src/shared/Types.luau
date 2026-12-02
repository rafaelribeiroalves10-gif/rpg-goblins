--!strict
-- Tipos que atravessam cliente/servidor

export type Dados = {
	versao: number,
	nivel: number,
	xp: number,
	ouro: number,
	kills: number,
}

-- o que o servidor manda para o HUD
export type Estado = {
	nivel: number,
	xp: number,
	xpProx: number,
	ouro: number,
	vigor: number,
	vigorMax: number,
}

export type Numero = {
	pos: Vector3,
	texto: string,
	cor: Color3,
}

return {}
