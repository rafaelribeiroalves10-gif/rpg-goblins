--!strict
-- Qual textura cada peça do mapa e dos veículos leva, pelo material, cor, tamanho e formato. Quem aplica é o cliente
-- (Controllers/TexturasMundo); armas têm regra própria lá.
--   * Cor conhecida (tijolo laranja, telha de barro, lataria dos carros...): a textura colorida de sempre.
--   * Qualquer outra cor: a versão NEUTRA ("_tinta", cinza claro), que o cliente tinge com a cor da peça.
local Regra = {}

local M, hex = Enum.Material, Color3.fromHex

-- neutras: studs que um ladrilho cobre
Regra.NEUTRAS = {
	metal_tinta = 5, ferrugem_tinta = 6, reboco_tinta = 8, concreto_tinta = 8, tijolo_tinta = 3, tabua_tinta = 5, telha_tinta = 8, papelao_tinta = 3,
	tecido_tinta = 2.5, plastico_tinta = 4, piso_tinta = 6, grama_tinta = 7, terra_tinta = 9, xadrez_tinta = 2,
	camuflado_tinta = 9, saco_tinta = 1.6, gabiao_tinta = 2.4, taco_tinta = 5,
	pele_zumbi_tinta = 2, roupa_zumbi_tinta = 2, cabelo_tinta = 1, carne_tinta = 1,
	pele_tinta = 2, malha_tinta = 2, jeans_tinta = 2, couro_tinta = 2, lataria_tinta = 5,
	madeira_movel_tinta = 3, metal_movel_tinta = 3, colchao_tinta = 1.6, lencol_tinta = 3, papel_tinta = 1,
	lobo_laje_tinta = 2.2, lobo_ferro_tinta = 0.8, lobo_lodo_tinta = 0.9, lobo_fundo_tinta = 0.9,
	rato_pelo_tinta = 0.5, rato_rabo_tinta = 0.25, rato_cara_tinta = 0.4,
} :: { [string]: number }

local LATARIAS: { { cor: Color3, nome: string } } = {
	{ cor = hex("#8a2a24"), nome = "lataria_vinho" }, { cor = hex("#2f5a8a"), nome = "lataria_azul" }, { cor = hex("#4f6a3a"), nome = "lataria_verde" },
	{ cor = hex("#c9c2b5"), nome = "lataria_branca" }, { cor = hex("#1e2024"), nome = "lataria_preta" },
	{ cor = hex("#b8862a"), nome = "lataria_amarela" }, { cor = hex("#c9a23a"), nome = "lataria_amarela" },
}
local BARRO, REBOCO, TIJOLO, COMPENSADO, FERRUGEM = hex("#8f4a2e"), hex("#c7b097"), hex("#a5553a"), hex("#6f543f"), hex("#79462d")
local CALCADAS, PNEU, LONA = { hex("#9a948a"), hex("#7d776e") }, hex("#232325"), hex("#3d6e8f")

function Regra.dist(a: Color3, b: Color3): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end
local dist = Regra.dist

-- as peças das bocas de lobo (DrenagemModelo) têm cor só delas: é por ela que se acha o desenho
Regra.LOBO = { laje = hex("#8b857a"), ferro = hex("#565a5e"), lodo = hex("#4a4a2e"), fundo = hex("#2e2925") }
local LOBO: { { cor: Color3, mat: Enum.Material, nome: string } } = {
	{ cor = Regra.LOBO.laje, mat = M.Concrete, nome = "lobo_laje_tinta" }, { cor = Regra.LOBO.ferro, mat = M.Metal, nome = "lobo_ferro_tinta" },
	{ cor = Regra.LOBO.lodo, mat = M.Ground, nome = "lobo_lodo_tinta" }, { cor = Regra.LOBO.fundo, mat = M.Brick, nome = "lobo_fundo_tinta" },
}

