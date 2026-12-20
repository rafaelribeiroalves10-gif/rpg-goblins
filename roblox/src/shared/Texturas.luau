--!strict
-- Texturas "Poeira Pintada" (geradas por ferramentas/texturas.py; ver IDENTIDADE_VISUAL.md).
-- id: o rbxassetid de cada imagem depois de subida no Roblox (Asset Manager > Import). Vazio = ainda não subiu
-- (o jogo ignora). studs: quantos studs um ladrilho cobre (StudsPerTileU/V da Texture); 0 = adesivo (Decal).
-- quadros: para as animadas, quantos quadros lado a lado na folha.
-- ESTE ARQUIVO É GERADO: para mudar o uso/tamanho, mude USO em texturas.py; os ids preenchidos aqui são mantidos.
export type Textura = { arquivo: string, largura: number, altura: number, studs: number, quadros: number, uso: string, id: string }
local Texturas: { [string]: Textura } = {
	concreto_rachado = { arquivo = "concreto_rachado.png", largura = 32, altura = 32, studs = 8, quadros = 1, uso = "prédios: paredes de concreto, lajes, viadutos, pilares", id = "" },
	reboco = { arquivo = "reboco.png", largura = 32, altura = 32, studs = 8, quadros = 1, uso = "casas e predinhos: paredes rebocadas (tijolo aparecendo onde descascou)", id = "" },
	tijolo = { arquivo = "tijolo.png", largura = 32, altura = 32, studs = 8, quadros = 1, uso = "favela e muros: tijolo à vista", id = "" },
	telha_barro = { arquivo = "telha_barro.png", largura = 32, altura = 16, studs = 8, quadros = 1, uso = "telhados de telha das casas", id = "" },
	telha_amianto = { arquivo = "telha_amianto.png", largura = 32, altura = 16, studs = 8, quadros = 1, uso = "telhados de fibrocimento (favela, galpões)", id = "" },
	asfalto = { arquivo = "asfalto.png", largura = 32, altura = 32, studs = 8, quadros = 1, uso = "ruas, estrada, tabuleiro do elevado (em peças de até 64 studs)", id = "" },
	asfalto_faixa = { arquivo = "asfalto_faixa.png", largura = 32, altura = 32, studs = 8, quadros = 1, uso = "meio das ruas (a faixa amarela dupla)", id = "" },
	calcada = { arquivo = "calcada.png", largura = 16, altura = 16, studs = 4, quadros = 1, uso = "calçadas e meio-fio", id = "" },
	compensado = { arquivo = "compensado.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "tapumes, portas, barracos, caixotes", id = "" },
	chapa_zinco = { arquivo = "chapa_zinco.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "portas de enrolar, barracos, contêiner", id = "" },
	ferrugem_pura = { arquivo = "ferrugem_pura.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "carcaças queimadas, tambores, ferragens", id = "" },
	lataria_vinho = { arquivo = "lataria_vinho.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "carros vinho (CarroModelo)", id = "" },
	lataria_azul = { arquivo = "lataria_azul.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "carros azuis", id = "" },
	lataria_branca = { arquivo = "lataria_branca.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "carros brancos, táxi, kombi (metade de cima)", id = "" },
	lataria_verde = { arquivo = "lataria_verde.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "carros verdes, viatura do exército", id = "" },
	lataria_preta = { arquivo = "lataria_preta.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "polícia (metade de baixo), carros pretos", id = "" },
	lataria_amarela = { arquivo = "lataria_amarela.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "kombi amarela, ônibus", id = "" },
	vidro_sujo = { arquivo = "vidro_sujo.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "vidros de carro e janelas", id = "" },
	pneu = { arquivo = "pneu.png", largura = 16, altura = 16, studs = 2, quadros = 1, uso = "pneus da moto, carros e viatura", id = "" },
	tecido_tatico = { arquivo = "tecido_tatico.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "colete balístico, cinto com suspensório", id = "" },
	lona_mochila = { arquivo = "lona_mochila.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "mochila", id = "" },
	capacete_fosco = { arquivo = "capacete_fosco.png", largura = 32, altura = 32, studs = 4, quadros = 1, uso = "capacete", id = "" },
	fita_isolante = { arquivo = "fita_isolante.png", largura = 16, altura = 16, studs = 2, quadros = 1, uso = "empunhaduras das armas", id = "" },
	madeira_cabo = { arquivo = "madeira_cabo.png", largura = 16, altura = 16, studs = 2, quadros = 1, uso = "cabos de machado, coronhas de madeira", id = "" },
	ferrugem_borda = { arquivo = "ferrugem_borda.png", largura = 32, altura = 16, studs = 4, quadros = 1, uso = "borda de baixo da lataria (soleira, para-lama) — faixa", id = "" },
	trinca = { arquivo = "trinca.png", largura = 32, altura = 32, studs = 0, quadros = 1, uso = "adesivo: vidro quebrado pelos zumbis", id = "" },
	parafuso = { arquivo = "parafuso.png", largura = 8, altura = 16, studs = 0, quadros = 1, uso = "adesivo: parafuso enferrujado em chapas", id = "" },
	pichacao_zumbis = { arquivo = "pichacao_zumbis.png", largura = 60, altura = 16, studs = 0, quadros = 1, uso = "adesivo: pichação em muros", id = "" },
	pichacao_socorro = { arquivo = "pichacao_socorro.png", largura = 60, altura = 16, studs = 0, quadros = 1, uso = "adesivo: pichação em muros e telhados", id = "" },
	pichacao_fuga = { arquivo = "pichacao_fuga.png", largura = 36, altura = 16, studs = 0, quadros = 1, uso = "adesivo: pichação em muros", id = "" },
	lona_animada = { arquivo = "lona_animada.png", largura = 128, altura = 32, studs = 4, quadros = 4, uso = "animada: barracas e toldos balançando (4 quadros, 1 por 0,25 s)", id = "" },
}

return Texturas
