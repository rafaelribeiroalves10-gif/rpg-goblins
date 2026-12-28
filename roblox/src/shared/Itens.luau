--!strict
-- Itens do inventário: nome, quanto cabe numa pilha, se dá para usar, o ícone do HUD (em blocos numa grade 16x16)
-- e o modelo em blocos de quando está jogado no chão (pixels de 0,1 stud, base no chão, frente = +Z).
local Types = require(script.Parent.Types)
local GranadaModelo = require(script.Parent.GranadaModelo)
local Acessorios = require(script.Parent.Acessorios)
local MetralhadoraModelo = require(script.Parent.MetralhadoraModelo)
local GuiadaModelo = require(script.Parent.GuiadaModelo)
local BazucaModelo = require(script.Parent.BazucaModelo)
local RoupaModelo = require(script.Parent.RoupaModelo)
local FogueiraModelo = require(script.Parent.FogueiraModelo)
local LanternaModelo = require(script.Parent.LanternaModelo)
local GalaoModelo = require(script.Parent.GalaoModelo)

type Caixa = Types.Caixa

export type Icone = { { number | Color3 } } -- { x, y, largura, altura, cor } na grade 16x16
export type Item = {
	id: string,
	nome: string,
	desc: string,
	pilha: number, -- máximo por espaço
	usavel: boolean,
	calibre: boolean?, -- munição: a recarga gasta direto do inventário
	encaixe: string?, -- acessório de arma: vai na aba ARMAS (o id do item é o id do acessório)
	roupa: string?, -- roupa: lugar onde se veste (camisa, jaqueta, calca, calcado); USAR veste
	fome: number?, -- comida: quanto mata a fome
	bebe: number?, -- bebida: quanto mata a sede (com a animação de beber)
	energia: number?, -- e quanto a bebida mata da fome
	sede: number?, -- e quanto mexe na sede (negativo = dá sede)
	loot: { min: number, max: number, peso: number }, -- quanto vem numa pilha no chão e quão comum é
	icone: Icone,
	caixas: () -> { Caixa },
	escala: number, -- studs por pixel do modelo no chão
}

local Itens = {}

local hex = Color3.fromHex

local function lista(): ({ Caixa }, (number, number, number, number, number, number, Color3, Enum.Material?) -> ())
	local L: { Caixa } = {}
	return L, function(x, y, z, sx, sy, sz, c, mat)
		table.insert(L, { o = Vector3.new(x, y, z), s = Vector3.new(sx, sy, sz), c = c, mat = mat })
	end
end