-- nome da textura (nil = fica lisa) e se é para tingir com a cor da peça
function Regra.qual(s: Vector3, c: Color3, mat: Enum.Material, cil: boolean): (string?, boolean)
	local maior = math.max(s.X, s.Y, s.Z)
	if maior < 0.8 or mat == M.Neon or mat == M.ForceField then return nil, false end -- letra, parafuso, luz
	for _, l in LOBO do if mat == l.mat and dist(c, l.cor) < 0.004 then return l.nome, true end end
	local claro = (c.R + c.G + c.B) / 3
	if mat == M.Asphalt then return "asfalto", false end
	if mat == M.Concrete or mat == M.Plaster then
		if dist(c, CALCADAS[1]) < 0.06 or dist(c, CALCADAS[2]) < 0.06 then return "calcada", false end
		if mat == M.Plaster or (c.R > c.B + 0.05 and claro > 0.6) then
			if dist(c, REBOCO) < 0.12 then return "reboco", false end
			return "reboco_tinta", true
		end
		return "concreto_tinta", true
	end
	if mat == M.Brick then
		if dist(c, TIJOLO) < 0.2 then return "tijolo", false end
		return "tijolo_tinta", true
	end
	if mat == M.Slate then
		if dist(c, BARRO) < 0.2 then return "telha_barro", false end
		return "telha_tinta", true
	end
	if mat == M.WoodPlanks and s.Y < 0.1 and math.min(s.X, s.Z) > 4.5 then return "taco_tinta", true end -- chão de casa e loja
	if mat == M.WoodPlanks and dist(c, COMPENSADO) < 0.15 then return "compensado", false end
	if mat == M.Wood or mat == M.WoodPlanks then return "tabua_tinta", true end
	if mat == M.Cardboard then return "papelao_tinta", true end
	if mat == M.CorrodedMetal then
		if dist(c, FERRUGEM) < 0.25 then return "ferrugem_pura", false end
		return "ferrugem_tinta", true
	end
	if mat == M.DiamondPlate then return "xadrez_tinta", true end
	if mat == M.Glass then return "vidro_sujo", false end
	if mat == M.Rubber then return "pneu", false end
	if mat == M.Fabric then
		if dist(c, PNEU) < 0.06 then return "pneu", false end
		if dist(c, LONA) < 0.08 then return "lona_animada", false end
		local menor = math.min(s.X, s.Y, s.Z)
		local meio = s.X + s.Y + s.Z - maior - menor
		if claro < 0.55 and c.G >= c.R - 0.02 and c.B < c.G * 0.78 then -- verde-oliva: pano grande do exército
			if meio > 2.5 and menor < 0.6 then return "camuflado_tinta", true end
		elseif claro > 0.35 and claro < 0.72 and c.R > c.G and c.R < c.G * 1.25 and c.B < c.G * 0.86 and menor > 0.5 then -- bege e grosso
			return if menor > 2.4 then "gabiao_tinta" else "saco_tinta", true
		end
		return "tecido_tinta", true
	end
	if mat == M.Grass or mat == M.LeafyGrass then return "grama_tinta", true end
	if mat == M.Ground or mat == M.Sand or mat == M.Mud then return "terra_tinta", true end
	if mat == M.Marble or mat == M.Granite or mat == M.Pebble or mat == M.Cobblestone then return "piso_tinta", true end
	if mat == M.Metal then
		for _, l in LATARIAS do
			if dist(c, l.cor) < 0.05 then return l.nome, false end
		end
		-- chapa de metal cinza grande e fina (porta de enrolar, tapume): zinco
		local cinza = math.abs(c.R - c.G) < 0.05 and math.abs(c.G - c.B) < 0.06
		if not cil and cinza and claro > 0.38 and claro < 0.62 and math.min(s.X, s.Y, s.Z) < 0.6 and maior > 3 then return "chapa_zinco", false end
		return "metal_tinta", true
	end
	-- plástico liso: pneu quando é roda preta, chão quando é enorme
	if cil and claro < 0.2 and s.X < 3 and s.Y > 1.4 then return "pneu", false end
	if maior > 60 and math.min(s.X, s.Z) > 30 then return "terra_tinta", true end
	return "plastico_tinta", true
end

