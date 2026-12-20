# Identidade visual QUADRINHO — texturas e cores

Gerado por `ferramentas/texturas_quadrinho.py`. **Só proposta: nada disto está aplicado no jogo.**

## Paleta única de identidade (12 cores)

Prédios e armas usam só estas cores (as variações são combinações delas); o traço, a hachura e a
retícula são sempre no **nanquim**. A aguada e o grão do papel criam tons intermediários na imagem final.

| cor | hex | uso |
|---|---|---|
| nanquim | `#1c1714` | o traço: contorno, hachura e retícula de TUDO (nunca preto puro) |
| fuligem | `#3b3531` | sombra profunda, fuligem, borracha, metal escuro |
| aco | `#5b6876` | metal frio, vidro, aço de lâmina e cano |
| concreto | `#857e72` | concreto, reboco cinza, asfalto gasto |
| oliva | `#5c6339` | pintura militar, lona, camuflagem |
| madeira | `#7c5636` | tapume, coronha, cabo |
| ferrugem_escura | `#6a2f1d` | ferrugem funda, couro escuro, tijolo na sombra |
| ferrugem | `#b4502c` | ferrugem viva, tijolo, couro |
| vermelho_hq | `#a1302a` | acento de quadrinho: pichação, cartaz, alerta |
| alerta | `#d8a23c` | amarelo de perigo, latão, munição, faixa de rua |
| poeira | `#c4b394` | poeira, areia, madeira clara, reboco claro |
| papel | `#e8dfc8` | papel velho: luz, brilho e balão de fala |

## PRÉDIOS

### concreto_hachura
Uso sugerido: parede de concreto aparente (fôrma e furos de tirante), viaduto.

- **cinza** — paleta: nanquim + concreto + poeira + fuligem + ferrugem_escura. Cores principais na imagem: `#3c3630` (3%) `#575048` (16%) `#6e655b` (18%) `#827b6f` (59%) `#a19580` (2%)
- **areia** — paleta: nanquim + poeira + papel + concreto + ferrugem. Cores principais na imagem: `#4d443a` (3%) `#716758` (3%) `#8c816e` (6%) `#a89a82` (27%) `#bfae91` (50%) `#cebfa1` (7%)
- **escuro** — paleta: nanquim + fuligem + concreto + ferrugem. Cores principais na imagem: `#2b2522` (31%) `#3a3430` (62%) `#4d4640` (3%) `#7a432e` (1%) `#635b52` (3%)

### tijolo_nanquim
Uso sugerido: muro e casa de tijolo baiano/maciço, desenhado a nanquim.

- **barro** — paleta: nanquim + ferrugem + vermelho_hq + poeira + ferrugem_escura. Cores principais na imagem: `#2a1f1a` (13%) `#472f25` (11%) `#643829` (9%) `#7f402f` (13%) `#9b5135` (35%) `#8d7d67` (5%) `#a49177` (6%)
- **queimado** — paleta: nanquim + ferrugem_escura + ferrugem + concreto + fuligem. Cores principais na imagem: `#241d18` (14%) `#3c2a23` (22%) `#5e3426` (37%) `#504941` (4%) `#685f55` (7%) `#9a4e32` (4%) `#7b7266` (7%)
- **caiado** — paleta: nanquim + papel + poeira + concreto. Cores principais na imagem: `#27211d` (11%) `#645e54` (9%) `#756f63` (10%) `#857d6f` (11%) `#988f7d` (10%) `#a8a08e` (12%) `#b8b09e` (13%)

### parede_pichada
Uso sugerido: muro de rua com explosão estilo HQ e tags inventadas (sem texto real).

