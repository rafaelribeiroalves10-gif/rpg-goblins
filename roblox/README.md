# Fim do Mundo — versão Roblox Studio

Porte do `personagem.html` para o Roblox: sobrevivente quadrado (R15 em blocos, cabeça em cubo), customização completa,
moto 160 em blocos para pilotar e um mapa de terra arrasada.

## Versão beta (0.95.0)
`FimDoMundo_beta.rbxlx` é a versão para testar tudo no Studio. A versão aparece no canto da tela e a tecla
**P** abre o **painel de teste** (dar armas e itens, curar, infectar, teleportar para os prédios, mudar a hora,
chamar zumbis, modo deus, e ver os erros do servidor e do cliente). O painel só abre no Studio, para o dono do jogo
e para os UserIds em `Config.TESTADORES`; com `Config.BETA = false` ele some. Roteiro completo em
[`TESTE_BETA.md`](TESTE_BETA.md).

## Metralhadora giratória (0.40.0)
Arma épica dos esconderijos dos ninhos (a mais rara). Segure o clique: os 6 canos embalam por 0,7 s e só então ela
dispara, ~1000 tiros por minuto, com espalhamento quase 3x o do fuzil. Caixa de 150 balas 7,62 (as mesmas do AK),
recarga de 4,5 s trocando a caixa. Com ela na mão o jogador anda a 60% e não corre. Só prende na mochila; sem
mochila fica presa na mão. Quem decide o embalo e os tiros é o servidor. Números em `Config.GIRATORIA_*`.

## Animações da giratória (0.41.0)
Tiro: a cada bala a arma dá um tranco alternando o lado, a fita anda um cartucho para dentro, o clarão sai do cano de
cima, caem cápsulas e, atirando sem parar, as pontas dos canos ficam em brasa e esfriam depois. Recarga (4,5 s): baixa
e deita a arma de lado, abre a tampa, puxa a fita velha, solta a caixa vazia no chão, pega outra no cinto, encaixa,
passa a fita, fecha a tampa com um tapa e dá um giro de teste nos canos, com som em cada etapa. Também deitado.

## Escopeta de cano duplo (0.42.0)
Dois tiros quase juntos (0,25 s), 10 chumbos de 13 de dano cada: muito forte de perto, fraca de longe. Usa cartucho
calibre 12. Um cano por tiro (direito e depois esquerdo), cada um com o seu cão. Recarga de 2,4 s: abre no meio, as
cápsulas vazias pulam fora, dois cartuchos saem do cinto para as câmaras e ela fecha com um estalo (com uma bala boa
ou só um cartucho na reserva, põe só o que falta). Guarda deitada na lombar (mochila ou colete). Há 2 pelo mapa.
Modelo em `DuplaModelo`, números em `Config.DUPLA_*`, animação em `animarDupla` (`EfeitosArma`).

## Texturas cartoon na giratória e na cano duplo (0.42.1)
As duas usam as mesmas texturas das outras armas. Giratória: aço oxidado na carcaça, fuligem nos 6 canos, aço escovado
nas aletas e braçadeiras, cabos pontilhados, caixa oliva, couro, fitas e ferrugem. Cano duplo: madeira na coronha e na
telha, báscula de aço escovado, canos com fuligem, couro e soleira de borracha. O limite por arma subiu de 60 para 100
peças (a giratória passava). Em todas as armas, a textura agora some junto com a peça escondida na recarga e no saque.

## Sniper de ferrolho (0.43.0)
120 de dano (1,5x na cabeça), 5 tiros de 7,62, alcance de 500 studs. **Botão direito segurado** (ou o botão MIRA no
celular): a arma sobe ao rosto e a luneta abre em 0,3 s, com zoom, retículo, mouse mais lento e o balanço da
respiração (deitado balança 1/4; andando ou cansado, mais). Mirando anda a 40% e não corre. Pela luneta o tiro vai no
ponto; do quadril espalha bastante. A cada tiro a mão direita solta o punho e puxa o ferrolho, que joga a cápsula fora.
Recarga de 2,9 s: troca o carregador e fecha com o ferrolho. Há 1 pelo mapa e sai nos esconderijos épicos; guarda na
mochila ou no colete. `SniperModelo`, `Luneta`, `animarSniper`, `Config.SNIPER_*`, remote `Mirar`.
**Câmera, em todas as armas:** o coice e a descida do pouso eram somados de novo a cada quadro (a vista subia e não
voltava); agora sobem e voltam. Se o coice parecer fraco, aumente `CAMERA_COICE_PITCH`.

## Bazuca (0.44.0)
Lança-foguetes de tubo, um foguete por vez. O foguete **voa** (sai devagar, embala a 150 studs/s, cai um tiquinho), deixa
fogo e fumaça e explode onde bater, ou sozinho depois de 3,5 s (~500 studs). Explosão: 320 no centro, raio de 22 studs (a
granada: 160 e 16); parede protege; quem atirou também se machuca. **Sopro:** quem está até 9 studs atrás do tubo leva
até 45. Botão direito mira (zoom leve e tiro mais certeiro). Anda a 75% e não corre. Recarga de 3,4 s pela frente. Só na
mochila. Rara: arma e foguetes nos esconderijos épicos; o foguete também aparece (raro) no chão e se faz na bancada com
10 sucatas e 2 panos. O servidor anda o foguete e decide o dano (`passoFoguetes`, em `Armas`); os clientes desenham o
mesmo caminho (`Foguetes`, `BazucaModelo.posicao`). Números em `Config.BAZUCA_*` e `ARMA_PESADA`.

## Lançador teleguiado (0.45.0)
Segure o botão direito: abre o visor, que procura o **zumbi** à vista mais perto do centro (22 a 450 studs; não trava em
jogador) e trava em 1,4 s, com quadro e bipe. O míssil pula do tubo, acende o motor 0,3 s depois, sobe e mergulha no
alvo; debaixo de teto ou perto, vai reto. Se o alvo morre, vai até o último lugar dele. Sem travar, segue em linha reta.
420 no centro, raio de 24 studs, sopro atrás como na bazuca. Anda a 70% e não corre. A recarga (4 s) troca o tubo inteiro. É a
arma mais rara: ela e o míssil saem nos esconderijos épicos; o míssil também se faz na bancada (foguete + lanterna + 8
sucatas). O servidor confere o alvo, guia o míssil (`passoMisseis`) e manda a posição 10x por segundo; os clientes
suavizam (`Foguetes`). Visor em `Travamento`, modelo em `GuiadaModelo`, números em `Config.GUIADA_*`.

## Mapa novo, etapa 1: a escola e as 6 ruas (0.46.0)
No centro, a **escola murada** (150 x 135, muro de 11, arame farpado) onde todos nascem, com um portão de duas folhas na
frente que se abre e fecha com E (sistema `Portao`). Prédio de 2 andares para entrar: secretaria, enfermaria (remédios),
refeitório, duas salas, laboratório e biblioteca; pátio com quadra, parquinho, ônibus escolar e duas torres de vigia. O
acampamento (fogueira, bancada, poço, caixas) fica no meio do pátio. Em volta, uma avenida em hexágono, e do meio de cada
lado sai uma rua de ~500 studs, uma a cada 60 graus: AV. DA ESCOLA (portão), RUA DO MERCADO, DO HOSPITAL, DA FÁBRICA,
DO MORRO e DO QUARTEL. No fim de cada uma há uma ruína com ninho de zumbi.
**O que ainda falta:** prédios ao longo das ruas; farmácia, hotel, shopping, favela, estrada e elevado do mapa antigo estão
fora por enquanto; carros abandonados só na rua do portão e na oposta. Zumbi não derruba o portão.
Para voltar ao mapa antigo inteiro: `Config.MAPA_ESTILO = "cidade"`. Código: `EscolaModelo`, `RuasModelo`, `Letras`.

## Esgoto (0.47.0)
Embaixo das 6 ruas e da avenida há um esgoto para andar dentro: galerias de 22 de largura ligadas entre si, com passarela
dos dois lados, canal de água suja, pranchas, canos, setas pintadas, luzes de emergência, pingos e eco. **21 bueiros** (3 em
cada rua e 3 na avenida) com tampa de ferro que se abre e fecha com E, de cima ou do alto da escada de mão; um em cada rua já está
aberto. Lá embaixo: 12 pontos de loot (6 num acampamento) e um ninho de zumbi por rua, que só acorda com quem está no esgoto. No
fim de cada rua o túnel desabou. Não passa embaixo da escola. O chão do mapa é recortado em cada bueiro (sistema `Mapa`).
Código: `EsgotoModelo` (blocos), `Bueiros` (tampas), `Esgoto` (som e pingos). Só no mapa da escola.

## Rua do Mercado e Rua do Morro (0.48.0)
As duas primeiras ruas com construção dos lados. **Rua do Mercado:** farmácia, lojas com letreiro, predinhos, o Parque da Alegria (no lugar da antiga feira)
e o shopping desabado, com estacionamento. **Rua do Morro:** casas, botecos e, no fim, a rua sobe direto pela favela.
Casas e lojas dos lados são fechadas (como na cidade antiga); dá para entrar na farmácia, no shopping, no parque e nas casas abertas
da favela. As 6 ruas agora têm carros abandonados, também nas diagonais (`Vaga.giro`). Código: `BairrosModelo` (o que vai em cada
rua) usando os lotes de `CidadeModelo.montarLotes` e os prédios do `PredioModelo`, girados pelo sistema `Predios`.

## Quartel (0.49.0)
No fim da Rua do Quartel: base de 200 x 170 cercada de grade com arame farpado, portão que abre com E, um rombo na grade do
lado esquerdo e 4 torres de vigia. Dentro: guarita, enfermaria e barraca da saúde, alojamento, rancho com depósito, estande de
tiro, heliponto com helicóptero caído, garagem com caminhões, arsenal de concreto, comando de 2 andares com terraço, pátio com
blindado. Loot por tipo: 18 armas, 18 de munição, 10 de curas, 19 de suprimentos e 5 de acessórios; nascem de novo no mesmo lugar
(`QUARTEL_*_VOLTA` no Config). Na jaula do arsenal sai arma pesada (sniper, bazuca, giratória ou teleguiada). 9 ninhos de zumbi.
Tiro e visão passam pela grade, o corpo não: o zumbi dá a volta (`QuartelModelo.gradeNoMeio`). Uma viatura dirigível lá dentro.
Código: `QuartelModelo` (blocos e pontos), `Quartel` (monta e sorteia), `Portao` (agora serve à escola e ao quartel).

## Quartel refeito (0.50.0)
- **Veículos do jogo:** saíram os caminhões inventados. Três viaturas 4x4 que andam (uma no pátio, duas na garagem),
  três motos de uso livre (`Motos`, lista `soltas`) e carros abandonados que dão para vasculhar (picape, polícia, kombi).
- **Móveis novos** (`Shared/MoveisModelo`): peças em qualquer ângulo e cilindros de verdade. Beliches com escada, cama
  revirada, camas de hospital, armários, barracas com lona inclinada e cordas, cozinha, estantes, oficina, blindado.
- **Helicóptero caído refeito (0.50.1):** tombado no heliponto, com cabine, painel, bancos, metralhadora de porta,
  motores, pás dobradas, cauda partida e carga espalhada. Dá para entrar pela porta aberta; tem arma e munição dentro.
- **Suportes que funcionam** (`Systems/Suportes`): estantes de fuzil, painel de pistolas e cavaletes de arma pesada.
  E pega; com o lugar vazio, E pendura a arma da mão. Ela guarda as balas e os acessórios. Só entram armas do jogo.
- **Armários de remédio que funcionam:** cada lugar é de uma cura do jogo (bandagem, analgésico, antibiótico, kit,
  soro). E pega 1, F guarda 1, até 4 por lugar.
- O que nasceu ali volta sozinho (`QUARTEL_ARMA_VOLTA`, `QUARTEL_PESADA_VOLTA`, `QUARTEL_LOOT_VOLTA`); o que os
  jogadores guardam fica até alguém pegar, mas não é salvo entre partidas.

## Rua do Hospital (0.51.0)
Terceira rua com construção dos lados: clínicas, lojas, predinhos, uma farmácia e, em frente dela, o **hospital** (terreno de
130 x 86, 3 andares), todo aberto. Pátio com ambulâncias, barraca de triagem e barreira. Térreo: saguão, pronto-socorro, farmácia,
laboratório, raio X, depósito, necrotério. 1º: enfermaria, UTI, duas salas de cirurgia, direção, descanso. 2º: quartos e a ala
direita desabada. Telhado: heliponto e acampamento. Escada até o telhado; no poço do elevador, escada de mão até o 1º andar.
Loot: 20 pontos de curas, 14 de suprimentos, 4 de pistola e 7 armários de remédio que funcionam (tempos do `QUARTEL_*_VOLTA`). 10 ninhos.
Código: `HospitalModelo` (blocos e pontos), `Hospital` (monta, usando os sorteios do `Quartel`), lotes no `BairrosModelo`.

## Portas, móveis e hospital detalhado (0.52.0)
- **Portas:** todas as do mapa ligado (escola, casas, lojas, predinhos, favela, shopping, farmácias, quartel, hospital)
  abrem e fecham com **E**. De dobradiça (abre para longe de você), de correr (entrada do hospital, elevador) e de
  enrolar (lojas, garagem do quartel). O hotel do mapa antigo também tem.
- **Zumbis e portas:** porta fechada segura zumbi e tiro. Eles batem 5 vezes (`PORTA_BATIDAS`) e arrombam. Não mordem
  através dela.
- **Casas, lojas e predinhos** agora têm o térreo oco, com móveis. Na favela, quem tem beco livre na frente abre; as outras
  casas continuam maciças e sem porta pintada.
- **Móveis:** gavetas, armários, caixas, baús, geladeiras, cofres, registradoras e as gavetas do necrotério abrem com E, e o
  que tem dentro aparece para pegar. Esvaziou: enche de novo em 5 min (`MOVEL_VOLTA`). Sem ninguém perto, fecha sozinho.
- **Hospital:** é onde mais tem remédio: armários com as prateleiras cheias, carrinhos, criados-mudos, gaveteiros, geladeiras
  de amostras, caixas com a cruz e primeiros socorros na parede. Salas com piso, faixa, luz, cortinas e régua de oxigênio.
- Arquivos: `Shared/PortasModelo` (desenho), `Shared/MoveisModelo` (móveis), `Systems/Portas` (abre e fecha),
  `Systems/Vasculhar` (o que tem dentro e a chance de cada coisa), `Controllers/PortasSom`.
- Sons: usam batidas que já estavam no jogo, com outro tom. Para trocar por rangidos: `porta_*` em `Shared/Sons`.

## Rua da Fábrica (0.53.0)
Quarta rua com construção dos lados: galpões de depósito, oficinas, casas de operário e dois lugares grandes.
- **Metalúrgica Pedravale** (150 x 112): muro com portão e guarita, pátio com dois caminhões (dá para entrar no baú), galpão com
  telhado em dentes de serra, ponte rolante, forno aceso, prensa, esteiras, tornos e solda. A escada leva à sala de cima, e dela sai
  a passarela até o telhado da administração. Embaixo: escritório, vestiário, refeitório e almoxarifado. A chaminé tem 72 de altura e serve de referência.
- **Ferro-velho**, em frente (90 x 72): contêiner-escritório com cofre, oficina, pilhas de carros, guindaste com ímã e prensa.
- **Loot:** é o lugar da sucata e do reparo (tipos `ferramentas` e `pecas` no `Vasculhar`; no chão, a lista `PECAS` do sistema `Fabrica`).
- As máquinas são só cenário por enquanto. Portas, gavetas, armários e caixas abrem.
- Código: `FabricaModelo` (desenho e pontos), `Fabrica` (monta, usando `Hospital.erguer`), lote `galpao` no `CidadeModelo`, lotes no `BairrosModelo`.

## Av. da Escola (0.54.0)
A rua que sai do portão: casas, sobrados e lojinhas (papelaria, uniformes, padaria, lan house...), todos com o térreo aberto, e:
- **Praça** (84 x 68): coreto, ipê amarelo, parquinho, banca de jornal, carrinho de pipoca e a **igreja** (bancos, vitrais, altar,
  sacristia com cofre). A **torre do sino** tem escada de mão por dentro e uma arma lá em cima; dá para vigiar a avenida.
- **Posto de gasolina** (100 x 76, maior desde a 0.55.0): ver "Gasolina" abaixo.
- **Loot:** comida, água e pano (lista `ACHADOS` do sistema `Avenida`); na igreja, curas.
- Código: `AvenidaModelo` (desenho, com os pincéis de `FabricaModelo.obra`), `Avenida` (monta, usando `Hospital.erguerLugares`).

## Gasolina e o posto grande (0.55.0)
- **Posto:** 4 ilhas com 8 bombas, caminhão-tanque, conveniência, escritório com cofre, 2 banheiros, troca de óleo com 2 boxes e
  lava-rápido em túnel (a viatura passa por dentro e sai pelos fundos).
- **Tanque:** moto 12 L (começa com 7), viatura 60 L (começa com 15 a 35). Cheio dura uns 8 min na velocidade máxima. O painel do
  veículo mostra os litros. Seco: a moto anda empurrada, bem devagar; a viatura para.
- **Bomba:** encoste o veículo e aperte **B** (B de novo para). São 4 L/s, com mangueira e visor. Cada bomba tem 150 L e recupera
  75 L quando amanhece.
- **Galão:** **N** na bomba enche o galão vazio; USAR perto do veículo despeja 10 L e devolve o vazio. Dois galões sempre voltam no
  posto; também saem de armários de ferramentas, caixas de peças e picapes.
- Código: sistema `Combustivel`; números em `Config` (`MOTO_TANQUE`, `VIATURA_CONSUMO`, `BOMBA_*`, `GALAO_LITROS`).

## Bombas que explodem (0.56.0)
- **Tiro na bomba:** com uns 3 tiros de pistola ela pega fogo e explode em 5 s; com 120 de dano (um tiro de sniper) explode na hora.
  Granada, bazuca e a metralhadora da viatura também servem.
- Quanto mais gasolina na bomba, maior o estouro (raio 12 a 26, dano 140 a 360, em jogador também), e ele leva as vizinhas em
  sequência. O barulho chama zumbi de longe.
- Fica a bomba queimada, com fogo por 40 s que machuca quem entra. Depois de 8 min volta uma nova, com metade da gasolina.
- **Modelos refeitos:** bombas (`BombaModelo`), caminhão-tanque, lava-rápido, calibrador, máquina de gelo, totem, forro e ilhas.
- Código: `Util/Impacto` avisa que tiro ou explosão acertou o cenário; números em `Config` (`BOMBA_*`).