local DEFS: { Item } = {
	{
		id = "sucata", nome = "Sucata", desc = "Pedaços de metal, parafusos e chapa. Material.",
		pilha = 25, usavel = false, loot = { min = 2, max = 6, peso = 5 }, escala = 0.1,
		icone = {
			{ 2, 9, 7, 4, hex("#6f7378") }, { 7, 6, 6, 5, hex("#8a8e93") }, { 4, 4, 4, 4, hex("#7a3e1f") },
			{ 9, 11, 5, 3, hex("#55585c") }, { 3, 12, 3, 2, hex("#a3a7ab") }, { 11, 5, 2, 2, hex("#c9a23a") },
		},
		caixas = function()
			local L, B = lista()
			local M = Enum.Material.Metal
			B(-6, 0, -4, 12, 1.5, 8, hex("#55585c"), M) -- chapa amassada embaixo
			B(-4, 1.5, -3, 6, 2, 4, hex("#6f7378"), M); B(1, 1.5, -1, 4, 3, 3, hex("#7a3e1f"), Enum.Material.CorrodedMetal)
			B(-5, 1.5, 1.5, 3, 1, 3, hex("#8a8e93"), M); B(-1, 3.5, -2, 1, 1, 6, hex("#a3a7ab"), M) -- cano
			B(3, 4.5, 0, 1.2, 1.2, 1.2, hex("#c9a23a"), M); B(-3, 3.5, 2, 1, 0.6, 1, hex("#3a3d41"), M) -- porca e parafuso
			return L
		end,
	},
	{
		id = "lenha", nome = "Lenha", desc = "Toras secas. Material: monta a fogueira (craft) e, perto de uma, E põe mais lenha nela.",
		pilha = 10, usavel = false, loot = { min = 1, max = 3, peso = 2.5 }, escala = 0.1,
		icone = FogueiraModelo.ICONE_LENHA :: Icone,
		caixas = function() return FogueiraModelo.lenhaNoChao() end,
	},
	{
		id = "fogueira", nome = "Kit de fogueira", desc = "Usar: monta uma fogueira acesa na sua frente. Perto dela o frio passa e a roupa seca.",
		pilha = 2, usavel = true, loot = { min = 1, max = 1, peso = 0.5 }, escala = 0.1,
		icone = FogueiraModelo.ICONE_KIT :: Icone,
		caixas = function() return FogueiraModelo.kitNoChao() end,
	},
	{
		id = "pano", nome = "Pano", desc = "Retalhos de tecido dobrados. Material.",
		pilha = 15, usavel = false, loot = { min = 1, max = 4, peso = 4 }, escala = 0.1,
		icone = {
			{ 2, 10, 12, 3, hex("#7a6d50") }, { 3, 7, 11, 3, hex("#a3473a") }, { 2, 4, 12, 3, hex("#5d6b7a") },
			{ 12, 5, 2, 1, hex("#3e4a56") }, { 4, 8, 2, 1, hex("#7a2e24") },
		},
		caixas = function()
			local L, B = lista()
			local T = Enum.Material.Fabric
			B(-5, 0, -4, 10, 1.4, 8, hex("#7a6d50"), T); B(-4.6, 1.4, -3.6, 9.4, 1.3, 7.2, hex("#a3473a"), T)
			B(-5, 2.7, -3.8, 9.6, 1.3, 7.4, hex("#5d6b7a"), T); B(3, 1.5, 3.6, 2, 0.8, 0.2, hex("#7a2e24"), T)
			B(-2, 4, -1, 5, 0.4, 0.8, hex("#3e4a56"), T) -- dobra
			return L
		end,
	},
	{
		id = "comida", nome = "Lata de feijão", desc = "Usar: abre e come (fome +35).",
		pilha = 5, usavel = true, fome = 35, loot = { min = 1, max = 2, peso = 3 }, escala = 0.1,
		icone = {
			{ 4, 3, 8, 11, hex("#9a9c96") }, { 4, 5, 8, 6, hex("#b5532a") }, { 6, 7, 4, 2, hex("#e9e2d0") },
			{ 4, 2, 8, 1, hex("#c9cbc4") }, { 4, 14, 8, 1, hex("#6f716b") },
		},
		caixas = function()
			local L, B = lista()
			local M = Enum.Material.Metal
			B(-2.4, 0, -2.4, 4.8, 6, 4.8, hex("#9a9c96"), M); B(-2.6, 1.3, -2.6, 5.2, 3.4, 5.2, hex("#b5532a"))
			B(-1.2, 2.3, 2.62, 2.4, 1.4, 0.06, hex("#e9e2d0")); B(-2.5, 6, -2.5, 5, 0.3, 5, hex("#c9cbc4"), M)
			B(0.5, 6.3, -0.5, 1.6, 0.25, 0.8, hex("#8a8c86"), M) -- anel de abrir
			return L
		end,
	},
	{
		id = "bandagem", nome = "Bandagem", desc = "Usar (ou H): enfaixa (+25 de vida) e estanca sangramento leve; o forte vira leve.",
		pilha = 5, usavel = true, loot = { min = 1, max = 2, peso = 2 }, escala = 0.1,
		icone = {
			{ 3, 5, 10, 7, hex("#e9e4d6") }, { 3, 5, 3, 7, hex("#cfc8b6") }, { 8, 6, 2, 5, hex("#a3231a") },
			{ 6.5, 7.5, 5, 2, hex("#a3231a") }, { 12, 9, 2, 3, hex("#e9e4d6") },
		},
		caixas = function()
			local L, B = lista()
			local T = Enum.Material.Fabric
			B(-3, 0, -2, 6, 4, 4, hex("#e9e4d6"), T); B(-3.05, 0.2, -2.05, 1.2, 3.6, 4.1, hex("#cfc8b6"), T) -- rolo
			B(3, 0, -1, 3, 0.3, 2, hex("#e9e4d6"), T) -- ponta solta
			B(-0.4, 1.2, 2.02, 0.8, 1.6, 0.05, hex("#a3231a")); B(-0.8, 1.6, 2.02, 1.6, 0.8, 0.05, hex("#a3231a"))
			return L
		end,
	},
	{
		id = "remedio", nome = "Analgésico", desc = "Usar: engole um comprimido; a vida sobe devagar (+30 em 30 s). Não estanca sangue.",
		pilha = 4, usavel = true, loot = { min = 1, max = 2, peso = 1.5 }, escala = 0.1,
		icone = {
			{ 5, 5, 6, 10, hex("#d9782a") }, { 4, 2, 8, 3, hex("#e9e4d6") }, { 5, 8, 6, 4, hex("#f2ede0") },
			{ 7, 9, 2, 2, hex("#3f7fb0") }, { 6, 6, 1, 8, hex("#f0a860") }, { 12, 12, 2, 2, hex("#f2ede0") },
		},
		caixas = function()
			local L, B = lista()
			B(-1.4, 0, -1.4, 2.8, 4.2, 2.8, hex("#d9782a"), Enum.Material.Glass) -- frasco laranja
			B(-1.6, 4.2, -1.6, 3.2, 1.3, 3.2, hex("#e9e4d6"), Enum.Material.Plastic) -- tampa
			B(-1.45, 1, -1.45, 2.9, 2.2, 2.9, hex("#f2ede0")) -- rótulo
			B(-0.5, 1.6, 1.46, 1, 1, 0.06, hex("#3f7fb0")) -- faixa azul no rótulo
			B(-1.2, 0.4, 1.42, 0.4, 3.4, 0.06, hex("#f0a860"), Enum.Material.Glass) -- brilho
			B(2, 0, 0.5, 0.8, 0.4, 0.8, hex("#f2ede0"), Enum.Material.SmoothPlastic) -- comprimido caído
			return L
		end,
	},
	{
		id = "kit", nome = "Kit de primeiros socorros", desc = "Usar (ou H sangrando muito): 6 s se tratando; +70 de vida e estanca qualquer sangramento.",
		pilha = 2, usavel = true, loot = { min = 1, max = 1, peso = 0.6 }, escala = 0.1,
		icone = {
			{ 1, 5, 14, 10, hex("#2e6b45") }, { 1, 5, 14, 2, hex("#24573a") }, { 6, 2, 4, 3, hex("#1e1f1c") },
			{ 7, 7, 2, 6, hex("#f2ede0") }, { 5, 9, 6, 2, hex("#f2ede0") }, { 1, 14, 14, 1, hex("#1a3d28") },
		},
		caixas = function()
			local L, B = lista()
			local T = Enum.Material.Fabric
			B(-4, 0, -2.5, 8, 4, 5, hex("#2e6b45"), T) -- bolsa verde
			B(-4.05, 3.4, -2.55, 8.1, 0.25, 5.1, hex("#1e1f1c"), T) -- zíper
			B(-0.5, 4, -1.6, 1, 0.08, 3.2, hex("#f2ede0")); B(-1.6, 4, -0.5, 3.2, 0.08, 1, hex("#f2ede0")) -- cruz branca em cima
			B(-0.4, 0.8, 2.52, 0.8, 2.4, 0.06, hex("#f2ede0")); B(-1.2, 1.6, 2.52, 2.4, 0.8, 0.06, hex("#f2ede0")) -- e na frente
			B(-2, 4, -0.4, 0.6, 1.2, 0.8, hex("#1e1f1c"), T); B(1.4, 4, -0.4, 0.6, 1.2, 0.8, hex("#1e1f1c"), T)
			B(-2, 5.2, -0.4, 4, 0.5, 0.8, hex("#1e1f1c"), T) -- alça
			B(4, 0.6, -1.8, 0.5, 2.4, 1, hex("#24573a"), T) -- bolso do lado
			return L
		end,
	},
	{
		id = "lanterna", nome = "Lanterna", desc = "Usar: liga/desliga a lanterna presa no peito (ilumina para a frente). Não gasta.",
		pilha = 1, usavel = true, loot = { min = 1, max = 1, peso = 0.5 }, escala = LanternaModelo.ESCALA,
		icone = {
			{ 2, 7, 9, 3, hex("#4a5058") }, { 2, 7, 9, 1, hex("#6c7680") }, { 10, 5, 4, 7, hex("#3a4048") },
			{ 14, 6, 1, 5, hex("#fff2b0") }, { 5, 6, 2, 1, hex("#b3392c") }, { 4, 7, 1, 3, hex("#2a2a2c") },
			{ 7, 7, 1, 3, hex("#2a2a2c") }, { 0, 8, 2, 1, hex("#5a6a3a") },
		},
		caixas = function() -- deitada no chão: a lanterna inteira, levantada o raio da cabeça (~3 px)
			local L = {}
			for _, lista in LanternaModelo.montar() do
				for _, cx in lista do
					table.insert(L, { o = cx.o + Vector3.new(0, 3, 0), s = cx.s, c = cx.c, mat = cx.mat })
				end
			end
			return L
		end,
	},
	{
		id = "antibiotico", nome = "Antibiótico", desc = "Usar: segura a infecção da mordida por 3 min (não piora) e baixa um pouco. Não cura.",
		pilha = 4, usavel = true, loot = { min = 1, max = 2, peso = 0.9 }, escala = 0.1,
		icone = {
			{ 2, 3, 12, 10, hex("#c9cdd2") }, { 4, 4, 3, 2, hex("#b02a20") }, { 4, 6, 3, 2, hex("#f2ede0") },
			{ 9, 4, 3, 2, hex("#b02a20") }, { 9, 6, 3, 2, hex("#f2ede0") }, { 4, 9, 3, 2, hex("#b02a20") },
			{ 4, 11, 3, 1, hex("#f2ede0") }, { 9, 9, 3, 3, hex("#8e9399") }, { 2, 13, 12, 1, hex("#8e9399") },
		},
		caixas = function()
			local L, B = lista()
			B(-3, 0, -2, 6, 0.3, 4, hex("#c9cdd2"), Enum.Material.Foil) -- cartela de alumínio
			for i = 0, 2 do
				for k = 0, 1 do
					local x, z = -2.3 + i * 1.7, -1.4 + k * 1.6
					if not (i == 2 and k == 1) then -- uma já foi tomada
						B(x, 0.3, z, 1.1, 0.5, 0.6, hex("#b02a20"), Enum.Material.SmoothPlastic) -- cápsula metade vermelha
						B(x, 0.3, z + 0.6, 1.1, 0.5, 0.6, hex("#f2ede0"), Enum.Material.SmoothPlastic) -- metade branca
					else
						B(x, 0.3, z, 1.1, 0.06, 1.2, hex("#8e9399"), Enum.Material.Foil) -- buraco rasgado
					end
				end
			end
			B(-3, 0.3, 1.7, 6, 0.06, 0.3, hex("#3f7fb0")) -- faixa azul impressa
			return L
		end,
	},
	{
		id = "soro", nome = "Soro antiviral", desc = "Usar: injeta no braço e cura a infecção da mordida. Raro (às vezes o brutamontes deixa um).",
		pilha = 2, usavel = true, loot = { min = 1, max = 1, peso = 0.25 }, escala = 0.1,
		icone = {
			{ 1, 7, 10, 3, hex("#d8e6e8") }, { 2, 7, 7, 3, hex("#5ec26a") }, { 11, 8, 3, 1, hex("#9aa0a6") },
			{ 14, 8, 2, 1, hex("#e9e4d6") }, { 0, 6, 1, 5, hex("#3a3d41") }, { 3, 5, 3, 1, hex("#e88a2a") },
			{ 3, 11, 3, 1, hex("#e88a2a") },
		},
		caixas = function()
			local L, B = lista()
			B(-3, 0, -0.6, 0.6, 1.2, 1.2, hex("#d8e6e8"), Enum.Material.Glass) -- tubo (ponta de trás, vazia)
			B(-2.4, 0, -0.6, 4.2, 1.2, 1.2, hex("#5ec26a"), Enum.Material.Glass) -- soro verde aparecendo pelo tubo
			B(1.8, 0, -0.6, 0.7, 1.2, 1.2, hex("#d8e6e8"), Enum.Material.Glass) -- bico
			for i = 0, 3 do B(-1.9 + i * 1, 1.2, -0.25, 0.12, 0.04, 0.5, hex("#f2ede0")) end -- marcas de medida
			B(-4.6, 0.1, -0.5, 1.6, 1, 1, hex("#e88a2a"), Enum.Material.Plastic) -- êmbolo laranja
			B(-5, 0, -0.9, 0.4, 1.2, 1.8, hex("#3a3d41"), Enum.Material.Plastic)
			B(-1, 0, -1.2, 0.6, 1.2, 2.4, hex("#e88a2a"), Enum.Material.Plastic) -- aba de apoio dos dedos
			B(2.5, 0.45, -0.15, 1.8, 0.3, 0.3, hex("#9aa0a6"), Enum.Material.Metal) -- agulha
			B(1.2, 0, 1.2, 1.6, 0.5, 0.5, hex("#e9e4d6"), Enum.Material.Plastic) -- capinha da agulha, tirada
			return L
		end,
	},
	{
		id = "metralhadora", nome = "Metralhadora de reparo", desc = "Usar perto de uma viatura 4x4: instala no anel em cima da carroceria (T no aviso também). Atira com munição 7,62.",
		pilha = 1, usavel = true, loot = { min = 1, max = 1, peso = 0 }, escala = 1, -- não sai no sorteio: fica num lugar fixo
		icone = {
			{ 1, 6, 9, 3, hex("#2a2c2a") }, { 10, 7, 6, 1, hex("#1c1d1c") }, { 15, 6, 1, 3, hex("#2a2c2a") },
			{ 4, 9, 4, 4, hex("#566038") }, { 0, 5, 2, 5, hex("#3a2a1e") }, { 5, 4, 3, 2, hex("#4a3527") },
			{ 3, 8, 1, 1, hex("#c9a23a") }, { 2, 8, 1, 1, hex("#c9a23a") },
		},
		caixas = function() return MetralhadoraModelo.noChao() end,
	},
	{
		id = "granada", nome = "Granada", desc = "Arma: não vai no inventário, vai direto pendurada no quadril (tecla 8).",
		pilha = 3, usavel = false, loot = { min = 1, max = 1, peso = 1 }, escala = 0.065,
		icone = {
			{ 4, 5, 8, 10, hex("#4d5a2c") }, { 5, 6, 2, 2, hex("#64733a") }, { 9, 10, 2, 2, hex("#64733a") },
			{ 6, 3, 4, 2, hex("#c9a23a") }, { 6, 1, 4, 2, hex("#6f7378") }, { 10, 1, 3, 2, hex("#b9b29a") },
		},
		caixas = function()
			local L: { Caixa } = {}
			local P = GranadaModelo.montar()
			-- deitada no chão (gira 90° em z: o topo vai para o lado)
			for _, nome in { "corpo", "colher", "argola" } do
				for _, cx in P[nome] do
					local o, s = cx.o, cx.s
					table.insert(L, { o = Vector3.new(-(o.Y + s.Y), o.X + 4.6, o.Z), s = Vector3.new(s.Y, s.X, s.Z), c = cx.c, mat = cx.mat })
				end
			end
			return L
		end,
	},
	{
		id = "agua", nome = "Garrafa d'água", desc = "Usar: bebe e mata a sede.",
		pilha = 4, usavel = true, loot = { min = 1, max = 2, peso = 3 }, escala = 0.1,
		icone = {
			{ 5, 4, 6, 11, hex("#7fb4d6") }, { 5, 8, 6, 4, hex("#3f7fb0") }, { 6, 2, 4, 2, hex("#cfe6f2") },
			{ 6, 1, 4, 1, hex("#2f5f8a") }, { 6, 5, 1, 6, hex("#e6f3fa") },
		},
		caixas = function()
			local L, B = lista()
			local P = Enum.Material.Glass
			B(-1.6, 0, -1.6, 3.2, 6, 3.2, hex("#7fb4d6"), P); B(-1.65, 1.6, -1.65, 3.3, 2.4, 3.3, hex("#3f7fb0")) -- rótulo
			B(-1, 6, -1, 2, 1.2, 2, hex("#a8cfe6"), P); B(-0.8, 7.2, -0.8, 1.6, 0.8, 1.6, hex("#2f5f8a"), Enum.Material.Plastic)
			B(-1.2, 0.5, 1.6, 0.5, 4.5, 0.06, hex("#e6f3fa"), P) -- brilho
			return L
		end,
	},
	{
		id = "barra", nome = "Barra de cereal", desc = "Usar: come (fome +15).",
		pilha = 6, usavel = true, fome = 15, loot = { min = 1, max = 3, peso = 3 }, escala = 0.1,
		icone = {
			{ 2, 6, 12, 5, hex("#c9a23a") }, { 2, 6, 3, 5, hex("#8a5a32") }, { 11, 6, 3, 5, hex("#8a5a32") },
			{ 6, 7, 4, 2, hex("#e9e2d0") }, { 1, 7, 1, 3, hex("#b0882e") }, { 14, 7, 1, 3, hex("#b0882e") },
		},
		caixas = function()
			local L, B = lista()
			B(-3, 0, -1, 6, 0.8, 2, hex("#c9a23a"), Enum.Material.Plastic) -- embalagem
			B(-3.4, 0.1, -0.8, 0.4, 0.6, 1.6, hex("#b0882e"), Enum.Material.Plastic); B(3, 0.1, -0.8, 0.4, 0.6, 1.6, hex("#b0882e"), Enum.Material.Plastic) -- pontas fechadas
			B(-1, 0.8, -0.6, 2, 0.06, 1.2, hex("#e9e2d0")) -- rótulo
			B(-2.8, 0.8, -0.9, 1.2, 0.06, 1.8, hex("#8a5a32")) -- pedaço aberto mostrando o cereal
			return L
		end,
	},
	{
		id = "maca", nome = "Maçã", desc = "Usar: come (fome +12, sede +8). Meio murcha, mas serve.",
		pilha = 6, usavel = true, fome = 12, sede = 8, loot = { min = 1, max = 3, peso = 3 }, escala = 0.1,
		icone = {
			{ 4, 5, 8, 9, hex("#a8302a") }, { 3, 7, 10, 5, hex("#a8302a") }, { 5, 6, 2, 2, hex("#d9584e") },
			{ 7, 2, 1, 4, hex("#5a3d26") }, { 8, 2, 3, 2, hex("#5d8a3a") }, { 9, 11, 2, 2, hex("#6b2a1f") },
		},
		caixas = function()
			local L, B = lista()
			local M = Enum.Material.SmoothPlastic
			B(-1.6, 0, -1.6, 3.2, 3, 3.2, hex("#a8302a"), M); B(-1.9, 0.5, -1.2, 3.8, 2, 2.4, hex("#a8302a"), M)
			B(-1.2, 0.5, -1.9, 2.4, 2, 3.8, hex("#a8302a"), M) -- arredondando
			B(-0.9, 2.2, 1.55, 1, 0.6, 0.1, hex("#d9584e"), M) -- brilho
			B(-0.15, 3, -0.15, 0.3, 0.9, 0.3, hex("#5a3d26"), Enum.Material.Wood) -- cabinho
			B(0.15, 3.4, -0.3, 1.1, 0.2, 0.7, hex("#5d8a3a"), Enum.Material.Grass) -- folha
			B(1.2, 1, 1.4, 0.7, 0.7, 0.3, hex("#6b2a1f"), M) -- machucado
			return L
		end,
	},
	{
		id = "bolacha", nome = "Pacote de bolacha", desc = "Usar: come (fome +22), mas é salgada (sede -5).",
		pilha = 4, usavel = true, fome = 22, sede = -5, loot = { min = 1, max = 2, peso = 2 }, escala = 0.1,
		icone = {
			{ 2, 4, 12, 9, hex("#2f6f9a") }, { 2, 4, 12, 2, hex("#24587a") }, { 5, 7, 6, 4, hex("#d9b46a") },
			{ 6, 8, 1, 1, hex("#a8823e") }, { 9, 9, 1, 1, hex("#a8823e") },
		},
		caixas = function()
			local L, B = lista()
			B(-3, 0, -2, 6, 1.6, 4, hex("#2f6f9a"), Enum.Material.Plastic) -- pacote
			B(-3.05, 1.2, -2.05, 6.1, 0.4, 4.1, hex("#24587a"), Enum.Material.Plastic)
			B(-1.5, 1.6, -1, 3, 0.06, 2, hex("#d9b46a")) -- desenho da bolacha
			B(2, 0.2, 2, 1.6, 0.3, 1.6, hex("#d9b46a")); B(2.3, 0.5, 2.3, 0.3, 0.06, 0.3, hex("#a8823e")) -- uma bolacha fora
			return L
		end,
	},
	-- ===== do mercado (SupermercadoModelo põe na prateleira; quem tem peso cai também pelo mapa) =====
	{
		id = "pao", nome = "Pão", desc = "Usar: come (fome +18). Meio duro, mas enche.",
		pilha = 5, usavel = true, fome = 18, loot = { min = 1, max = 2, peso = 0 }, escala = 0.1,
		icone = { { 2, 6, 12, 7, hex("#b97f3e") }, { 3, 5, 10, 2, hex("#d09a55") }, { 5, 6, 1, 4, hex("#e8c48a") }, { 8, 6, 1, 4, hex("#e8c48a") }, { 11, 6, 1, 4, hex("#e8c48a") }, { 2, 12, 12, 1, hex("#8a5a28") } },
		caixas = function()
			local L, B = lista()
			B(-4, 0, -1.6, 8, 2, 3.2, hex("#b97f3e")); B(-3.4, 2, -1.2, 6.8, 0.6, 2.4, hex("#d09a55"))
			for k = 0, 2 do B(-2.4 + k * 2, 2.6, -1, 0.5, 0.12, 2, hex("#e8c48a")) end -- os cortes de cima
			return L
		end,
	},
	{
		id = "macarrao", nome = "Macarrão instantâneo", desc = "Usar: come seco mesmo (fome +20, sede -8).",
		pilha = 5, usavel = true, fome = 20, sede = -8, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 2, 4, 12, 10, hex("#d8a62a") }, { 2, 4, 12, 2, hex("#a83228") }, { 4, 7, 8, 5, hex("#f0dca0") }, { 5, 8, 6, 1, hex("#c98a3a") }, { 5, 10, 6, 1, hex("#c98a3a") } },
		caixas = function()
			local L, B = lista()
			local P = Enum.Material.Plastic
			B(-2.6, 0, -0.8, 5.2, 5, 1.6, hex("#d8a62a"), P); B(-2.65, 4, -0.85, 5.3, 1, 1.7, hex("#a83228"), P)
			B(-1.8, 1, 0.8, 3.6, 2.4, 0.1, hex("#f0dca0")); B(-1.4, 1.8, 0.9, 2.8, 0.4, 0.06, hex("#c98a3a"))
			return L
		end,
	},
	{
		id = "sardinha", nome = "Lata de sardinha", desc = "Usar: come (fome +28, sede -4).",
		pilha = 6, usavel = true, fome = 28, sede = -4, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 2, 6, 12, 7, hex("#b4babf") }, { 2, 7, 12, 4, hex("#3d6e8f") }, { 5, 8, 6, 2, hex("#d8dde0") }, { 11, 7, 1, 4, hex("#d8dde0") }, { 6, 5, 3, 1, hex("#8a8e93") } },
		caixas = function()
			local L, B = lista()
			local X = Enum.Material.Metal
			B(-2.6, 0, -1.7, 5.2, 1.7, 3.4, hex("#b4babf"), X); B(-2.65, 0.4, -1.75, 5.3, 0.9, 3.5, hex("#3d6e8f"))
			B(-1.6, 1.7, -0.5, 2.6, 0.08, 1, hex("#3d6e8f")); B(1.2, 1.7, -0.4, 1, 0.2, 0.8, hex("#8a8e93"), X)
			return L
		end,
	},
	{
		id = "salgadinho", nome = "Salgadinho", desc = "Usar: come (fome +14, sede -6).",
		pilha = 5, usavel = true, fome = 14, sede = -6, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 3, 2, 10, 12, hex("#c9502a") }, { 3, 2, 10, 1, hex("#e0b030") }, { 3, 13, 10, 1, hex("#e0b030") }, { 5, 5, 6, 3, hex("#f0e2b0") }, { 6, 9, 4, 3, hex("#e0a030") } },
		caixas = function()
			local L, B = lista()
			local P = Enum.Material.Plastic
			B(-2.2, 0.5, -0.9, 4.4, 5, 1.8, hex("#c9502a"), P); for _, y in { 0, 5.5 } do B(-2.2, y, -0.3, 4.4, 0.5, 0.6, hex("#e0b030"), P) end
			B(-1.6, 3.4, 0.9, 3.2, 1.3, 0.08, hex("#f0e2b0")); B(-1, 1.3, 0.9, 2, 1.5, 0.1, hex("#e0a030"))
			return L
		end,
	},
	{
		id = "chocolate", nome = "Chocolate", desc = "Usar: come (fome +16).",
		pilha = 6, usavel = true, fome = 16, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 3, 3, 10, 11, hex("#5a3422") }, { 3, 7, 10, 7, hex("#7a3a7a") }, { 7, 3, 1, 4, hex("#3e2216") }, { 3, 5, 10, 1, hex("#3e2216") }, { 5, 9, 6, 2, hex("#e8dcc0") } },
		caixas = function()
			local L, B = lista()
			B(-1.7, 0, -0.4, 3.4, 4.6, 0.8, hex("#5a3422")); B(-1.8, 0, -0.5, 3.6, 3.2, 1, hex("#7a3a7a"), Enum.Material.Plastic)
			B(-1.2, 1.2, 0.5, 2.4, 0.9, 0.06, hex("#e8dcc0")); B(-0.1, 3.3, 0.4, 0.2, 1.2, 0.06, hex("#3e2216"))
			return L
		end,
	},
	{
		id = "banana", nome = "Banana", desc = "Usar: come (fome +14, sede +3).",
		pilha = 6, usavel = true, fome = 14, sede = 3, loot = { min = 1, max = 2, peso = 0 }, escala = 0.1,
		icone = { { 3, 4, 2, 5, hex("#e0bc3a") }, { 4, 8, 3, 3, hex("#e0bc3a") }, { 6, 10, 5, 3, hex("#e0bc3a") }, { 10, 9, 3, 2, hex("#c99e2a") }, { 3, 2, 1, 2, hex("#5a4426") }, { 7, 12, 3, 1, hex("#8a6a24") } },
		caixas = function()
			local L, B = lista()
			for k = 0, 2 do local x = -1.5 + k * 1.05; local c = if k == 1 then hex("#c99e2a") else hex("#e0bc3a"); B(x, 0, -1.4, 0.95, 1, 2.8, c); B(x, 0.7, 1.2, 0.9, 1.3, 0.9, c); B(x, 0.7, -2.1, 0.9, 1.3, 0.9, c) end
			B(-0.9, 2, -2, 1.8, 0.7, 0.6, hex("#5a4426"))
			return L
		end,
	},
	{
		id = "laranja", nome = "Laranja", desc = "Usar: chupa (fome +8, sede +16).",
		pilha = 6, usavel = true, fome = 8, sede = 16, loot = { min = 1, max = 2, peso = 0 }, escala = 0.1,
		icone = { { 4, 4, 8, 9, hex("#d9802a") }, { 3, 6, 10, 5, hex("#d9802a") }, { 5, 5, 2, 2, hex("#f0b060") }, { 7, 2, 1, 2, hex("#5a4426") }, { 8, 2, 3, 1, hex("#5d8a3a") } },
		caixas = function()
			local L, B = lista()
			B(-1.6, 0, -1.6, 3.2, 3.2, 3.2, hex("#d9802a")); B(-1.9, 0.6, -1.2, 3.8, 2, 2.4, hex("#d9802a")); B(-1.2, 0.6, -1.9, 2.4, 2, 3.8, hex("#d9802a"))
			B(-0.3, 3.2, -0.3, 0.6, 0.3, 0.6, hex("#5d8a3a"))
			return L
		end,
	},
	{
		id = "milho", nome = "Milho", desc = "Usar: come cru (fome +15).",
		pilha = 6, usavel = true, fome = 15, loot = { min = 1, max = 2, peso = 0 }, escala = 0.1,
		icone = { { 6, 1, 4, 10, hex("#e0b83a") }, { 7, 2, 1, 8, hex("#f0d470") }, { 4, 7, 3, 7, hex("#5d8a3a") }, { 9, 7, 3, 7, hex("#6f9a44") }, { 7, 13, 2, 2, hex("#4a6a2e") } },
		caixas = function()
			local L, B = lista()
			B(-0.9, 0.2, -2.6, 1.8, 1.6, 4.4, hex("#e0b83a")); B(-0.5, 0.4, -3.2, 1, 1.1, 0.6, hex("#f0d470"))
			B(-1.3, 0, 0, 0.6, 1.7, 3, hex("#5d8a3a")); B(0.7, 0, 0, 0.6, 1.7, 3, hex("#6f9a44")); B(-0.4, 0.4, 1.8, 0.8, 0.8, 1.5, hex("#4a6a2e"))
			return L
		end,
	},
	{
		id = "carne", nome = "Peça de carne", desc = "Usar: come (fome +45, sede -6). O frio segurou esta.",
		pilha = 3, usavel = true, fome = 45, sede = -6, loot = { min = 1, max = 1, peso = 0 }, escala = 0.1,
		icone = { { 2, 5, 11, 8, hex("#a8433a") }, { 3, 4, 9, 1, hex("#e8d8c4") }, { 2, 5, 1, 8, hex("#e8d8c4") }, { 5, 7, 5, 1, hex("#d08a7c") }, { 7, 10, 4, 1, hex("#d08a7c") }, { 11, 6, 3, 3, hex("#ece4d2") } },
		caixas = function()
			local L, B = lista()
			B(-3, 0, -2.2, 6, 1.8, 4.4, hex("#a8433a")); B(-3.2, 0.1, -2.4, 0.6, 1.7, 4.8, hex("#e8d8c4")); B(-2.8, 0.1, -2.6, 5.4, 1.7, 0.5, hex("#e8d8c4"))
			B(0.8, 1.7, -0.8, 1.2, 0.3, 1.2, hex("#ece4d2")); B(-1.8, 1.8, 0.4, 3, 0.06, 0.3, hex("#d08a7c"))
			return L
		end,
	},
	{
		id = "congelado", nome = "Lasanha congelada", desc = "Usar: come gelada mesmo (fome +40).",
		pilha = 3, usavel = true, fome = 40, loot = { min = 1, max = 1, peso = 0 }, escala = 0.1,
		icone = { { 1, 4, 14, 10, hex("#2f6f9a") }, { 1, 4, 14, 2, hex("#e8f0f2") }, { 3, 7, 7, 5, hex("#d88a3a") }, { 4, 8, 5, 1, hex("#f0dca0") }, { 4, 10, 5, 1, hex("#a83228") }, { 11, 8, 3, 3, hex("#cfe6f2") } },
		caixas = function()
			local L, B = lista()
			B(-3.6, 0, -2.4, 7.2, 1.6, 4.8, hex("#2f6f9a"), Enum.Material.Cardboard); B(-3.65, 0, 1.6, 7.3, 1.65, 0.85, hex("#e8f0f2"), Enum.Material.Cardboard)
			B(-2.6, 1.6, -1.6, 3.6, 0.08, 2.8, hex("#d88a3a")); B(-2.2, 1.68, -0.6, 2.8, 0.05, 0.6, hex("#f0dca0")); B(1.8, 1.6, -1.4, 1.2, 0.08, 1.2, hex("#cfe6f2"))
			return L
		end,
	},
	{
		id = "sorvete", nome = "Pote de sorvete", desc = "Usar: come (fome +18, sede +10).",
		pilha = 3, usavel = true, fome = 18, sede = 10, loot = { min = 1, max = 1, peso = 0 }, escala = 0.1,
		icone = { { 3, 6, 10, 8, hex("#e8dcc8") }, { 2, 4, 12, 2, hex("#b8405a") }, { 4, 8, 8, 4, hex("#d8879a") }, { 6, 9, 4, 2, hex("#f4ead8") } },
		caixas = function()
			local L, B = lista()
			B(-2.4, 0, -1.8, 4.8, 3, 3.6, hex("#e8dcc8"), Enum.Material.Plastic); B(-2.6, 3, -2, 5.2, 0.6, 4, hex("#b8405a"), Enum.Material.Plastic)
			B(-1.8, 0.7, 1.8, 3.6, 1.7, 0.08, hex("#d8879a")); B(-0.8, 1.1, 1.88, 1.6, 0.8, 0.06, hex("#f4ead8"))
			return L
		end,
	},
	{
		id = "refrigerante", nome = "Refrigerante", desc = "Usar: bebe (sede +30, fome +4).",
		pilha = 6, usavel = true, bebe = 30, energia = 4, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 5, 3, 6, 11, hex("#b3302a") }, { 5, 2, 6, 1, hex("#c9cbc4") }, { 5, 14, 6, 1, hex("#8a8c86") }, { 5, 7, 6, 2, hex("#ece6d6") }, { 6, 4, 1, 9, hex("#d9584e") } },
		caixas = function()
			local L, B = lista()
			B(-1.3, 0.2, -1.3, 2.6, 4, 2.6, hex("#b3302a"), Enum.Material.Metal); for _, y in { 0, 4.2 } do B(-1.1, y, -1.1, 2.2, 0.25, 2.2, hex("#c9cbc4"), Enum.Material.Metal) end
			B(-1.35, 1.7, -1.35, 2.7, 0.8, 2.7, hex("#ece6d6"))
			return L
		end,
	},
	{
		id = "leite", nome = "Caixa de leite", desc = "Usar: bebe (sede +25, fome +10).",
		pilha = 4, usavel = true, bebe = 25, energia = 10, loot = { min = 1, max = 2, peso = 0 }, escala = 0.1,
		icone = { { 4, 4, 8, 11, hex("#ece9e0") }, { 5, 2, 6, 2, hex("#d8d4c8") }, { 4, 8, 8, 4, hex("#3d7aa8") }, { 6, 9, 4, 2, hex("#ece9e0") }, { 7, 1, 2, 1, hex("#b3302a") } },
		caixas = function()
			local L, B = lista()
			B(-1.4, 0, -1.4, 2.8, 5, 2.8, hex("#ece9e0"), Enum.Material.Cardboard); B(-1.45, 1.4, -1.45, 2.9, 1.8, 2.9, hex("#3d7aa8")); B(-1.4, 5, -0.5, 2.8, 0.7, 1, hex("#d8d4c8"), Enum.Material.Cardboard); B(-0.4, 5, 0.6, 0.8, 0.5, 0.8, hex("#b3302a"), Enum.Material.Plastic)
			return L
		end,
	},
	{
		id = "alcool", nome = "Álcool", desc = "Frasco de limpeza. Material: com pano vira bandagem melhor; com lenha, fogueira.",
		pilha = 6, usavel = false, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 5, 5, 6, 10, hex("#8fc0dc") }, { 6, 3, 4, 2, hex("#8fc0dc") }, { 6, 1, 4, 2, hex("#b3302a") }, { 5, 8, 6, 4, hex("#ece6d6") }, { 7, 9, 2, 2, hex("#b3302a") } },
		caixas = function()
			local L, B = lista()
			B(-1.5, 0, -1.1, 3, 4.6, 2.2, hex("#8fc0dc"), Enum.Material.Glass); B(-0.8, 4.6, -0.7, 1.6, 1.1, 1.4, hex("#b3302a"), Enum.Material.Plastic); B(-1.55, 1.2, -1.15, 3.1, 2, 2.3, hex("#ece6d6")); B(-0.5, 1.7, 1.15, 1, 1, 0.06, hex("#b3302a"))
			return L
		end,
	},
	{
		id = "fita", nome = "Fita adesiva", desc = "Rolo de fita prateada. Material: gasta menos sucata no kit de reparo.",
		pilha = 6, usavel = false, loot = { min = 1, max = 2, peso = 0.8 }, escala = 0.1,
		icone = { { 4, 3, 8, 10, hex("#8f959a") }, { 3, 5, 10, 6, hex("#8f959a") }, { 6, 6, 4, 4, hex("#5e4a32") }, { 7, 7, 2, 2, hex("#1c1d1f") }, { 11, 11, 3, 2, hex("#b4babf") } },
		caixas = function()
			local L, B = lista()
			for _, x in { -2, 1.1 } do B(x, 0, -2, 0.9, 1.6, 4, hex("#8f959a"), Enum.Material.Metal) end; for _, z in { -2, 1.1 } do B(-1.1, 0, z, 2.2, 1.6, 0.9, hex("#a3a9ae"), Enum.Material.Metal) end; B(-1.1, 0, -1.1, 2.2, 0.4, 2.2, hex("#5e4a32"), Enum.Material.Cardboard)
			return L
		end,
	},
	{
		id = "reparo", nome = "Kit de reparo", desc = "Usar: remenda o colete e desamassa o capacete que você está usando.",
		pilha = 3, usavel = true, loot = { min = 1, max = 1, peso = 0 }, escala = 0.1, -- só sai do craft
		icone = {
			{ 2, 6, 12, 8, hex("#8a2a20") }, { 2, 6, 12, 2, hex("#a3473a") }, { 6, 4, 4, 2, hex("#3a3d41") },
			{ 4, 9, 3, 3, hex("#c9cbc4") }, { 9, 9, 3, 3, hex("#5d6b7a") }, { 7, 7, 2, 1, hex("#c9a23a") },
		},
		caixas = function()
			local L, B = lista()
			local M = Enum.Material.Metal
			B(-4, 0, -2.5, 8, 3, 5, hex("#8a2a20"), M); B(-4.05, 2.4, -2.55, 8.1, 0.6, 5.1, hex("#a3473a"), M) -- caixinha de metal
			B(-1.5, 3, -0.4, 3, 0.8, 0.8, hex("#3a3d41"), M) -- alça
			B(-0.4, 1.2, 2.52, 0.8, 0.6, 0.06, hex("#c9a23a"), M) -- fecho
			B(-3.5, 3, -2, 1.2, 0.4, 3.5, hex("#5d6b7a"), Enum.Material.Fabric) -- remendo de pano em cima
			return L
		end,
	},
	{
		id = "gasolina", nome = "Galão de gasolina", desc = "Usar perto da moto ou da viatura: 10 litros no tanque. O galão vazio volta para você.",
		pilha = 1, usavel = true, loot = { min = 1, max = 1, peso = 0.4 }, escala = 0.1,
		icone = { { 3, 5, 10, 10, hex("#a83228") }, { 3, 5, 10, 2, hex("#c2483a") }, { 5, 2, 6, 1, hex("#a83228") }, { 5, 3, 1, 2, hex("#a83228") }, { 10, 3, 1, 2, hex("#a83228") }, { 11, 2, 3, 3, hex("#d8a62a") }, { 6, 8, 4, 4, hex("#d8a62a") } },
		caixas = function() return GalaoModelo.montar(true) end,
	},
	{
		id = "galao", nome = "Galão vazio", desc = "Encha na bomba do posto, na Av. da Escola, ou no caminhão-tanque (tecla N).",
		pilha = 2, usavel = true, loot = { min = 1, max = 1, peso = 0.4 }, escala = 0.1,
		icone = { { 3, 5, 10, 10, hex("#7a4a42") }, { 3, 5, 10, 2, hex("#8f5a50") }, { 5, 2, 6, 1, hex("#7a4a42") }, { 5, 3, 1, 2, hex("#7a4a42") }, { 10, 3, 1, 2, hex("#7a4a42") }, { 11, 3, 2, 2, hex("#3a3d41") } },
		caixas = function() return GalaoModelo.montar(false) end,
	},
}

