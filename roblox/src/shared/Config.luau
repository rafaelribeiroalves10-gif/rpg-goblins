--!strict
-- Números de ajuste do jogo (o cliente também lê; validação de verdade fica no servidor).
local Config = {
	-- versão de teste (beta): número na tela e painel de teste (tecla P). O painel só abre no Studio, para o dono do
	-- jogo e para os UserIds de TESTADORES. Para lançar de verdade: BETA = false.
	VERSAO = "0.95.0-beta",
	BETA = true,
	TESTADORES = {} :: { number }, -- ex.: { 12345678, 87654321 } (UserId dos amigos que vão testar)

	-- personagem
	RESPAWN_SEGUNDOS = 3,
	ENTRADA_SEGUNDOS = 180, -- na tela de entrada ainda não nasceu; depois disto nasce sozinho
	ENTRADA_PROTEGE = 6, -- segundos sem levar dano depois de apertar JOGAR (só na chegada)
	CABECA_STUDS = 1.6, -- cabeça em cubo (8 px de 0,2 stud)

	-- moto (1 px do modelo = MOTO_ESCALA studs)
	MOTO_ESCALA = 0.21,
	MOTO_VEL_MAX = 60, -- studs/s (~60 km/h)
	MOTO_ACEL = 24,
	MOTO_FREIO = 50,
	MOTO_RE_MAX = 8,
	MOTO_GIRO = 1.9, -- rad/s de curva no máximo
	MOTO_INCLINACAO = 0.38,
	MOTO_DESCANSO = 0.09, -- inclinação parada no descanso lateral
	-- gasolina (litros); consumo por stud andado e por segundo com o motor ligado parado
	MOTO_TANQUE = 12, MOTO_CONSUMO = 0.0004, MOTO_CONSUMO_PARADA = 0.002, -- tanque cheio: uns 8 min acelerando tudo
	MOTO_COMECA = 7, -- litros quando o jogador entra
	MOTO_SEM_GASOLINA = 7, -- studs/s: empurrada no pé, com o tanque seco
	VIATURA_TANQUE = 60, VIATURA_CONSUMO = 0.0024, VIATURA_CONSUMO_PARADA = 0.01, -- cheio: uns 8 min
	VIATURA_COMECA = { 15, 35 }, -- litros (sorteia) nas viaturas largadas pelo mapa
	BOMBA_VAZAO = 4, -- litros/s na bomba do posto
	BOMBA_ALCANCE = 9, -- da bomba até a lataria
	BOMBA_RESERVA = 150, -- litros em cada bomba
	BOMBA_VOLTA_DIA = 75, -- litros que voltam em cada bomba quando amanhece
	GALAO_LITROS = 10,
	GALAO_ENCHE = 3, -- segundos com a gasolina correndo (a animação toda leva uns 4 s a mais)
	GALAO_VOLTA = 300, GALAO_CHEIO = 0.4, -- segundos até nascer outro no posto (o dobro nos outros lugares); chance de já vir cheio
	-- bomba levando tiro: com BOMBA_FOGO de dano pega fogo e explode em BOMBA_PAVIO s; com BOMBA_VIDA explode na hora
	BOMBA_VIDA = 120, BOMBA_FOGO = 50, BOMBA_PAVIO = 5,
	BOMBA_RAIO = { 12, 26 }, BOMBA_DANO = { 140, 360 }, -- quase vazia .. com a reserva cheia
	BOMBA_EMPURRAO = 70,
	BOMBA_QUEIMA = 40, -- segundos de fogo no lugar; quem fica dentro leva BOMBA_QUEIMA_DANO por segundo
	BOMBA_QUEIMA_DANO = 9,
	BOMBA_CONSERTO = 480, -- segundos até ter bomba nova ali
	BOMBA_BARULHO = 260,
	MOTO_DEGRAU = 2.2, -- altura máxima de obstáculo que a moto sobe (lombada, meio-fio, poste caído, capô)
	-- viatura 4x4 do exército (sem toldo): 2 na cabine, 4 sentados na carroceria e espaço para ir em pé; fica parada
	-- pelo mapa, qualquer um pega
	VIATURA_VEL_MAX = 52, -- studs/s (~52 km/h)
	VIATURA_ACEL = 13,
	VIATURA_FREIO = 36,
	VIATURA_RE_MAX = 10,
	VIATURA_GIRO = 1.05, -- rad/s de curva no máximo
	VIATURA_DEGRAU = 3, -- altura máxima de obstáculo que a viatura sobe (entulho, sacos de areia, carro)
	VIATURA_ATROPELO = 1.4,
	-- clima e roupas: a temperatura segue o relógio (meio-dia ~32°C, madrugada ~4°C). Calor acima de CALOR_INICIO e
	-- frio abaixo de FRIO_INICIO viram "estresse" (1 nível a cada CLIMA_PASSO °C), que a roupa desconta (campos
	-- calor/frio de cada peça). Embaixo de um teto (prédio, farmácia) conta ABRIGO a menos.
	CALOR_INICIO = 25,
	FRIO_INICIO = 13,
	CLIMA_PASSO = 2.5,
	CLIMA_ABRIGO = 1.5,
	FRIO_BASE = 1, -- a roupa de baixo do personagem já segura um pouco do frio
	CALOR_DANO = 0.3, -- vida por segundo com calor acima de 3,5 (insolação)
	FRIO_DANO = 0.35, -- vida por segundo com frio acima de 3,5 (hipotermia)
	ROUPA_DEFESA_MAX = 0.35, -- no máximo isto das mordidas/cortes a roupa segura
	-- tempo (chuva, tempestade, neblina): ver Systems/Tempo
	TEMPO_PRIMEIRA_TROCA = 150, -- segundos de céu limpo no começo
	CHUVA_TEMPERATURA = 6, -- °C a menos com chuva forte (nublado: metade disso)
	MOLHAR = 9, -- % de molhado por segundo na chuva forte, sem abrigo e sem roupa impermeável
	SECAR = 2, -- % por segundo secando (mais rápido no calor e embaixo de teto)
	MOLHADO_FRIO = 1.5, -- níveis de frio a mais quando encharcado (100%)
	BEBER_CHUVA = 0.6, -- sede que volta por segundo parado na chuva forte (bebendo água da chuva)
	RAIO_INTERVALO = { 5, 14 }, -- segundos entre raios na tempestade
	RAIO_DISTANCIA = { 25, 140 }, -- de algum jogador
	RAIO_DANO = 45,
	SOM_CHUVA = "", -- "rbxassetid://..." de um som de chuva em loop (opcional)
	SOM_TROVAO = "",
	-- fogueira: kit no craft (lenha + pano), USAR monta na frente; E põe mais lenha (reacende a brasa)
	FOGUEIRA_LENHA = 120, -- segundos de fogo por lenha (o kit vem com 2 lenhas acesas)
	FOGUEIRA_MAX = 600, -- no máximo isto de combustível
	FOGUEIRA_RAIO = 14, -- até onde esquenta (quanto mais perto, mais)
	FOGUEIRA_CALOR = 3.5, -- níveis de frio que tira bem do lado do fogo
	FOGUEIRA_SECA = 6, -- % de molhado que seca por segundo bem do lado
	FOGUEIRA_QUEIMA = 8, -- dano por segundo pisando no fogo (zumbi também)
	FOGUEIRA_BRASA = 120, -- segundos que a brasa fica depois de apagar (dá para reacender com lenha)
	FOGUEIRA_POR_JOGADOR = 2,
	FOGUEIRA_ACAMPAMENTO = Vector3.new(2, 0, -12), -- uma que nunca apaga, ao lado do nascimento
	-- metralhadora 7,62 de reparo (item que se instala no anel em cima da carroceria da viatura)
	METRALHADORA_CAPACIDADE = 100, -- tiros na fita
	METRALHADORA_CADENCIA = 0.09, -- ~660 tiros/min
	METRALHADORA_DANO = 26,
	METRALHADORA_ESPALHAMENTO = 0.018,
	METRALHADORA_ALCANCE = 320,
	METRALHADORA_RECARGA = 3.2, -- segundos trocando a fita (gasta munição 7,62 do inventário de quem atira)
	METRALHADORA_GIRO = 2.4, -- rad/s que o atirador consegue girar o anel
	METRALHADORA_BARULHO = 200,
	METRALHADORA_POS = Vector3.new(-30, 0, -86), -- uma no chão perto da viatura da rua dos prédios
	METRALHADORA_VOLTA = 300, -- segundos para aparecer outra quando pegam -- atropela com mais força que a moto (é bem mais pesada)
	-- caminhão da metalúrgica (mesmo jeito de dirigir, mais pesado) e o baú dele
	CAMINHAO_VEL_MAX = 44, CAMINHAO_ACEL = 9, CAMINHAO_FREIO = 30, CAMINHAO_RE_MAX = 9, CAMINHAO_GIRO = 0.8,
	CAMINHAO_ATROPELO = 1.8, CAMINHAO_CAMERA = 28, -- distância mínima da câmera, para ver por cima do baú
	CAMINHAO_TANQUE = 90, CAMINHAO_CONSUMO = 0.0034, CAMINHAO_CONSUMO_PARADA = 0.014, -- cheio: uns 9 min
	CAMINHAO_COMECA = { 30, 45 },
	-- caminhão-tanque do posto: dirige igual ao caminhão; a carga é à parte do tanque do motor
	TANQUE_CABE = 400, TANQUE_COMECA = 200, TANQUE_VAZAO = 6, TANQUE_ALCANCE = 12, -- litros, litros, litros/s, studs
	TANQUE_ENCHE = 3, -- a bomba do posto enche a carga tantas vezes mais rápido que um tanque comum
	TANQUE_VIDA = 320, TANQUE_FOGO = 130, TANQUE_PAVIO = 8, -- pega fogo com TANQUE_FOGO de dano, explode PAVIO s depois
	TANQUE_RAIO = { 16, 42 }, TANQUE_DANO = { 200, 700 }, TANQUE_EMPURRAO = 110, -- vazio .. com a carga cheia
	TANQUE_QUEIMA = 60, TANQUE_VOLTA = 600, TANQUE_BARULHO = 380, -- segundos de fogo; segundos até nascer outro
	BAU_ESPACOS = 40, BAU_TEMPO = 1.4, -- segundos abrindo as portas e descendo a rampa
	BAU_CARGA = { -- o que já vem dentro
		{ id = "sucata", qtd = 24 }, { id = "pano", qtd = 8 }, { id = "lenha", qtd = 8 }, { id = "reparo", qtd = 2 }, { id = "gasolina", qtd = 2 },
		{ id = "agua", qtd = 4 }, { id = "comida", qtd = 3 }, { id = "bandagem", qtd = 4 }, { id = "m12", qtd = 10 },
	},
	VIATURAS_NO_MAPA = {
		{ pos = Vector3.new(30, 0, -30), giro = 0.5 }, -- perto do nascimento (na rua x = 35)
		{ pos = Vector3.new(-34, 0, -96), giro = 1.57 }, -- na rua dos prédios
		{ pos = Vector3.new(133, 0, 90), giro = 2.4 },
	},
	STUD_KMH = 1.008, -- 1 stud ≈ 0,28 m

	-- rede
	INTERVALO_APARENCIA = 0.3,
	INTERVALO_TRAZER_MOTO = 3,

	-- tamanho de cada arma: quantos studs vale 1 px do modelo em (largura, altura, comprimento). As mãos dos bonecos são blocos de
	-- 1 stud, então as armas são gordinhas para a largura e a altura. Quem mudar aqui confere as mãos em Shared/PosesArma.
	-- X = Y onde a peça gira no eixo do cano (tambor, canos da giratória, foguete, ferrolho da sniper).
	ARMA_TAMANHO = {
		pistola = Vector3.new(0.128, 0.077, 0.077), pistola40 = Vector3.new(0.128, 0.077, 0.077), sucata = Vector3.new(0.128, 0.077, 0.077),
		revolver = Vector3.new(0.085, 0.085, 0.078),
		escopeta = Vector3.new(0.18, 0.175, 0.1), dupla = Vector3.new(0.176, 0.172, 0.1), sniper = Vector3.new(0.17, 0.17, 0.094),
		fuzil = Vector3.new(0.185, 0.12, 0.1), ia2 = Vector3.new(0.185, 0.12, 0.1),
		giratoria = Vector3.new(0.1, 0.1, 0.1), bazuca = Vector3.new(0.112, 0.112, 0.092), teleguiada = Vector3.new(0.1, 0.1, 0.1),
		faca = Vector3.new(0.132, 0.074, 0.072), machado = Vector3.new(0.168, 0.104, 0.086), chave = Vector3.new(0.11, 0.085, 0.08),
		granada = Vector3.new(0.065, 0.065, 0.065),
	},
	-- escopeta
	ESCOPETA_CAPACIDADE = 6, -- cartuchos no tubo
	ESCOPETA_CADENCIA = 0.9, -- segundos entre tiros (tempo da bomba)
	ESCOPETA_CHUMBOS = 8,
	ESCOPETA_ESPALHAMENTO = 0.07, -- rad
	ESCOPETA_ALCANCE = 140, -- studs
	ESCOPETA_DANO = 12, -- por chumbo, cai até 40% no alcance máximo
	ESCOPETA_RECARGA = 0.45, -- segundos por cartucho
	-- escopeta de cano duplo: 2 tiros quase juntos, muito forte de perto; abre no meio para recarregar
	DUPLA_CAPACIDADE = 2,
	DUPLA_CADENCIA = 0.25, -- entre um cano e o outro
	DUPLA_CHUMBOS = 10,
	DUPLA_ESPALHAMENTO = 0.09,
	DUPLA_ALCANCE = 110,
	DUPLA_DANO = 13, -- por chumbo
	DUPLA_RECARGA = 2.4, -- os dois cartuchos de uma vez
	-- sniper de ferrolho: um tiro forte e muito longe; sem mirar espalha bastante
	SNIPER_CAPACIDADE = 5,
	SNIPER_CADENCIA = 1.35, -- tempo de puxar o ferrolho
	SNIPER_ESPALHAMENTO = 0.05, -- do quadril
	SNIPER_ESPALHAMENTO_MIRA = 0.0012, -- pela luneta
	SNIPER_ALCANCE = 500,
	SNIPER_DANO = 120,
	SNIPER_RECARGA = 2.9,
	SNIPER_MIRA_TEMPO = 0.3, -- s para a arma subir ao rosto e a luneta abrir
	SNIPER_MIRA_VEL = 0.4, -- fração da velocidade de andar mirando (e não corre)
	SNIPER_ZOOM = 13, -- campo de visão na luneta (normal: 70)
	SNIPER_SENSIBILIDADE = 0.25, -- do mouse na luneta
	SNIPER_BALANCO = 0.0035, -- rad da respiração (deitado: 1/4)
	-- bazuca: um foguete por vez, que voa e explode onde bater; quem está colado atrás do tubo leva o sopro
	BAZUCA_CADENCIA = 1,
	BAZUCA_RECARGA = 3.4,
	BAZUCA_VEL = 150, -- studs/s depois de embalar (sai a 40% disto)
	BAZUCA_VIDA = 3.5, -- s no ar até explodir sozinho (~500 studs)
	BAZUCA_RAIO = 22,
	BAZUCA_DANO = 320, -- no centro (granada: 160)
	BAZUCA_EMPURRAO = 110,
	BAZUCA_ESPALHAMENTO = 0.02, -- sem mirar
	BAZUCA_ESPALHAMENTO_MIRA = 0.003,
	BAZUCA_SOPRO = 9, -- studs para trás
	BAZUCA_SOPRO_DANO = 45,
	-- lançador teleguiado: mirando, trava num zumbi; o míssil sobe, persegue e cai em cima dele
	GUIADA_CADENCIA = 1,
	GUIADA_RECARGA = 4, -- troca o tubo inteiro
	GUIADA_TRAVA = 1.4, -- s com o alvo no quadro até travar
	GUIADA_MIN = 22, -- studs: mais perto que isto não trava (a explosão pegaria você)
	GUIADA_ALCANCE = 450,
	GUIADA_VEL = 105, -- studs/s com o motor aceso
	GUIADA_MOTOR = 0.3, -- s entre pular do tubo e o motor acender
	GUIADA_VIRA = 3, -- rad/s subindo (mergulhando: o dobro)
	GUIADA_VIDA = 7,
	GUIADA_RAIO = 24,
	GUIADA_DANO = 420,
	GUIADA_EMPURRAO = 120,
	-- zoom (campo de visão) das armas com mira própria, sem acessório
	MIRA_PROPRIA = { bazuca = 45, teleguiada = 30 },
	-- armas pesadas: fração da velocidade de andar com ela na mão (e não corre)
	ARMA_PESADA = { giratoria = 0.6, bazuca = 0.75, teleguiada = 0.7 },
	-- pistola
	PISTOLA_CAPACIDADE = 15,
	PISTOLA_CADENCIA = 0.18, -- semiautomática: um tiro por clique
	PISTOLA_ESPALHAMENTO = 0.012,
	PISTOLA_ALCANCE = 160,
	PISTOLA_DANO = 24,
	PISTOLA_RECARGA = 1.8, -- troca de carregador (tempo da animação inteira)
	-- pistola .40 estilo 1911 (cão aparente; recarga solta o ferrolho pelo retém)
	P40_CAPACIDADE = 10,
	P40_CADENCIA = 0.22,
	P40_ESPALHAMENTO = 0.01,
	P40_ALCANCE = 170,
	P40_DANO = 32,
	P40_RECARGA = 1.7,
	-- pistola caseira de sucata (PistolaSucataModelo): mais fraca e imprecisa que as de fábrica, 9 mm
	SUCATA_CAPACIDADE = 8,
	SUCATA_CADENCIA = 0.3,
	SUCATA_ESPALHAMENTO = 0.03,
	SUCATA_ALCANCE = 120,
	SUCATA_DANO = 22,
	SUCATA_RECARGA = 2.1,
	-- revólver
	REVOLVER_CAPACIDADE = 6,
	REVOLVER_CADENCIA = 0.45, -- ação dupla: cão engatilha e o tambor gira a cada tiro
	REVOLVER_ESPALHAMENTO = 0.008,
	REVOLVER_ALCANCE = 180,
	REVOLVER_DANO = 55,
	REVOLVER_RECARGA = 2.6, -- abre o tambor, ejeta, carregador rápido, fecha
	-- fuzil (automático: segure o clique)
	FUZIL_CAPACIDADE = 30,
	FUZIL_CADENCIA = 0.1, -- 600 tiros por minuto
	FUZIL_ESPALHAMENTO = 0.02,
	FUZIL_ALCANCE = 220,
	FUZIL_DANO = 28,
	FUZIL_RECARGA = 2.2,
	-- fuzil 5,56 estilo IA2 (mesmo tamanho e mesmo tempo de recarga do AK: usa a mesma animação)
	IA2_CAPACIDADE = 30,
	IA2_CADENCIA = 0.08, -- 750 tiros por minuto
	IA2_ESPALHAMENTO = 0.016,
	IA2_ALCANCE = 240,
	IA2_DANO = 23,
	-- metralhadora giratória de mão (arma rara: só nos ninhos épicos). Os canos precisam EMBALAR antes do 1º tiro;
	-- atira muito rápido mas espalha muito; pesada: anda mais devagar e não corre com ela na mão
	GIRATORIA_CAPACIDADE = 150, -- uma caixa de fita
	GIRATORIA_CADENCIA = 0.06, -- 1000 tiros por minuto
	GIRATORIA_ESPALHAMENTO = 0.055, -- quase 3x o fuzil
	GIRATORIA_ALCANCE = 200,
	GIRATORIA_DANO = 16,
	GIRATORIA_RECARGA = 4.5, -- troca a caixa de munição inteira
	GIRATORIA_GIRO = 0.7, -- segundos segurando o gatilho até os canos embalarem e começar a atirar
	GIRATORIA_PARA = 1.2, -- segundos para os canos pararem de girar depois de soltar
	-- faca (combo de 3: corte, corte de volta, estocada)
	FACA_INTERVALO = 0.42, -- segundos entre golpes
	FACA_COMBO_JANELA = 0.9, -- tempo para emendar o próximo golpe do combo
	FACA_DANO = { 30, 30, 50 },
	FACA_ALCANCE = 5.5,
	-- machado de bombeiro (duas mãos; combo de 2: de cima para baixo e lateral)
	MACHADO_INTERVALO = 0.85,
	MACHADO_COMBO_JANELA = 1.4,
	MACHADO_DANO = { 75, 60 },
	MACHADO_ALCANCE = 7,
	GRANADA_CAPACIDADE = 3, -- granadas no bolso
	GRANADA_REPOR = 0, -- segundos para ganhar mais uma (0 = desligado: granada só achando ou fazendo)
	GRANADA_INTERVALO = 1.1, -- entre arremessos
	GRANADA_SOLTA = 0.5, -- segundos da animação até sair da mão
	GRANADA_ALCANCE = 70, -- studs na horizontal
	GRANADA_PAVIO = 3, -- segundos do arremesso até explodir
	GRANADA_RAIO = 16,
	GRANADA_DANO = 160, -- no centro (cai até 0 na borda; parede no meio protege)
	GRANADA_EMPURRAO = 70,
	SOM_EXPLOSAO = "",
	COLETE_DURABILIDADE = 100, -- quanto dano o colete aguenta antes de quebrar
	COLETE_ESPERA = 40, -- segundos para pegar outro colete na caixa
	COLETE_CAIXA = Vector3.new(14, 0, -6), -- caixa de suprimentos perto do nascimento
	-- parte do dano que o colete segura, por tipo (bala só no tronco; cabeça, braços e pernas passam direto)
	COLETE_ABSORVE = { bala = 0.8, explosao = 0.5, corte = 0.6, mordida = 0.6 },
	COLETE_DESGASTE = { bala = 1, explosao = 1.5, corte = 0.8, mordida = 0.6 }, -- durabilidade gasta por ponto segurado
	CAPACETE_DURABILIDADE = 60,
	CAPACETE_ESPERA = 40,
	-- bala só na cabeça; na explosão o capacete segura um pouco do que o colete deixou passar
	CAPACETE_ABSORVE = { bala = 0.7, explosao = 0.25 },
	CAPACETE_DESGASTE = { bala = 1, explosao = 1.5 },
	TIRO_CABECA = 1.5, -- bala na cabeça faz isto vezes o dano (vale para zumbi também)
	-- inventário: espaços (cada um guarda uma pilha de um item); a mochila só aumenta o espaço
	INVENTARIO_ESPACOS = 6,
	ARMAS_COSTAS = 2, -- armas grandes que dá para levar nas costas (contando a que saiu de lá para a mão)
	MOCHILA_ESPACOS = 8, -- espaços a mais com a mochila nas costas
	INVENTARIO_INICIAL = { { id = "bandagem", qtd = 1 }, { id = "comida", qtd = 1 } }, -- o que todo mundo tem ao nascer
	CINTO_ESPACOS = 2, -- bolsos do cinto com suspensório
	CINTO_ESPERA = 40, -- segundos para pegar outro cinto na caixa
	MOCHILAS_NO_MAPA = 5, -- mochilas jogadas pelo mapa (uma perto do nascimento)
	MOCHILA_VOLTA = 120, -- segundos para aparecer outra onde pegaram
	LOOT_NO_MAPA = 45, -- pilhas de itens espalhadas
	LOOT_RAIO = 260,
	LOOT_VOLTA = 90, -- segundos para nascer outra pilha quando uma acaba
	LOOT_ZUMBI = 0.35, -- chance de zumbi morto deixar alguma coisa
	ITEM_LARGADO_SOME = 180, -- segundos até sumir o que alguém largou no chão
	-- vida e cura: a vida só volta sozinha até VIDA_REGEN_ATE (alimentado, hidratado, sem sangrar e sem levar dano
	-- há VIDA_REGEN_ESPERA s). O resto só com bandagem, analgésico ou kit de primeiros socorros.
	VIDA_REGEN = 0.25, -- vida por segundo
	VIDA_REGEN_ATE = 60,
	VIDA_REGEN_ESPERA = 12,
	VIDA_REGEN_FOME = 40, -- fome e sede acima disto para a vida voltar sozinha
	VIDA_MANCANDO = 25, -- abaixo disto anda mancando e não corre
	ANDAR_FERIDO = 11,
	-- sangramento: um golpe que passa do colete pode abrir uma ferida (leve, ou forte se o dano foi grande)
	SANGRAMENTO_CHANCE = { bala = 0.5, corte = 0.6, mordida = 0.4, explosao = 0.7 },
	SANGRAMENTO_MINIMO = 6, -- dano mínimo (depois do colete) que abre ferida
	SANGRAMENTO_FORTE = 22, -- dano de uma vez que abre ferida forte
	SANGRAMENTO_DANO = { 0.5, 1.4 }, -- vida por segundo (leve, forte)
	SANGRAMENTO_FECHA = 45, -- ferida leve fecha sozinha depois disto (a forte não fecha)
	-- itens de cura (a vida sobe aos poucos durante o tempo de uso; anda devagar enquanto se trata)
	BANDAGEM_CURA = 25, -- e estanca ferida leve (a forte vira leve)
	BANDAGEM_TEMPO = 3,
	REMEDIO_CURA = 30, -- analgésico: engole rápido e a vida sobe devagar por REMEDIO_DURACAO s
	REMEDIO_TEMPO = 1.4,
	REMEDIO_DURACAO = 30,
	KIT_CURA = 70, -- kit de primeiros socorros: estanca qualquer ferida
	KIT_TEMPO = 6,
	CURA_PEGA = 0.55, -- s levando a mão até o colete/cinto/mochila para pegar o item antes de começar a se tratar
	-- infecção do zumbi: mordida que passa do colete pode infectar. Sobe de 0 a 100 em INFECCAO_DURACAO s:
	--   0-30 incubação | 30-60 febre (sede 1,5x, vida não volta, tontura) | 60-90 grave (tosse, fôlego pela metade,
	--   veias, visão turva) | 90-100 terminal (perde vida). Em 100 morre; quem morre infectado levanta como zumbi.
	INFECCAO_CHANCE = 0.3, -- por mordida
	INFECCAO_MINIMO = 4, -- dano mínimo da mordida (depois do colete) para poder infectar
	INFECCAO_DURACAO = 600,
	INFECCAO_MORDIDA = 12, -- já infectado: cada mordida nova piora isto
	INFECCAO_LIMPAR = 15, -- kit de primeiros socorros usado antes disto limpa a ferida e cura
	INFECCAO_TOSSE = { 10, 16 }, -- segundos entre tosses (grave)
	INFECCAO_TOSSE_DANO = 2,
	INFECCAO_TERMINAL_DANO = 0.6, -- vida por segundo no estágio terminal
	INFECCAO_VIRAR = 2.5, -- segundos até o corpo levantar como zumbi (antes do renascer, que é em 3 s)
	ANTIBIOTICO_SEGURA = 180, -- antibiótico: a infecção para de subir por isto e baixa ANTIBIOTICO_BAIXA
	ANTIBIOTICO_BAIXA = 10,
	ANTIBIOTICO_TEMPO = 1.4,
	SORO_TEMPO = 2.5, -- soro antiviral: injeta no braço e cura a infecção
	SORO_BRUTAMONTES = 0.35, -- chance do brutamontes morto deixar um soro
	BANCADA_POS = Vector3.new(-15, 0, -8), -- bancada de trabalho perto do nascimento
	BANCADA_DISTANCIA = 12, -- até onde conta como "na bancada"
	REPARO_COLETE = 50, -- durabilidade que o kit de reparo devolve
	REPARO_CAPACETE = 30,
	-- saque: a mão vai até o coldre/costas (SAQUE_PEGA s) e traz a arma até a posição (SAQUE_TEMPO s no total)
	SAQUE_TEMPO = 0.55,
	SAQUE_PEGA = 0.22,
	-- fome: cai de 100 a 0 em FOME_DURACAO segundos (correndo, 1,5x); zerada tira vida
	FOME_DURACAO = 900,
	FOME_DANO = 0.5, -- vida por segundo faminto
	COMER_TEMPO = 2.2, -- comida sem tempo próprio em COMER_TEMPOS
	COMER_TEMPOS = { comida = 5, barra = 2.6, maca = 3, bolacha = 2, pao = 2.4, macarrao = 2.4, salgadinho = 2, chocolate = 2, banana = 2.6, laranja = 3, milho = 3, carne = 3.4, sardinha = 3, congelado = 3.2, sorvete = 2.8 }, -- lata: abre, 3 mordidas e bebe o caldo
	-- rolamento (tecla C): esquiva de 0,85 s; anda ROLAR_DIST no começo; invencível a mordida em ROLAR_INVENCIVEL
	ROLAR_TEMPO = 0.85,
	ROLAR_MOVE = 0.62, -- segundos se deslocando (o resto é levantar)
	ROLAR_DIST = 11,
	ROLAR_INVENCIVEL = { 0.06, 0.4 },
	ROLAR_RECARGA = 0.35, -- depois de terminar
	ROLAR_FOLEGO = 22, -- fôlego gasto (sem fôlego ou cansado, não rola)
	ROLAR_MIRA = 0.6, -- a partir daqui já atira
	-- deitado (tecla Z): rasteja devagar, câmera baixa, zumbi só percebe de mais perto; recarrega rolando de lado
	DEITADO_VEL = 3.5,
	DEITADO_CAMERA = 2.1, -- quanto a câmera desce
	DEITADO_FARO = 0.55, -- zumbi (não irritado) só te sente a esta fração da distância normal
	-- sede: cai de 100 a 0 em SEDE_DURACAO segundos (correndo, o dobro); zerada tira vida
	SEDE_DURACAO = 600,
	SEDE_DANO = 1, -- vida por segundo desidratado
	AGUA_GARRAFA = 45, -- sede que uma garrafa mata
	BEBER_TEMPO = 1.6,
	POCO_POS = Vector3.new(6, 0, 16), -- poço perto do nascimento (bebe à vontade)
	-- fôlego/cansaço: Shift corre gastando fôlego; acabou, fica cansado (anda devagar, ofegando) até recuperar
	ANDAR_VEL = 16,
	CORRER_VEL = 24,
	ANDAR_CANSADO = 11,
	FOLEGO_GASTO = 16, -- por segundo correndo
	FOLEGO_RECUPERA = 12, -- por segundo parado/andando (metade com sede)
	FOLEGO_PULO = 8,
	FOLEGO_VOLTA = 35, -- cansado até recuperar isto
	-- armas pelo mapa (só a faca é item inicial)
	ARMAS_NO_MAPA = { pistola = 3, pistola40 = 2, sucata = 3, revolver = 2, fuzil = 2, ia2 = 2, escopeta = 2, dupla = 2, sniper = 1, machado = 2, granada = 4 },
	ARMAS_PERTO = { "pistola", "fuzil", "machado" }, -- uma de cada perto do nascimento
	QUARTEL_ARMA_VOLTA = 420, -- quartel: segundos até nascer outra arma no mesmo lugar
	QUARTEL_PESADA_VOLTA = 900, -- a da jaula do arsenal (sniper, bazuca, giratória ou teleguiada)
	PRODUTO_VOLTA = 480, -- supermercado: segundos para um lugar vazio da prateleira encher de novo
	QUARTEL_LOOT_VOLTA = 240, -- munição, curas e suprimentos
	-- portas e móveis que abrem (sistemas Portas e Vasculhar)
	PORTA_TEMPO = 0.45, -- segundos para abrir ou fechar
	PORTA_BATIDAS = 5, -- quantas batidas de zumbi arrombam uma porta fechada (uma a cada 0,7 s)
	PORTA_TRANCADA = 14, -- batidas para arrombar uma porta trancada por dentro
	-- o que funciona dentro das casas (sistema Casas)
	DESCANSO_CAMA = 2, -- vida por segundo deitado
	DESCANSO_SOFA = 0.7, -- vida por segundo sentado no sofá
	PIA_GOLES = 4, PIA_SEDE = 35, PIA_VOLTA = 90, -- goles por casa, sede que cada um mata, segundos para voltar um
	COZIDO_VALE = 1.5, -- comida esquentada no fogão mata mais fome
	HORTA_VOLTA = 300,
	MOVEL_TEMPO = 0.35,
	MOVEL_FECHA = 40, -- móvel aberto fecha sozinho depois disso, se não tiver ninguém perto
	MOVEL_VOLTA = 300, -- segundos até um móvel esvaziado ter coisa de novo
	ARMA_VOLTA = 150, -- segundos para nascer outra onde pegaram
	-- munição: calibre de cada arma (itens do inventário); a recarga gasta do inventário
	MUNICAO = { pistola = "m9", sucata = "m9", pistola40 = "m40", revolver = "m38", fuzil = "m762", ia2 = "m556", escopeta = "m12", dupla = "m12", sniper = "m762", bazuca = "foguete", teleguiada = "missil", giratoria = "m762" },
	NOME_CALIBRE = { m9 = "9mm", m40 = ".40", m38 = ".38", m762 = "7,62", m556 = "5,56", m12 = "calibre 12", foguete = "foguete", missil = "míssil" },
	ARMA_ACHADA_CARGA = { 0.3, 1 }, -- arma achada no mapa vem com o carregador entre 30% e 100%
	SOM_TIRO = "", -- coloque um "rbxassetid://..." do seu inventário para ter som
	SOM_BOMBA = "",
	ALVO_VIDA = 100,
	ALVO_VOLTA = 6, -- segundos para o boneco de treino voltar

	-- zumbis
	ZUMBIS_NOITE = 8, -- os que vagam, durante a onda
	ZUMBIS_MAX = 18, -- quantos ao mesmo tempo no mapa
	ZUMBIS_DISTANCIA_NASCER = { 60, 200 }, -- studs de algum jogador
	ZUMBIS_FARO = 80, -- distância em que vê o jogador (na frente dele e sem parede no meio)
	ZUMBI_VISAO_ANGULO = 140, -- graus do campo de visão
	ZUMBI_SENTE = 9, -- mais perto que isso percebe até de costas
	ZUMBI_OUVE_CORRER = 34, -- studs: passos correndo
	ZUMBI_OUVE_ANDAR = 13, -- andando (deitado não faz barulho)
	ZUMBI_OUVE_MOTOR = 75, -- veículo andando
	ZUMBI_MEMORIA = 25, -- segundos procurando depois de perder de vista
	ZUMBI_PROCURA = 3, -- quantos cantos olha em volta do último lugar
	ZUMBI_GRITO_RAIO = 45, -- quem acha alguém grita: os acordados a essa distância vêm
	ZUMBI_CERCO_RAIO = 28, -- a essa distância começam a cercar
	ZUMBI_DIVIDE = 9, -- cada zumbi já em cima de um jogador vale como estes studs a mais na escolha
	-- reação aos tiros (frações da vida máxima, dano somado em meio segundo)
	ZUMBI_CAMBALEIA = 0.2,
	ZUMBI_CAI = 0.5, -- escopeta de perto
	ZUMBI_CAI_PERNA = 0.35, -- chance de cair com tiro na perna
	ZUMBI_CAIDO = 1.9, -- segundos no chão
	-- golpes especiais: distâncias { de, até }, recarga { de, até }
	BOTE_DIST = { 7, 16 }, BOTE_RECARGA = { 5, 8 }, BOTE_VEL = 34, BOTE_DANO = 1.4, -- corredor
	INVESTIDA_DIST = { 10, 28 }, INVESTIDA_RECARGA = { 9, 13 }, INVESTIDA_VEL = 27, INVESTIDA_TEMPO = 1.4, INVESTIDA_TONTO = 1.8, -- brutamontes
	AGARRA_CHANCE = 0.35, AGARRA_RECARGA = { 7, 11 }, AGARRA_MORDIDAS = 3, AGARRA_DANO = 0.6, AGARRADO_VEL = 4, -- andarilho
	PANCADA_CHANCE = 0.4, PANCADA_RECARGA = { 4, 7 }, PANCADA_DANO = 1.8, -- operário
	FUGA_VEL = 19, FUGA_SOME = 90, FUGA_TEMPO = 25, -- horda fugindo quando amanhece
	ZUMBIS_FARO_IRRITADO = 220, -- depois de levar tiro
	ZUMBIS_ALCANCE_ATAQUE = 4,
	ZUMBIS_INTERVALO_ATAQUE = 1.1,
	ZUMBIS_SOME = 450, -- longe de todo mundo: volta a nascer perto
	ZUMBI_LONGE_1 = 80, -- studs da câmera: some o miúdo (rosto, manchas, rasgos)
	ZUMBI_LONGE_2 = 150, -- studs: some também dobra, calça e sapato
	ZUMBI_FACE_PERTO = 0.35, -- studs² da maior face: menor que isso é miudeza
	ZUMBI_FACE_MEDIO = 1, -- menor que isso só aparece até ZUMBI_LONGE_2
	-- ninhos nas ruínas (pontos de loot do hotel, torre, shopping e das ruínas/baldios da cidade)
	ZUMBI_ESCALAR_MIN = 1.2, -- obstáculo mais baixo que isso o zumbi só passa por cima andando
	ZUMBI_ESCALAR_MAX = 6.5, -- até essa altura ele escala (capô, teto de carro, caçamba, teto da kombi, muro baixo)
	-- zumbis entrando nos prédios (PathfindingService)
	ZUMBI_ROTA_RAIO = 160, -- alvo mais longe que isso: vai reto (não gasta cálculo)
	ZUMBI_ROTAS_JUNTAS = 6, -- cálculos de caminho ao mesmo tempo (o servidor todo)
	ZUMBI_ROTA_INTERVALO = 1, -- segundos mínimos entre dois cálculos do mesmo zumbi
	ZUMBI_ROTA_VELHA = 3, -- caminho com mais que isso é refeito (o alvo se mexe)
	ZUMBI_ENTRA_PREDIO = 0.3, -- vagando: chance de ir para dentro de um prédio/ruína perto
	NINHO_ATIVA = 70, -- jogador a essa distância: o grupo do ninho nasce (dormindo)
	NINHO_ACORDA = 16, -- jogador a essa distância acorda o grupo (tiro, barulho e dano também acordam)
	NINHO_VOLTA = 300, -- segundos até um ninho limpo encher de novo (e só sem ninguém por perto)
	NINHO_MAX = 30, -- zumbis de ninho vivos ao mesmo tempo no mapa (fora o limite dos que vagam)
	-- chefe que toma conta de um lugar (o Açougueiro no supermercado): ninho com um chefe das ondas, mais fraco
	MINICHEFE = { VIDA = 0.65, DANO = 0.8, GUARDAS = 3, VOLTA = 1200, CERCO = 95, BARRA = 90 }, -- VOLTA: segundos até voltar; CERCO: não persegue além disso; BARRA: de perto, aparece a vida dele
	NINHO_GRANDE = { 4, 7 }, -- tamanho do grupo nos prédios caídos (às vezes com um brutamontes de chefe)
	NINHO_PEQUENO = { 2, 3 }, -- tamanho do grupo nas ruínas e terrenos baldios da cidade
	-- carros abandonados da cidade: segurar E para vasculhar (porta-luvas e porta-malas)
	CARRO_VASCULHAR = 2.5, -- segundos segurando E
	CARRO_VOLTA = 900, -- segundos até o mesmo carro ter alguma coisa de novo
	CARRO_ACHAR = 0.7, -- chance de achar alguma coisa (carcaça queimada: metade, e só sucata/pano)
	CARRO_ALARME = 0.22, -- chance de disparar o alarme (queimado não tem alarme)
	CARRO_ALARME_TEMPO = 12, -- segundos de alarme tocando e piscando
	CARRO_ALARME_RAIO = 120, -- até onde os zumbis escutam o alarme
	VIDRO_BARULHO = 45, -- vidro quebrando: até onde os zumbis escutam
	VIDRO_ALARME = 0.3, -- chance do vidro quebrado disparar o alarme do carro
	ZUMBI_SOCA_VIDRO = 0.5, -- zumbi perseguindo que empaca num carro: chance de socar a janela (senão escala)
	ZUMBI_VIDRO_A_TOA = 0.004, -- zumbi vagando encostado num carro: chance por "pensada" (0,2 s) de bater no vidro
	ZUMBI_PISA_VIDRO = 0.35, -- zumbi que subiu num carro: chance de pisar e estourar um vidro
	-- texturas "Poeira Pintada" (cliente; só com os ids preenchidos em Shared/Texturas.luau)
	-- miudezas do mapa que somem de longe (Shared/Miudeza, Controllers/MiudezasMundo): miúda, pequena, média
	MIUDEZA_TAMANHO = { 0.6, 1.5, 3 }, -- studs (raiz da maior face): menor que isso é desse tipo; maior que o último fica sempre
	MIUDEZA_LONGE = { 90, 160, 260 }, -- studs da câmera até onde cada tipo aparece
	MIUDEZA_CELULAR = 0.75, -- no celular as distâncias encolhem
	MIUDEZA_COMPRIDA = 16, -- studs: mais comprida que isso nunca some
	MIUDEZA_POR_QUADRO = 600, -- peças que mudam por quadro (sem engasgar andando)
	-- grama em pé no gramado do mapa todo (Shared/GramaModelo, Controllers/GramaMundo): só em volta de cada jogador
	RATOS = 10, -- quantos podem estar correndo em volta de cada jogador (Controllers/RatosMundo)
	RATOS_CELULAR = 5,
	RATOS_RAIO = 75,
	GRAMA_RAIO = 72, -- studs da câmera
	GRAMA_RAIO_CELULAR = 44,
	GRAMA_POR_CELA = 4, -- moitinhas em cada quadrado de 8 x 8 (cada uma tem 3 peças)
	GRAMA_POR_CELA_CELULAR = 3,
	TEXTURA_ESTILO = "cartoon", -- "cartoon" (contorno + volume + brilho) ou "poeira" (Poeira Pintada, o de antes)
	TEXTURA_RAIO = 110, -- studs em volta do jogador com textura
	TEXTURA_MAX = 1400, -- peças texturizadas ao mesmo tempo (cada uma com até 5 faces)
	TEXTURA_MAX_CELULAR = 800, -- no celular
	TEXTURA_NOVAS = 180, -- peças novas por atualização (sem engasgar andando)
	ZUMBI_TEXTURA_RAIO = 45, -- studs da câmera: zumbi com textura (no celular, 70% disso)
	ZUMBI_TEXTURA_MAX = 10, -- zumbis com textura ao mesmo tempo (até 120 faces cada; chefe, 170)
	ZUMBI_TEXTURA_MAX_CELULAR = 5,
	PESSOA_TEXTURA_MAX = 8, -- jogadores com textura ao mesmo tempo, contando você (mesmo raio dos zumbis)
	PESSOA_TEXTURA_MAX_CELULAR = 4,
	TEXTURA_PASSO = 0.5, -- segundos entre atualizações
	CARRO_FECHA = 40, -- segundos até as portas, o porta-malas e o capô de um carro vasculhado fecharem sozinhos
	-- loot raro dos ninhos: grupo limpo inteiro = esconderijo (caixote trancado) com prêmios RAROS e ÉPICOS
	ESCONDERIJO_GRANDE = { 3, 4 }, -- prêmios no esconderijo das ruínas grandes (hotel, torre, shopping)
	ESCONDERIJO_PEQUENO = { 1, 2 }, -- prêmios no esconderijo dos prédios caídos da cidade
	ESCONDERIJO_ABRIR = 1.5, -- segundos segurando E para arrombar
	RARO_EPICO_GRANDE = 0.3, -- chance de cada prêmio de ruína grande ser ÉPICO
	RARO_EPICO_PEQUENO = 0.1, -- idem nos prédios da cidade
	RARO_EPICO_GARANTIDO = 0.5, -- chance de o esconderijo grande vir com um ÉPICO garantido
	CHEFE_EPICO = 0.4, -- o chefe (brutamontes do grupo) sempre deixa um prêmio; chance de ser ÉPICO
	RARO_SOME = 600, -- segundos até o esconderijo e o loot raro não pego sumirem

	-- dia, noite e hordas
	HORA_INICIAL = 16, -- o jogo começa às 16h (primeira noite em ~1 min e meio)
	DIA_SEGUNDOS = 360, -- quanto dura o dia (6h30 às 18h30) em segundos reais
	NOITE_SEGUNDOS = 240, -- quanto dura a noite
	-- as ondas (quantidade e tipos por onda: Shared/OndasRegra)
	ONDA_INTERVALO = 0.35, -- segundos entre um zumbi da onda e outro
	ONDA_RESPIRO = 8, -- mataram a leva inteira: a próxima vem depois disso
	ONDA_LIMPA_RAPIDO = 6, -- onda limpa: o resto da noite passa tantas vezes mais rápido
	ONDA_ALERTA = 30, -- segundos antes de anoitecer: alarme
	ONDA_SOME = 230, -- zumbi da onda mais longe que isso de todos volta para a fila e nasce perto
	ONDA_DESTACA = 5, -- faltando tantos, eles brilham através das paredes
	ONDA_CAIXA_QUEDA = 9, -- segundos da caixa de suprimentos descendo
	PORTAO_BATIDAS = 45, -- batidas para arrombar um portão fechado (até 4 por segundo, com vários zumbis)
	ZUMBI_BLINDADO = 0.5, -- bala no colete ou no capacete de zumbi
	-- chefes (a lista e os poderes: Shared/ChefesModelo e Systems/Chefes)
	CHEFE_ENTRE = { 3, 5 }, -- segundos entre um poder e outro
	CHEFE_ESCUDO = 0.15, -- quanto passa do tiro de frente no chefe de escudo
	CHEFE_EXPLODE = 80, -- o homem-bomba, quando morre
	-- o Paciente Zero, o homem de terno (Systems/Terno; as estratégias: Shared/EstrategiaZumbi)
	TERNO_ANDA = 9, TERNO_CORRE = 18, -- studs/s
	TERNO_GRANADA = 55, -- dano no centro
	TERNO_FORCA = 0.8, -- multiplica os golpes de perto
	TERNO_ESQUIVA = 0.55, -- chance de sair da frente quando leva tiro
	TERNO_ESQUIVA_GOLPE = 0.5, -- chance de pular para trás quando alguém golpeia perto dele
	TERNO_SURPRESA = 0.35, -- chance de atacar numa hora qualquer da onda (senão, só do meio para o fim)
	TERNO_ATACA = { 26, 40 }, TERNO_ESPERA = { 18, 30 }, -- segundos atacando / de volta ao comando
	TERNO_FOGE = 0.2, -- com essa parte da vida, vai embora (menos na onda 100)
	HORDA_DISTANCIA_NASCER = { 35, 90 },
	HORDA_VELOCIDADE = 1.15, -- multiplicador de velocidade dos zumbis da horda

	-- atropelar zumbi de moto
	ATROPELO_VEL_MIN = 12, -- studs/s (~12 km/h) para contar como atropelo
	ATROPELO_DANO_POR_VEL = 4.5, -- dano = (velocidade - 8) * isto  (60 studs/s -> ~234)

	-- mapa
	-- "escola": a escola murada no centro e 6 ruas saindo dela (mapa novo, em obras);
	-- "cidade": o mapa antigo inteiro (praça, quarteirões, hotel, shopping, favela, estrada, elevado)
	MAPA_ESTILO = "escola",
	MAPA_SEMENTE = 7,
	MAPA_RAIO = 900,
	MAPA_ENTULHO = 450,
	MAPA_RUINAS = 28,
	MAPA_BARRIS = 30,

	-- jogabilidade (agente): sensação de movimento e de tiro (só visual, nos clientes; ver NOTAS_JOGABILIDADE.md)
	-- inclinação do corpo (radianos): para a frente andando/correndo, pela aceleração, para dentro da curva e de lado
	CORPO_INCLINA_ANDAR = 0.04, -- andando para a frente (ANDAR_VEL)
	CORPO_INCLINA_CORRER = 0.1, -- a mais correndo (CORRER_VEL); total ~0,14 (antes era 0,16 fixo)
	CORPO_INCLINA_ACEL = 0.0012, -- por stud/s² de aceleração (arrancar inclina para a frente, frear para trás)
	CORPO_INCLINA_CURVA = 0.035, -- por rad/s de giro, na velocidade de andar (deita para dentro da curva)
	CORPO_INCLINA_LADO = 0.05, -- andando de lado (strafe): o corpo deita para o lado do passo
	CORPO_INCLINA_MAX = 0.22,
	PERNAS_LADO_MAX = math.rad(50), -- armado andando de lado/diagonal: as pernas giram para o lado do passo
	-- pouso de pulo/queda: o corpo desce e volta (studs, segundos; DESCE = fração da duração descendo)
	POUSO_AGACHA = 0.32,
	POUSO_TEMPO = 0.3,
	POUSO_DESCE = 0.22,
	CAMERA_POUSO = 0.5, -- quanto da descida do corpo a câmera acompanha (0 desliga)
	-- arma: balanço ao andar, atraso do tronco no giro e arma baixa correndo
	ARMA_BALANCO = 0.03, -- rad de balanço da arma andando (correndo: x1,8; mirando: x0,3)
	ARMA_ATRASO_GIRO = 0.03, -- rad de atraso do tronco por rad/s de giro (dá peso ao virar)
	ARMA_CORRIDA_BAIXA = math.rad(36), -- correndo armado: arma abaixa (pose de corrida)
	ARMA_CORRIDA_DESTORCE = 0.5, -- correndo armado: o tronco desfaz esta fração da torção de tiro (escopeta/fuzil)
	ARMA_CORRIDA_SOBE = 0.25, -- segundos para baixar a arma ao começar a correr
	ARMA_CORRIDA_VOLTA = 0.1, -- segundos para voltar a mirar (atirou, mirou, recarregou, parou de correr)
	ARMA_CORRIDA_TIRO = 0.6, -- depois de um tiro, segura a mira por este tempo mesmo correndo
	-- coice no corpo (picos para a escopeta; as outras armas são uma fração em COICE_CORPO)
	COICE_BRACO = 0.2, -- rad: os braços levantam a arma
	COICE_TRONCO = 0.06, -- rad: o tronco joga para trás
	COICE_TORCE = 0.03, -- rad: torção para um lado (sorteado)
	COICE_RECUA = 0.08, -- studs: a arma vem para trás
	COICE_FREQ_BRACO = 4, -- Hz das molas (mais alto = volta mais rápido; 4 Hz: pico em ~0,05 s, assenta em ~0,2 s)
	COICE_FREQ_TRONCO = 2.5,
	COICE_CORPO = { escopeta = 1, dupla = 1.2, sniper = 1.1, bazuca = 0.9, teleguiada = 0.5, revolver = 0.6, pistola40 = 0.45, pistola = 0.35, sucata = 0.45, fuzil = 0.3, ia2 = 0.25, giratoria = 0.12 },
	-- coice na câmera de quem atira (pico do levantar em rad; os mesmos números de antes do coice)
	COICE_CAMERA = { escopeta = 1, dupla = 1.25, sniper = 1.1, bazuca = 0.9, teleguiada = 0.5, revolver = 0.8, pistola40 = 0.6, pistola = 0.45, sucata = 0.6, fuzil = 0.3, ia2 = 0.24, giratoria = 0.14 },
	CAMERA_COICE_PITCH = 0.05, -- rad de pico para força 1 (escopeta)
	CAMERA_COICE_LADO = 0.012, -- rad de desvio lateral sorteado
	CAMERA_COICE_MAX = 0.11, -- teto do levantar somado (rajada não sobe para sempre)

	-- som e partículas (agente)
	SONS_LIGADOS = true, -- false: nenhum som do catálogo Shared/Sons toca (os SOM_* acima continuam valendo)
	SOM_VOLUME = 1, -- volume geral dos efeitos (SoundGroup "Jogo")
	SOM_MAX = 28, -- sons tocando ao mesmo tempo neste cliente (o resto é ignorado)
	SOM_PASSOS = true, -- passos por material do chão (onde não tem id fica o passo padrão do Roblox)
	SOM_ZUMBI_INTERVALO = { 5, 12 }, -- segundos entre gemidos de cada zumbi perto
	-- desmembramento (Systems/Desmembramento): vida de cada membro do zumbi como fração da vida máxima dele
	DESMEMBRAR = true,
	DESMEMBRAR_JOGADOR = true, -- jogador: só no golpe que mata (cabeça no tiro na cabeça, 2-3 membros na granada)
	DESMEMBRAR_CABECA = 0.35,
	DESMEMBRAR_BRACO = 0.4,
	DESMEMBRAR_PERNA = 0.5,
	DESMEMBRAR_CORTE = 1.6, -- faca/machado arrancam mais fácil
	DESMEMBRAR_EXPLOSAO = 1.6, -- chance de cada membro na granada = dano / vida máxima x isto
	DESMEMBRAR_VEL_UMA_PERNA = 0.4, -- zumbi sem uma perna rasteja a esta fração da velocidade
	DESMEMBRAR_VEL_SEM_PERNAS = 0.3,
	DESMEMBRAR_DANO_POR_BRACO = 0.3, -- mordida perde isto por braço que falta
	DESMEMBRAR_PEDACO_DURA = 20, -- segundos que o membro fica no chão
	DESMEMBRAR_PEDACOS_MAX = 40, -- membros no chão ao mesmo tempo (o mais velho some)
	PARTICULAS_MAX = 240, -- cubinhos vivos ao mesmo tempo (faísca, poeira, migalha, gota, sangue, serragem)
	PARTICULAS_MAX_CELULAR = 130,
	PARTICULAS_FUNDO = 0.45, -- o enfeite (folha, pó no ar, passo de zumbi) para quando passa desta fração: sobra para tiro e golpe
	PARTICULAS_RAIO = 90, -- só cria partícula a essa distância da câmera
}
-- mapa da escola: o que fica solto pelo mapa muda de lugar (os valores da tabela são os do mapa antigo)
if Config.MAPA_ESTILO == "escola" then
	Config.VIATURAS_NO_MAPA = {
		{ pos = Vector3.new(38, 0, 44), giro = 0 }, -- no estacionamento da escola
		{ pos = Vector3.new(5, 0, 228), giro = 0 }, -- na avenida da escola, entre dois carros largados
		{ pos = Vector3.new(5, 0, -228), giro = 0 }, -- na rua oposta
	}
	Config.METRALHADORA_POS = Vector3.new(27, 0, 30)
end

return Config