## Caminhão da fábrica (0.57.0)
- No pátio da metalúrgica, de frente para o portão, tem um caminhão de baú que **anda**: E na porta do motorista dirige, F na
  outra vai de carona. Mais pesado e mais lento que a viatura, com tanque de 90 L (abastece no posto).
- **Baú:** E atrás abre as portas e desce a rampa (só parado; aberto ele não anda). Sentou no volante ou acelerou, fecha sozinho.
  Dá para entrar a pé e viajar lá dentro.
- **Carga:** F no baú aberto abre a tela com 40 espaços, divididos com todo mundo do servidor. Vai junto com o caminhão, e a pilha
  de caixas cresce conforme enche. Não fica salva quando o servidor fecha.
- Código: `CaminhaoModelo`, `Viaturas` (os dois veículos), `Bau` (servidor e cliente), `Util/Pecas`; números `CAMINHAO_*` e `BAU_*`.

## Caminhão-tanque do posto (0.58.0)
O caminhão-tanque parado no posto agora anda (`Shared/TanqueModelo`, `Systems/Tanque`): E dirige, F vai de carona, igual ao
caminhão da fábrica. Leva até 400 L de carga (começa com 200), à parte do tanque do motor.
- **B** na caixa de válvulas (dos dois lados) liga a mangueira no veículo mais perto, em qualquer lugar do mapa; sem
  veículo perto, abastece o próprio caminhão. **N** enche um galão. As bombas do posto enchem a carga.
- **Tiro ou explosão:** pega fogo e explode 8 s depois; com muito dano, na hora. Carga cheia: raio 42, dano 700. Sobra a
  carcaça queimando 1 min; 10 min depois nasce outro no posto. Números em `Config.TANQUE_*`.

## Texturas em tudo que foi feito (0.59.0)
As áreas novas (escola, ruas, quartel, hospital, fábrica, praça, posto, veículos) estavam quase lisas. Motivos corrigidos
no `TexturasMundo`: a cota por passada era gasta com letrinhas que não levam textura; peça sem `CanQuery` não era achada;
cilindro era pulado; e várias cores e materiais não tinham textura.
- **Regra num lugar só:** `Shared/TexturasRegra.luau` (material + cor + tamanho). Cobre 74.771 das 74.938 peças do mapa
  com 0,8 stud ou mais; o resto é luz (Neon). Detalhe menor que isso continua liso.
- **14 texturas neutras** (`*_tinta`, em `ferramentas/texturas_cartoon.py`): cinza claro, tingidas com a cor da peça
  (metal, ferrugem, parede, concreto, tijolo, tábua, telha, papelão, pano, plástico, piso, capim, terra, antiderrapante).
- **Busca:** grade de 32 studs com só o que leva textura; peça pequena só de perto (`TexturasRegra.alcance`).
- **Teto** alto e cilindro ganham a face de baixo; vidro continua transparente. Armas no cabide, no chão e nas costas também.
- **0.59.1:** tijolo menor (1,5 x 0,75 stud; era 4 x 2), na fábrica e em toda parede de tijolo.
- **Limite:** `TEXTURA_MAX` 1.400 peças; no celular `TEXTURA_MAX_CELULAR` 800 (baixe se travar).

## Galões de gasolina (0.60.0)
Galão de metal novo (`Shared/GalaoModelo`), com 1,4 x 1,7 stud: três alças, X estampado e gota no rótulo. O cheio é vermelho
vivo com a tampa amarela fechada; o vazio é gasto, enferrujado e com a tampa aberta.
- **Onde:** no posto, 8 vazios (estante GALOES na frente da loja, ilhas das bombas, oficina); fábrica (2), ferro-velho (3) e
  quartel (3), com 40% de chance de já vir cheio. Voltam em 5 min no posto e 10 min nos outros. Também em móveis de peças.
- **Uso (igual):** N na bomba ou no caminhão-tanque enche; USAR perto de um veículo põe 10 L e devolve o vazio.

## Animação de encher o galão (0.61.0)
N na bomba (ou nas válvulas do caminhão-tanque) agora é uma cena de 7 s: agacha e põe o galão no chão, pega o bico, encaixa,
enche por 3 s (o visor vai contando), devolve o bico, fecha a tampa e levanta com o galão cheio. Todos os jogadores veem.
- `Shared/AnimGalao` (tempos e poses), `Systems/EncherGalao` (servidor: lugar, cancelar, entregar), `Controllers/GalaoNaMao`
  (galão, bico e mangueira) e `AnimCorpo` (o corpo). Tempo enchendo: `Config.GALAO_ENCHE`.
- Andar, pegar arma, rolar, deitar ou a bomba pegar fogo cancela, sem gastar gasolina nem o galão.

## Jogadores em R15 (0.62.0)
Os sobreviventes agora são R15: cotovelo, punho, joelho e tornozelo dobram e as animações R15 do Roblox funcionam neles. O corpo
tem as mesmas medidas quadradas de antes. Os zumbis passaram na 0.63.0.
- `VisualR6.criarRigR15` monta o boneco; `Shared/Corpo` traduz: as poses do jogo continuam em "peças inteiras" (tronco, braço,
  perna) e ele resolve cotovelo, joelho e pé no chão.
- Roupa, sujeira, botas e joelheiras são cortadas na dobra; um cilindro da mesma cor tapa o vão quando dobra.
- Para soldar algo no corpo use `Corpo.ancora(char, "Torso" | "Right Arm" | ..., altura)`, não `FindFirstChild("Torso")`.
- Tiro ou golpe na mão, antebraço, canela ou pé conta como o membro inteiro (desmembramento igual).

## Zumbis em R15 (0.63.0)
Mesmos zumbis, agora com cotovelo, punho, joelho e tornozelo. As poses ficam em `Shared/PosesZumbi` (andando, golpe, dormindo,
grito, escalando, rastejando) e o `AnimZumbi` aplica nas juntas, com troca suave de uma pose para outra.
- Andando, uma perna dobra o joelho e a outra arrasta; o corpo desce o necessário para o pé ficar no chão.
- Morto, solta cabeça, braços e pernas inteiros (cotovelo e joelho não soltam). O desmembramento continua por membro.
- Longe da câmera anima menos vezes (90 studs: 1 quadro em 2; 180: 1 em 5), porque cada zumbi tem mais peças.

## Zumbis de longe com menos peças (0.64.0)
Só no cliente, para aliviar o FPS: a partir de 80 studs somem as miudezas (rosto, manchas, rasgos) e a partir de 150 também dobras,
calça e sapato. Corpo, chapéu, capuz, camisa e mangas ficam. Com mira ou luneta vale a distância que se vê.
- `Zumbis.separarVisual` põe os blocos em `Visual/Perto` e `Visual/Medio`; o `AnimZumbi` tira e devolve as pastas.
- Ajustes: `Config.ZUMBI_LONGE_1`, `ZUMBI_LONGE_2`, `ZUMBI_FACE_PERTO`, `ZUMBI_FACE_MEDIO`.

## Zumbis novos: visual e comportamento (0.65.0)
**Visual** (`Shared/ZumbiModelo`): `montar(id, semente)` sorteia pele, roupa, cabelo, chapéu, boca, olho e feridas; a mesma semente dá
sempre o mesmo zumbi. Mandíbula caída, costelas, osso do braço, joelho ralado, dedos em garra. Altura varia um pouco.
**Sentidos** (`Systems/Zumbis`): campo de visão de 140 graus, parede tapa e vidro não; escutam tiro, motor e passos (deitado não faz
barulho); perdeu de vista, vão até o último lugar e procuram em volta. A horda da noite continua sabendo onde todos estão.
**Grupo** (`Shared/MenteZumbi`, só contas): quem acha alguém grita e chama os outros; cercam em 8 lugares; dividem os jogadores.
**Golpes:** corredor dá bote, brutamontes investe em linha reta e derruba (bate na parede e fica tonto), andarilho agarra (rolar
solta), operário dá pancada. Atributos `Acao` e `AcaoT` no zumbi; poses em `Shared/PosesZumbi`; empurrão em `Controllers/Derrubado`.
**Tiros:** dano somado em meio segundo faz cambalear ou cair. **Amanheceu:** a horda foge e some.
Números em `Config.ZUMBI_*`, `BOTE_*`, `INVESTIDA_*`, `AGARRA_*`, `PANCADA_*` e `FUGA_*`.

## Ondas de zumbis (0.66.0)
Cada noite é uma onda (`Systems/Ondas`) e o dia é a preparação. O topo da tela mostra "ONDA 3 EM 2:00" de dia e quantos restam à noite.
- **Dificuldade** (`Shared/OndasRegra`): ondas 1 e 2 só andarilhos; 3 corredores; 5 operários; 6 brutamontes e zumbis de colete e
  capacete (bala no peito ou na cabeça vale metade). Sobem quantidade, velocidade e vida. Mais jogadores, mais zumbis (+50% cada).
- **Três levas** por noite, cada uma de lados diferentes. Matou a leva, a próxima vem 8 s depois. Os 5 últimos brilham na tela.
- **Especiais** nas ondas 8, 13, 18, 23...: corredores, neblina, brutamontes, todos de um lado. **Chefe** a cada 5 (abaixo).
- **Fim:** limpou a onda, o resto da noite passa 6 vezes mais rápido; não limpou, o amanhecer salva e eles fogem.
- **Recompensa:** caixa de paraquedas no pátio da escola, melhor a cada onda e com um prêmio a mais se a onda foi limpa.
- **Portão fechado:** os zumbis da onda vão até ele e batem (`PORTAO_BATIDAS`) até arrombar; dá para fechar de novo.
Números em `Config.ONDA_*`, `PORTAO_BATIDAS`, `ZUMBI_BLINDADO`, `ZUMBIS_NOITE`.

## Ondas 1 a 100, 20 chefes e o homem de terno (0.67.0)
- **100 ondas:** crescem depressa até a 10 e devagar até a 100. Limpou a 100, venceram, e a noite seguinte volta para a 1; se só
  sobreviveram, a 100 se repete. O número da onda não é salvo: servidor novo começa da 1.
- **Chefes** (`Shared/ChefesModelo`, poderes em `Systems/Chefes`): um diferente a cada 5 ondas, na segunda leva. Golpe de área
  sempre avisa com um círculo no chão que vai enchendo; sair dele ou rolar salva. Para mudar vida, dano ou poderes: `LISTA`.
- **O homem de terno:** ver "O Paciente Zero" abaixo.
- Números em `Config.CHEFE_*` e `Config.TERNO_*`.

## O Paciente Zero e a pegada das pistolas (0.68.0)
- **O Paciente Zero** (o homem de terno, `Systems/Terno`; estratégia em `Shared/EstrategiaZumbi`): o primeiro infectado. Aparece
  em toda onda, fica longe e manda na horda (a tela mostra a ordem). Só ataca da metade da onda em diante ou, em 35% das vezes, numa
  hora sorteada; antes disso só se defende, ou parte para cima se perder 35% da vida.
- **Armas:** começa com chave inglesa (`Shared/ChaveInglesaModelo`) e pistola. Busca arma melhor caída a até 45 studs e rouba a que
  o jogador tem na mão (no máximo uma vez a cada 75 s; rolar evita). Não pega faca nem lançador de foguete. As armas ficam com ele de
  uma onda para a outra. Com 20% da vida larga as roubadas (brilho épico) e vai embora; morto, larga todas as que juntou.
- **Desvia** de parte dos tiros e dos golpes de perto. Luta com boxe, capoeira, judô, caratê e a arma de mão.
- O que machuca os jogadores ganha pontos e volta mais; a memória dura até o servidor fechar (é conta dentro do jogo, sem internet).
- Números em `Config.TERNO_*` e na tabela `FOGO` do `Systems/Terno`.

## Pegada das armas (0.68.1)
- `Shared/PegadaModelo` desenha os dedos das duas mãos, da cor da mão de quem segura. O bloco da mão fica por baixo e a arma passa
  rente por cima (`PEGA` de cada modelo e as poses em `Shared/PosesArma` mudaram juntos: a altura do cano é a mesma de antes).
- Direita: três dedos no cabo, indicador no gatilho, polegar do outro lado. Esquerda: por baixo da telha (escopetas, sniper e fuzis),
  no cabo da frente (giratória, bazuca e teleguiada) ou no cabo do machado. Os dedos da esquerda ficam presos nela e vão junto na recarga.
- Faca, machado e chave inglesa: o cabo inteiro sai da mão com quatro dedos fechados em volta. Granada: os dedos abraçam por um lado.

### Novidades da 0.69.1: mãos sem dedos
- Os dedos em volta das armas saíram de todas (jogadores e Paciente Zero): a mão volta a ser o bloco liso, com o cabo entrando nela.

### Novidades da 0.69: armas do tamanho certo e movimentos novos
- **Proporções**: pistolas, revólver, faca, machado e chave inglesa ficaram maiores e mais grossos; escopetas, sniper e
  fuzis ficaram mais encorpados (a sniper e a bazuca também encurtaram). A giratória, a teleguiada e a granada já estavam na medida. Tudo
  numa tabela só: `Config.ARMA_TAMANHO`. Coldres e bainha acompanham.
- **Mirar** (botão direito): pistolas, revólver, escopetas e fuzis sobem até o olho e a cabeça encosta na arma. Os outros veem.
- **Coice**: as mãos vão para trás e para cima junto com a arma, cada uma com a sua força.
- **Escopeta**: a mão esquerda vai junto com a bomba e, na recarga, busca um cartucho por vez no cinto e empurra por baixo.
- **Faca, machado e granada**: guarda nova, e o corpo inteiro gira no golpe e no arremesso.
- **Parado armado**: pés afastados e fincados. **Recarregando**: a cabeça olha para a arma.
- As contas ficam em `src/shared/MovimentoArma.luau`; o dano, o alcance e os tempos não mudaram.

## Rua do Quartel (0.70.0)
Os dois lados da última rua que faltava. Agora as 6 ruas têm construção.
- **Vila militar** (112 x 76, do lado direito de quem vai para o quartel): murada, portão que abre, guarita e 4 casas por dentro (arrumada, revirada,
  queimada sem telhado na sala e a de quem resistiu, com munição e arma). Quintais, campinho e **caixa-d'água** de 22 de altura
  com escada e arma lá em cima.
- **Campo de evacuação** (110 x 72, em frente): gabiões com arame, triagem, quarentena (ninho grande), barracas, refeitório de
  lona, banheiros, blindado, fardo de paraquedas e o **ônibus**, que dá para entrar. Há um rombo no muro dos fundos.
- **Clube de tiro** (60 x 66): 2 painéis de pistola e uma estante de fuzis que funcionam (pôr e tirar), sala do cofre e estande
  de 5 raias com alvos.
- **Barreira** na rua, antes do quartel: guarita, cancelas erguidas e blocos; sobra uma faixa de 12 para passar com veículo.
- No resto da rua, lojas, casas e predinhos (`FAIXAS` no `BairrosModelo`).
Código: `VilaModelo` (blocos e pontos), `Vila` (monta e liga os suportes). Painel de teste: VILA MILITAR, CAIXA-D'ÁGUA, CAMPO DE
EVACUAÇÃO, CLUBE DE TIRO, BARREIRA DO QUARTEL.

## Miudezas somem de longe (0.71.0)
Das ~95 mil peças do mapa, ~74 mil são enfeite pequeno. Cada cliente deixa de desenhar esses enfeites de longe: miúdos (até 0,6)
além de 90 studs, pequenos (até 1,5) além de 160, médios (até 3) além de 260; no celular, 25% mais perto. Peça que colide, luz e
peça comprida nunca somem; letreiro conta como médio. Enfeite com `fixa = true` no
modelo (antena do quartel, cancelas) também nunca some. Na conta feita fora do jogo, em 6 vistas, sobram 35 a 46% das peças em
512 studs. Só o desenho some: a peça continua na memória e no lugar.
Regra em `Shared/Miudeza`, distâncias em `Config.MIUDEZA_*`, quem faz é `Controllers/MiudezasMundo`. No painel de teste, o botão
MIUDEZAS liga e desliga na hora.

## Texturas da Rua do Quartel (0.72.0)
Quatro texturas neutras novas, tingidas com a cor da peça (`ferramentas/texturas_cartoon.py`, regra em `TexturasRegra`):
`camuflado_tinta` (lona verde-oliva grande: barracas, toldos), `saco_tinta` (juta dos sacos de areia), `gabiao_tinta` (muro de
gabião) e `taco_tinta` (chão de casa e loja). Valem para o mapa todo; o resto da rua já entrava nas regras gerais.

## Texturas nos zumbis (0.73.0)

Zumbi comum, blindado, chefe e o de terno ganham pele podre, roupa rasgada, cabelo em mechas e carne viva, na cor de cada
um. Rosto (olho, dente, boca miúda) continua liso. O de terno usa tecido limpo.

- `Shared/TexturasRegra.zumbi` diz qual peça leva qual textura; `Controllers/TexturasZumbi` aplica, só no cliente.
- Só os mais perto da câmera: até `ZUMBI_TEXTURA_RAIO` (45) studs e `ZUMBI_TEXTURA_MAX` (10) zumbis; no celular, 31 e 5.
- Chefe e zumbi de terno têm preferência na conta. No chefe o desenho cresce junto com o tamanho dele (0.73.1).
- Membro arrancado perde a textura no corpo e leva a dele no pedaço que cai.
- Precisa de "Allow Mesh / Image APIs" ligado, como as outras texturas.

## Texturas nos personagens (0.74.0)

O corpo e as roupas do jogador ganham textura limpa, na cor escolhida: pele quase lisa, malha, jeans, couro e cabelo em
mechas. Rosto, barba rala e cabelo raspado continuam lisos.

- `Shared/TexturasRegra.pessoa` escolhe a textura; `Controllers/TexturasPessoa` aplica, só no cliente, e refaz quando a
  pessoa troca de roupa ou de aparência. Peça escondida por baixo de outra não gasta textura.
- Você sempre, e os outros mais perto da câmera: `PESSOA_TEXTURA_MAX` (8) no PC, 4 no celular.
- Colete, capacete, cinto e mochila continuam com as texturas do `TexturasMundo`.

## Texturas nas motos e nos carros (0.75.0)

- **Moto**: pintura com reflexo, motor de alumínio, cromado, pneu com garra, banco costurado e painel com mostradores.
- **Carro abandonado**: farol, lanterna, grade e calota com desenho próprio; pintura nova nas cores que usavam a chapa
  comum; ferrugem só na barra de baixo da lataria.
- **4x4 do exército**: chapa pintada e gasta também nas peças pequenas. Caminhão e caminhão-tanque usam a mesma regra.
- 0.75.1: caminhões e 4x4 sem ferrugem na grade e no retrovisor; a moldura do baú não usa mais a telha de zinco.
- `Shared/TexturasRegra.veiculo` escolhe; `Controllers/TexturasMundo` aplica. As peças de carro do mapa saem do
  `CarroModelo.colocar` com `carro = true` e viram partes com o nome "Carro".

