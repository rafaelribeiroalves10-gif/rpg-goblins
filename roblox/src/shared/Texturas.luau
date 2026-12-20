--!strict
-- Texturas "Poeira Pintada" (geradas por ferramentas/texturas.py; ver IDENTIDADE_VISUAL.md).
-- id: o rbxassetid de cada imagem depois de subida no Roblox (Asset Manager > Import). Vazio = ainda não subiu
-- (o jogo ignora). studs: quantos studs um ladrilho cobre (StudsPerTileU/V da Texture); 0 = adesivo (Decal).
-- quadros: para as animadas, quantos quadros lado a lado na folha.
-- ESTE ARQUIVO É GERADO: para mudar o uso/tamanho, mude USO em texturas.py; os ids preenchidos aqui são mantidos.
-- cor: a cor média da textura (o jogo deixa a textura mais transparente quanto mais a peça for de outra cor).
export type Textura = { arquivo: string, largura: number, altura: number, studs: number, quadros: number, cor: string, uso: string, id: string }
local Texturas: { [string]: Textura } = {
	concreto_rachado = { arquivo = "concreto_rachado.png", largura = 32, altura = 32, studs = 8, quadros = 1, cor = "#b79f7b", uso = "prédios: paredes de concreto, lajes, viadutos, pilares", id = "" },
	reboco = { arquivo = "reboco.png", largura = 32, altura = 32, studs = 8, quadros = 1, cor = "#c7b097", uso = "casas e predinhos: paredes rebocadas (tijolo aparecendo onde descascou)", id = "" },
	tijolo = { arquivo = "tijolo.png", largura = 32, altura = 32, studs = 8, quadros = 1, cor = "#9a5e48", uso = "favela e muros: tijolo à vista", id = "" },
	telha_barro = { arquivo = "telha_barro.png", largura = 32, altura = 16, studs = 8, quadros = 1, cor = "#8f4a2e", uso = "telhados de telha das casas", id = "" },
	telha_amianto = { arquivo = "telha_amianto.png", largura = 32, altura = 16, studs = 8, quadros = 1, cor = "#949187", uso = "telhados de fibrocimento (favela, galpões)", id = "" },
	asfalto = { arquivo = "asfalto.png", largura = 32, altura = 32, studs = 8, quadros = 1, cor = "#3c3936", uso = "ruas, estrada, tabuleiro do elevado (em peças de até 64 studs)", id = "" },
	asfalto_faixa = { arquivo = "asfalto_faixa.png", largura = 32, altura = 32, studs = 8, quadros = 1, cor = "#4a4136", uso = "meio das ruas (a faixa amarela dupla)", id = "" },
	calcada = { arquivo = "calcada.png", largura = 16, altura = 16, studs = 4, quadros = 1, cor = "#958f84", uso = "calçadas e meio-fio", id = "" },
	compensado = { arquivo = "compensado.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#6f543f", uso = "tapumes, portas, barracos, caixotes", id = "" },
	chapa_zinco = { arquivo = "chapa_zinco.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#7a7e84", uso = "portas de enrolar, barracos, contêiner", id = "" },
	ferrugem_pura = { arquivo = "ferrugem_pura.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#79462d", uso = "carcaças queimadas, tambores, ferragens", id = "" },
	lataria_vinho = { arquivo = "lataria_vinho.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#8d2f28", uso = "carros vinho (CarroModelo)", id = "" },
	lataria_azul = { arquivo = "lataria_azul.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#335d8c", uso = "carros azuis", id = "" },
	lataria_branca = { arquivo = "lataria_branca.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#cac4b7", uso = "carros brancos, táxi, kombi (metade de cima)", id = "" },
	lataria_verde = { arquivo = "lataria_verde.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#526c3d", uso = "carros verdes, viatura do exército", id = "" },
	lataria_preta = { arquivo = "lataria_preta.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#212327", uso = "polícia (metade de baixo), carros pretos", id = "" },
	lataria_amarela = { arquivo = "lataria_amarela.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#ba892e", uso = "kombi amarela, ônibus", id = "" },
	vidro_sujo = { arquivo = "vidro_sujo.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#535e5a", uso = "vidros de carro e janelas", id = "" },
	pneu = { arquivo = "pneu.png", largura = 16, altura = 16, studs = 2, quadros = 1, cor = "#232325", uso = "pneus da moto, carros e viatura", id = "" },
	tecido_tatico = { arquivo = "tecido_tatico.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#505b3c", uso = "colete balístico, cinto com suspensório", id = "" },
	lona_mochila = { arquivo = "lona_mochila.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#6c6243", uso = "mochila", id = "" },
	capacete_fosco = { arquivo = "capacete_fosco.png", largura = 32, altura = 32, studs = 4, quadros = 1, cor = "#515b3b", uso = "capacete", id = "" },
	fita_isolante = { arquivo = "fita_isolante.png", largura = 16, altura = 16, studs = 2, quadros = 1, cor = "#202023", uso = "empunhaduras das armas", id = "" },
	madeira_cabo = { arquivo = "madeira_cabo.png", largura = 16, altura = 16, studs = 2, quadros = 1, cor = "#99754e", uso = "cabos de machado, coronhas de madeira", id = "" },
	aco_oxidado = { arquivo = "aco_oxidado.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#2c2f35", uso = "armas: ferrolho, receptor, armação de metal (aço oxidado azulado)", id = "" },
	aco_escovado = { arquivo = "aco_escovado.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#90949b", uso = "armas: lâmina da faca e cabeça do machado", id = "" },
	polimero_gasto = { arquivo = "polimero_gasto.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#27282b", uso = "armas: armação de polímero (pistola, IA2)", id = "" },
	grip_pontilhado = { arquivo = "grip_pontilhado.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#27282c", uso = "armas: cabo de polímero da pistola", id = "" },
	tala_quadriculada = { arquivo = "tala_quadriculada.png", largura = 8, altura = 8, studs = 0.5, quadros = 1, cor = "#342015", uso = "armas: talas de madeira da pistola .40", id = "" },
	madeira_coronha = { arquivo = "madeira_coronha.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#754726", uso = "armas: coronha e guarda-mão de madeira (fuzil, escopeta, revólver)", id = "" },
	cano_fuligem = { arquivo = "cano_fuligem.png", largura = 16, altura = 8, studs = 1, quadros = 1, cor = "#242427", uso = "armas: ponta do cano com fuligem", id = "" },
	fita_prata = { arquivo = "fita_prata.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#898882", uso = "armas: fita adesiva prateada (escopeta, fuzil, machado)", id = "" },
	fita_oliva = { arquivo = "fita_oliva.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#495529", uso = "armas: fita verde-oliva (IA2)", id = "" },
	oliva_granada = { arquivo = "oliva_granada.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#525e2f", uso = "armas: corpo da granada, metralhadora da viatura", id = "" },
	borracha_soleira = { arquivo = "borracha_soleira.png", largura = 8, altura = 8, studs = 0.5, quadros = 1, cor = "#262320", uso = "armas: soleira de borracha da coronha", id = "" },
	couro_cabo = { arquivo = "couro_cabo.png", largura = 16, altura = 16, studs = 1, quadros = 1, cor = "#68482c", uso = "armas: cabo de couro da faca", id = "" },
	ferrugem_borda = { arquivo = "ferrugem_borda.png", largura = 32, altura = 16, studs = 4, quadros = 1, cor = "#8d3d21", uso = "borda de baixo da lataria (soleira, para-lama) — faixa", id = "" },
	trinca = { arquivo = "trinca.png", largura = 32, altura = 32, studs = 0, quadros = 1, cor = "#cdd6d2", uso = "adesivo: vidro quebrado pelos zumbis", id = "" },
	parafuso = { arquivo = "parafuso.png", largura = 8, altura = 16, studs = 0, quadros = 1, cor = "#8a504a", uso = "adesivo: parafuso enferrujado em chapas", id = "" },
	pichacao_zumbis = { arquivo = "pichacao_zumbis.png", largura = 60, altura = 16, studs = 0, quadros = 1, cor = "#9e872f", uso = "adesivo: pichação em muros", id = "" },
	pichacao_socorro = { arquivo = "pichacao_socorro.png", largura = 60, altura = 16, studs = 0, quadros = 1, cor = "#d0b0a0", uso = "adesivo: pichação em muros e telhados", id = "" },
	pichacao_fuga = { arquivo = "pichacao_fuga.png", largura = 36, altura = 16, studs = 0, quadros = 1, cor = "#415523", uso = "adesivo: pichação em muros", id = "" },
	ferrugem_arma = { arquivo = "ferrugem_arma.png", largura = 8, altura = 8, studs = 0, quadros = 1, cor = "#a63f21", uso = "adesivo: ferrugem nas armas (troca as caixas CorrodedMetal)", id = "" },
	lona_animada = { arquivo = "lona_animada.png", largura = 128, altura = 32, studs = 4, quadros = 4, cor = "#3f6d8b", uso = "animada: barracas e toldos balançando (4 quadros, 1 por 0,25 s)", id = "" },
}

return Texturas