-- ===================== veículos =====================
-- desenhos que só veículo usa e quantos studs cobrem (os `inteiro` esticam na face: um farol, uma calota)
Regra.VEICULO = { farol_lente = 1, grade_carro = 1, calota = 1, painel_moto = 1, banco_moto = 1.2, motor_moto = 1.2 } :: { [string]: number }
local FAROL, LANTERNA, GRADE, ARO = hex("#e8e2c8"), hex("#a8281e"), hex("#1c1c1e"), hex("#8a8d91") -- cores do CarroModelo
local BANCO_MOTO, PAINEL, PNEU_MOTO = hex("#151515"), hex("#d6dacb"), hex("#19191a") -- e do MotoModelo
export type Veiculo = { nome: string, tingir: boolean, studs: number?, inteiro: boolean? }

-- tipo: "moto" (peças miúdas), "carro" (abandonado) ou "viatura" (4x4, caminhão, tanque). nil = fica lisa
function Regra.veiculo(s: Vector3, c: Color3, mat: Enum.Material, cil: boolean, tipo: string): Veiculo?
	local maior, menor = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
	local meio = s.X + s.Y + s.Z - maior - menor
	local claro = (c.R + c.G + c.B) / 3
	if mat == M.Neon then return nil end
	if tipo == "moto" then
		if meio < 0.25 then return nil end
		if dist(c, PNEU_MOTO) < 0.01 then return { nome = "pneu", tingir = false, studs = 1 } end
		if mat == M.Fabric then return if dist(c, BANCO_MOTO) < 0.02 then { nome = "banco_moto", tingir = false } else nil end
		if dist(c, PAINEL) < 0.01 then return { nome = "painel_moto", tingir = false, inteiro = true } end
		if mat == M.CorrodedMetal then return { nome = "ferrugem_tinta", tingir = true, studs = 1.5 } end
		if mat == M.Metal then
			local cinza = math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) < 0.05
			return if cinza and claro > 0.3 and claro < 0.75 and menor > 0.5 then { nome = "motor_moto", tingir = true } else { nome = "metal_tinta", tingir = true, studs = 1.5 }
		end
		if claro < 0.125 then return nil end -- plástico preto: o desenho nem aparece
		return { nome = "lataria_tinta", tingir = true, studs = 1.6 }
	end
	if tipo == "carro" then
		if mat == M.SmoothPlastic and menor < 0.2 and meio > 0.3 then
			if dist(c, FAROL) < 0.01 or dist(c, LANTERNA) < 0.01 then return { nome = "farol_lente", tingir = true, inteiro = true } end
			if dist(c, GRADE) < 0.01 and maior > 1.4 and maior < 2.6 and math.abs(s.Y - meio) < 0.01 then return { nome = "grade_carro", tingir = false, inteiro = true } end
		end
		if mat == M.Metal and dist(c, ARO) < 0.01 and menor < 0.2 then return { nome = "calota", tingir = false, inteiro = true } end
	end
	local nome, tingir = Regra.qual(s, c, mat, cil)
	if tipo == "carro" and (nome == "metal_tinta" or nome == "chapa_zinco") and claro > 0.17 and maior > 1.5 then return { nome = "lataria_tinta", tingir = true } end
	if tipo == "viatura" then
		if not nome and maior >= 0.5 and meio >= 0.4 and mat ~= M.ForceField then return { nome = "metal_tinta", tingir = true, studs = 2 } end
		if nome == "chapa_zinco" then return { nome = "metal_tinta", tingir = true, studs = 3 } end -- moldura não é telha
		if nome == "plastico_tinta" and claro > 0.17 then return { nome = "metal_tinta", tingir = true, studs = 3 } end -- chapa pintada do 4x4
	end
	if not nome then return nil end
	return { nome = nome :: string, tingir = tingir }
end