-- acessórios de arma como itens: modelo no chão = os blocos do acessório deitado, um pouco maior
local function acessorio(id: string, pilha: number, peso: number, icone: Icone): Item
	local a = Acessorios.DEFS[id]
	return {
		id = id, nome = a.nome, desc = a.desc .. " Instale na aba ARMAS do inventário.", pilha = pilha, usavel = false,
		encaixe = a.slot, loot = { min = 1, max = 1, peso = peso }, escala = 0.07, icone = icone,
		caixas = function()
			local L: { Caixa } = {}
			local cx = Acessorios.caixas(id, nil)
			local minY = math.huge
			for _, c in cx do minY = math.min(minY, c.o.Y) end
			for _, c in cx do table.insert(L, { o = c.o - Vector3.new(0, minY, 0), s = c.s, c = c.c, mat = c.mat }) end
			return L
		end,
	}
end
local preto, cinza = hex("#1e1f22"), hex("#3a3d42")
table.insert(DEFS, acessorio("mira_ponto", 1, 0.8, {
	{ 2, 11, 12, 2, preto }, { 3, 4, 10, 2, cinza }, { 3, 4, 2, 7, cinza }, { 11, 4, 2, 7, cinza }, { 3, 9, 10, 2, cinza },
	{ 5, 6, 6, 3, hex("#6fa8b8") }, { 7, 7, 2, 1, hex("#ff2a20") },
}))
table.insert(DEFS, acessorio("luneta", 1, 0.4, {
	{ 1, 5, 14, 4, hex("#2a2c2f") }, { 0, 4, 3, 6, hex("#2a2c2f") }, { 13, 3, 3, 8, hex("#2a2c2f") }, { 14, 4, 2, 6, hex("#5a8fb0") },
	{ 4, 9, 2, 3, preto }, { 10, 9, 2, 3, preto }, { 7, 3, 2, 2, cinza },
}))
table.insert(DEFS, acessorio("silenciador", 1, 0.8, {
	{ 1, 6, 14, 4, hex("#2b2d30") }, { 1, 5, 2, 6, hex("#141518") }, { 5, 6, 1, 4, hex("#202225") }, { 9, 6, 1, 4, hex("#202225") },
	{ 15, 7, 1, 2, hex("#050505") },
}))
table.insert(DEFS, acessorio("lanterna", 1, 1.2, {
	{ 2, 6, 9, 4, preto }, { 11, 5, 3, 6, cinza }, { 14, 6, 1, 4, hex("#fff2c8") }, { 4, 4, 2, 2, hex("#6f7378") },
}))
table.insert(DEFS, acessorio("empunhadura", 1, 0.9, {
	{ 4, 2, 8, 3, preto }, { 6, 5, 4, 10, hex("#2a2c2f") }, { 6, 7, 4, 1, hex("#141518") }, { 6, 10, 4, 1, hex("#141518") },
}))
table.insert(DEFS, acessorio("carregador_ext", 1, 0.9, {
	{ 5, 1, 6, 13, hex("#232427") }, { 4, 14, 8, 2, hex("#141518") }, { 10, 4, 1, 7, hex("#3a3d42") }, { 6, 0, 4, 1, hex("#c9a23a") },
}))