## Texturas nos móveis e objetos (0.76.0)

- **Móveis**: madeira com veio, chapa pintada, colchão costurado, lençol com dobras, papel com escrita; vale também para portas,
  gavetas, bombas do posto e a madeira e o pano de tamanho de móvel do resto do mapa.
- **Objetos**: itens no chão, nas prateleiras e dentro dos móveis, com desenho miúdo.
- `Shared/TexturasRegra.movel` escolhe; `TexturasMundo.objetoDe` diz o que é móvel e o que é objeto. Peça menor que 0,8 stud só
  ganha textura a até 14 studs; o limite de peças ao mesmo tempo não mudou.

## Tela de entrada e genética (0.77.0)

- **Entrada** (`Controllers/Entrada`): JOGAR, PERSONAGEM, GENÉTICA e os controles. O jogador só nasce ao apertar JOGAR
  (ou sozinho em `ENTRADA_SEGUNDOS`), com `ENTRADA_PROTEGE` segundos de proteção. Quem morre renasce direto.
- **Genética** (tecla N; `Shared/Genetica`, `Systems/Genetica`, `Controllers/Genetica`): 3 genes por jogador, 16 no total, em 5
  raridades (50/27/14/7/2%). Só bônus, somados até 25% (velocidade 10%). Dá para travar genes (+1 rolagem por trava).
- 3 rolagens grátis; +1 por onda sobrevivida e +1 se ela foi limpa. Sorteio, saldo e efeitos são do servidor.
- Salva na chave `FimDoMundo_Genetica_v1`; se não carregar, a genética vale só naquela partida e nada é gravado por cima.

## Interface "Caderno de madeira" (0.78.0)

- Todas as telas em estilo RPG pixelado: moldura de tábua, pergaminho, plaquinhas e ícones, menores no computador.
- `Controllers/FolhaUI` desenha por código uma folha única de 256x256 (EditableImage) com molduras, ícones e letras; `TemaUI` monta
  painéis, botões e barras com ela. Nada de imagem externa.
- Precisa de Game Settings > Security > "Allow Mesh / Image APIs". Sem isso entra o plano B: cores lisas e letra normal.
- Celular: botões de pelo menos 44 px, inventário à direita com as abas na lateral. Detalhes em `NOTAS_INTERFACE.md`.

## Porta-carregadores e limite de armas (0.79.0)

- **Munição no corpo** (`Shared/Bolsos`, `Shared/BolsosModelo`, `Systems/Inventario`): o cinto tem 2 bolsos de pistola e 2 de
  fuzil; o colete tem 3 que servem para os dois. Cabem 15 de 9mm, 10 de .40, 12 de .38, 30 de 7,62 ou 5,56, 8 cartuchos 12.
- Munição vai primeiro para os bolsos e o resto para a mochila. A recarga gasta dos bolsos, que se completam com a mochila. O
  calibre das armas que o jogador tem passa na frente. Foguete e míssil só na mochila.
- Perdeu o cinto ou o colete: a munição vai para os outros bolsos, a mochila ou o chão. Bolso cheio mostra o carregador no corpo.
- **Um lugar, uma arma** (`PorteModelo.lugar`): fuzil 5,56, giratória e teleguiada dividem o lado de fora da mochila; .40 e
  caseira, o coldre de peito. **No máximo 2 armas grandes** nas costas (0.80.0, `Config.ARMAS_COSTAS`; machado, pistolas e
  granadas não contam). Lugar ocupado: não pega. A aba ARMAS mostra os bolsos e tem LARGAR em cada arma.

## Troca rápida de arma e kit num botão (0.81.0)

- **Barra de armas** (`Controllers/BarraArmas`, contas em `Shared/TrocaArma`), no lugar da barra de ferramentas do Roblox:
  **1** arma grande, **2** pistola, **3** faca/machado, **4** granada (de novo: a próxima do mesmo número), **Q** a última, **X** mãos
  livres, **5** kit médico. Controle: LB/RB e seta para a direita. Celular: tocar no espaço.
- Cada espaço mostra balas na arma / de reserva (bolsos + mochila); vermelho = acabou tudo.
- **Kit**: a mão vai ao colete (sem ele: cinto, mochila ou bolso) por `Config.CURA_PEGA` s, tira o item e só então se trata. O botão
  usa o kit; sem kit, a bandagem ou o analgésico. Terminou de se curar, comer ou beber: a arma volta sozinha para a mão.

## Botões e avisos de combate (0.82.0)

- **Celular** (`BotoesCombate`): atirar (segurar = rajada; arrastar o dedo nele gira a câmera), mirar (toque liga/desliga, só com arma que mira), recarregar (amarelo com 30% ou menos), rolar e deitar. Tocar na tela não atira mais. Somem com tela aberta, sentado ou se tratando. A placa grande de munição sai no celular.
- **X na mira** (`AvisosCombate`): branco acertou, amarelo parou no colete, vermelho derrubou. Vale para armas, faca, machado e metralhadora do carro.
- **Balas ao lado da mira** com 30% do pente ou menos (no PC, com a dica do R).
- **Arco vermelho** do lado de onde veio o dano: `Coletes.dano` manda a origem só para quem levou (remote `Dano`).
- **Zumbi derrubado**: `Util/Abate` avisa só quem deu o último golpe (remote `Abate`), com a arma e o nome. Granada, bazuca e teleguiada contam para quem atirou; bomba do posto e tanque explodindo não contam para ninguém.
- PC: o nome da arma aparece ao trocar, com a dica do Q nas primeiras vezes. O kit fica separado das armas na barra.

## Texturas e partículas no que faltava (0.83.0)
- **Texturas** (`Controllers/TexturasMundo`): poço, bancada (com as ferramentas), caixa do colete, caixa de suprimentos caindo, mochilas no chão, colete/capacete que caem, boneco de treino, coldres, granada e foguete no ar, comida/remédio/martelo na mão e as pernas de mesa. Continua liso de propósito o que é miúdo demais (parafuso, letra, carregador no bolso), vidro de lâmpada e Neon.
- **Partículas**: `Controllers/Particulas` solta lasca conforme o material do tiro (madeira, vidro, tijolo, pano, mato; metal segue com faísca). `Controllers/ParticulasMundo` (novo) cuida de rodas, zumbis (nascer, correr, escalar, cair, sumir), portas, rolar/deitar/vasculhar, passo no molhado, folhas no vento, pó dentro de casa, vapor nos bueiros à noite e o baque da caixa de suprimentos.
- Limite: `PARTICULAS_MAX` 240 no PC e `PARTICULAS_MAX_CELULAR` 130; o enfeite para em `PARTICULAS_FUNDO` (45%) do limite, para sobrar para tiro e golpe.

## Escritório e conjunto de apartamentos (0.84.0)

Dois prédios novos na **Rua do Mercado**, frente a frente, depois do shopping e do parque (`CentroModelo`, montados pelo
sistema `Centro`). Dá para entrar em todas as salas, e tudo que tem porta, gaveta ou tampa abre.

- **Edifício Atlas (escritório):** quatro andares e telhado. Térreo com recepção, catracas, café, segurança e
  almoxarifado; 1º com as baias, copa e arquivo; 2º com reunião, RH e servidores; 3º com a presidência, a biblioteca do
  cofre e o acampamento de quem ficou. Sobe pela escada ou pela escada de mão no poço do elevador (até o 1º).
- **Residencial Ipê (apartamentos):** muro, portões, guarita, estacionamento, parquinho, churrasqueira e lavanderia. Bloco A
  com quatro andares e bloco B com três: 14 apartamentos com sala, varanda, cozinha, dois quartos e banheiro, cada um
  num estado (arrumado, revirado, queimado, barricado, de mudança ou ninho).
- **Zumbis e achados:** ninhos nos andares, no pátio e nos telhados; comida nas cozinhas, roupa nos armários, munição
  com quem se barricou, cofres e armas soltas.
- As texturas entram sozinhas, pela mesma regra do resto do mapa.

## Ruas menores, becos, vielas e o supermercado (0.85.0)

- **Ruas menores** (`TravessasModelo`): dois anéis, a 226 e a 575 studs do centro, ligam as 6 ruas grandes, com casas,
  lojinhas, ruínas, terrenos murados, postes com fio e carros largados. As calçadas das ruas grandes abrem nas esquinas.
- **Becos:** um em cada fatia entre duas ruas, em ziguezague pelos fundos dos prédios, com caçamba, varal, quintal de portão
  que abre, escada de mão até a laje e um largo no meio.
- **Vielas:** nove, só a pé ou de moto, das ruas grandes até o largo do beco. As duas do Morro têm escadaria.
- Quem monta é o `BairrosModelo`, por último: o que é novo só ocupa o que está livre (`cabe`/`marca`).
- **Mercadão Pedravale** (`SupermercadoModelo`, sistema `Supermercado`), na Rua do Mercado, ao lado do parque:
  estacionamento, caixas, gôndolas, hortifrúti, padaria, bebidas, congelados, açougue, câmara fria, vestiário,
  gerência com cofre e depósito com doca.
- **O Açougueiro toma conta do mercado:** é o chefe da onda 5 com 65% da vida e três ajudantes. Dorme na frente do açougue,
  não persegue para longe e volta 20 minutos depois de morto (`MINICHEFE` no Config). A barra de vida aparece de perto.

## Parque da Alegria e prateleiras de verdade (0.86.0)
- **Parque da Alegria** (`ParqueModelo`), na Rua do Mercado, no lugar da feira: castelinho de duas torres com ponte e dois
  escorregadores, carrossel, balanços, gangorras, gira-gira, trepa-trepa, bichos de mola, barras, caixa de areia, manilhas,
  amarelinha, fonte, lago com ponte e pedalinhos, bicicletário, mesas, bancos e árvores. Não tem item nem ninho de zumbi.
- **Supermercado:** o que se vê na gôndola, geladeira, freezer, banca, padaria, açougue e estoque é item de verdade
  (`mod.produtos`, sistema `Prateleiras`). E leva 1 e a unidade some da prateleira; lugar vazio enche de novo em
  `Config.PRODUTO_VOLTA` (480 s). Geladeira e freezer precisam estar abertos. Aparece o aviso do produto que a câmera
  está olhando (controller `Prateleiras`). As carcaças dão 2 peças de carne cada.
- **15 itens novos:** pão, macarrão, sardinha, salgadinho, chocolate, banana, laranja, milho, carne, lasanha congelada,
  sorvete, refrigerante, leite, álcool e fita. Álcool e fita têm receitas (bandagem x2, fogueira e kit de reparo mais baratos).

## Rio Tietê (0.87.0)
O rio (`Shared/RioModelo`) corta o mapa de lado a lado no fim da Rua da Fábrica: 68 studs de largura, barranco de concreto
inclinado e 12 studs de água suja de nadar (água do Terrain; o chão do mapa é aberto em `Systems/Mapa`).
- **Travessias:** a ponte da rua (com um buraco na pista da direita), uma passarela de ferro e uma adutora por cima da qual dá para andar.
- **Lado da cidade:** ciclovia, árvores, bancos, capivaras, bocas de esgoto. **Outro lado:** descampado com torres de alta
  tensão, campinho e a ruína do fim da rua, que passou para lá.
- Seis escadas saem da água, e o barranco também dá para subir andando.
- Moto ou viatura vazia que afunda volta para o lugar dela; chamar a moto nadando deixa ela na beira.
- A água não segura tiro, mira nem câmera (`RaycastParams.IgnoreWater`). Medidas em `RuasModelo.RIO`.

## A outra margem (0.88.0)
O lado do mapa depois do rio foi fechado (`Shared/MargemModelo`). A ponte agora chega na **Av. Marginal**, com casas, lojas,
galpões e ruínas dos dois lados (itens e ninhos como nas outras ruas). Em volta, prédios altos e encostados não deixam
sair do mapa; rio abaixo e rio acima, os fundos dos galpões vão até a borda.
- Entre o rio e a avenida continua uma faixa vazia, com o campinho e as torres. A ruína do fim da rua saiu.
- Entulho e zumbi não nascem fora da área fechada; com jogador na outra margem, eles vêm pela Av. Marginal.

## Mapa todo fechado (0.89.0)
Um anel de prédios altos e encostados (`Shared/FechoModelo`) fecha a cidade inteira: passa atrás das ruas menores de fora e
dá a volta no fim das ruas, na favela e no quartel. No rio, duas comportas de ferro tapam a água de lado a lado.
- Entulho e zumbi só nascem do lado de dentro (`FechoModelo.dentro`).
- O enfeite do rio vai só até as comportas.

## Árvores e gramas (0.90.0)
`Shared/PlantasModelo`: três árvores (ipê-amarelo, mangueira e coqueiro) e três gramas (baixa, capim alto e mato com flor),
cada uma saindo um pouco diferente. Só o tronco das árvores colide.
- Estão na beira do rio, na outra margem e nos terrenos vazios da cidade (`plantar`, no `BairrosModelo`: longe de rua, casa,
  beco e viela). A quantidade é a constante `ARVORES, MATO`.
- A grama some de longe junto com as outras miudezas.

## Flamboyant, arbusto e grama no mapa todo (0.91.0)
- `PlantasModelo`: mais uma árvore (flamboyant) e um arbusto com hibisco, plantados junto com o resto (`ARVORES, ARBUSTOS, MATO`).
- O chão do mapa virou gramado. As moitinhas em pé são de cada cliente, só em volta da câmera, com peças reaproveitadas:
  `Shared/GramaModelo` diz onde nasce (nunca em rua, casa, beco ou rio) e `Controllers/GramaMundo` desenha.
- Alcance e quantidade: `GRAMA_*` no `Config` (no celular é menor). No painel, **GRAMA: LIGADA** liga e desliga.

## Bairrinhos no miolo, casas que funcionam e portas lisas (0.92.0)
**Mapa**: os terrenos vazios entre as ruas ganharam seis bairrinhos (`fazerQuadras` em `BairrosModelo`), com casas
soltas, frente de terra batida e hortas com bomba d'água. Só entram onde cabem, sem encostar em rua, beco ou prédio.

**Casas** (sistema `Casas`; os pontos vêm marcados nos modelos por `Moveis.usar`, em qualquer prédio que tenha o móvel):
- Cama: DESCANSAR deita e a vida volta 2 por segundo; andar, sacar arma ou levar dano levanta. Sangrando, com fome ou
  com sede não melhora. Sofá: SENTAR, 0,7 por segundo.
- Torneira: 4 goles por casa, volta um a cada 90 s. Fogão: esquenta a comida da mochila, que mata 1,5x mais fome.
- Luz: acende e apaga. Porta da casa: tecla T, por dentro, tranca; os zumbis precisam de 14 batidas em vez de 5.
- Horta: colhe fruta ou milho e nasce de novo em 5 min. Bomba: água à vontade.
- Sobrado (lote fundo) tem escada e quarto em cima. Números em `Config` (`DESCANSO_*`, `PIA_*`, `COZIDO_VALE`...).

**Portas**: quem anima é o cliente (`PortasSom`, `Deslizar`), liso; o servidor decide e põe a folha no lugar no fim. Vale
para portas, móveis, portas de carro e tampas de bueiro. A porta escolhe o lado livre para não atravessar parede ou móvel.

**Armas e veículos**: guardar a arma ou rolar cancela a recarga; a escopeta não recarrega mais em dobro; recarregando
sentado a peça não flutua; o carregador estendido entra na animação; descer da metralhadora cancela a troca da fita.

## Mapa fechado e mãos no volante (0.93.0)
- `Shared/BlocosModelo`: quarteirões de prédios falsos (maciços, não se entra) em todo espaço que sobrava vazio. Um em cada quatro
  tem uma torre de 62 a 105 studs. Em volta de cada um sobra um corredor de pelo menos 6 studs (as vielas novas), então nenhum
  fecha passagem; espaços pequenos às vezes viram pracinha com árvores. `BairrosModelo.taparVaos` diz o que está ocupado.
- `BairrosModelo.dentro` procura numa grade de 64 studs em vez de olhar todas as áreas. O sorteio de onde nasce zumbi tenta mais vezes.
- Volante: a viatura e os dois caminhões têm a peça `Volante` (junta `JVolante`), girada em `Controllers/Rodas`.
- `Shared/PosesVeiculo` + `AnimCorpo`: quem dirige segura o volante ou o guidão, acompanha o giro e apoia os pés. Os pontos
  são os Attachments `MaoD`, `MaoE`, `PeD`, `PeE`. Com arma na mão, só a esquerda segura.

## Ruas pavimentadas, bocas de lobo e ratos (0.94.0)

- **Chão pavimentado**: o mato entre os prédios e nas vielas novas virou piso de pedra. Continua verde só no parque, nas pracinhas, nos canteiros e na beira do rio.
- **Calçada com meio-fio** em volta de todos os prédios falsos.
- **Postes** nas quinas das vielas; eles e os das ruas grandes e menores acendem de noite (alguns estão queimados).
- **Bocas de lobo** nos dois lados das ruas grandes e menores, com grelha no asfalto, e tampas redondas no chão das vielas.
- **Ratos** que atravessam correndo de uma boca de lobo à outra, de um buraco ao outro nas vielas e nos canos do esgoto. Param para farejar, às vezes vão em fila e disparam quando alguém chega perto. São só enfeite.
- **Entrada mais leve**: a conta que planeja a cidade ficou mais de dez vezes mais rápida e, em cada jogador, é feita aos poucos.

Código: `Shared/BlocosModelo` (`pavimentar`), `Shared/DrenagemModelo`, `Client/Controllers/RatosMundo`. Quantos ratos: `RATOS` e `RATOS_CELULAR` no `Config`.

## Textura nos ratos e nas bocas de lobo (0.95.0)

- **Ratos com textura**: pelo em tufos no corpo, olho nos dois lados da cabeça, escaminhas no rabo e nas orelhas.
- **Bocas de lobo com textura**: laje de concreto manchada de água, ferro gasto na grelha, tijolo molhado no fundo e lodo ao lado. Os buracos dos ratos no esgoto ganharam o mesmo tijolo.

Desenhos em `ferramentas/texturas_cartoon.py` (`lobo_*` e `rato_*`); quem leva qual: `Shared/TexturasRegra` (`LOBO`) e `Controllers/RatosMundo`.

## Compatibilidade com o Roblox (conferida na 0.12.1)
- Os 79 scripts compilam com o compilador do Luau (o mesmo do Roblox) e passam na checagem de tipos `--!strict`;
  nenhum `require` circular; nenhuma API antiga (`wait`/`spawn`/`delay` soltos) nem proibida (`loadstring`,
  `require` por id). O `HttpService` só é usado para `JSONEncode`/`JSONDecode` (não precisa liberar HTTP).