- **vermelho** — paleta: nanquim + concreto + vermelho_hq + alerta + fuligem. Cores principais na imagem: `#1a1413` (3%) `#914230` (3%) `#655e54` (4%) `#736c61` (9%) `#837c70` (68%) `#b27336` (4%) `#d0983b` (6%)
- **alerta** — paleta: nanquim + poeira + alerta + vermelho_hq + ferrugem_escura. Cores principais na imagem: `#171311` (3%) `#a33a2c` (6%) `#b2683b` (3%) `#a19077` (10%) `#c0af91` (70%)
- **noturno** — paleta: nanquim + fuligem + alerta + aco. Cores principais na imagem: `#1d1715` (4%) `#39332f` (82%) `#525453` (2%) `#616970` (6%) `#80755a` (2%)

### zinco_riscado
Uso sugerido: telhado e barraco de zinco ondulado, riscado e enferrujado.

- **aco** — paleta: nanquim + aco + papel + fuligem + ferrugem. Cores principais na imagem: `#403f40` (22%) `#6f3624` (5%) `#4e535a` (8%) `#7e4330` (3%) `#596571` (32%) `#73797d` (8%) `#9f9f98` (20%)
- **velho** — paleta: nanquim + concreto + poeira + fuligem + ferrugem. Cores principais na imagem: `#423c37` (11%) `#703623` (4%) `#524c44` (10%) `#625a51` (7%) `#71695e` (7%) `#847c6f` (37%) `#9d917c` (19%)
- **pintado** — paleta: nanquim + oliva + poeira + fuligem + ferrugem. Cores principais na imagem: `#3e3b2e` (18%) `#4b4c33` (13%) `#743a23` (8%) `#5a5f38` (31%) `#696b45` (8%) `#7d7457` (2%) `#8d8665` (19%)

### vidro_impacto
Uso sugerido: vitrine e janela estilhaçada (linhas de impacto e reflexo em traços).

- **frio** — paleta: nanquim + aco + papel + fuligem. Cores principais na imagem: `#1e1a19` (2%) `#2e2d2d` (3%) `#3f4042` (4%) `#4b4f54` (7%) `#5a6673` (79%) `#7d8183` (2%)
- **sujo** — paleta: nanquim + concreto + poeira + fuligem. Cores principais na imagem: `#231d1a` (3%) `#3a342e` (3%) `#514a43` (4%) `#635c54` (6%) `#726b61` (8%) `#847d71` (72%) `#9a907f` (3%)
- **noite** — paleta: nanquim + fuligem + aco. Cores principais na imagem: `#231d1a` (8%) `#39332f` (87%) `#414142` (2%) `#494d52` (2%) `#535b65` (1%)

### tapume_madeira
Uso sugerido: tapume de tábuas pregadas em porta/janela de casa abandonada.

- **madeira** — paleta: nanquim + madeira + poeira + ferrugem_escura + aco. Cores principais na imagem: `#1e1815` (6%) `#402e21` (19%) `#61462e` (18%) `#79583b` (29%) `#866a4e` (27%)
- **clara** — paleta: nanquim + poeira + papel + madeira + aco. Cores principais na imagem: `#4e453a` (8%) `#62584a` (8%) `#796e5c` (7%) `#91846e` (8%) `#a3957d` (10%) `#b9ab90` (39%) `#c8b89b` (12%)
- **pintada** — paleta: nanquim + oliva + poeira + fuligem + ferrugem. Cores principais na imagem: `#1d1815` (6%) `#353422` (21%) `#4f5333` (24%) `#646742` (31%) `#757451` (18%)

### asfalto_reticula
Uso sugerido: rua e estacionamento: retícula de asfalto, faixa e remendo.

- **cinza** — paleta: nanquim + concreto + poeira + fuligem + alerta. Cores principais na imagem: `#433d38` (12%) `#524c44` (12%) `#625b52` (15%) `#726a60` (17%) `#817a6d` (19%) `#948a7a` (11%) `#bb9348` (6%)
- **escuro** — paleta: nanquim + fuligem + concreto + papel. Cores principais na imagem: `#241f1c` (33%) `#36312c` (42%) `#48423c` (9%) `#59534b` (5%) `#a8a190` (4%) `#b8b09e` (4%)
- **terra** — paleta: nanquim + madeira + poeira + ferrugem_escura + alerta. Cores principais na imagem: `#6c3621` (18%) `#75492e` (43%) `#815a3a` (16%) `#8c694b` (7%) `#a67834` (3%) `#9d7f60` (3%) `#bb8a3b` (6%)