-- munição: caixinha de papelão com faixa da cor do calibre e cartuchos aparecendo; ícone com balas em pé
local function municao(id: string, nome: string, pilha: number, loot: { min: number, max: number, peso: number }, cor: string, ponta: string, alta: boolean): Item
	local caixa, corC, corP = hex("#8a7553"), hex(cor), hex(ponta)
	local hb = if alta then 6 else 4 -- altura da bala no ícone
	return {
		id = id, nome = nome, desc = "Munição: a recarga gasta daqui (R com a arma na mão).", pilha = pilha, usavel = false,
		calibre = true, loot = loot, escala = 0.1,
		icone = {
			{ 2, 8, 12, 7, caixa }, { 2, 10, 12, 2, corC },
			{ 3, 8 - hb, 2, hb, corC }, { 7, 8 - hb, 2, hb, corC }, { 11, 8 - hb, 2, hb, corC },
			{ 3, 8 - hb - 1, 2, 1, corP }, { 7, 8 - hb - 1, 2, 1, corP }, { 11, 8 - hb - 1, 2, 1, corP },
		},
		caixas = function()
			local L, B = lista()
			B(-2.5, 0, -1.6, 5, 2.4, 3.2, caixa, Enum.Material.Cardboard)
			B(-2.55, 0.9, -1.65, 5.1, 0.6, 3.3, corC, Enum.Material.Cardboard) -- faixa do calibre
			B(-2.5, 2.4, -1.6, 2.2, 0.15, 3.2, hex("#6e5c40"), Enum.Material.Cardboard) -- tampa meio aberta
			for i = 0, 2 do
				local x = 0.2 + i * 0.75
				B(x, 2.4, -0.5, 0.5, if alta then 1.6 else 1, 0.5, corC, Enum.Material.Metal) -- cartuchos
				B(x + 0.1, (if alta then 4 else 3.4), -0.4, 0.3, 0.4, 0.3, corP, Enum.Material.Metal) -- pontas
			end
			return L
		end,
	}