- O `.rbxlx` abre direto no Studio: 1 Script no `ServerScriptService`, 1 LocalScript no `StarterPlayerScripts`, 77
  ModuleScripts, sem nomes repetidos. Nenhum asset externo (os sons são opcionais, em `Config.SOM_*`).
- Os modelos são montados por script quando o servidor liga. Os ~22 mil blocos exportados foram conferidos:
  nenhum com tamanho negativo, zero ou acima de 2048 (o limite de uma Part); os finos são levados ao mínimo de 0,01
  a 0,05 (o Roblox aceita 0,001).
- O mapa todo tem ~20 mil peças: o `Predios.luau` respira um quadro a cada 1.500 (sem "Script timeout" no Studio).
- As rampas (WedgePart) da favela, da estrada e do elevado: o servidor mede uma vez para que lado a WedgePart
  sobe (uma cunha de teste e dois raios) e gira todas certas — não depende de suposição.
- **StreamingEnabled ligado (0.13.0)** no `default.project.json`: cada jogador só recebe o mapa em volta dele
  (raio mínimo 128, alvo 512 studs; `StreamingIntegrityMode = MinimumRadiusPause` pausa o jogador até o lugar
  carregar — o teleporte do painel não cai no vazio; `StreamOutBehavior = Opportunistic` solta o que ficou longe).
  Moto, viatura (com a metralhadora), zumbis, fogueiras e o boneco de treino são `ModelStreamingMode = Atomic`:
  chegam inteiros. O cliente já trata o que não chegou (efeitos de tiro/golpe com a arma de quem está longe, a
  metralhadora de uma viatura longe) e acompanha o que entra e sai pelas tags. Para mudar os raios: Workspace no
  Studio ou o `default.project.json`.

## Jeito rápido (sem instalar nada)

1. Baixe o arquivo **`FimDoMundo.rbxlx`** desta pasta.
2. Abra o **Roblox Studio** → *File → Open from File…* → escolha o `FimDoMundo.rbxlx`.
3. Aperte **Play** (F5).

> Para o visual ficar salvo entre sessões: publique o lugar (*File → Publish to Roblox*) e ligue
> *Game Settings → Security → Enable Studio Access to API Services*. Sem isso o jogo funciona normal,
> só não grava a aparência (aparece um aviso amarelo no Output, é esperado).

## Controles

| A pé | Na moto |
|---|---|
| WASD anda, Espaço pula | **W** acelera, **S** freia e dá ré |
| **E** perto da moto: pilotar | **A/D** curva (a moto inclina) |
| **M** abre/fecha o menu do personagem | **Shift** freio de mão |
| **1, 2, 3…** sacam as armas que você tem (começa só com a faca; o resto se acha pelo mapa) | **E** ou **Espaço** desce |
| **Clique** atira, **R** recarrega | |
| Na caixa de suprimentos: segure **E** colete, **F** capacete, **G** cinto com suspensório | |
| **I** inventário, **E** perto de um item ou mochila: pegar, **H** usa a melhor cura que tiver | |
| **Shift** (segurar) corre; **E** no poço bebe água | |
| **C** rola para o lado que está andando (esquiva; gasta fôlego) | |
| **Z** deita / levanta (rasteja; Espaço também levanta) | |
| **Botão direito** mira (com mira/luneta); **L** lanterna da arma | |
| Com arma: câmera no ombro, **V** troca de ombro, **ALT** (segurar) solta o cursor | |

### Escopeta
Escopeta de bomba em blocos (coronha com fita adesiva, cano com ferrugem). Segurada com **as duas mãos**: o corpo fica de lado (45°) como numa postura de tiro,
mão direita no cabo e esquerda na bomba (`PosesArma.luau`); montado na moto, volta para uma mão. 6 cartuchos, 8 chumbos por tiro,
recarga de um cartucho por vez. Animação: coice, bomba vai e volta cuspindo o cartucho vermelho, arma deita de lado
na recarga. Efeitos em cubos: clarão, fumaça, rastros, poeira ou sangue no impacto.
Três **bonecos de treino** ficam na frente do nascimento: piscam ao levar tiro, desmontam e voltam em 6 s.
### Pistola
Pistola de polímero no estilo Glock em blocos (sem marca): ferrolho com serrilhado, janela de ejeção, massas de mira,
trilho, cabo texturizado. 15 tiros, semiautomática, segurada com as duas mãos (braços esticados convergindo).
Tiro: ferrolho recua, coice curto, clarão, **fumaça em pixels** saindo do cano e da janela e cápsula dourada voando.
Sem munição o ferrolho fica **travado aberto**. **R** troca o carregador (1,8 s, sincronizado entre todos): a arma
inclina, o carregador vazio **cai no chão** com física, a mão esquerda busca outro no cinto, encaixa no cabo e puxa o
ferrolho. Números em `Config.luau` (PISTOLA_*); caminho da mão em `Controllers/EfeitosArma.luau` (CAMINHO).

### Pistola .40 (estilo 1911)
Pistola .40 no estilo 1911 de serviço (como a usada no Brasil), em blocos e sem marca: aço oxidado, cão aparente,
rabo de castor, trava do polegar e retém do ferrolho do lado esquerdo, talas quadriculadas com parafusos, bucha do
cano. 10 tiros, 32 de dano, mais lenta e mais forte que a outra pistola. No tiro o **cão cai** e o ferrolho o
reengatilha. **R** (1,7 s): o carregador cai, a mão traz outro do cinto e encaixa, e — como na 1911 — o **dedão aperta
o retém do ferrolho**, que fecha sozinho (sem puxar). Números em `Config.luau` (P40_*); caminho da mão em
`EfeitosArma.luau` (PISTOLAS.pistola40).

### Granada
Granada de mão "abacaxi" em blocos: corpo verde-oliva em gomos, faixa amarela, espoleta de metal, colher e argola.
3 no bolso, volta uma a cada 30 s. Segurando a granada, um **arco de pontinhos** mostra onde ela vai cair (até 70 studs).
**Clique**: a mão esquerda arranca o pino (a argola cai no chão), o braço vai para trás da cabeça e joga por cima; a
colher salta e a granada quica pelo chão. **Explode 3 s depois**: clarão, bola de fogo em cubos, anel de poeira, terra
voando, fumaça preta e marca queimada no chão, com tremor de câmera para quem está perto. Dano 160 no centro caindo até
0 a 16 studs, empurra quem sobrevive e os zumbis que morrem se desmontam voando; parede no meio protege. Cuidado: pega
em você também, e se morrer ou guardar com o pino puxado ela cai no seu pé. Números em `Config.luau` (GRANADA_*).

### Colete balístico
Porta-placas em blocos vestido por cima da camiseta: verde-oliva gasto, três porta-carregadores coiote, fitas MOLLE,
emblema de primeiros socorros, torniquete, alças de ombro, faixa lateral com fivela, alça de arrasto e bolsa nas costas.
Pegue na **caixa de suprimentos** verde ao lado do nascimento (chegue perto e **segure E**; outro só depois de 40 s).
Todo dano em jogador passa pelo colete (`Coletes.dano`): ele segura 80% das balas que pegam **no tronco** (cabeça,
braços e pernas passam direto), 60% de mordida e facada e 50% de explosão, gastando durabilidade (100). Cada bala
segurada faz faísca e deixa um **furo** no colete; estilhaço de granada deixa três. Quando a durabilidade acaba, ele
solta e **cai no chão**. HUD no canto de cima à esquerda com a barra do colete. Números em `Config.luau` (COLETE_*).

### Capacete
Capacete balístico em blocos: casco verde-oliva em degraus com capa e elástico (tiras de pano enfiadas), recorte das
orelhas, trilhos laterais, óculos de proteção âmbar na frente, jugular com queixeira e fita com tipo sanguíneo atrás.
Na mesma caixa de suprimentos: **segure F** (outro só depois de 40 s). Agora **tiro na cabeça faz 1,5x o dano** (em
zumbi também); com capacete, 70% da bala na cabeça fica no casco e ainda segura 25% da explosão que o colete deixou
passar. Durabilidade 60. Cada bala deixa um raspão com amassado no casco; quando acaba, ele **salta da cabeça** e cai.
Aparece embaixo da barra do colete no HUD. Números em `Config.luau` (CAPACETE_* e TIRO_CABECA).

### Inventário e mochila
Todo personagem nasce com um **inventário de 6 espaços** e um kit (1 bandagem e 1 lata de feijão). Cada espaço guarda
uma pilha de um item: sucata (até 25), pano (15), lata de feijão (5), bandagem (5) e granada (3). Sucata e pano são
**material**; lata, bandagem e granada dá para **usar**. **I** (ou o botão da mochila no canto esquerdo) abre a tela:
clique num item para **USAR** ou **LARGAR** (a pilha cai no chão na sua frente). **H** usa a melhor cura que
você tiver (veja "Vida e cura"); a granada põe mais uma no bolso (tecla 8).
Os itens ficam em pilhas espalhadas pelo mapa (umas perto do nascimento): **segure E** para pegar o que couber — se não
couber tudo, o resto fica no chão. Pilha pega volta a nascer em outro lugar; zumbi morto às vezes deixa alguma coisa.
A **mochila** é um item achado no chão (uma perto do nascimento, mais umas pelo mapa): pegar ela não dá nada além
dela mesma — vai para as costas (por cima do colete, se tiver) e o inventário ganha **+8 espaços** (de 6 para 14).
Os espaços da mochila aparecem trancados na tela enquanto você não tiver uma. Morreu: perde a mochila e o inventário
(renasce com o kit). Tudo é decidido no servidor. Números em `Config.luau` (INVENTARIO_*, MOCHILA_*, LOOT_*).

### Armas: onde prender, mão presa e saque
Nenhuma arma vai no inventário, e **só a faca é item inicial** (na bainha da coxa esquerda). As outras armas se
**acham pelo mapa** (segurar E; uma Glock, um fuzil e um machado perto do nascimento) e só ficam guardadas no corpo
se o personagem tiver **onde prender**:

| Arma | Prende em | Onde fica |
|---|---|---|
| Faca | sempre | bainha na coxa esquerda |
| Glock | cinto com suspensório | coldre de perna (direita) |
| Pistola .40 / revólver | colete ou suspensório | coldres de peito |
| Granadas | cinto ou colete | penduradas no quadril esquerdo |
| Fuzil / escopeta | mochila ou colete | laterais da mochila / em X nas costas |
| Machado | mochila ou suspensório | por fora da mochila / em pé nas costas |

**Sem onde prender, a arma fica PRESA NA MÃO DIREITA**: não dá para guardar nem trocar de arma (as outras somem da
barra) até achar o equipamento — aí ela vai para o corpo sozinha. Com a mão presa, não dá para pegar outra arma que
também não tenha onde prender ("MÃOS OCUPADAS"). Perdeu o equipamento (o colete quebrou): o que estava preso nele vai
para a mão, se estiver livre, ou **cai no chão**. Morreu: as armas (menos a faca) ficam no chão onde caiu. Granada
achada ou feita no craft segue a mesma regra (o bolso de granadas não se enche mais sozinho).
Cada arma presa no corpo tem seu **saque**: a mão vai até onde ela está, pega (só aí ela some de lá e aparece na
mão) e traz até a posição de uso; durante o saque não atira. Regras e vagas em `Shared/PorteModelo.luau`; armas no
mapa em `Config.luau` (ARMAS_NO_MAPA, ARMAS_PERTO, ARMA_VOLTA).

### Fuzil 5,56 (estilo IA2)
Fuzil 5,56 no estilo do IA2 brasileiro, em blocos e sem marca: polímero preto, trilho em cima em todo o comprimento,
guarda-mão curto com trilhos e furos, coronha esqueletada rebatível, alça e massa de mira rebatíveis, quebra-chama,
carregador curvo de 30, alavanca de manejo do lado esquerdo, fita verde e bandoleira de paracord. Automático
(750 tiros/min), um pouco menos dano e mais precisão que o AK; usa **munição 5,56** (caixinhas pelo mapa ou 5 sucata
na bancada = 10). Mesma empunhadura e mesma animação de troca de carregador do AK. Prende na **mochila** (atravessado
por fora) ou no **colete** (em pé no meio das costas, por cima do X). Tem todos os encaixes de acessório (mira, cano,
lanterna, empunhadura, carregador). Números em `Config.luau` (IA2_*); modelo em `Shared/IA2Modelo.luau`.

### Munição
Recarga **gasta munição do inventário**: cada arma usa um calibre — Glock **9mm**, pistola .40 **.40**, revólver
**.38**, fuzil AK **7,62**, fuzil 5,56 **5,56** e escopeta **calibre 12**. A troca de carregador completa o que falta com o que tiver; escopeta
e revólver põem um cartucho por vez enquanto tiver. Sem munição do calibre, não recarrega ("SEM MUNIÇÃO 9MM").
A munição vem em caixinhas pelo mapa (umas de 9mm e 7,62 perto do nascimento) e se faz na bancada (9mm x10: 4 sucata;
7,62 x10: 6 sucata; calibre 12 x5: 3 sucata + 1 pano). Arma achada vem com o carregador entre 30% e 100%; arma que
cai de alguém guarda as balas que tinha. O HUD mostra `balas/capacidade +reserva CALIBRE`.
Calibres em `Config.luau` (MUNICAO, NOME_CALIBRE, ARMA_ACHADA_CARGA).

### Acessórios das armas
Cada arma de fogo tem **encaixes** e cada acessório vai num encaixe (aparece em blocos na arma, na mão e guardada
no corpo, e cai junto se a arma cair):

| Acessório | Encaixe | Efeito | Em quais armas |
|---|---|---|---|
| Mira de ponto vermelho | mira | -35% de espalhamento; botão direito aproxima um pouco | todas de fogo |
| Luneta | mira | -50% de espalhamento; botão direito dá zoom | todas menos a escopeta |
| Silenciador | cano | quase sem barulho e sem clarão (zumbis longe não escutam); -10% de dano, menos coice | Glock, .40, fuzil |
| Lanterna | lanterna | **L** acende/apaga (todo mundo vê a luz) | todas de fogo |
| Empunhadura frontal | empunhadura | -40% de coice, -15% de espalhamento | fuzil |
| Carregador estendido | carregador | +50% de balas | Glock, .40, fuzil |

Tiro faz **barulho**: zumbis num raio de 110 studs escutam, ficam bravos e vão até de onde veio (com silenciador,
só 15). Acessórios se acham pelo mapa (miras são raras) e alguns se fazem na bancada (silenciador 6 sucata + 3 pano,
lanterna e empunhadura 3 sucata + 1 pano, carregador estendido 7 sucata). Para instalar: **I** → aba **ARMAS**,
clique no encaixe vazio (põe o primeiro acessório do inventário que serve) ou no cheio (tira e devolve ao inventário).
Geometria e encaixes em `Shared/Acessorios.luau`; instalar/tirar em `Systems/Oficina.luau`.

### Fome, sede e cansaço
- **Fome** (barra laranja, à esquerda da sede): cai com o tempo (100 → 0 em 15 min; correndo, 1,5x). Abaixo de
  25 o fôlego volta pela metade; zerada, perde 0,5 de vida por segundo. Comidas (achadas pelo mapa, usar no
  inventário): **lata de feijão** +35, **pacote de bolacha** +22 (mas é salgada: sede -5), **barra de cereal** +15
  e **maçã** +12 (e sede +8). Animação: guarda a arma, leva a comida à boca, dá 3 mordidas (a comida vai
  diminuindo e caem migalhas) e mastiga; o efeito vem no fim. Números em `Config.luau` (FOME_*, COMER_TEMPO) e em
  `Itens.luau` (campos fome/sede).
- **Sede** (barra azul em cima, no meio): cai com o tempo (100 → 0 em 10 min; correndo, o dobro). Abaixo de 25
  as bordas da tela escurecem e o fôlego volta pela metade; zerada, perde 1 de vida por segundo. Para beber:
  **garrafa d'água** (achada pelo mapa, usar no inventário: +45) ou o **poço** ao lado do nascimento (segurar E:
  enche tudo). Animação: guarda a arma, leva a garrafa (ou a caneca do poço) à boca, inclina a cabeça e dá goladas.
- **Fôlego/cansaço** (barra amarela): **segure Shift para correr** (24 de velocidade, tronco inclinado); correr e
  pular gastam fôlego. Acabou: fica **cansado** (anda devagar), ofegando com fumacinha de respiração; parado e sem
  arma, curva o corpo com as mãos nas coxas. Volta a correr com 35 de fôlego. A "trava do mouse" no Shift foi
  desligada para o Shift ser de correr. Números em `Config.luau` (SEDE_*, FOLEGO_*, CORRER_VEL…).

### Vida e cura
- **Sem regeneração do Roblox.** A vida só volta sozinha **devagar (0,25/s) e até 60**, e só se fome e sede estiverem
  acima de 40, sem sangrar e sem levar dano há 12 s. Na barra de **VIDA** (coração, à esquerda da fome) uma marca
  branca mostra até onde ela volta sozinha; o resto só com item. A barra de vida padrão do Roblox fica escondida.
- **Sangramento:** golpe, tiro, mordida ou explosão que passa do colete (6+ de dano) pode abrir uma ferida: **leve**
  (perde 0,5/s, fecha sozinha em 45 s) ou **forte** se o dano foi grande (22+: perde 1,4/s e não fecha sozinha).
  O sangue pinga do corpo e mancha o chão (some devagar); o HUD mostra SANGRANDO / SANGRANDO MUITO!.
- **Cura** (usar no inventário ou **H**, que escolhe sozinho: sangrando muito → kit; sangrando → bandagem):
  - **Bandagem** (2 panos): 3 s enfaixando, +25, estanca ferida leve (a forte vira leve). Animação: o braço esquerdo
    vai para a frente e a mão direita dá voltas com o rolo, que vai acabando.
  - **Analgésico** (frasco laranja, achado pelo mapa): engole em 1,4 s e a vida sobe devagar, +30 em 30 s. Não estanca.
  - **Kit de primeiros socorros** (bolsa verde com cruz branca; mapa ou bancada: 2 bandagens + 1 analgésico +
    2 panos): 6 s se tratando, +70 e estanca qualquer ferida. Animação: segura a bolsa aberta e aplica no braço.
  - Enquanto se trata, guarda a arma (a arma presa na mão espera acabar) e anda devagar; cada bandagem/kit deixa uma
    atadura no braço (até 3).
- **Feedback:** levou dano de uma vez, a tela pisca vermelho. Abaixo de 25 de vida: **manca** (corpo cai para um lado
  a cada passo, não corre), as bordas da tela pulsam vermelho no ritmo do coração e a cor da tela some.