### ferrugem_aguada
Uso sugerido: chapa, contêiner e caixa d'água: ferrugem em aguada com contorno.

- **aco** — paleta: nanquim + aco + ferrugem + ferrugem_escura + papel. Cores principais na imagem: `#2f2420` (4%) `#4f2f26` (4%) `#683221` (9%) `#774130` (6%) `#924f3a` (6%) `#5a6774` (66%) `#80878b` (3%)
- **oliva** — paleta: nanquim + oliva + ferrugem + ferrugem_escura + poeira. Cores principais na imagem: `#2f2419` (4%) `#49311e` (5%) `#6a3620` (14%) `#5b6238` (67%) `#8e4c2b` (8%) `#7a7a53` (2%)
- **alerta** — paleta: nanquim + alerta + ferrugem + ferrugem_escura + papel. Cores principais na imagem: `#3f2919` (4%) `#6c381e` (14%) `#894c24` (5%) `#a05729` (5%) `#b4682f` (4%) `#d49f3b` (66%) `#dab162` (3%)

### cartaz_hq
Uso sugerido: tapume e poste com páginas de quadrinho coladas e rasgadas (balão vazio).

- **vermelho** — paleta: nanquim + concreto + papel + vermelho_hq + aco. Cores principais na imagem: `#261e1b` (12%) `#43342e` (10%) `#57534c` (7%) `#92493d` (7%) `#726e67` (24%) `#847c70` (21%) `#ded5bf` (7%)
- **oliva** — paleta: nanquim + poeira + papel + oliva + ferrugem. Cores principais na imagem: `#241e18` (11%) `#3d3329` (9%) `#594d3b` (8%) `#a49780` (13%) `#b6a78c` (17%) `#c5b79b` (11%) `#ded5be` (8%)
- **noite** — paleta: nanquim + fuligem + poeira + aco + vermelho_hq. Cores principais na imagem: `#27201c` (18%) `#39322e` (38%) `#51443c` (7%) `#904336` (7%) `#65635e` (11%) `#8a7b64` (8%) `#a89980` (5%)

### porta_aco_rebites
Uso sugerido: porta de abrigo/bunker, contêiner e caminhão blindado.

- **aco** — paleta: nanquim + aco + papel + fuligem + ferrugem. Cores principais na imagem: `#262221` (5%) `#3c3a3a` (19%) `#4c5259` (18%) `#586370` (54%) `#797f83` (3%)
- **oliva** — paleta: nanquim + oliva + poeira + fuligem + ferrugem. Cores principais na imagem: `#28241b` (6%) `#3e3b2e` (20%) `#565b36` (67%) `#656742` (4%) `#75754f` (2%)
- **vermelha** — paleta: nanquim + vermelho_hq + poeira + ferrugem_escura + ferrugem. Cores principais na imagem: `#2e1b17` (4%) `#43201c` (4%) `#602a1d` (6%) `#772d22` (21%) `#972f29` (60%) `#9e4c3f` (4%)

### muro_baleado
Uso sugerido: muro de reboco com marcas de bala mostrando o tijolo.

- **reboco** — paleta: nanquim + poeira + papel + fuligem + ferrugem. Cores principais na imagem: `#4f3c32` (2%) `#9f9178` (5%) `#afa085` (6%) `#c0af91` (76%) `#cebe9f` (6%)
- **cinza** — paleta: nanquim + concreto + poeira + fuligem + ferrugem. Cores principais na imagem: `#4c3b31` (3%) `#5f584f` (2%) `#6e685e` (6%) `#837c70` (86%) `#9c917e` (2%)
- **pintado** — paleta: nanquim + alerta + papel + ferrugem_escura + ferrugem. Cores principais na imagem: `#382419` (2%) `#6c3e21` (3%) `#b08434` (6%) `#d39e3b` (83%) `#dbae59` (2%)