end
table.insert(DEFS, municao("m9", "Munição 9mm", 60, { min = 6, max = 15, peso = 3 }, "#c9a23a", "#8a5a32", false))
table.insert(DEFS, municao("m40", "Munição .40", 40, { min = 5, max = 10, peso = 1.6 }, "#b8862f", "#6f7378", false))
table.insert(DEFS, municao("m38", "Munição .38", 36, { min = 4, max = 10, peso = 1.6 }, "#d4b25a", "#9a9ea5", false))
table.insert(DEFS, municao("m762", "Munição 7,62", 90, { min = 8, max = 20, peso = 2 }, "#a8823e", "#5a4a36", true))
table.insert(DEFS, municao("m556", "Munição 5,56", 90, { min = 8, max = 20, peso = 2 }, "#c9a23a", "#3a3d41", true))
table.insert(DEFS, municao("m12", "Cartucho calibre 12", 24, { min = 3, max = 8, peso = 2 }, "#b02a20", "#c9a23a", true))

-- foguete da bazuca: a ogiva deitada; raro no chão, sai mais nos esconderijos épicos e na bancada
table.insert(DEFS, {
	id = "foguete", nome = "Foguete", desc = "Munição da bazuca (R com ela na mão).", pilha = 3, usavel = false,
	calibre = true, loot = { min = 1, max = 1, peso = 0.35 }, escala = 0.07,
	icone = {
		{ 0, 7, 6, 2, hex("#4a4c52") }, { 0, 4, 2, 8, hex("#858990") }, { 6, 5, 2, 6, hex("#38421f") }, { 8, 4, 4, 8, hex("#4d5a2c") },
		{ 9, 4, 1, 8, hex("#c9a23a") }, { 12, 5, 2, 6, hex("#4d5a2c") }, { 14, 6, 1, 4, hex("#38421f") }, { 15, 7, 1, 2, hex("#a1302a") },
	},
	caixas = function()
		local L: { Caixa } = {}
		for _, c in BazucaModelo.voando() do table.insert(L, { o = c.o - Vector3.new(0, -3.6, 19), s = c.s, c = c.c, mat = c.mat }) end
		return L
	end,
} :: Item)