- Tudo no servidor (`Systems/Vida.luau`); números em `Config.luau` (VIDA_*, SANGRAMENTO_*, BANDAGEM_*, REMEDIO_*, KIT_*).

### Infecção do zumbi
- **Mordida infecta:** mordida de zumbi que passa do colete (4+ de dano) tem **30%** de chance de infectar; fica a
  marca da mordida com os dentes no braço ou no ombro. Já infectado, cada mordida nova piora +12.
- **Piora sozinha** (0 → 100% em 10 min), em estágios (barra verde com vírus embaixo da vida, só aparece infectado):
  1. **Incubação** (0–30%): só a marca. Dá para **limpar a mordida com o kit de primeiros socorros** até 15%.
  2. **Febre** (30–60%): sede cai 1,5x, a vida não volta sozinha, tontura (a câmera balança) e tela esverdeada.
  3. **Grave** (60–90%): tosse a cada 10–16 s (curva o corpo com a mão na boca, perde 2 de vida), fôlego volta pela
     metade, veias escuras nos braços e no pescoço, visão turva.
  4. **Terminal** (90–100%): perde 0,6 de vida por segundo, tremendo, tudo mais verde e turvo. Em 100% morre.
- **Quem morre infectado (de qualquer jeito) levanta como zumbi**: o corpo some e no lugar levanta um "Zumbi
  <nome do jogador>", com a pele dele esverdeada e a calça dele, que vai atrás de quem estiver perto.
- **Remédios** (usar no inventário):
  - **Antibiótico** (cartela, achado pelo mapa): a infecção **para de piorar por 3 min** e baixa 10%. Não cura.
  - **Soro antiviral** (seringa com líquido verde, raro): injeta no braço e **cura**. Às vezes (35%) o
    **brutamontes** morto deixa um.
  - **Kit de primeiros socorros**: limpa a mordida e cura só no comecinho (até 15%); depois, só soro. **H** usa o
    kit sozinho se a mordida ainda dá para limpar.
- Tudo no servidor (`Systems/Infeccao.luau`); números em `Config.luau` (INFECCAO_*, ANTIBIOTICO_*, SORO_*).

### Viatura 4x4 (2 na frente, 4 sentados atrás e espaço para ir em pé)
Viatura do exército em blocos, no estilo das utilitárias militares brasileiras e **sem toldo** (sem marca e sem
emblema): cabine simples aberta (motorista + 1), para-brisa de moldura em pé, santantônio, carroceria comprida com dois
bancos de madeira um de frente para o outro e espaço livre atrás para ir em pé (com corrimão), para-choque com guincho e ganchos, grade nos faróis, pneus de terreno, estepe, galões, pá e
picareta, antena e lama (`Shared/ViaturaModelo.luau`, montada por `Systems/Viaturas.luau`).
- **Lugares:** motorista + 1 na cabine e **4 sentados na carroceria**; atrás deles sobra piso para **ir em pé** (o
  piso e as laterais colidem, então quem está em pé vai junto com ela andando). **E** perto dela dirige; **F** senta
  no lugar livre mais perto; **G** sobe em pé na carroceria; Espaço desce. Lá atrás dá para atirar sentado ou em pé.
- **Dirigir:** igual à moto (W/S, A/D, Shift freio, velocímetro), mas mais pesada: até ~52 km/h, acelera e vira
  menos, não inclina. Atropela zumbi com mais força e quase não perde velocidade; as 4 rodas giram e as da frente
  viram; faróis acendem à noite.
- Ficam **3 viaturas paradas pelo mapa** (`Config.VIATURAS_NO_MAPA`), de qualquer um; se cair do mapa vazia, volta
  para o lugar. Números em `Config.luau` (VIATURA_*).

### Roupas, temperatura e clima
**15 roupas achadas pelo mapa** (pilhas no chão e às vezes de zumbi), em blocos e vestidas por cima do personagem
(`Shared/RoupaModelo.luau`, `Systems/Roupas.luau`). **USAR** no inventário veste; a que estava no lugar volta para o
inventário. A aba **ROUPAS** do inventário mostra o que está vestido em cada lugar, a função e o total, com **TIRAR**.
Morreu: as roupas caem no chão.

| Lugar | Peça | Função |
|---|---|---|
| Camisa | Camiseta de algodão | calor +1 |
| | Camisa de manga longa (proteção solar) | calor +2, frio +1 |
| | Camisa tática de combate | frio +1, defesa 6%, bolsos +1 |
| Jaqueta | Moletom com capuz | frio +2, calor -1 |
| | Jaqueta de couro | frio +2, **defesa 15%**, calor -1 |
| | Parka de inverno (gola de pelo) | **frio +4**, bolsos +2, defesa 5%, calor -2 |
| | Jaqueta de campanha camuflada | frio +2, bolsos +2, defesa 6%, calor -1 |
| | Capa de chuva com capuz | segura 85% da chuva, frio +1, calor -1 |
| Calça | Calça leve de tactel | calor +1 |
| | Calça jeans | frio +1, defesa 5% |
| | Calça cargo tática | **bolsos +2**, frio +1, defesa 5% |
| | Calça térmica de neve | frio +2, calor -1 |
| Calçado | Tênis de corrida | **velocidade +2**, gasta 15% menos fôlego, calor +1 |
| | Coturno | frio +1, defesa 6%, gasta 5% menos fôlego |
| | Bota de neve forrada | frio +2, calor -1, velocidade -1 |

- **Defesa:** parte das **mordidas e cortes** que a roupa segura antes do colete (no máximo 35%) — menos dano e menos
  chance de infecção. **Bolsos:** espaços a mais no inventário (até +5; se tirar e não couber, o que sobra cai no chão).
- **Temperatura** (termômetro no HUD, embaixo da fome): segue o relógio — ~32°C às 14h, ~4°C às 2h. Acima de 25°C vira
  **calor** e abaixo de 13°C vira **frio** (1 nível a cada 2,5°C), menos a proteção da roupa; **embaixo de um teto**
  (prédio, farmácia) conta 1,5 nível a menos.
  - Calor: sede cai mais rápido; 2+: fôlego volta devagar e a vida não volta sozinha; o personagem sua e a tela
    amarela; acima de 3,5: **insolação** (perde vida).
  - Frio: fome cai mais rápido e a respiração solta fumaça; 2+: treme abraçado, anda mais devagar, a vida não volta,
    bordas de gelo na tela; acima de 3,5: **hipotermia** (perde vida).
- Números em `Config.luau` (CALOR_*, FRIO_*, CLIMA_*, ROUPA_DEFESA_MAX) e em `RoupaModelo.luau` (cada peça).

### Chuva e tempo
O céu muda sozinho entre **limpo, nublado, chuva, tempestade e neblina** (cada um dura uns minutos e passa para o
próximo com chances; a mudança é aos poucos). Nome do tempo e vento embaixo do relógio. Decidido no servidor
(`Systems/Tempo.luau`); o visual é do cliente (`Controllers/Chuva.luau`).
- **Visual:** gotas em blocos caindo em volta da câmera, inclinadas pelo vento, que param no teto (embaixo de um prédio
  não chove) e respingam; poças espelhadas que aparecem com o chão molhado e secam depois; gotas escorrendo na tela;
  nuvens escurecem e acinzentam o céu; neblina engrossa a atmosfera. Na **tempestade**, **raios** em zigue-zague com
  galhos, clarão, marca queimada e o tranco do trovão chegando depois (sons opcionais em `Config.SOM_CHUVA/SOM_TROVAO`).
- **Molhado** (barra azul no HUD): na chuva, sem teto, molha; fora dela seca (mais rápido no calor e no abrigo).
  Molhado sente **mais frio** (até +1,5 nível) e a chuva baixa a temperatura em até 6°C. Roupas seguram a chuva:
  **capa de chuva com capuz** (nova, 85%), parka 55%, jaqueta camuflada 35%, couro 30%. Quem está molhado pinga.
- **Beber água da chuva:** parado na chuva forte, sem teto, a sede volta aos poucos.
- **Zumbis:** a chuva **abafa os tiros** (escutam até 40% mais perto) e na **neblina enxergam 40% menos**.
- **Pista molhada:** moto e viatura freiam, aceleram e viram pior.
- **Raio:** cai perto de algum jogador; quem estiver a menos de 6 studs (jogador ou zumbi) leva 45 de dano e é jogado.
  O trovão chama os zumbis.
- Painel de teste → MUNDO → TEMPO: LIMPO / CHUVA / TEMPESTADE / NEBLINA. Números em `Config.luau` (CHUVA_*, MOLHAR,
  SECAR, MOLHADO_FRIO, BEBER_CHUVA, RAIO_*, TEMPO_PRIMEIRA_TROCA).

### Fogueira para se aquecer
Decidida no servidor (`Systems/Fogueiras.luau`); as chamas são do cliente (`Controllers/Fogueiras.luau`); modelo em
blocos em `Shared/FogueiraModelo.luau` (anel de 10 pedras, toras em pirâmide, cinza e brasas).
- **Lenha** (material novo, achada no loot). **Kit de fogueira**: craft sem bancada, **4 lenha + 1 pano**.
- **USAR o kit** no inventário monta a fogueira acesa uns passos à frente, em chão reto (fora do veículo). Cada jogador
  tem no máximo 2; montar a terceira some com a mais velha. Uma fogueira a menos de 5 studs de outra não pode.
- **Pôr lenha** (segurar E perto): gasta 1 lenha e dá +2 min de fogo (máx. 10 min); também reacende a brasa.
- **Queima sozinha:** chuva sem teto em cima gasta mais rápido; tempestade forte apaga logo. Apagada, fica a brasa
  com fumaça por 2 min e depois some.
- **Calor:** até 14 studs, quanto mais perto e mais forte o fogo, mais o frio cai (até 3,5 níveis: tira até a
  hipotermia da madrugada). A roupa molhada **seca** rápido perto do fogo. No HUD o termômetro mostra **AQUECENDO**.
- **Mãos pro fogo:** perto, parado e sem arma na mão, o personagem estende as mãos pro fogo e esfrega.
- **Visual:** chamas Neon que tremem e se inclinam com o vento, luz laranja piscando com sombra, fagulhas subindo e
  fumaça levada pelo vento. Pouca lenha = fogo baixo.
- **Perigo:** pisar dentro queima (jogador e zumbi). À noite a luz **chama os zumbis** de perto (a cada ~8 s).
- **Acampamento:** ao lado do nascimento tem uma fogueira que nunca apaga (e não chama zumbi).
- Painel de teste → IR PARA → FOGUEIRA DO ACAMPAMENTO; ITENS → LENHA / KIT DE FOGUEIRA. Números em `Config.luau`
  (FOGUEIRA_*).

### Metralhadora de reparo (item que se instala na viatura)
Metralhadora 7,62 em blocos (sem marca), **item separado** (`Shared/MetralhadoraModelo.luau`, `Systems/Metralhadoras.luau`,
`Controllers/Metralhadora.luau`): cano longo com aletas e quebra-chama, alça de transporte, manoplas duplas com gatilho
borboleta, caixa de munição verde do lado esquerdo e a fita entrando pela bandeja.
- **Achar:** uma fica no chão perto da viatura da rua dos prédios (volta 5 min depois de pegarem); no painel de teste
  ela está em ITENS.
- **Instalar:** usar o item perto de uma viatura, ou **T** no aviso dela. Ela vai para um **anel giratório** sobre 4
  colunas em cima da carroceria, com escudo de aço. Segurar **Y** tira de volta (o que sobrou na fita volta como 7,62).
- **Atirar:** **T** sobe no anel — o atirador fica **em pé no meio**, gira o corpo com a arma e segura as manoplas. Mira
  com o mouse (o anel gira com limite de velocidade; levanta 34° e abaixa 15°), **segure o clique** para atirar
  (~660 tiros/min, 26 de dano), **R** troca a fita de 100 tiros gastando **munição 7,62** do seu inventário, Espaço
  desce. HUD com a fita e a reserva.
- **Animação:** a cada tiro o cano recua, a fita anda um cartucho, sai clarão com luz, fumaça, traçante a cada 3,
  impacto (sangue, faísca no colete ou poeira), **as cápsulas caem por baixo e os elos saem pela direita** e ficam um
  tempo no piso; na troca de fita a tampa abre e a fita volta para a caixa. Barulho alto (zumbis de longe vêm).
- O servidor decide tudo (cadência, munição, raios a partir da boca do cano); o atirador só manda a mira e o gatilho.
  Números em `Config.luau` (METRALHADORA_*).

### Elevado (viaduto da cidade)
O elevado passa por cima da rua x = -130, de sul a norte (`Shared/ViadutoModelo.luau`, montado pelo
`Systems/Predios.luau`). São ~300 peças.
- Tabuleiro de 18 de largura a **14 de altura**, de z = -250 a 100, com uma **rampa** (WedgePart) de 40 em cada ponta
  descendo para a própria rua. As ruas z = -105, -55 e 55 passam por baixo; os **pilares em T** ficam no meio da rua e
  fora dos cruzamentos (a rua de baixo continua com as duas mãos livres), pichados e manchados.
- Em cima: faixa amarela, faixas de borda, juntas de dilatação, mureta de concreto, postes altos, carros largados (um
  atravessado, com loot), o **ônibus que furou a mureta** e ficou com metade para fora (loot) e o pórtico verde
  **CENTRO**.
- O **vão entre z = 10 e 35 desabou**: caiu inclinado, uma ponta na rua e a outra presa lá em cima — virou uma
  rampa para subir no elevado pelo meio (carro esmagado embaixo com loot, vergalhões, entulho). Do outro lado ficou a
  beirada quebrada.
- **Embaixo do elevado:** o acampamento de quem morava ali (barracas de lona, colchões, papelão, tambor de fogo,
  carrinho de supermercado, varal entre os pilares) com 2 loots.
- Painel de teste → IR PARA → ELEVADO (EM CIMA) / EMBAIXO DO ELEVADO.

### Estrada saindo da cidade (BR 101)
A rodovia continua a avenida z = -55 para o leste, de x = 340 até a beira do mapa (680 studs)
(`Shared/EstradaModelo.luau`, montada pelo `Systems/Predios.luau`). São ~1.200 peças.
- **Pista de 26:** 2 faixas para cada lado (o lado +Z é o de saída), faixa amarela dupla, faixas tracejadas,
  acostamento, buracos e rachaduras, defensas metálicas em uns trechos, capim seco dos lados.
- **A fuga:** o **engarrafamento** nas faixas de saída (carros batidos, queimados, de porta aberta, uma ambulância,
  um ônibus; às vezes loot largado do lado) até a **barreira do exército** — blocos de concreto em toda a pista menos
  uma passagem na contramão, sacos de areia, contêiner, guarita, barracas e caixotes militares com loot.
- **Viaduto** sobre a **linha de trem**: rampas de 40 (WedgePart), tabuleiro a 10 de altura, pilares, guarda-corpo. A
  metade da contramão desabou em cima dos trilhos (dá para passar pela outra metade). O trem parado embaixo, com um
  vagão descarrilado (loot do lado).
- **Caminhão tombado** atravessado na contramão (carga espalhada, loot), **cratera** de explosão e o **pedágio**
  (cobertura com o letreiro PEDAGIO, cabines, cancelas inteira/levantada/quebrada, loot na cabine).
- Pórtico verde **BR 101** na saída e **CIDADE** na volta, marcos de km, outdoor rasgado, torres de transmissão com
  os cabos, postes de telefone, cerca de pasto e árvores secas.
- Painel de teste → IR PARA → ESTRADA (SAÍDA) / ESTRADA: VIADUTO / ESTRADA: PEDÁGIO.

### Favela no morro
Ao norte da cidade (`Shared/FavelaModelo.luau`, montada pelo `Systems/Predios.luau` como os outros prédios; o meio do
morro fica em (0, 330)). A rua x = 35 da cidade continua como a **rua de subida**. São ~4.800 peças.
- **O morro:** patamares de terra de 5 studs numa grade de células de 12 x 12, mais altos no meio (o topo fica a 40).
- **Becos** a cada 4 células (colunas subindo e linhas cortando o morro): chão de cimento, **escadaria** de degraus de
  1 stud entre os patamares e, nos cruzamentos, o poste de concreto com transformador e o emaranhado de fios (o gato).
- **Rua de subida:** rampas (WedgePart) de 5 de altura em 12 de comprimento — dá para subir de moto e de viatura.
  (A WedgePart sobe para o lado +Z dela; se no Studio alguma rampa aparecer virada, é só trocar o giro em
  `Predios.luau`.)
- **Casas** grudadas de 1 a 3 andares (6 studs cada): tijolo aparente ou reboco pintado, porta de ferro, janela com
  grade, pichação, laje com caixa d'água azul, antena, parabólica, varal com roupa, andar por terminar (colunas com
  vergalhão), escada externa de concreto até a laje. Umas casas estão **abertas** (dá para entrar; às vezes tem loot)
  e às vezes tem loot nas lajes.
- **Lugares:** campinho de terra no topo (traves, linhas, a bola), igrejinha com cruz, vitrais e bancos, bar aberto
  para a rua (balcão, geladeira, mesas de plástico, letreiro BAR) e, na entrada, barricada de pneus, carro queimado
  e MORRO pintado no muro. Zumbis não nascem dentro do morro (ele é sólido); a horda sobe atrás de você.
- Painel de teste → IR PARA → FAVELA (PÉ DO MORRO) / FAVELA (CAMPINHO NO TOPO).

### Ruas e quarteirões da cidade
A cidade em volta do nascimento (`Shared/CidadeModelo.luau`, montada pelo `Systems/Predios.luau`): uma malha de 12 ruas
(x = -300, -130, -35, 35, 130, 310 e z = -300, -200, -105, -55, 55, 150) encaixada nos prédios que já existiam. Fora
dela continua a terra arrasada. São ~5.000 peças (as miudezas não colidem).
- **Ruas:** asfalto de 14 com a faixa amarela no meio, buracos, remendos, rachaduras e bueiros; calçada de 3 em volta
  de cada quarteirão (0,4 de altura); faixa de pedestre e semáforo apagado nos cruzamentos do centro; placa de rua em
  todo cruzamento; postes (uns caídos atravessados), hidrantes, sacos de lixo, árvores secas, pontos de ônibus.
- **Carros largados:** na pista, em fila, uns batidos de lado, uns queimados, uma viatura de polícia de vez em quando
  e um ônibus atravessado. Barreira do exército com sacos de areia na rua dos prédios, perto da viatura.
