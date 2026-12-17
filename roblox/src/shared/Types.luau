--!strict
-- Tipos que cruzam cliente/servidor.
export type Aparencia = {
	sexo: string, -- "m" | "f"
	pele: string, -- cor em hex "#rrggbb"
	olhos: string,
	cabelo: string,
	corCabelo: string,
	barba: string,
	calca: string,
	desgaste: number, -- 0 limpo, 1 sujo, 2 detonado
	motoCor: string,
	motoDesgaste: number, -- 0 nova, 1 rodada, 2 enferrujada
}

-- Caixa em "pixels" do modelo (origem o, tamanho s), igual à versão web
export type Caixa = {
	o: Vector3,
	s: Vector3,
	c: Color3,
	mat: Enum.Material?,
}

export type Partes = { [string]: { Caixa } }

return {}