-- míssil teleguiado: o tubo lacrado
table.insert(DEFS, {
	id = "missil", nome = "Míssil teleguiado", desc = "Tubo lacrado para o lançador teleguiado (R com ele na mão).", pilha = 2, usavel = false,
	calibre = true, loot = { min = 1, max = 1, peso = 0.15 }, escala = 0.07,
	icone = {
		{ 2, 5, 12, 6, hex("#24262a") }, { 0, 4, 3, 8, hex("#262320") }, { 13, 4, 3, 8, hex("#262320") }, { 1, 4, 1, 8, hex("#c2572a") },
		{ 14, 4, 1, 8, hex("#c2572a") }, { 5, 5, 2, 6, hex("#a8946a") }, { 9, 7, 3, 2, hex("#e8dfc8") },
	},
	caixas = function()
		local L: { Caixa } = {}
		for _, c in GuiadaModelo.montar().tubo do table.insert(L, { o = c.o + Vector3.new(0, 3.6, 0), s = c.s, c = c.c, mat = c.mat }) end
		return L
	end,
} :: Item)

-- roupas (Shared/RoupaModelo): achadas pelo mapa, USAR veste (a que estava no lugar volta para o inventário)
for _, r in RoupaModelo.LISTA do
	table.insert(DEFS, {
		id = r.id, nome = r.nome, desc = `Vestir ({RoupaModelo.NOME_LUGAR[r.lugar]}): {RoupaModelo.resumo(r)}.`,
		pilha = 1, usavel = true, roupa = r.lugar, loot = { min = 1, max = 1, peso = r.peso }, escala = 0.1,
		icone = RoupaModelo.icone(r.id) :: Icone,
		caixas = function() return RoupaModelo.noChao(r.id) end,
	})
end

Itens.LISTA = DEFS
Itens.POR_ID = {} :: { [string]: Item }
for _, d in DEFS do Itens.POR_ID[d.id] = d end

-- cantos do modelo de um item, em pixels
local medidas: { [string]: { a: Vector3, b: Vector3 } } = {}
function Itens.medida(id: string): (Vector3, Vector3)
	local ja = medidas[id]
	if ja then return ja.a, ja.b end
	local a, b = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, cx in Itens.POR_ID[id].caixas() do
		a, b = a:Min(cx.o), b:Max(cx.o + cx.s)
	end
	medidas[id] = { a = a, b = b }
	return a, b
end

-- sorteia um item para uma pilha no chão (pelo peso de cada um)
function Itens.sortear(rng: Random): (string, number)
	local total = 0
	for _, d in DEFS do total += d.loot.peso end
	local r = rng:NextNumber(0, total)
	for _, d in DEFS do
		r -= d.loot.peso
		if r <= 0 then return d.id, rng:NextInteger(d.loot.min, d.loot.max) end
	end
	return DEFS[1].id, 1
end

return Itens