### fuligem_incendio
Uso sugerido: parede depois de incêndio: línguas de fuligem e brasa.

- **reboco** — paleta: nanquim + poeira + fuligem + alerta. Cores principais na imagem: `#302a24` (7%) `#484034` (10%) `#5d5345` (9%) `#746958` (6%) `#91836c` (4%) `#ae9e82` (16%) `#bdad8f` (42%)
- **tijolo** — paleta: nanquim + ferrugem + fuligem + alerta. Cores principais na imagem: `#2c1e19` (6%) `#4a2e22` (17%) `#663b28` (8%) `#874228` (4%) `#744d29` (4%) `#aa4d2b` (57%) `#8c5d2e` (3%)
- **concreto** — paleta: nanquim + concreto + fuligem + vermelho_hq. Cores principais na imagem: `#27221e` (5%) `#3c3530` (16%) `#5a2e29` (4%) `#504942` (8%) `#75423c` (4%) `#605850` (5%) `#7e776c` (58%)

## ARMAS

### metal_brilho_hachura
Uso sugerido: ferrolho, cano e corpo de metal escuro com brilho de HQ.

- **aco** — paleta: nanquim + aco + concreto + fuligem + papel. Cores principais na imagem: `#555351` (13%) `#5f6265` (36%) `#6a737b` (36%) `#858581` (3%) `#9a9992` (3%) `#afab9f` (4%) `#c0baab` (3%)
- **oxidado** — paleta: nanquim + fuligem + aco + poeira. Cores principais na imagem: `#433c35` (84%) `#5e564b` (3%) `#726859` (3%) `#837b6c` (3%) `#948b7a` (4%) `#ab9e87` (3%)
- **latao** — paleta: nanquim + madeira + alerta + ferrugem_escura + papel. Cores principais na imagem: `#825b41` (85%) `#9c7a5d` (3%) `#aa8e72` (3%) `#c2a67f` (3%) `#cfb791` (4%) `#dbcbab` (3%)

### madeira_veio_nanquim
Uso sugerido: coronha, guarda-mão e cabo de machado com veio a nanquim.

- **nogueira** — paleta: nanquim + madeira + poeira + ferrugem_escura + fuligem. Cores principais na imagem: `#1c1714` (8%) `#2e231b` (6%) `#433122` (7%) `#553d29` (9%) `#6c4d34` (42%) `#796048` (28%)
- **clara** — paleta: nanquim + poeira + papel + madeira + ferrugem_escura. Cores principais na imagem: `#181411` (6%) `#564c40` (4%) `#6c6151` (6%) `#817460` (8%) `#91826c` (12%) `#9e917a` (16%) `#ad9f86` (40%)
- **avermelhada** — paleta: nanquim + ferrugem + alerta + ferrugem_escura + fuligem. Cores principais na imagem: `#1a1614` (7%) `#2f1f18` (5%) `#48281b` (5%) `#5e321f` (6%) `#7d4224` (20%) `#9b5029` (57%)

### polimero_reticula
Uso sugerido: pistola, carregador e coronha de polímero com área de pegada.

- **preto** — paleta: nanquim + fuligem + concreto. Cores principais na imagem: `#211c19` (35%) `#2f2a26` (28%) `#3d3733` (20%) `#554f48` (15%) `#686158` (2%)
- **oliva** — paleta: nanquim + oliva + poeira + fuligem. Cores principais na imagem: `#1f1a16` (3%) `#2d2922` (4%) `#3e3a31` (33%) `#4d4d36` (29%) `#5e623e` (16%) `#757253` (5%) `#898561` (10%)
- **areia** — paleta: nanquim + poeira + papel + madeira. Cores principais na imagem: `#625140` (9%) `#846041` (18%) `#907051` (10%) `#988268` (12%) `#ae987a` (10%) `#c3b293` (14%) `#d5c7ab` (13%)