-- ===================== móveis e objetos =====================
-- tipo: "movel" (cama, armário, mesa, porta, bomba do posto) ou "objeto" (item no chão, na prateleira ou dentro do móvel:
-- desenho bem miúdo). nil = fica lisa
function Regra.movel(s: Vector3, c: Color3, mat: Enum.Material, cil: boolean, tipo: string): Veiculo?
	if mat == M.Neon or mat == M.ForceField then return nil end
	local maior, menor = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
	local meio = s.X + s.Y + s.Z - maior - menor
	local claro = (c.R + c.G + c.B) / 3
	local liso = mat == M.SmoothPlastic or mat == M.Plastic
	if tipo == "objeto" then
		if meio < 0.2 or claro < 0.12 or mat == M.Glass then return nil end
		local function o(nome: string, studs: number): Veiculo return { nome = nome, tingir = true, studs = studs } end
		if mat == M.Wood or mat == M.WoodPlanks then return o("madeira_movel_tinta", 1) end
		if mat == M.Fabric then return o("tecido_tinta", 0.7) end
		if mat == M.Cardboard then return o("papelao_tinta", 1) end
		if mat == M.CorrodedMetal then return o("ferrugem_tinta", 1.5) end
		if mat == M.Metal or mat == M.DiamondPlate then return o("metal_movel_tinta", 1) end
		return if meio > 0.3 then o("plastico_tinta", 1) else nil
	end
	if (mat == M.Wood or mat == M.WoodPlanks) and meio < 0.3 and meio >= 0.18 and maior >= 0.8 then return { nome = "madeira_movel_tinta", tingir = true } end -- perna de mesa, cabo, sarrafo
	if maior < 0.45 or meio < 0.3 then return nil end -- puxador, parafuso, tubo fino
	local nome, tingir = Regra.qual(s, c, mat, cil)
	if maior > 9 and meio > 3 then return if nome then { nome = nome :: string, tingir = tingir } else nil end -- parede, lona, piso
	if mat == M.Wood then return { nome = "madeira_movel_tinta", tingir = true } end
	if mat == M.WoodPlanks then return { nome = "tabua_tinta", tingir = true, studs = 3 } end
	if mat == M.Fabric then
		local neutro = math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) < 0.2
		if claro > 0.45 and neutro and maior > 3.5 and meio > 2.2 and menor >= 0.4 and menor < 1.1 then return { nome = "colchao_tinta", tingir = true } end
		if nome == "camuflado_tinta" or nome == "lona_animada" or nome == "saco_tinta" or nome == "gabiao_tinta" or nome == "pneu" then
			return { nome = nome :: string, tingir = tingir }
		end
		if claro > 0.62 or (meio > 1.8 and menor < 0.5) then return { nome = "lencol_tinta", tingir = true } end -- lençol, manta, travesseiro
		return { nome = "tecido_tinta", tingir = true, studs = 1.6 }
	end
	if mat == M.Metal then return { nome = "metal_movel_tinta", tingir = true } end
	if mat == M.Cardboard then return { nome = "papelao_tinta", tingir = true, studs = 2 } end
	if mat == M.CorrodedMetal then return { nome = "ferrugem_tinta", tingir = true, studs = 3 } end
	if liso and nome ~= "pneu" then
		if menor < 0.08 then -- papel, cartaz pequeno, etiqueta; o resto fino (sangue, tela, traço) fica liso
			return if claro > 0.7 and maior < 1.5 and meio > 0.4 then { nome = "papel_tinta", tingir = true, inteiro = true } else nil
		end
		return if claro > 0.14 then { nome = "plastico_tinta", tingir = true, studs = 2 } else nil
	end
	return if nome then { nome = nome :: string, tingir = tingir } else nil
end

-- zumbis e jogadores (Controllers/TexturasZumbi e TexturasPessoa): o que pode ser usado neles e quantos studs um ladrilho cobre no corpo
Regra.ZUMBI = { pele_zumbi_tinta = 2, roupa_zumbi_tinta = 2, cabelo_tinta = 1, carne_tinta = 1, tecido_tinta = 1.2, metal_tinta = 2, plastico_tinta = 2, tabua_tinta = 2, concreto_tinta = 2,
	pele_tinta = 2, malha_tinta = 2, jeans_tinta = 2, couro_tinta = 1.5 } :: { [string]: number }

-- mesma cor, só que mais clara ou mais escura (a sombra da pele é a pele misturada com preto)?
local function mesmoTom(a: Color3, b: Color3): boolean
	local ma, mb = math.max(a.R, a.G, a.B, 0.01), math.max(b.R, b.G, b.B, 0.01)
	return ma / mb > 0.55 and ma / mb < 1.2 and math.abs(a.R / ma - b.R / mb) + math.abs(a.G / ma - b.G / mb) + math.abs(a.B / ma - b.B / mb) < 0.14