- **Quarteirões:** lotes em volta da borda, virados para a rua — **casa** (muro com portão, telhado de telha ou laje
  com caixa d'água), **loja** (vitrine, toldo, placa, porta de enrolar), **predinho** de 3 a 5 andares (janelas,
  algumas tapadas), **ruína** (paredes quebradas, dá para entrar, às vezes tem loot) e **terreno baldio** (cerca,
  pneus, carcaça de carro, às vezes loot). Um **posto de gasolina** com loot na lojinha.
- **Praça** no quarteirão do nascimento (o acampamento continua igual) e **parque** ao norte (parquinho, estátua,
  lago seco).
- A **torre tombada** caiu atravessada na rua de x = 130 e o **shopping** recuou: o estacionamento dá na rua dos
  prédios. Loot, armas, mochilas e zumbis não nascem dentro das casas (`PredioModelo.dentro` conhece os lotes).
- Painel de teste → IR PARA → CENTRO (AVENIDA) / PARQUE.

### Prédios caídos para entrar (hotel, torre tombada e shopping)
Ruínas grandes e ocas, com andares, escadas, buracos e loot (`Shared/RuinaModelo.luau`; montadas pelo
`Systems/Predios.luau`; o loot volta `LOOT_VOLTA` s depois de pego). Tudo com folga para a câmera de 3ª pessoa:
andares de 12 a 14 studs, corredores de 8 a 20, portas de 4 x 9, escadas em U com lances de 6 de largura e degraus de
1 stud (mureta e corrimão no meio, o número do andar pintado). Detalhes em pixel em tudo. Ficam longe da rua dos
prédios: hotel (210, -150), torre (181, -25) e shopping (-215, -185). Juntas são umas 6.400 peças (as miudezas são
enfeite: não colidem nem fazem sombra).
- **Hotel desabado (8 andares de 14):** corredor com carpete de losangos, rodapé, faixa de papel de parede,
  luminárias (umas penduradas pelo fio), extintor, porta do elevador forçada e placa de saída. Quartos de 12: cama
  de casal com travesseiros e colcha, criado-mudo com abajur, rack com a TV trincada, armário em pé ou tombado,
  tapete, quadro, cortinas e uma sacada em cada quarto da frente. Saguão com piso xadrez, recepção (computador,
  campainha, quadro de chaves), sofás, colunas, vasos, o lustre caído e a porta giratória quebrada. Do 3º andar para
  cima a metade direita caiu em degraus (vergalhões, lajes penduradas para subir, fios, móveis que caíram) e virou
  um **morro de entulho** até o terraço do 3º (y = 28) — sobe e entra pela beirada. A escada vai até o telhado.
- **Torre tombada (10 andares de 14 deitados, 140 de comprido, seção de 28 x 28):** as lajes viraram paredes com um
  buraco de passagem de 10 x 10 (ladrilhos de um lado, luminária do outro), as janelas viraram claraboias e vãos
  deitados (a fileira de baixo dá para pular para dentro), as sacadas viraram aletas. Móveis caídos (cama de lado,
  geladeira deitada, mesa de pernas para cima, sofá virado, armário, TV), **mezaninos** (sobe pelo armário em pé),
  canos e fios. Toco da base com **SOS** pichado e entulho em degraus até a laje; marca do arrasto, carro esmagado
  e poste torto do lado.
- **Shopping desabado (3 pisos de 12):** átrio de 32 x 24 com **duas** escadas até o telhado, guarda-corpo, fonte
  seca com árvore morta, a claraboia caída. Lojas com placa e ícone em pixel e o interior do tipo: roupas (araras,
  manequim), eletrônicos, farmácia, lanchonete (cardápio, banquetas, geladeira), mercado (gôndolas, carrinho),
  livraria, brinquedos (bola, ursinho) e joalheria (vitrines, cofre aberto); umas **fechadas e pichadas**, outras com a
  **porta de enrolar meio abaixada** (passa por baixo). Praça de alimentação com guarda-sóis, quiosques, bancos,
  caixa eletrônico, mapa, depósitos nos cantos, ar-condicionado no telhado e estacionamento. O canto da frente à
  direita desabou em panqueca: a rampa de lajes vai até o 1º piso.
- Painel de teste → IR PARA → HOTEL DESABADO / HOTEL: TERRAÇO DO 3º / TORRE TOMBADA / DENTRO DA TORRE / SHOPPING.

### Prédios e farmácia
Uma rua ao norte do nascimento (andando reto para a frente, uns 80 a 140 studs) com três prédios abandonados e uma
farmácia, todos em blocos (`Shared/PredioModelo.luau`, montados por `Systems/Predios.luau`):
- **Residencial (5 andares, 45 studs):** reboco bege, duas lojas com porta de enrolar pichada (uma meio aberta),
  entrada com marquise, sacadas com grade (roupa esquecida, ar-condicionado), trepadeira subindo pela quina, janelas
  quebradas ou tapadas com tábuas, caixa d'água azul e antenas no telhado.
- **Comercial (10 andares, 90 studs):** concreto cinza, térreo de vidro estourado, letreiro apagado, metade das
  janelas quebradas, um canto queimado com fuligem, escada de incêndio de ferro na lateral direita e uma **escada de
  mão que dá para subir até o telhado** (segure W encostado nela) — lá em cima nascem 3 pilhas de itens quaisquer.
- **Torre (15 andares, 135 studs):** tijolo com pilares de concreto, sacadas alternadas, guarita e grade na frente;
  **o topo desabou do lado direito** (lajes penduradas, ferragem enferrujada, borda quebrada) e o entulho está na base.
- **Farmácia (dá para entrar):** letreiro FARMÁCIA em pixels com cruz verde acesa, placa de cruz na quina, toldo
  listrado, uma vitrine inteira e outra estourada, porta aberta. Dentro: gôndolas com caixinhas, uma tombada, balcão
  com caixa registradora, prateleira de remédios e coisas no chão. **7 pontos de loot de remédio** (bandagem,
  analgésico, antibiótico, kit, água e, raramente, soro), que voltam 90 s depois de pegos.
- Paredes, lajes e entulho grande colidem; enfeites não. Nada nasce dentro das paredes (itens, armas, mochilas,
  zumbis, entulho e ruínas do mapa desviam dos prédios). Lugares em `PredioModelo.LUGARES`.

### Cinto com suspensório
Cinto de guarnição do exército em blocos, com suspensório em H na frente e Y nas costas, **porta-carregador de
pistola** (dois carregadores, que aparecem quando tem munição), **porta-carregador duplo de fuzil** e cantil atrás (os coldres e a bainha
são de todo mundo: ver "Armas no corpo"). Pegue na caixa de suprimentos (**segure G**, outro só depois de 40 s) ou
faça na bancada (6 pano + 4 sucata). Os bolsos dão **+2 espaços** no inventário. Com colete o suspensório some (o
colete faz esse papel). Morreu: perde o cinto.

### Craft com sucata e pano
Na tela do inventário (**I**) tem a aba **CRAFT**; a **bancada de trabalho** ao lado do nascimento (segurar **E**) abre
direto nela. Cada receita mostra o que tem/precisa (verde/vermelho) e onde fazer; **FAZER** começa e a barra enche.
O servidor confere tudo no começo e no fim (se saiu da bancada ou largou o material no meio, não faz) e só então gasta
o material; o que não couber no inventário cai no chão.

| Receita | Material | Onde | Tempo |
|---|---|---|---|
| Bandagem | 2 pano | em qualquer lugar | 2 s |
| Kit de primeiros socorros | 2 bandagem + 1 analgésico + 2 pano | bancada | 4 s |
| Kit de reparo | 4 sucata + 2 pano | bancada | 3 s |
| Granada caseira | 6 sucata + 1 pano | bancada | 4 s |
| Mochila | 8 pano + 3 sucata | bancada | 5 s (vai direto para as costas) |
| Cinto com suspensório | 6 pano + 4 sucata | bancada | 5 s (vai direto para o corpo) |

O **kit de reparo** (item novo, só sai do craft) devolve 50 de durabilidade ao colete e 30 ao capacete que você está
usando. Receitas em `Shared/Receitas.luau`; números em `Config.luau` (BANCADA_*, REPARO_*).

### Revólver
Revólver de 6 tiros em blocos: aço oxidado, cano com nervura, tambor octogonal com estrias e câmaras, cão com espora,
cabo de madeira com veios. Ação dupla (55 de dano): a cada tiro o **cão cai**, sai fumaça em pixels do cano **e do vão
do tambor**, e depois o cão engatilha enquanto o **tambor gira 60°**. **R** (2,6 s, sincronizado entre todos): o cão
desarma, o **tambor abre para o lado** no guindaste, a arma aponta para cima e as **6 cápsulas caem**, a mão esquerda
busca um **carregador rápido** no cinto, encaixa as 6 balas atrás do tambor e **fecha girando**. Números em
`Config.luau` (REVOLVER_*); caminho da mão em `EfeitosArma.luau` (CAMINHO_R).

### Fuzil
Fuzil de assalto no estilo AK em blocos (sem marca): coronha e guarda-mão de madeira, cabo e carregador curvo de
baquelite, freio de boca, fita no guarda-mão. **Automático**: segure o clique (30 tiros, 600 por minuto, 28 de dano).
Segurado de lado como a escopeta, mão esquerda no guarda-mão. A cada tiro a alavanca de manejo bate para trás, a cápsula
voa para a direita e sai fumaça em pixels. **R** (2,2 s, sincronizado): a mão esquerda puxa o carregador e **solta no
chão**, busca outro no cinto, encaixa e **puxa a alavanca de manejo**. Números em `Config.luau` (FUZIL_*); caminho da mão
em `EfeitosArma.luau` (CAMINHO_F).

### Faca
Faca de combate em blocos (65 blocos), estilo faca militar clássica: lâmina preta fosca com o **fio afiado brilhando
em chanfro**, barriga curva até a ponta *clip* com contra-fio claro, canaleta, serrilha em dente de serra, tinta gasta,
ferrugem e sangue seco; guarda de aço com duas pontas; cabo de **anéis de couro empilhados** com espaçadores vermelho e
preto e encaixe dos dedos; pomo com quebra-vidro e **cordão laranja**. Postura de luta (faca baixa à frente, braço
esquerdo em guarda); a lâmina continua o braço.
**Clique** golpeia em **combo de 3** (emenda se clicar em menos de 0,9 s): corte da direita para a esquerda (30),
corte de volta (30) e estocada (50). Rastro em pixels na ponta da lâmina e sangue em cubos no acerto. O servidor
decide o acerto: até 2 alvos na frente, a até 5,5 studs, com empurrão. Números em `Config.luau` (FACA_*); caminhos dos
golpes em `EfeitosArma.luau` (GOLPES).

### Machado
Machado de bombeiro em blocos: cabeça vermelha descascada com bisel e **fio de aço afiado**, ponta de picareta, cabo
comprido de madeira com veios, fita preta na pegada, ferrugem e sangue (~3 studs). **Duas mãos**: a mão esquerda
acompanha o cabo durante o golpe. **Combo de 2**, lento e pesado: de **cima para baixo** (75, levanta acima da cabeça
e desce) e **lateral** (60), alcance de 7 studs e empurrão forte; rastro em pixels no fio. Números em `Config.luau`
(MACHADO_*); caminhos dos golpes em `EfeitosArma.luau` (GOLPES_M). As armas corpo a corpo usam a mesma definição
(`golpes` com dano, atraso e empurrão) em `Systems/Armas.luau`.

### Zumbis
Quatro tipos em blocos R15, pele verde e o rosto clássico do Roblox (olhos ovais + sorriso) em pixel art:
**Andarilho** (sorriso com sangue, camisa azul rasgada), **Operário** (boca aberta, capacete e colete),
**Corredor** (caolho, moletom com capuz, rápido) e **Brutamontes** (bravo, sem camisa, costelas expostas, 1,35x maior).
Nascem longe dos jogadores (até 18 no mapa), vagam, correm atrás de quem chega a 80 studs (220 depois de levar tiro)
e atacam de perto. Ao morrer, desmontam em blocos. Animação nos clientes: braços para a frente, pernas arrastando,
cabeça torta e golpe. Números em `Config.luau` (ZUMBIS_*) e vida/velocidade/dano por tipo em `ZumbiModelo.luau`.

### Ninhos de zumbi nas ruínas (0.14.0)
Nas ruínas grandes (hotel, torre tombada, shopping) cada ponto de loot vira um **ninho**, e os prédios caídos da
cidade também têm ninhos pequenos. Quando alguém chega a `NINHO_ATIVA` (70) studs, o ninho enche de uma vez com um
**grupo dormindo**: 4 a 7 zumbis nas ruínas grandes (às vezes com um brutamontes de chefe), 2 a 3 nos prédios da
cidade. Dormindo eles ficam de pé, curvados, braços caídos e cabeça pendurada, respirando devagar. Chegar a
`NINHO_ACORDA` (16) studs, fazer barulho perto (tiro, explosão) ou acertar um deles **acorda o grupo inteiro**:
todos dão um grito (braços para o alto, cabeça para trás) e vêm juntos. Sem alvo, ficam rondando perto do ninho.
Grupo limpo com mortes: o ninho só enche de novo depois de `NINHO_VOLTA` (300 s) **e** sem ninguém por perto.
No máximo `NINHO_MAX` (30) zumbis de ninho no mapa, fora os andarilhos normais. Números em `Config.luau` (NINHO_*);
o painel de teste tem **MUNDO → ENCHER NINHOS** (enche todos na hora).

### Desmembramento (0.39.0)
`Systems/Desmembramento.luau` (servidor) + `Controllers/Desmembramento.luau` (sangue e som) + pose nova no `AnimZumbi`.
Todo dano passa pelo `Coletes.dano`, que agora avisa qual parte foi acertada e de onde veio o golpe.
- **Zumbi vivo:** cada membro tem vida própria (cabeça 35%, braços 40%, pernas 50% da vida do zumbi). Bala ou golpe
  naquele membro tira dela (faca/machado tiram 1,6x); zerou, o membro **sai voando** (com a roupa e o rosto em blocos que
  estavam nele), com jato de sangue, som de carne e o toco pingando por 2,5 s. Granada arranca membros ao acaso
  conforme a força.
  - **Sem perna:** cai de bruços e **rasteja** puxando com os braços (40% da velocidade com uma perna, 30% sem as duas);
    não sobe em carro.
  - **Sem braço:** a mordida perde 30% por braço; sem os dois, não soca vidro nem escala.
  - **Sem cabeça:** morre na hora (o tiro final na cabeça também faz a cabeça voar).
- **Jogador:** só no golpe que mata (`DESMEMBRAR_JOGADOR`): tiro na cabeça leva a cabeça, granada leva 2 a 3 membros,
  mordida fatal leva um braço, corte/bala leva o membro acertado.
- O membro original fica no corpo invisível e sem colisão (a junta continua, o Humanoid não desaba); a cópia cai em
  `workspace.Pedacos`, fica 20 s e no máximo 40 no chão. Números em `Config` (`DESMEMBRAR_*`; `DESMEMBRAR = false` desliga).

### Som, partículas e animações de ações (0.38.0)
Agente de som (detalhes, tabela dos 100 ids com links e riscos em `NOTAS_SOM_PARTICULAS.md`):
- **Sons** (`Shared/Sons.luau` catálogo, `Controllers/Audio.luau` toca em 3D com variação de tom e limite,
  `Controllers/SonsMundo.luau` liga tudo): tiros com cauda por arma (pistola caseira mais grave), silenciador,
  recarga (cartucho a cartucho na escopeta), golpes, granada, explosão, metralhadora, clique da lanterna, passos por
  material, quedas, moto/viatura, zumbis, chuva (mais baixa embaixo de teto) e trovão, fogo da fogueira. Todos de
  bibliotecas licenciadas pela Roblox (ProSoundEffects/Audioscape), livres para qualquer jogo; trocar = mudar o número.
- **Partículas** (`Controllers/Particulas.luau`, peças reaproveitadas, limite `PARTICULAS_MAX`): faísca e ricochete em
  metal, poeira, migalhas, gotas, sangue discreto, serragem, fiapos, brasas.
- **Ações**: beber inclina a cada gole (caneca nas duas mãos), comer/curar/vasculhar com som e partículas, e **craftar**
  animado (na bancada martela com faísca ou serragem; sem bancada, puxa e amarra o pano). Dormir não existe para o
  jogador (proposta nas NOTAS).

### Pistola caseira e lanterna no jogo, com as texturas das armas (0.37.0)
- **Pistola caseira de sucata** (`tipo = "sucata"`, modelo `PistolaSucataModelo`): 8 tiros de 9 mm, 22 de dano, mais
  imprecisa e com recarga de 2,1 s (o carregador reaproveitado emperra: um tranco antes de entrar). Nasce no mapa
  (3), guarda no coldre de peito (vaga da .40), sem encaixe de acessório. Números `SUCATA_*` no Config. Ganha as
  texturas cartoon de arma (aço com brilho, madeira das talas, fitas, vergalhão enferrujado, fuligem na boca).
- **Lanterna** (item `lanterna`, modelo `LanternaModelo`, `Systems/LanternaPeito.luau`): aparece como loot; **USAR**
  liga/desliga a lanterna presa no peito (alça esquerda), apontando para a frente, com luz (SpotLight 45 studs) e a
  lente acesa; não gasta; some se largar o item ou morrer. Ganha as texturas de arma (alumínio, borracha, paracord).

### Modelagem: revisão, pistola de sucata e lanterna (0.36.1)
Agente de modelagem (detalhes em `NOTAS_MODELAGEM.md`, fotos em `fotos/modelos/`, antes em `fotos/modelos/antes/`):
- **Revisão:** cabo da Glock em colunas (agora pega o pontilhado), ponta do ferrolho da Glock e da .40 separada (só ela
  leva fuligem), dorso do cabo do revólver subindo até o cão, cores do bisel e da fita do machado que pegam textura.
- **Novos (ainda não ligados no jogo):** `Shared/PistolaSucataModelo.luau` (pistola caseira: metalon soldado, cano
  galvanizado com luva, talas de madeira com fita isolante, guarda-mato de vergalhão, carregador reaproveitado; ~1,2
  stud, mesmo formato da Glock) e `Shared/LanternaModelo.luau` (tubo de alumínio, coroa serrilhada, lente com LED,
  anéis de borracha, botão vermelho, cordão de paracord; ~1 stud). Como ligar: `NOTAS_MODELAGEM.md`.
- Ferramenta de foto de modelo em 4 vistas: `ferramentas/vitrine/foto_modelos.sh pasta id[:tex]`.