### lamina_reflexo
Uso sugerido: faca, facão e machadinha: aço com reflexo em traços e fio.

- **aco** — paleta: nanquim + aco + papel + fuligem. Cores principais na imagem: `#393737` (28%) `#4c5056` (13%) `#586471` (48%) `#7d8183` (4%) `#999a95` (3%) `#bbb7aa` (2%) `#dbd4c0` (2%)
- **escuro** — paleta: nanquim + fuligem + aco + poeira. Cores principais na imagem: `#25201d` (40%) `#39332f` (48%) `#444241` (4%) `#8b806d` (1%) `#bcab8e` (1%)
- **bronze** — paleta: nanquim + madeira + alerta + ferrugem_escura + papel. Cores principais na imagem: `#57301f` (23%) `#6d3f27` (14%) `#775234` (50%) `#926839` (4%) `#977a60` (2%)

### fita_adesiva
Uso sugerido: cabo enrolado com fita (arma improvisada, taco, cano).

- **prata** — paleta: nanquim + concreto + papel + fuligem + madeira. Cores principais na imagem: `#211b17` (7%) `#43362b` (6%) `#544c43` (6%) `#755234` (29%) `#665c51` (8%) `#7d7162` (39%) `#9b9180` (2%)
- **preta** — paleta: nanquim + fuligem + concreto + aco. Cores principais na imagem: `#1d1916` (8%) `#2f2c2a` (19%) `#3e3b3b` (40%) `#4d4d4e` (4%) `#576370` (28%) `#67625a` (2%)
- **alerta** — paleta: nanquim + alerta + papel + ferrugem_escura + fuligem. Cores principais na imagem: `#241c15` (8%) `#39322d` (33%) `#52432f` (3%) `#7c4c25` (5%) `#93652d` (7%) `#a77c33` (14%) `#b88b39` (26%)

### corrosao_pontilhada
Uso sugerido: arma achada no lixo: corrosão em pontos com retícula.

- **aco** — paleta: nanquim + aco + ferrugem + ferrugem_escura + papel. Cores principais na imagem: `#362823` (3%) `#4a4243` (3%) `#6f3726` (31%) `#76483b` (6%) `#6d5756` (4%) `#5a6674` (50%)
- **escuro** — paleta: nanquim + fuligem + ferrugem + ferrugem_escura + poeira. Cores principais na imagem: `#36261f` (4%) `#3c3430` (53%) `#6c3422` (39%) `#8a4026` (1%) `#a3492a` (1%)
- **oliva** — paleta: nanquim + oliva + ferrugem + ferrugem_escura + poeira. Cores principais na imagem: `#3f2f1f` (3%) `#504429` (2%) `#713922` (37%) `#71512f` (5%) `#5b6138` (51%)

### camuflagem_traco
Uso sugerido: corpo de fuzil pintado à mão: camuflagem em traço solto.

- **mata** — paleta: nanquim + oliva + madeira + fuligem. Cores principais na imagem: `#2d2820` (3%) `#3b362c` (10%) `#4e4730` (17%) `#5b6038` (46%) `#715736` (24%)
- **deserto** — paleta: nanquim + poeira + madeira + concreto + ferrugem_escura. Cores principais na imagem: `#7b5537` (10%) `#836449` (9%) `#8d7359` (10%) `#887e70` (8%) `#9e8367` (8%) `#a6947b` (7%) `#bead8f` (46%)
- **cidade** — paleta: nanquim + concreto + aco + fuligem. Cores principais na imagem: `#2b2723` (2%) `#3f3b37` (13%) `#555351` (12%) `#646a6f` (27%) `#807a6f` (46%)

### cano_fuligem
Uso sugerido: cano e escapamento com fuligem em hachura e anel de reforço.

