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
export type Caixa = { mao: boolean?, letra: boolean?, -- letra: pixel de letreiro (some mais tarde de longe)
	carro: boolean?, -- peça de carro abandonado (textura própria: farol, grade, calota)
	fixa: boolean?, -- enfeite que nunca some de longe (antena)
	o: Vector3,
	s: Vector3,
	c: Color3,
	mat: Enum.Material?,
}

-- Rampa (WedgePart): o (canto) e s (tamanho) da caixa em volta, nos eixos do mundo; sobe = para onde ela sobe
-- ("+X", "-X", "+Z" ou "-Z": baixa do lado oposto, alta do lado de `sobe`)
export type Cunha = {
	o: Vector3,
	s: Vector3,
	c: Color3,
	mat: Enum.Material?,
	sobe: string,
}

export type Partes = { [string]: { Caixa } }

return {}