### Jogabilidade e interface novas (0.36.0)
Feitas por dois agentes (detalhes, números e roteiro de teste em `NOTAS_JOGABILIDADE.md` e `NOTAS_INTERFACE.md`):
- **Jogabilidade** (`Controllers/Locomocao.luau` + EfeitosArma/AnimCorpo/ControleArmas/CameraOmbro): o corpo inclina com
  a velocidade e a aceleração e deita nas curvas; armado andando de lado, as pernas giram para o passo; agacha no pouso
  do pulo; coice no corpo a cada tiro (proporcional à arma, menor com empunhadura/silenciador); a arma balança ao
  andar (menos mirando) e o tronco atrasa ao virar; correndo, a arma abaixa e volta na hora ao clicar/mirar; o coice
  da câmera usa molas (sobe e volta em ~0,15 s, com teto na rajada). Tudo ajustável no bloco "-- jogabilidade
  (agente)" do Config (zerar desliga).
- **Interface** (`Controllers/TemaUI.luau` + HUDs, Inventário, Menu, Painel de teste): estilo quadrinho com a paleta de
  12 cores e contorno em nanquim, fontes de HQ (LuckiestGuy/FredokaOne), painéis de metal com rebites, etiquetas de
  papel, botões que afundam; barras que descem suave com rastro e piscam quando críticas; colete que pisca e pula ao
  levar dano; relógio com sol/lua; inventário com faixa de cor por tipo e cadeado nos espaços trancados; escala para
  celular. Prévias em `fotos/interface/` (HTML imitando o layout).

### Correções da vistoria (0.35.1)
- **Shift preso correndo:** remotes de estado (Correr, Deitar) aplicam o último pedido em vez de descartar (`Rede.on(..., true)`).
- **Vidro quebrado:** a textura/trinca sai quando o vidro fica invisível; trinca não vai mais em vidro de carro (porta gira).
- **Reboco quebrado** nunca maior que a parede; **texturas** só refazem a busca quando você anda 8 studs (ou a cada 3 s) e
  só olham os carros por perto; `ResampleMode` testado uma vez; lona só atualiza quando muda o quadro; acessórios
  montados depois na arma também ganham textura.
- **Ids das texturas cartoon:** `Shared/TexturasIds.luau` (editar à mão): com id preenchido usa a imagem subida, sem
  depender de montar na hora (mais seguro em servidor público).
- **Zumbis:** o tipo do zumbi-de-jogador é limpo quando ele some longe (a tabela não cresce mais).
- **Carros:** sair do jogo ou morrer segurando "vasculhar" não trava mais as portas abertas.
- **Tiro:** cadência controlada pela média (até 40% adiantado num tiro, mas não mais rápido na soma).
- **Rolamento:** o servidor também confere "no chão" e "vasculhando"; **Deitar:** se o servidor recusar, o cliente levanta.

### Texturas cartoon (0.34.0)
Estilo novo pedido pelo dono do jogo, a partir de 3 referências (tábuas em vetor cartoon, machados em pixel art e o
passo a passo forma → contorno → volume → brilho). Desenhos nossos, só inspirados: **contorno colorido** (nunca preto
puro), **volume em 3 tons** (luz em cima, sombra embaixo), **brilho forte na quina** (lâmina com fio branco/azul-claro),
pouco ruído; madeira com veio em curvas, pontas lascadas e ferragem com rebite; fita/pano enrolado no cabo.
- 35 texturas com os mesmos nomes das do jogo (prédios, rua, carros, armas), em `ferramentas/texturas_cartoon.py` →
  `texturas/cartoon/` (folha em `texturas/cartoon/folha.png`) e `Shared/TexturasCartoon.luau` (pixels, paleta própria).
- **Chave:** `Config.TEXTURA_ESTILO = "cartoon"` (padrão agora) ou `"poeira"` para voltar à Poeira Pintada. As que não
  têm versão cartoon (equipamento, pichações, lona) continuam as de antes.
- `vitrine_cartoon.html` e `fotos/cartoon/`: como fica na cidade, nos carros e nas armas.
- 0.34.1: reboco cartoon liso, só com pinceladas horizontais de luz e sombra (sem tijolo aparecendo).
- 0.35.0: tudo **suavizado** (cada textura 30% mais perto da sua cor média: menos contraste, mesmo desenho); **menos
  linhas no ferro** (lataria com um reflexo largo só, metal das armas liso com brilho só na quina, zinco mais macio);
  **menos corrosão** (manchas de ferrugem menores e em menor número); **reboco quebrado**: adesivo de reboco caído
  mostrando o tijolo, em ~60% das peças de reboco grandes, 1 a 4 pedaços de 5–12 studs em faces e lugares sorteados.

### Texturas nas armas + vitrine das texturas (0.33.0)
13 texturas novas de arma (pesquisa de referência em pixel art; desenhadas em `ferramentas/texturas.py`, montadas na
hora como as outras): `aco_oxidado` (ferrolho/receptor, manchas azuladas e gasto de coldre), `aco_escovado` (lâmina),
`polimero_gasto` e `grip_pontilhado` (pistola), `tala_quadriculada` (talas da .40), `madeira_coronha`, `cano_fuligem`
(a peça da boca do cano), `fita_prata`, `fita_oliva`, `oliva_granada`, `borracha_soleira`, `couro_cabo` (faca) e o
adesivo `ferrugem_arma`. O `TexturasMundo` escolhe pelo material + cor de cada peça das armas (Tools "Arma") a até
60 studs, com o ladrilho do tamanho da arma (pistola ~0,5 stud, fuzil ~0,8); não toca mira, boca do cano, munição,
sangue e peças minúsculas.
- **`vitrine_texturas.html`** (abrir no navegador): os modelos de verdade do jogo (rua com prédios, 12 carros, a
  viatura e as 9 armas) com as texturas aplicadas pelas mesmas regras do jogo, e o botão **Antes / Depois**. Fotos em
  `fotos/texturas/`. Para refazer: `ferramentas/vitrine/` (empacota os módulos de `src/shared` e roda no luau).

### Fumaça em pixels: escapamento e cano quente (0.32.0)
`Controllers/Fumaca.luau` (só no cliente), cubinhos cinza que crescem, sobem e somem:
- **Escapamento** da moto e da viatura (Attachment "Escapamento" na Raiz): alguém no volante = motor ligado, com
  uma **baforada escura na partida**; parado sai fumacinha clara devagar; **acelerando** sai rápida, grossa e escura.
  A fumaça fica no ar onde saiu (o veículo vai embora e ela fica para trás).
- **Cano fumegando** em todas as armas de fogo: cada tiro esquenta a arma (escopeta esquenta 2x) e, quente, sai um
  fio de fumaça da boca do cano subindo e balançando por alguns segundos — mais grosso depois de uma rajada. Soma
  com a fumaça que já saía em cada tiro.
- Leve: no máximo 160 cubinhos vivos; só veículos a 170 studs e armas a 120 studs da câmera.

### Texturas aparecendo sem subir imagem (0.31.0)
As 31 texturas "Poeira Pintada" agora **aparecem direto**, sem subir os PNGs no Roblox: os pixels de cada uma estão
em `Shared/TexturasPixels.luau` (gerado por `ferramentas/texturas.py`, função `pixels()`) e o `TexturasMundo`
**monta cada imagem na hora** com `EditableImage` (uma por textura, usada por todas as peças: ~115 KB de memória).
- **Precisa ligar uma opção:** Studio → **Game Settings → Security → Allow Mesh / Image APIs** (no site: Configure →
  Settings → Enable Mesh / Image APIs). Desligada, o Output avisa e o jogo fica sem texturas, como antes.
- Se um dia subir as imagens e preencher os `id` em `Shared/Texturas.luau`, o jogo usa o id dessa textura no lugar.

### Deitar e recarregar deitado (0.30.0)
- **Z** (controle: direcional para baixo) deita de bruços; **Z** de novo ou **Espaço** levanta. Deitar e levantar
  são animados (~0,4 s). Deitado: rasteja a `DEITADO_VEL` (3,5), alternando braços e pernas e serpenteando o corpo;
  a câmera desce `DEITADO_CAMERA` (2,1); zumbi que não está bravo só te percebe a `DEITADO_FARO` (55%) da distância.
- **Armado:** a arma fica reta para a frente na altura do rosto, a cabeça levantada atrás dela, dá para mirar e atirar.
- **Recarregando deitado** (qualquer arma de fogo): o corpo **vira de lado** (apoia no ombro direito e levanta o
  esquerdo), a arma vem para **baixo do rosto deitada no eixo** e com o cano um pouco para cima (o carregador não
  bate no chão), a cabeça abaixa olhando a arma e a mão esquerda vai **ao bolso da barriga** buscar o carregador
  (ou o cartucho, na escopeta) e volta encaixando — as peças da arma (carregador caindo, ferrolho, tambor, bomba)
  continuam animando como em pé. Terminou, volta a deitar reto apontando.
- Levanta sozinho ao comer, beber, se tratar, vasculhar, rolar, sentar (moto/carro), cair ou morrer. Não rola deitado.
- Código: `Controllers/Deitar.luau` (tecla, colisão do tronco), `Systems/Deitar.luau` (valida e marca "Deitado"),
  `PosesArma.troncoDeitado/deitar` (a geometria), `EfeitosArma.posarDeitado` (arma e recarga), `AnimCorpo` (pernas,
  rastejar, desarmado).

### Rolamento, kit médico e comer (0.29.0)
Animações procedurais novas em `Controllers/AnimCorpo.luau` (tabelas de poses-chave `ROLO`, `KIT` e `COMER`):
- **Rolamento (tecla C / Y no controle):** esquiva de 0,85 s para o lado que você anda (parado: para onde a câmera
  olha). O corpo dá **uma volta inteira para a frente em bola**, a arma fica **abraçada no peito**, as pernas dobram
  e no fim levanta com um passinho. Anda `ROLAR_DIST` (11) studs, gasta `ROLAR_FOLEGO` (22) de fôlego, recarga
  `ROLAR_RECARGA`. Não rola no ar, cansado, comendo, bebendo, se tratando ou vasculhando. **Zumbi não morde** entre
  0,06 e 0,4 s do rolamento (`ROLAR_INVENCIVEL`). Atira de novo `ROLAR_MIRA` (0,6 s) depois de começar — role e já
  levante atirando. O servidor (`Systems/Rolamento.luau`) confere tudo e gasta o fôlego.
- **Kit médico (6 s):** baixa a arma, **abre o zíper** da bolsa (dois trancos), pega a seringa, **injeta na coxa**
  (o corpo dá um tranco de dor), **enfaixa o antebraço** (a mão dá voltas), **puxa o nó com os dentes** e respira
  aliviado olhando para cima. A respiração é ofegante e depois acalma.
- **Comer, cada comida do seu jeito** (tempo em `COMER_TEMPOS`):
  - **lata (5 s):** puxa o anel com a outra mão, 3 colheradas e **bebe o caldo** com a cabeça para trás;
  - **barra (2,6 s):** desembrulha puxando a embalagem e dá 2 mordidas;
  - **maçã (3 s):** gira a fruta entre 3 mordidas;
  - **bolacha (2 s):** 3 mordidas rápidas, esfarelando.
  Em todas: tranco na mordida, mastiga, engole, a comida diminui e caem migalhas.

### Zumbis entram nos prédios (0.28.0)
Antes o zumbi só andava reto até o jogador (`MoveTo`) e empacava na parede. Agora:
- **Te vê no mesmo nível** (nada sólido entre o peito dele e você, diferença de altura pequena): vai reto, como antes.
- **Parede no meio ou você em outro andar:** pede um caminho ao **PathfindingService** (agente do tamanho dele —
  brutamontes mais largo —, pula e sobe escada de mão) e segue os pontos: **entra pela porta, sobe escada, contorna
  parede, sobe rampa**. Se empacar no caminho, pula e recalcula daqui.
- Também vale para **o barulho**: escutou tiro dentro de um prédio, vai pelo caminho até lá.
- **Vagando:** `ZUMBI_ENTRA_PREDIO` (30%) das vezes vai para dentro de um prédio/ruína perto (os pontos de loot lá
  dentro) — dá para encontrar zumbi dentro dos prédios também.
- **Leve:** no máximo `ZUMBI_ROTAS_JUNTAS` (6) cálculos ao mesmo tempo no servidor; cada zumbi recalcula no máximo a
  cada `ZUMBI_ROTA_INTERVALO` (1 s), e só se o alvo andou mais de 8 studs ou o caminho tem mais de `ZUMBI_ROTA_VELHA`
  (3 s); alvo a mais de `ZUMBI_ROTA_RAIO` (160) vai reto. Seguindo um caminho ele não tenta escalar (a escalada fica
  para carro e muro baixo quando ele te vê).

### Texturas "Poeira Pintada" no jogo (0.27.0)
`Controllers/TexturasMundo.luau` (só no cliente) põe as texturas de `IDENTIDADE_VISUAL.md` nas peças de **prédios,
ruas, carros, moto, viatura e equipamento vestido** (Colete, Capacete, Cinto, Mochila). **Personagens e zumbis não
são tocados.** Enquanto nenhum `id` estiver preenchido em `Shared/Texturas.luau` (imagens não subidas), não faz nada.
- **Qual textura:** pelo material e pela cor — asfalto, calçada, concreto, reboco (parede pintada), tijolo, telha
  (barro/amianto), madeira, ferrugem, chapa de zinco, vidro, lataria pela cor do carro (vinho, azul, branca, verde,
  preta, amarela), pneu, lona. A textura fica mais transparente quanto mais a cor da peça foge da cor média dela: a
  parede rosa continua rosa, com o desenho por cima.
- **Adesivos fixos** (sorteio pela posição, iguais para todo mundo): pichação inventada em ~7% das paredes grandes, na
  altura de quem picha; trinca em ~12% dos vidros; ferrugem subindo da borda de baixo da lataria.
- **Animação:** a lona azul de barracas/toldos troca de quadro a cada 0,25 s (balança).
- **Pixel nítido:** `ResampleMode = Pixelated` (se a versão do Roblox tiver).
- **Leve:** só num raio de `TEXTURA_RAIO` (110) studs, no máximo `TEXTURA_MAX` (1.400) peças, `TEXTURA_NOVAS` por
  vez; o que fica longe perde a textura. Nada disso replica pela rede.
- **Celular:** o servidor divide asfalto e concreto com mais de 96 studs em pedaços de até 64 (a textura pixelada
  distorce numa peça muito comprida no celular).

### Tudo na escala do jogador (0.26.0)
Referência: o R6 com a cabeça do jogo tem 5,6 studs ≈ 1,75 m, então **1 m ≈ 3,2 studs**. Medindo tudo contra isso:
- **Já estavam certos** (não mudaram): moto 160 (assento ~0,8–1,1 m, entre-eixos ~1,4 m), viatura 4x4 (6,1 x 2,1 m),
  andar dos prédios (9 studs = 2,8 m), portas e escadas.
- **Carros abandonados**: eram anões (2,9 x 1,3 x 1,06 m, o teto na altura do peito). Agora `CarroModelo.ESCALA = 1,5`:
  o sedã tem 13,8 x 6,3 x 5,1 studs (4,3 x 2 x 1,6 m); portas, porta-malas, capô, vidros, alarme e "vasculhar" (alcance
  9) acompanham.
- **Ruas da cidade**: o asfalto passou de 14 para **20** studs (duas faixas de 3,1 m, cabe um carro em cada) — mais
  largo não cabe nas quadras de 50 sem espremer os prédios. Os carros ficam no meio da faixa (±5). A farmácia recuou
  1,5 stud e o shopping 2,5 para caber entre as calçadas; duas viaturas que nasciam na beira da rua foram para o meio.
- **Ônibus**: de 7,5 x 1,9 m para ~11 x 2,9 m (o da avenida, o pendurado no elevado e o da estrada).
- **Estrada BR 101**: estava desenhada pequena (faixas de 1,4 m). O modelo inteiro foi escalado 1,5 (`EstradaModelo.ESCALA`,
  a mesma dos carros): pista de 39 studs, 1.020 de comprimento, viaduto do trem a 15 de altura, pedágio, trem, barreira
  e caminhão maiores; os carros da fila são montados na base e crescem junto, ficando iguais aos da cidade.
- **Elevado**: o tabuleiro de 18 já comporta dois carros novos lado a lado; só o ônibus cresceu.
- Zumbis escalam até `ZUMBI_ESCALAR_MAX` = 6,5 (o teto da kombi). A moto (degrau 2,2) não sobe mais no capô
  (2,85); a viatura (3) sobe.

### Zumbis quebram os vidros dos carros (0.25.0)
- Zumbi te perseguindo que **empaca num carro**: `ZUMBI_SOCA_VIDRO` (50%) de chance de **socar a janela** em vez de
  escalar (vira para o carro e dá o golpe).
- Zumbi que **subiu num carro**: `ZUMBI_PISA_VIDRO` (35%) de pisar e estourar um vidro.
- Zumbi **vagando** encostado num carro: de vez em quando bate no vidro à toa (`ZUMBI_VIDRO_A_TOA`).
- O vidro **estoura**: 12 cacos voando (somem em 3 s), a **beirada quebrada** fica nos dois cantos de baixo da moldura
  e **caquinhos no chão** (somem em 4 min). O barulho (`VIDRO_BARULHO`, 45 studs) chama os zumbis em volta e
  `VIDRO_ALARME` (30%) das vezes **dispara o alarme** do carro — que chama mais zumbis ainda. Os vidros ficam quebrados
  (até reiniciar o servidor). Carcaça queimada não tem vidro. Funções em `Carros.carroPerto`/`Carros.quebrarVidro`.

### Zumbis sobem nos carros (0.24.0)
Subir no teto de um carro não salva mais ninguém. Perseguindo um jogador, o zumbi **escala** quando (a) você está mais
alto que ele a menos de 9 studs ou (b) ele empacou num obstáculo: um raio na altura do joelho acha o obstáculo, outro
acha o topo logo depois da beirada; se a altura fica entre `ZUMBI_ESCALAR_MIN` (1,2) e `ZUMBI_ESCALAR_MAX` (5,5) e tem
espaço em cima, ele encosta na lataria, se puxa para cima (pose **Escalando**: braços para cima agarrando, um de cada
vez, pernas empurrando) e fica de pé lá em cima — capô, teto, caçamba, kombi, muro baixo. O corredor sobe rápido, o
brutamontes devagar. Parede de prédio e coisa mais alta não dá. Enquanto sobe, o corpo fica ancorado (sem física
brigando) e ele não pensa; em cima, volta a perseguir e morder normalmente.