- **aco** — paleta: nanquim + aco + papel + fuligem. Cores principais na imagem: `#2a2826` (19%) `#3c3937` (38%) `#484a4c` (9%) `#57616b` (29%) `#a19e93` (3%)
- **queimado** — paleta: nanquim + ferrugem_escura + alerta + fuligem. Cores principais na imagem: `#312219` (28%) `#433228` (39%) `#643121` (27%) `#7b542c` (2%) `#9b7035` (2%)
- **oliva** — paleta: nanquim + oliva + poeira + fuligem. Cores principais na imagem: `#29261d` (17%) `#3d3a2e` (49%) `#585d39` (29%) `#817a5f` (3%) `#a19679` (2%)

### tinta_descascada_arma
Uso sugerido: arma pintada com a tinta lascando e enrolando.

- **oliva** — paleta: nanquim + oliva + aco + fuligem + poeira. Cores principais na imagem: `#26231f` (3%) `#34342b` (2%) `#404446` (1%) `#545936` (85%) `#4e555a` (8%)
- **vermelha** — paleta: nanquim + vermelho_hq + aco + ferrugem_escura + papel. Cores principais na imagem: `#2d211e` (3%) `#413736` (2%) `#812d23` (15%) `#972f28` (69%) `#5d5053` (9%)
- **alerta** — paleta: nanquim + alerta + aco + fuligem + papel. Cores principais na imagem: `#312c26` (4%) `#50504f` (4%) `#5d5f5d` (6%) `#7f6433` (5%) `#987535` (7%) `#af8537` (10%) `#c89639` (60%)

### couro_costura
Uso sugerido: cabo de faca, empunhadura, bainha e coldre com costura desenhada.

- **marrom** — paleta: nanquim + madeira + poeira + ferrugem_escura + papel. Cores principais na imagem: `#5a3e29` (4%) `#795334` (81%) `#876648` (4%) `#92775b` (3%) `#e3d9c2` (3%)
- **vermelho** — paleta: nanquim + ferrugem + alerta + ferrugem_escura + papel. Cores principais na imagem: `#7e3b23` (6%) `#974527` (13%) `#b2502c` (68%) `#b46935` (5%) `#e5dbc4` (2%)
- **preto** — paleta: nanquim + fuligem + concreto + alerta. Cores principais na imagem: `#26211e` (4%) `#39332f` (84%) `#514940` (5%) `#745e38` (1%) `#d5a03b` (2%)

### latao_municao
Uso sugerido: cinto de munição, caixa de balas e detalhe de latão.

- **latao** — paleta: nanquim + alerta + papel + madeira + aco. Cores principais na imagem: `#231e1c` (11%) `#38312c` (47%) `#523d1e` (6%) `#464b51` (5%) `#906b31` (10%) `#b18737` (12%) `#e5dac2` (3%)
- **cobre** — paleta: nanquim + ferrugem + alerta + ferrugem_escura + concreto. Cores principais na imagem: `#271f1c` (15%) `#3f2218` (6%) `#38322e` (41%) `#773821` (8%) `#5e564d` (5%) `#934629` (15%) `#d1993a` (4%)
- **aco** — paleta: nanquim + aco + papel + fuligem + alerta. Cores principais na imagem: `#24201d` (17%) `#37322e` (48%) `#43474d` (9%) `#4f5862` (12%) `#8e6c2d` (5%) `#727678` (2%) `#e2d9c4` (3%)

### arranhoes_desgaste
Uso sugerido: qualquer arma muito usada: arranhões em traço e beira gasta.

- **oliva** — paleta: nanquim + oliva + aco + fuligem + papel. Cores principais na imagem: `#4d4e35` (37%) `#515956` (5%) `#5b6239` (57%) `#74765f` (1%) `#898b7b` (1%)
- **preta** — paleta: nanquim + fuligem + aco + papel. Cores principais na imagem: `#35302c` (92%) `#404042` (3%) `#484e54` (3%) `#595e64` (1%) `#7c7a75` (1%)
- **areia** — paleta: nanquim + poeira + aco + madeira + papel. Cores principais na imagem: `#6e6e6b` (4%) `#927455` (7%) `#888276` (2%) `#9e8465` (9%) `#ae987a` (22%) `#c3b193` (54%)