end

local OSSO, CAPUZ = Color3.fromHex("#ded6bc"), Color3.fromHex("#17181a") -- as cores do ZumbiModelo e do ChefesModelo
local function igual(a: Color3, b: Color3): boolean return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01 end

-- peça de zumbi (`s` = tamanho sem a escala dele): pelo tom (pele e camisa do dono), pelo lugar (na cabeça) e pelo material
function Regra.zumbi(s: Vector3, c: Color3, mat: Enum.Material, pele: Color3, camisa: Color3, naCabeca: boolean, terno: boolean): string?
	local maior, menor = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
	if s.X + s.Y + s.Z - maior - menor < 0.3 or mat == M.Neon or mat == M.Glass then return nil end -- olho, dente, risco
	if mat == M.Metal then return "metal_tinta" end
	if mat == M.Wood then return "tabua_tinta" end -- cabo de ferramenta
	if mat == M.Concrete then return "concreto_tinta" end -- entulho do Colosso
	if igual(c, OSSO) then return "plastico_tinta" end
	if naCabeca and igual(c, CAPUZ) then return "tecido_tinta" end -- capuz e capacete preto dos chefes: não é cabelo
	if mesmoTom(c, pele) then return "pele_zumbi_tinta" end
	if c.R > 0.2 and c.R < 0.49 and c.R > 2.2 * math.max(c.G, c.B) then return "carne_tinta" end -- sangue e ferida
	local claro = (c.R + c.G + c.B) / 3
	if naCabeca and not mesmoTom(c, camisa) then
		return if claro < 0.46 and math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) < 0.34 then "cabelo_tinta" else "plastico_tinta"
	end
	return if terno then "tecido_tinta" else "roupa_zumbi_tinta" -- o terno anda bem passado
end

-- peça do jogador (corpo e roupa achada no mapa): limpa, sem ferida nem rasgo. `membro` = nome da parte do corpo
local BOTINA, SOLA, CAPA, CAPA2 = Color3.fromHex("#3b2c21"), Color3.fromHex("#1e1712"), Color3.fromHex("#d8b62a"), Color3.fromHex("#9a7e18")
function Regra.pessoa(s: Vector3, c: Color3, mat: Enum.Material, pele: Color3, camisa: Color3, membro: string): string?
	local maior, menor = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
	if s.X + s.Y + s.Z - maior - menor < 0.3 or mat == M.Neon or mat == M.Glass or mat == M.Rubber or igual(c, SOLA) then return nil end -- olho, boca, botão, sola
	if mat == M.Metal then return "metal_tinta" end
	if mat == M.Leather or igual(c, BOTINA) then return "couro_tinta" end
	if mat == M.SmoothPlastic and (igual(c, CAPA) or igual(c, CAPA2)) then return "plastico_tinta" end -- capa de chuva
	if membro == "Head" then
		if igual(c, pele) then return "pele_tinta" end
		return if menor < 0.045 then nil else "cabelo_tinta" -- rosto, barba rala e cabelo raspado: lisos
	end
	if mat == M.Fabric or mesmoTom(c, camisa) then
		return if string.find(membro, "Leg") and c.B > 0.35 and c.B > c.R * 1.2 then "jeans_tinta" else "malha_tinta"
	end
	if mesmoTom(c, pele) and not string.find(membro, "Leg") then return "pele_tinta" end
	if igual(c, pele) then return "pele_tinta" end -- joelho de fora
	return if string.find(membro, "Leg") and c.B > 0.35 and c.B > c.R * 1.2 then "jeans_tinta" else "malha_tinta"
end

-- até que distância (studs) vale a pena texturizar uma peça deste tamanho
function Regra.alcance(maior: number, raio: number): number
	return if maior < 0.8 then math.min(raio, 14) elseif maior < 1.6 then math.min(raio, 28) elseif maior < 3 then math.min(raio, 45) elseif maior < 6 then math.min(raio, 75) else raio
end

return Regra