### Subir lombadas e obstáculos (0.23.0)
A moto e a viatura têm uma **suspensão arcade** (no cliente de quem pilota, em `Controllers/Pilotagem.luau`): raios
para baixo na frente e atrás, dos dois lados — e, do lado para onde o veículo vai, três amostras olhando adiante
conforme a velocidade. Obstáculo até `MOTO_DEGRAU` (2,2 studs) na moto e `VIATURA_DEGRAU` (3) na viatura é **subido**:
o veículo é erguido por cima antes de encostar e **empina e desce acompanhando o chão** — lombada, meio-fio, calçada,
poste caído, entulho, sacos de areia, rampa da favela, até o capô de um carro abandonado. Mais alto que isso (muro,
parede, carro de lado na viatura) continua batendo ("bateu!"). Subindo, não conta como batida. Zumbis e jogadores
não entram na conta (são atropelados, como antes). As ruas da cidade ganharam **lombadas** logo depois de alguns
cruzamentos (três degraus baixos com listras amarelas e pretas). Painel: **MUNDO → PISTA DE OBSTÁCULOS** (lombada,
meio-fio, poste caído, entulho, caixote e um muro que tem que bloquear, na sua frente).

### Carros abandonados da cidade (0.20.0)
Os carros largados nas ruas agora são modelos de verdade em blocos (`Shared/CarroModelo.luau`, ~50 peças cada):
**sedã**, **hatch**, **picape** (caçamba com pneu velho, galão e caixote), **kombi** (duas cores, bagageiro com
trouxa), **táxi** (branco, placa TÁXI no teto e faixa amarela) e **polícia** (preto e branco, giroflex, "POLÍCIA" na
porta). Cada um com rodas de aro, para-choques, faróis e lanternas, grade, placa Mercosul, retrovisores, maçanetas,
risco das portas, bancos, painel e volante, ferrugem e poeira sorteadas. Quatro estados:
- **largado**: sujo, com um pneu murcho;
- **batido**: frente amassada (mais curta), capô levantado, para-brisa trincado, farol quebrado, peça e óleo no chão
  (às vezes um segundo carro atravessado, que bateu de lado);
- **queimado**: carcaça preta e enferrujada, sem vidro nem pneu, teto afundado, fuligem no chão;
- **aberto**: porta do motorista escancarada e porta-malas de pé, tralha jogada no chão.

**Vasculhar** (segurar **E** 2,5 s perto do carro): 70% de chance de achar alguma coisa atrás do porta-malas (às
vezes duas) — cada modelo tem o seu: polícia munição .40/9mm/12, bandagem, às vezes kit ou granada; táxi água e
lanche; picape sucata, lenha, cartucho, kit de reparo; kombi pano, comida, água, maçã; carcaça queimada só sucata e
pano (metade da chance). Depois o carro fica vazio por 15 min. Em 22% das vezes dispara o **ALARME** (nunca no
queimado): faróis e lanternas piscam por 12 s e o barulho chama os zumbis num raio de 120 studs enquanto toca.
**Estrada e elevado (0.22.0)**: os carros do engarrafamento da BR 101, os da contramão, os do pedágio e os
largados em cima do elevado também usam o `CarroModelo` (a ambulância é uma kombi vermelha e branca de porta aberta)
e dá para vasculhar todos eles, com as mesmas portas que abrem e o mesmo alarme. Estrada +~1.050 peças, elevado +~400.

**Animações (0.21.0)**: ao começar a segurar E, a **porta do seu lado abre** (a do motorista ou a do
passageiro, conforme o lado em que você está; na kombi, a **porta de correr** desliza para trás), aparece o vão escuro
com a soleira, e o personagem vira para o carro e **se debruça para dentro**, as duas mãos remexendo. Soltou antes do
fim: a porta fecha. Terminou: abrem também o **porta-malas** (sedã, táxi e polícia: a tampa sobe; hatch: a porta de
trás inteira) e o **capô** (com o motor e a bateria lá dentro). Tudo fecha sozinho depois de `CARRO_FECHA` (40 s).
Só nos carros fechados (largado e batido); as peças que mexem só existem enquanto estão abertas.
Números em `Config.luau` (CARRO_*), achados por modelo em `Systems/Carros.luau`. Painel de teste: **IR PARA →
CARRO ABANDONADO** e **MUNDO → ALARME DE CARRO**. A cidade ganhou ~3.000 peças com os carros novos.

### Câmera em terceira pessoa (0.16.0)
Fica em cima da câmera Classic do próprio Roblox (não troca o PlayerModule; zoom com a roda, girar, celular e
controle continuam iguais). Com **arma na mão, a pé**: o cursor trava no meio da tela com uma **mira em cruz** de
pixel, a câmera vai para trás do **ombro direito** (`Humanoid.CameraOffset`, que recua sozinho se tiver parede do lado)
e o personagem **vira para onde a câmera olha** — anda de lado e atira para a frente, como o Shift Lock. **V** troca
de ombro, **botão direito** (com mira de ponto/luneta) aproxima o ombro e dá o zoom. **ALT** segurado solta o cursor.
Sem arma, montado na moto/viatura, na metralhadora, se tratando, ou com inventário (I), menu (M) ou painel (P)
aberto: volta ao normal (cursor solto). Em primeira pessoa (zoom todo para dentro) o deslocamento do ombro some.
A mira de todo tiro e da granada sai de um raio da câmera pelo centro da tela que ignora o seu personagem, os itens
no chão, a chuva e o fogo; o servidor atira da boca do cano até esse ponto (o que está na cruz leva o tiro). As
caixas invisíveis dos itens e armas no chão não seguram mais bala. Código em `Controllers/CameraOmbro.luau`.

### Loot raro dos ninhos (0.15.0)
Limpou o grupo de um ninho **inteiro** (todos mortos): aparece no lugar do ninho o **esconderijo** — um caixote
militar trancado (faixa amarela, cadeado, um X de sangue), com uma luz roxa. Segure **E** por 1,5 s para arrombar:
a tampa cai para trás e os prêmios saem em volta, cada um com um **feixe de luz e brilho** da cor do nível:
- **RARO (azul)**: kit de primeiros socorros, antibiótico, munição 5,56/7,62/.40/12, granada, kit de reparo,
  mira de ponto, empunhadura, carregador estendido (bem mais do que vem numa pilha comum);
- **ÉPICO (roxo)**: soro antiviral, luneta, silenciador ou uma **arma longa já montada** (IA2 com mira e
  empunhadura, fuzil com luneta e silenciador, escopeta com lanterna) — no máximo uma arma por esconderijo.

Ruína grande (hotel, torre, shopping): 3 a 4 prêmios, cada um com 30% de chance de ser épico, e metade das vezes um
épico garantido. Prédio caído da cidade: 1 a 2 prêmios (10% épico). O **chefe** do grupo (o brutamontes que às vezes
lidera os ninhos grandes) sempre deixa um prêmio raro onde cair (40% épico). Quem está perto recebe o aviso "NINHO
LIMPO" e, ao abrir, a lista do que saiu (★ = épico). Esconderijo e prêmios somem depois de 10 min. Um esconderijo por
ninho de cada vez. Números em `Config.luau` (ESCONDERIJO_*, RARO_*, CHEFE_EPICO); a tabela de prêmios e o modelo do
caixote em `LootRaro.luau`. Painel de teste: **MUNDO → ESCONDERIJO** (um na sua frente).

### Dia, noite e hordas
O relógio anda (6 min de dia, 4 de noite; começa às 16h, a 1ª noite chega em ~1min15). À noite o céu escurece
azulado, o farol da moto acende e vem a **horda**: aviso "NOITE N — A HORDA ESTÁ CHEGANDO", até 26 zumbis na
1ª noite (+8 por noite, máx. 60), nascendo mais perto, mais rápidos, mais corredores (brutamontes a partir da 2ª)
e todos sabendo onde você está. (Antes da 0.65.0) ao amanhecer os zumbis da horda pegavam fogo e morriam; agora fogem e somem:
"VOCÊ SOBREVIVEU À NOITE N". Relógio e contador da horda no topo da tela. Números em `Config.luau` (HORA_*, DIA_*,
NOITE_*, HORDA_*).

### Atropelar zumbi
De moto acima de ~12 km/h, zumbi na frente (ou atrás, de ré) é atropelado: dano = (velocidade − 8) × 4,5
(a 60 km/h ≈ 234, mata todos menos o Brutamontes). Quem morre voa em blocos para a frente; quem sobrevive é
arremessado e fica caído ~1 s. A moto perde velocidade (bem mais no Brutamontes), a câmera dá um tranco e o
velocímetro conta os atropelados. Sangue e poeira em cubos para todo mundo. Moto e zumbi ficam em grupos de
colisão que não se tocam (`Motos`/`Zumbis`), então a moto não quica no corpo: o impacto é calculado no servidor.

Sem som por padrão: coloque um `rbxassetid://` seu em `Config.SOM_TIRO` / `Config.SOM_BOMBA` / `Config.SOM_EXPLOSAO`.

No celular: analógico da tela para pilotar, botão "Descer" e o botão ☰ para o menu.
No controle: analógico, **Y** monta, **B** desce.

No menu: sexo, pele, olhos, cabelo (9 estilos), cor do cabelo, barba (6), calça, desgaste
(limpo/sujo/detonado), cor e estado da moto, **Aleatório** e **Trazer moto** (se ela ficou longe ou presa).

## Jeito para quem vai programar (Rojo)

O código fica em `src/` e é sincronizado com o Studio pelo [Rojo](https://rojo.space) 7.4:

```bash
rojo serve          # e no Studio: plugin Rojo → Connect
rojo build -o FimDoMundo.rbxlx   # gera o arquivo do lugar de novo
```

Depois de mudar algo em `src/`, rode o `rojo build` de novo para atualizar o `FimDoMundo.rbxlx`.

## Organização

```text
src/shared   → ReplicatedStorage.Shared
  Config.luau       números do jogo (velocidade da moto, mapa, respawn...)
  Types.luau        tipos Aparencia e Caixa
  Remotes.luau      lista dos RemoteEvents
  Aparencia.luau    opções + gera as peças do visual (rosto, cabelo, barba, mangas, sujeira)
  MotoModelo.luau   gera as peças da moto 160
  EscopetaModelo.luau gera as peças da escopeta (corpo + bomba)
  PistolaModelo.luau  gera as peças da pistola (corpo + ferrolho + carregador)
  Receitas.luau       receitas de craft (material, bancada ou não, tempo)
  Itens.luau          itens do inventário: nome, pilha, se dá para usar, ícone e modelo no chão
  MochilaModelo.luau  gera os blocos da mochila (no espaço do tronco, com e sem colete)
  Acessorios.luau     acessórios das armas: blocos, encaixes de cada arma e efeitos
  PorteModelo.luau    onde cada arma pode prender (cinto/colete/mochila), vagas, coldres/bainha e o ponto do saque
  CintoModelo.luau    gera o cinto com suspensório (no espaço do tronco) e onde ficam a pistola e a faca guardadas
  CapaceteModelo.luau gera os blocos do capacete (no espaço da cabeça) e os lugares dos amassados
  ColeteModelo.luau   gera os blocos do colete (no espaço do tronco), os lugares dos furos e a caixa de suprimentos
  GranadaModelo.luau  gera as peças da granada (corpo + colher + argola) e a conta do arco do arremesso
  Pistola1911Modelo.luau gera as peças da pistola .40 estilo 1911 (corpo + ferrolho + carregador + cão)
  RevolverModelo.luau gera as peças do revólver (corpo + tambor + balas + cão)
  FogueiraModelo.luau fogueira em blocos (pedras, toras, brasas), chamas, lenha e kit no chão e ícones
  ViadutoModelo.luau  o elevado da cidade: tabuleiro, rampas, pilares, vão desabado, ônibus pendurado, acampamento
  EstradaModelo.luau  a rodovia saindo da cidade: engarrafamento, barreira, viaduto e trem, pedágio, placas
  FavelaModelo.luau   favela no morro: relevo em patamares, becos e escadarias, rua em rampas, casas e lugares
  CidadeModelo.luau   ruas e quarteirões da cidade: planta dos lotes (dentro/ocupado) e os blocos
  RuinaModelo.luau    prédios caídos para entrar: hotel desabado, torre tombada e shopping (andares, escadas, loot)
  RoupaModelo.luau    as 14 roupas: funções, vestidas em blocos por parte do corpo, dobradas no chão e ícones
  MetralhadoraModelo.luau metralhadora de reparo em blocos (anel, berço, arma, tampa, fita)
  ViaturaModelo.luau  viatura 4x4 do exército em blocos (corpo, paredes, 4 rodas, 6 lugares e área em pé)
  PredioModelo.luau   prédios de 5, 10 e 15 andares e a farmácia em blocos (+ onde ficam no mapa)
  IA2Modelo.luau      gera as peças do fuzil 5,56 estilo IA2 (corpo + ferrolho + carregador)
  FuzilModelo.luau    gera as peças do fuzil (corpo + alavanca de manejo + carregador)
  FacaModelo.luau     gera as peças da faca
  MachadoModelo.luau  gera as peças do machado de bombeiro
  ZumbiModelo.luau    tipos de zumbi e as peças de cada um (rosto pixel art, roupas, ferimentos)
  PosesArma.luau      poses de duas mãos de cada arma (tronco, ombros, pescoço, Grip) e o braço que alcança um ponto
src/server   → ServerScriptService.Server (único Script)
  Systems/Rede.luau         cria os remotes e limita a frequência dos pedidos
  Systems/Mapa.luau         chão, entulho, ruínas, barris, luz empoeirada
  Systems/Personagens.luau  R15 em blocos com cabeça em cubo, aplica o visual, salva no DataStore
  Systems/Motos.luau        cria a moto de cada jogador, banco, física, "Pilotar"
  Systems/Armas.luau        monta escopeta, pistola, revólver, fuzil, faca, machado, pistola .40 e granada (golpes, arremesso e explosão), entrega no nascimento, tiro e recarga no servidor
  Systems/Coletes.luau      caixa de suprimentos, vestir colete/capacete, dano passando por eles, furos, amassados e queda
  Systems/Inventario.luau   inventário no servidor: espaços, pegar, usar, largar, itens pelo mapa e dos zumbis
  Systems/Cintos.luau       pegar o cinto com suspensório (porta-carregadores, cantil, +2 espaços)
  Systems/Porte.luau        onde prender cada arma, mão presa, armas no chão pelo mapa e os blocos das armas guardadas no corpo
  Systems/Sobrevivencia.luau sede, fôlego/cansaço, correr (Shift), beber (garrafa e poço)
  Systems/Vida.luau         vida sem regeneração padrão, sangramento, bandagem/analgésico/kit e ataduras
  Systems/Infeccao.luau     infecção da mordida: estágios, tosse, veias, antibiótico/soro e virar zumbi ao morrer
  Systems/Predios.luau      monta os prédios e a farmácia no mapa (paredes, escada de mão, loot fixo)
  Systems/Teste.luau        painel de teste da beta (comandos no servidor) e registro de erros
  Systems/Viaturas.luau     viaturas 4x4: bancos, embarque (E/F/G), carroceria para ir em pé, física, faróis e atropelo
  Systems/Metralhadoras.luau instalar/tirar a metralhadora na viatura, atirador, mira, tiros e troca de fita
  Systems/Roupas.luau       vestir/tirar roupas (desenho no corpo, funções somadas), temperatura e clima
  Systems/Fogueiras.luau    fogueiras: montar o kit, pôr lenha, queimar, calor perto, queimadura, chamar zumbi
  Systems/Tempo.luau        tempo: limpo/nublado/chuva/tempestade/neblina, vento, chão molhado e raios
  Systems/Oficina.luau      pôr e tirar acessórios das armas (aba ARMAS)
  Systems/Craft.luau        bancada de trabalho e craft no servidor (confere, espera, gasta e entrega)
  Systems/Mochilas.luau     mochilas jogadas pelo mapa; pegar põe nas costas e aumenta o inventário
  Systems/Alvos.luau        bonecos de treino
  Systems/Zumbis.luau       nascer, vagar, perseguir, atacar e desmontar os zumbis; hordas à noite
  Systems/Ciclo.luau        relógio dia/noite, luz da noite e contagem das hordas
  Util/Caixas.luau          transforma caixa em pixels em Part soldada
  Util/VisualR6.luau        rig R15 (jogador e zumbi) com cabeça em cubo + cola as caixas
src/client   → StarterPlayerScripts.Client (único LocalScript)
  Controllers/Menu.luau       menu de customização
  Controllers/Pilotagem.luau  física da moto e da viatura de quem está dirigindo + velocímetro
  Controllers/Rodas.luau      gira rodas e guidão das motos e as 4 rodas das viaturas
  Controllers/ControleArmas.luau clique/R, mira, HUD de munição de cada arma, coice na câmera
  Controllers/EfeitosArma.luau efeitos, poses e animações das armas de todos os jogadores (inclui a troca de carregador)
  Controllers/AnimZumbi.luau  animação em blocos de todos os zumbis (e chamas ao amanhecer)
  Controllers/HudCiclo.luau   relógio, contador da horda e avisos de noite/amanhecer
  Controllers/AnimCorpo.luau  beber, comer, se tratar, injetar soro, tossir, tremer, sangue pingando, mancar, cansado e correr, por cima das poses
  Controllers/HudSobrevivencia.luau barras de vida, infecção, fome, sede e fôlego, tontura/tela verde/visão turva, clarão do dano, bordas vermelhas e o Shift para correr
  Controllers/HudColete.luau  barras do colete e do capacete e avisos (vestiu, quebrou, espera)
  Controllers/PainelTeste.luau versão na tela e painel de teste da beta (P), com os erros para mandar
  Controllers/Metralhadora.luau giro/recuo/fita/tampa da metralhadora, clarão, cápsulas e elos, mira e HUD do atirador
  Controllers/Fogueiras.luau  chamas, luz piscando, fagulhas e fumaça das fogueiras
  Controllers/Chuva.luau      gotas, respingos, poças, gotas na tela, raios e trovão
  Controllers/Inventario.luau tela do inventário (I) com aba de craft, usar/largar, H usa a melhor cura, avisos de pegar
```

### Como funciona a moto
- Uma caixa invisível (`Raiz`) desliza no chão sem atrito; um `AlignOrientation` mantém a moto em pé e inclina nas curvas,
  e um `LinearVelocity` no plano XZ dá a velocidade.
- Quem senta no `VehicleSeat` vira dono da física (`SetNetworkOwner`) e o cliente dele calcula aceleração/curva lendo
  `ThrottleFloat`/`SteerFloat` (por isso funciona igual no teclado, controle e celular).
- Ao descer, o servidor assume de novo e deixa a moto no descanso lateral onde ela parou.

### Segurança
- O cliente só manda a aparência escolhida; o servidor aceita apenas valores das listas (`Aparencia.validar`)
  e limita pedidos (`Rede.on` com intervalo).
- Tiro: o cliente manda só o ponto mirado; o servidor confere arma na mão, vida, munição e cadência,
  sorteia os chumbos e aplica o dano.
- O movimento da moto é do cliente (como o próprio personagem no Roblox); para um jogo competitivo, adicione checagem
  de velocidade no servidor.
