# Fim do Mundo — Beta 0.95.0 (roteiro de teste)

Esta é a primeira versão para testar o jogo inteiro no Roblox Studio. Tudo o que foi feito até agora está nela:
personagem, moto, 8 armas, acessórios, munição, inventário e craft, fome/sede/cansaço, vida e cura, infecção,
zumbis e hordas, prédios e farmácia e a viatura 4x4 (2 na frente, 4 sentados atrás e espaço para ir em pé) a metralhadora de reparo que se instala nela as roupas com temperatura, a chuva e o tempo, a fogueira, os prédios caídos para entrar, as ruas e quarteirões da cidade, a favela no morro, a estrada saindo da cidade e (novo na 0.12.0) o elevado da cidade. **Nada disso foi rodado no Studio ainda** — a beta serve justamente para achar o
que precisa de ajuste.

## 1. Como abrir

1. Abra o **Roblox Studio** e vá em **File → Open from File…**.
2. Escolha `FimDoMundo_beta.rbxlx`.
3. Aperte **Play** (F5). No canto de baixo, à direita, aparece `FIM DO MUNDO v0.95.0-beta · P: PAINEL DE TESTE`.
4. Deixe a janela **Output** aberta (**View → Output**): qualquer erro aparece lá em vermelho.

**Testar com mais de um jogador no Studio:** aba **Test → Clients and Servers**, escolha 2 jogadores e clique em
**Start**. Abre um servidor e duas janelas de jogador.

**Testar com amigos no Roblox de verdade:**
1. **File → Publish to Roblox** (crie um jogo novo).
2. Em **Game Settings → Permissions**, deixe só para você ou para os amigos que vão testar.
3. Para o painel de teste aparecer para eles, coloque o UserId de cada um em `src/shared/Config.luau`,
   em `TESTADORES = { 12345678, 87654321 }`. Depois gere o arquivo de novo (ou peça para eu gerar).
4. Para salvar a aparência do personagem no Studio: **Game Settings → Security → Enable Studio Access to API
   Services** (só funciona depois de publicar). Sem isso o jogo funciona, só não salva.

## 2. Painel de teste (tecla P)

Só aparece no Studio, para o dono do jogo e para quem estiver em `TESTADORES`. Os botões pedem; quem faz é o servidor.

| Parte | O que faz |
|---|---|
| ARMAS | Dá cada arma (ou TODAS), já com uma pilha da munição dela. |
| EQUIPAMENTO | Veste colete, capacete, mochila, cinto ou tudo (para as armas terem onde prender). |
| ITENS | Põe no inventário qualquer item: comida, água, remédios, acessórios, munição, sucata, pano. |
| VIDA, FOME E SEDE | Curar tudo, tomar 20/60 de dano, sangrar leve/forte, fome e sede em 10, cansar, modo deus. |
| INFECÇÃO | Pula direto para mordida nova (10%), febre (40%), grave (70%), terminal (95%), virar zumbi (99%) ou cura. |
| IR PARA | Teleporta: nascimento, poço, bancada, farmácia (fora e dentro), cada prédio, o telhado do de 10 andares e a viatura 4x4. |
| MUNDO | Meio-dia, quase noite, noite (horda), amanhecer, 5 zumbis perto, um brutamontes, matar zumbis, loot aqui. |
| Embaixo | Versão, o que tem no mapa, sistemas que falharam ao iniciar e os últimos erros do servidor e do cliente. |

## 3. Roteiro (marque o que funcionou)

### Personagem e moto
- [ ] Menu de personagem abre, muda pele/cabelo/barba/roupa e o boneco muda na hora.
- [ ] Anda com WASD, a câmera segue; a moto aparece e dá para pilotar.
- [ ] Atropelar zumbi de moto: ele voa ou se desmonta.

### Armas
- [ ] Nasce só com a faca na bainha da perna.
- [ ] Sem cinto/colete/mochila, a arma pega fica **presa na mão direita** (não guarda).
- [ ] Vestindo o equipamento, cada arma vai para o lugar dela no corpo e o saque anima.
- [ ] Atirar com cada arma (Glock, .40, revólver, AK, 5,56, escopeta), recarregar com R (gasta munição do inventário).
- [ ] Faca e machado: combo de golpes. Granada: segura, joga e explode.
- [ ] Aba ARMAS do inventário: pôr mira, luneta, silenciador, lanterna (L liga), empunhadura e carregador estendido.
- [ ] Botão direito mira; com silenciador os zumbis longe não escutam.

### Inventário e craft
- [ ] I abre o inventário; usar e largar itens; pegar pilhas no chão (segurar E).
- [ ] Mochila dá +8 espaços; cinto +2.
- [ ] Craft (em qualquer lugar e na bancada): bandagem, kit de reparo, granada, mochila, cinto, munição, acessórios,
      kit de primeiros socorros.

### Sobrevivência
- [ ] Barras de VIDA, FOME, SEDE e FÔLEGO em cima; Shift corre e cansa.
- [ ] Comer (lata, barra, maçã, bolacha) e beber (garrafa e poço) com animação.
- [ ] Vida só volta sozinha até 60; tomar dano pisca a tela de vermelho; abaixo de 25 manca.
- [ ] Sangramento pinga no chão; H usa a melhor cura (bandagem, analgésico, kit) com animação.

### Infecção
- [ ] Mordida às vezes infecta (barra verde aparece, marca da mordida no braço).
- [ ] Febre: câmera balança e tela esverdeada. Grave: tosse, veias, visão turva. Terminal: treme e perde vida.
- [ ] Kit logo no começo limpa a mordida; antibiótico segura 3 min; soro cura.
- [ ] Morrer infectado: o corpo some e levanta um "Zumbi <seu nome>" no lugar.

### Zumbis, noite e hordas
- [ ] Zumbis vagam, sentem o jogador, atacam; tiro chama zumbis de longe.
- [ ] À noite vem a horda; ao amanhecer os da horda fogem correndo e somem.
- [ ] Brutamontes às vezes deixa soro antiviral.

### Prédios e farmácia
- [ ] A rua com a farmácia e os prédios de 5, 10 e 15 andares aparece no mapa e não dá para atravessar as paredes.
- [ ] Entrar na farmácia pela porta e achar remédios nas gôndolas e no balcão (voltam 90 s depois).
- [ ] Subir a escada de mão do prédio de 10 andares até o telhado e achar os itens lá em cima.
- [ ] Nenhum item, arma, zumbi ou entulho nasce dentro das paredes.

### Viatura 4x4
- [ ] Há 3 viaturas paradas pelo mapa (uma perto do nascimento, uma na rua dos prédios); no painel, IR PARA → VIATURA 4X4.
- [ ] **E** perto dela: senta no volante. **F**: senta no lugar livre mais perto. **G**: sobe em pé na carroceria.
- [ ] Dirigir: W/S acelera e freia/ré, A/D curva, Shift freio de mão, velocímetro na tela; as 4 rodas giram e as da
      frente viram.
- [ ] Sentados: motorista + 1 na cabine e 4 nos bancos da carroceria. Com os 6 cheios, F avisa para subir em pé (G).
- [ ] **Em pé na carroceria:** com ela andando (e fazendo curva), quem está em pé vai junto e não cai pelas laterais.
- [ ] Atropelar zumbis (mata mais fácil que a moto) e atirar sentado ou em pé na carroceria.
- [ ] Espaço (ou E, para o motorista) desce. À noite os faróis acendem.

### Metralhadora de reparo (novo na 0.3.0)
- [ ] Painel → ITENS → METRALHADORA DE REPARO e MUNIÇÃO 7,62; IR PARA → VIATURA 4X4.
- [ ] Usar o item perto da viatura (ou **T** no aviso) instala o anel com a metralhadora em cima da carroceria.
- [ ] **T** de novo: fica em pé no meio do anel, segurando as manoplas; o corpo gira junto quando a arma gira.
- [ ] Mira com o mouse; **segurar o clique** atira; **R** troca a fita (gasta 7,62 do inventário; tampa abre).
- [ ] A cada tiro: cano recua, fita anda, clarão, fumaça, traçante, cápsulas caindo por baixo e elos pela direita.
- [ ] Zumbis morrem; os de longe vêm atrás do barulho. Outro jogador vê a arma girando e os efeitos.
- [ ] Com alguém dirigindo e você na metralhadora, atirar com a viatura andando.
- [ ] Segurar **Y** (sem ninguém no anel) tira a metralhadora de volta para o inventário.

### Roupas e temperatura (novo na 0.4.0)
- [ ] Painel → ITENS: pegue roupas (camisetas, jaquetas, calças, tênis, coturno, bota). USAR veste e aparece no corpo.
- [ ] Vestir outra no mesmo lugar devolve a antiga ao inventário. Aba **ROUPAS** do inventário: TIRAR e o total.
- [ ] Calça cargo / parka / camisa tática aumentam os espaços do inventário; tirar com o inventário cheio derruba o
      que sobra no chão (não some).
- [ ] Painel → MUNDO → MADRUGADA (FRIO): termômetro azul, fumaça da respiração, tremendo, bordas de gelo; vestir
      parka + calça térmica + bota resolve. Entrar na farmácia (teto) também ajuda.
- [ ] Painel → MUNDO → MEIO-DIA (CALOR): sede cai mais rápido, suor; com parka de dia vira insolação.
- [ ] Tênis deixa mais rápido; jaqueta de couro faz a mordida tirar menos vida.
- [ ] Morrer: as roupas ficam no chão onde caiu.

### Chuva e tempo (novo na 0.5.0)
- [ ] Painel → MUNDO → TEMPO: CHUVA: o céu escurece aos poucos, as gotas caem inclinadas, respingam, poças aparecem;
      embaixo do teto da farmácia não chove em você. Embaixo do relógio aparece "CHUVA".
- [ ] Barra MOLHADO sobe na chuva e desce no abrigo; molhado dá mais frio. Capa de chuva (ITENS) quase não molha.
- [ ] Parado na chuva: "BEBENDO ÁGUA DA CHUVA" e a sede sobe.
- [ ] TEMPO: TEMPESTADE: raios caem por perto (clarão, trovão, marca no chão); perto demais machuca.
- [ ] TEMPO: NEBLINA: não se vê longe; zumbis demoram a te ver.
- [ ] Na chuva, moto e viatura derrapam mais. Tiros com chuva chamam menos zumbis.
- [ ] O jogo continua liso com chuva forte (são até 260 gotas em volta da câmera).

### Fogueira (novo na 0.6.0)
- [ ] Painel → IR PARA → FOGUEIRA DO ACAMPAMENTO: a fogueira está acesa (chamas tremendo, luz, fagulhas, fumaça).
- [ ] Painel → MUNDO → MADRUGADA (FRIO): longe dela "FRIO"; chegando perto o termômetro vira "AQUECENDO" e o
      frio some. Parado e sem arma, o boneco estende as mãos pro fogo.
- [ ] Molhado (TEMPO: CHUVA, depois LIMPO): perto do fogo a barra MOLHADO desce rápido.
- [ ] ITENS → LENHA (umas 4) e PANO; craft "Kit de fogueira"; USAR o kit: aparece uma fogueira na sua frente.
- [ ] Segurar E nela: "+LENHA"; o fogo cresce. Sem lenha: aviso.
- [ ] TEMPO: TEMPESTADE com a fogueira no descampado: ela apaga, fica a brasa com fumaça e depois some.
- [ ] Pisar no meio do fogo machuca. À noite, zumbis vêm pra perto da fogueira que você montou.

### Desmembramento (novo na 0.39.0)
- [ ] Atirar 2 vezes na perna de um Corredor com a pistola: a perna voa, ele cai e rasteja devagar puxando com os braços.
- [ ] Atirar no braço: o braço voa (com a manga), sangue espirra e o toco pinga; a mordida dele fica mais fraca.
- [ ] Machado no braço/perna: corta mais rápido que a bala. Tiro na cabeça (zumbi com pouca vida): a cabeça voa.
- [ ] Granada perto de um zumbi forte (Brutamontes) que sobrevive: perde membros.
- [ ] Zumbi rastejando: não sobe em carro; sem os dois braços: não soca vidro.
- [ ] Morrer com tiro na cabeça / granada / mordida: o membro voa. Pedaços somem depois de ~20 s; servidor sem travar.

### Som e partículas (novo na 0.38.0) — lista completa em NOTAS_SOM_PARTICULAS.md
- [ ] Ouvir cada arma (tiro, cauda, recarga), passos em vários chãos (sem passo dobrado), moto/viatura, zumbis, chuva/trovão, fogueira.
- [ ] Faíscas ao acertar metal, poeira no pouso, migalhas comendo; craftar na bancada martelando.
- [ ] Muitos tiros juntos: o som não estoura (limite de sons) e o FPS fica ok.

### Pistola caseira e lanterna (novo na 0.37.0)
- [ ] Painel de teste → PISTOLA CASEIRA: atira (8 tiros, mais espalhado), recarga com tranco do carregador, guarda no peito.
- [ ] Com texturas ligadas: a pistola caseira com aço, madeira, fita e vergalhão enferrujado (como fotos/cartoon/arma_sucata.png).
- [ ] Achar uma lanterna (loot) e USAR: aparece no peito e ilumina para a frente (bom à noite); USAR de novo desliga; largar o item: some.

### Jogabilidade e interface (novo na 0.36.0) — roteiros completos em NOTAS_JOGABILIDADE.md e NOTAS_INTERFACE.md
- [ ] Andar/correr/virar: o corpo inclina e deita nas curvas, sem tremer; pular de um muro: agacha ao cair.
- [ ] Atirar com cada arma: tranco no corpo e na câmera, voltando rápido; rajada não sobe a mira sem fim.
- [ ] Correr armado: a arma abaixa; clicar/mirar: volta na hora. Andar de lado armado: as pernas seguem o passo.
- [ ] Rolar, deitar/recarregar deitado, comer, vasculhar e moto continuam como antes.
- [ ] HUD, colete, relógio, inventário (I), menu (M), painel (P) no estilo quadrinho; barras piscam no crítico; celular ok.

### Texturas cartoon (novo na 0.34.0)
- [ ] Com Allow Mesh / Image APIs ligado: prédios, rua, carros e armas com contorno, volume e brilho (como fotos/cartoon/).
- [ ] Paredes de reboco com alguns pedaços quebrados mostrando tijolo (não em todas; sempre nos mesmos lugares).
- [ ] Carros com um reflexo só (sem listras) e pouca ferrugem; metal das armas liso com brilho na quina.
- [ ] Trocar `TEXTURA_ESTILO` para "poeira" em Config.luau: volta ao estilo de antes.

### Texturas nas armas (novo na 0.33.0)
- [ ] Com Allow Mesh / Image APIs ligado: sacar cada arma — ferrolho/receptor em aço oxidado, cabo pontilhado na pistola,
      coronhas de madeira com veio, fitas na escopeta/fuzil/IA2, granada verde-oliva lascada, lâmina escovada na faca.
- [ ] Mira, boca do cano e munição continuam lisas; o ferrolho/carregador levam a textura junto na animação.

### Fumaça (novo na 0.32.0)
- [ ] Subir na moto/viatura: baforada escura na partida; parado, fumacinha clara saindo do escapamento (atrás, à direita).
- [ ] Acelerar forte: fumaça mais rápida, grossa e escura, ficando para trás no ar. Descer: para de sair.
- [ ] Atirar várias vezes com cada arma: depois da rajada, fio de fumaça subindo do cano por alguns segundos.
- [ ] Muitos tiros + veículos: FPS ok (máximo 160 cubinhos).

### Texturas sem subir imagem (novo na 0.31.0)
- [ ] Antes do Play: Game Settings → Security → ligar **Allow Mesh / Image APIs** (e salvar).
- [ ] Play: ruas, calçadas, paredes, telhados e carros com as texturas em pixel (iguais à montagem.png), sem erro no Output.
- [ ] Com a opção desligada: aparece o aviso "[TexturasMundo] não deu para montar..." e o jogo segue normal sem textura.

### Deitar e recarregar deitado (novo na 0.30.0)
- [ ] **Z** deita (animado), **Z** ou **Espaço** levanta. Andando deitado: rasteja devagar, braços e pernas alternando.
- [ ] A câmera desce junto; o corpo não fica "pulando" nem atravessa o chão (testar em rua, calçada e morro da favela).
- [ ] Com pistola, revólver, fuzil e escopeta: deitado, a arma fica na frente do rosto e o tiro sai do cano.
- [ ] **R** deitado: vira de lado, a arma vem para baixo do rosto, a mão vai na barriga e volta encaixando; no fim volta a apontar.
- [ ] Zumbis vagando: deitado dá para chegar mais perto sem ser percebido; atirou (ficaram bravos), vêm normal.
- [ ] Comer/curar/subir na moto deitado: levanta sozinho. Outro jogador vê você deitado e recarregando.

### Rolamento, kit e comer (novo na 0.29.0)
- [ ] **C** andando: rola para a frente/lado com a arma no peito, uma volta inteira, e levanta. Parado: rola para onde a câmera olha.
- [ ] O fôlego cai; sem fôlego (ou cansado) não rola. Não rola pulando, comendo, bebendo, se tratando.
- [ ] Rolar no meio de zumbis: durante o rolamento eles não mordem; logo depois dá para atirar.
- [ ] Outro jogador vê você rolando (teste com 2 jogadores no Studio).
- [ ] Usar KIT (inventário): baixa a arma, abre o zíper, injeta na coxa (tranco), enfaixa o braço, puxa o nó com a boca.
- [ ] Comer lata (abre o anel e bebe o caldo), barra (desembrulha), maçã, bolacha (rápida, com migalhas).

### Zumbis entram nos prédios (novo na 0.28.0)
- [ ] IR PARA → DENTRO DA FARMÁCIA e chamar 5 ZUMBIS PERTO: eles entram pela porta (não ficam empurrando a parede).
- [ ] IR PARA → TELHADO DO 10 e chamar zumbis: sobem pela escada (de mão) até o telhado.
- [ ] Dentro do hotel/torre/shopping, de outro andar: eles acham a escada e sobem.
- [ ] Atirar dentro de um prédio com zumbis fora: os que escutam vêm por dentro.
- [ ] Andando pela cidade: de vez em quando um zumbi aparece dentro de uma loja/ruína.
- [ ] Muitos zumbis (noite de horda): o servidor não trava (ver Ctrl+F7 / Script Performance).

### Texturas (novo na 0.27.0) — só depois de subir as imagens e preencher os ids
- [ ] Sem ids: o jogo fica igual (nada de erro no Output).
- [ ] Com ids: ruas com asfalto granulado e faixa, calçadas em ladrilho, paredes com reboco/concreto/tijolo pintados,
      telhados de telha, carros com lataria desbotada e ferrugem subindo da borda, vidros sujos (alguns trincados),
      pichações em algumas paredes grandes, lona das barracas balançando.
- [ ] Personagens e zumbis continuam iguais; colete, capacete, cinto e mochila vestidos ganham textura.
- [ ] Pixel nítido de perto (não borrado). Celular: o asfalto da BR e do elevado não distorce.
- [ ] Andando pela cidade: a textura aparece perto e some longe sem travar (FPS com Ctrl+F7).

### Tudo na escala do jogador (novo na 0.26.0)
- [ ] Do lado de um carro abandonado: o teto bate mais ou menos no ombro do boneco (antes batia no peito).
- [ ] Ruas mais largas: dá para passar de moto/viatura entre os carros largados; carro no meio de cada faixa.
- [ ] Vasculhar: o "E" aparece de perto da porta e do porta-malas; portas e capô abrem do tamanho do carro novo.
- [ ] Ônibus da avenida e o pendurado no elevado do tamanho de um ônibus (bem mais alto que o boneco).
- [ ] IR PARA → ESTRADA / VIADUTO / PEDÁGIO: pista larga, viaduto do trem alto, pedágio grande; nada flutuando.
- [ ] Farmácia, prédios, hotel e shopping sem entrar na calçada; viaturas nascendo na rua.
- [ ] Zumbis sobem no teto do carro e da kombi.

### Zumbis quebram os vidros (novo na 0.25.0)
- [ ] IR PARA → CARRO ABANDONADO, ficar do outro lado do carro e chamar 5 ZUMBIS PERTO: alguns socam a janela —
      o vidro some, cacos voam, sobra a beirada nos cantos e caquinhos no chão.
- [ ] Às vezes o vidro quebrado dispara o alarme (faróis piscando) e chegam mais zumbis.
- [ ] Zumbi que sobe no teto às vezes estoura um vidro pisando.
- [ ] O mesmo vidro não quebra duas vezes; carcaça queimada nunca.

### Zumbis sobem nos carros (novo na 0.24.0)
- [ ] IR PARA → CARRO ABANDONADO, subir no teto do carro (pular no capô e depois no teto) e chamar MUNDO → 5 ZUMBIS PERTO:
      eles chegam, agarram a lataria (braços para cima) e sobem; em cima, mordem.
- [ ] Corredor sobe rápido; BRUTAMONTES sobe devagar.
- [ ] Correndo de um zumbi e passando atrás de um carro: se ele empaca no carro, sobe por cima e continua.
- [ ] Em cima de um prédio/telhado alto: eles NÃO escalam a parede.
- [ ] Atirar num zumbi no meio da escalada: ele morre normal (sem ficar preso no ar).

### Subir lombadas e obstáculos (novo na 0.23.0)
- [ ] Na moto, painel → MUNDO → PISTA DE OBSTÁCULOS e acelerar reto: passa por cima da lombada, sobe o meio-fio,
      pula o poste caído, sobe o entulho e o caixote, sem "bateu!"; no muro (3,5 de altura) bate.
- [ ] Devagar (quase parado) também sobe a lombada e o meio-fio; de ré também.
- [ ] O nariz empina na subida e abaixa na descida; não sai voando nem afunda no chão.
- [ ] Viatura: igual, e o muro ainda bloqueia; dá para subir o capô de um carro abandonado.
- [ ] Na cidade: as lombadas listradas depois dos cruzamentos; passar rápido por elas dá um solavanco leve.
- [ ] Rampa da favela e do elevado: continua subindo liso, agora inclinando junto.

### Carros abandonados (novo na 0.20.0)
- [ ] Andar pela cidade: carros de vários modelos (sedã, hatch, picape, kombi, táxi, polícia) largados, batidos,
      queimados e de porta aberta; dá para subir neles e se esconder atrás.
- [ ] IR PARA → CARRO ABANDONADO: segurar E "Vasculhar" (2,5 s). Aviso "ACHOU ALGUMA COISA (ATRÁS DO CARRO)" e o item
      aparece atrás do porta-malas; ou "NADA ÚTIL NESSE CARRO".
- [ ] Vasculhar de novo o mesmo carro: "JÁ VASCULHARAM ESSE CARRO".
- [ ] (0.21.0) Ao segurar E: a porta do seu lado abre suave e o boneco se debruça para dentro, mexendo as mãos.
      Do outro lado do carro, abre a outra porta. Kombi: a porta de correr desliza para trás.
- [ ] Soltar o E no meio: a porta fecha. Terminar: abrem o porta-malas e o capô também; ~40 s depois tudo fecha.
- [ ] Com arma na mão o boneco fica na pose da arma (a porta abre igual).
- [ ] MUNDO → ALARME DE CARRO (perto de um carro): faróis e lanternas piscando 12 s, aviso do alarme e zumbis vindo.
- [ ] Carro embaixo do elevado: o item aparece no chão (não em cima do elevado).
- [ ] Carcaça queimada: só sucata/pano, e nunca alarme.
- [ ] (0.22.0) IR PARA → ESTRADA e ELEVADO: os carros de lá são os modelos novos e dá para vasculhar (portas abrindo,
      alarme). Em cima do elevado o item cai no tabuleiro, não na rua lá embaixo.

### Câmera em terceira pessoa (novo na 0.16.0)
- [ ] Sacar uma arma (2, 3…): o cursor some, aparece a cruz no meio da tela e a câmera vai para o ombro direito.
- [ ] Girar a câmera com o mouse: o personagem vira junto; andar para o lado (A/D) continua olhando para a frente.
- [ ] Atirar num zumbi com a cruz em cima dele: acerta (inclusive com parede ou carro atrás de você).
- [ ] Encostado numa parede à direita: a câmera não entra na parede. V troca para o ombro esquerdo.
- [ ] Botão direito com mira/luneta: o ombro chega mais perto e dá zoom; soltar volta.
- [ ] Granada: o arco vai para onde a cruz aponta.
- [ ] Abrir o inventário (I), menu (M) ou painel (P) com a arma na mão: o cursor solta e dá para clicar. Fechar: trava de novo.
- [ ] Segurar ALT: cursor solto enquanto segura.
- [ ] Guardar a arma, subir na moto ou na metralhadora: câmera normal do Roblox, cursor solto.
- [ ] Zoom todo para dentro (primeira pessoa) com arma: sem deslocamento de ombro.
- [ ] Celular: a cruz aparece no meio e o tiro vai para ela.

### Loot raro dos ninhos (novo na 0.15.0)
- [ ] Painel → MUNDO → ESCONDERIJO: aparece um caixote verde trancado na sua frente, com luz roxa, e dá para subir nele.
- [ ] Segurar E (1,5 s) "Arrombar": a tampa cai para trás, saem 3 a 4 prêmios em volta com feixe AZUL (raro) ou ROXO (épico)
      e aparece o aviso "ESCONDERIJO: ..." com a lista (★ = épico).
- [ ] Pegar cada prêmio: o feixe some junto. Arma épica vem com os acessórios montados (aba ARMAS).
- [ ] No jogo de verdade: IR PARA → HOTEL, deixar o grupo do ninho nascer e matar TODOS: aviso "NINHO LIMPO" e o
      esconderijo aparece no lugar do ninho. Se algum zumbi do grupo sumir longe sem morrer, não aparece.
- [ ] Brutamontes chefe de um ninho grande: morto, deixa um prêmio com feixe.
- [ ] Prédio caído da cidade: esconderijo com só 1 ou 2 prêmios.

### Ninhos de zumbi nas ruínas (novo na 0.14.0)
- [ ] IR PARA → HOTEL (ou TORRE / SHOPPING): ao chegar perto (~70 studs), grupos de 4 a 7 zumbis aparecem
      dormindo dentro da ruína (de pé, curvados, cabeça caída, respirando).
- [ ] Chegar devagar a ~16 studs de um grupo: todos gritam (braços pra cima) e vêm juntos.
- [ ] Atirar de longe num que está dormindo: o grupo inteiro acorda.
- [ ] Prédios caídos da cidade: grupos menores (2 a 3).
- [ ] Matar o grupo todo e ficar por perto: o ninho NÃO enche de novo. Sair, esperar 5 min e voltar: enche.
- [ ] Painel → MUNDO → ENCHER NINHOS: enche todos na hora; não passa de 30 zumbis de ninho no mapa.

### StreamingEnabled (novo na 0.13.0)
- [ ] O jogo abre mais rápido e fica mais liso (o cliente só carrega uns 500 studs em volta).
- [ ] Teleporte do painel para longe (favela, estrada, hotel): o personagem espera o lugar carregar e não cai.
- [ ] Moto e viatura aparecem inteiras quando você chega perto; dirigir para longe e voltar não quebra nada.
- [ ] Tiros de outro jogador longe e zumbis entrando/saindo da área não dão erro no Output.

### Elevado da cidade (novo na 0.12.0)
- [ ] Sobe o elevado de moto/viatura pela rampa da ponta sul (rua x = -130, perto de z = -290) e anda lá em cima.
- [ ] O vão que caiu: dá para descer/subir por ele; a beirada quebrada do outro lado tem 14 de altura.
- [ ] Embaixo: as ruas que cruzam passam livres; o acampamento (IR PARA → EMBAIXO DO ELEVADO) tem loot.
- [ ] O ônibus pendurado na mureta tem loot do lado de dentro.

### Estrada saindo da cidade (novo na 0.11.0)
- [ ] Pega a avenida z = -55 para o leste: a cidade acaba e começa a rodovia (pórtico BR 101).
- [ ] O engarrafamento fecha as faixas de saída; passa de moto/viatura pela contramão e pela passagem da barreira.
- [ ] Sobe e desce o viaduto de viatura pela metade que sobrou (se a rampa estiver virada, me avise); o trem embaixo.
- [ ] Acha loot nos caixotes da barreira, no caminhão tombado, no trem e na cabine do pedágio.
- [ ] O jogo continua liso andando pela estrada.

### Favela no morro (novo na 0.10.0)
- [ ] IR PARA → FAVELA (PÉ DO MORRO): a barricada de pneus, o carro queimado e MORRO no muro; a rua sobe o morro.
- [ ] Sobe a rua de moto e de viatura (rampas). Se alguma rampa estiver virada ao contrário, me avise.
- [ ] Sobe a pé pelas escadarias dos becos sem precisar pular; pula de laje em laje.
- [ ] Acha o bar (letreiro BAR) e a igrejinha; os dois têm loot. Entra numa casa aberta.
- [ ] IR PARA → FAVELA (CAMPINHO NO TOPO): dá para ver a cidade lá de cima.
- [ ] O jogo continua liso olhando a favela da cidade (são ~4.800 peças).

### Ruas e quarteirões (novo na 0.9.0)
- [ ] Ao nascer você está numa praça; em volta, ruas com asfalto, calçada e quarteirões cheios de casas e lojas.
- [ ] Dá para andar de moto e de viatura pelas ruas; as calçadas (0,4) não travam a roda.
- [ ] IR PARA → CENTRO (AVENIDA): faixas de pedestre, semáforos, placas, carros largados, ônibus atravessado.
- [ ] Entra numa ruína ou terreno baldio e às vezes acha loot; acha o posto de gasolina (loot na lojinha).
- [ ] IR PARA → PARQUE. A torre tombada fecha a rua de x = 130.
- [ ] Loot, armas e zumbis não aparecem dentro de casa/loja/predinho. O jogo continua liso andando pela cidade.

### Prédios caídos (maiores e detalhados na 0.8.0)
- [ ] IR PARA → HOTEL DESABADO: entra pela porta do saguão, acha a escada (porta na parede do fundo à esquerda) e
      sobe andar por andar até o telhado. Os degraus sobem sem pular?
- [ ] Pelo lado de fora, sobe o morro de entulho até o terraço do 3º e entra pela beirada aberta.
- [ ] Os quartos têm loot (2 por andar); dá para pegar e ele volta depois de um tempo.
- [ ] IR PARA → TORRE TOMBADA: entra pela ponta quebrada e atravessa as "lajes" pelos buracos até o fim. Sobe num
      mezanino pelo armário em pé. Pula para dentro por um vão da lateral.
- [ ] O toco da base: sobe pelo entulho até a laje (tem loot).
- [ ] IR PARA → SHOPPING: entra pela porta da frente, sobe a escada do átrio até o telhado; passa por baixo de uma
      porta de enrolar meio abaixada; acha um depósito de canto. Sobe a rampa de lajes do canto desabado até o 1º piso.
- [ ] A câmera anda pelos corredores, quartos e lojas sem ficar presa no teto ou nas paredes.
- [ ] Ninguém atravessa parede nem cai pela laje onde não tem buraco. O jogo continua liso perto delas (são ~6.400 peças).

### Desempenho
- [ ] O jogo fica liso perto dos prédios (no Studio, abra **View → Stats** ou **Performance** para ver o FPS).

## 4. Achou um problema? Me mande

1. **O que você fez** (ex.: "peguei o fuzil 5,56 sem cinto e apertei R").
2. **O que aconteceu** e **o que devia acontecer**.
3. Um **print do painel de teste** com a parte de baixo aberta (os erros aparecem lá) ou da janela **Output**.

## 5. O que provavelmente vai precisar de ajuste

- Posição de braços nas animações (beber, comer, curar, injetar, tossir) e das armas presas no corpo.
- Força da tontura e do borrão da tela na infecção.
- Números de jogo (dano, tempo de fome/sede, chance de infecção): todos ficam em `src/shared/Config.luau`.
- A regeneração padrão do Roblox é desligada com um script vazio "Health"; se a vida voltar até 100 sozinha, me avise.

## Novo na 0.40.0: metralhadora giratória
1. Painel (P) → ARMAS → **GIRATÓRIA** (com mochila vestida e munição 7,62 no inventário).
2. Segure o clique: os canos giram, o motor sobe de tom e o 1º tiro só sai depois de ~0,7 s. Solte: param em ~1,2 s.
3. Clique curto não atira. O HUD mostra 30 ícones (cada um vale 5 balas).
4. Ande e aperte correr: anda mais devagar e não corre. Troque de arma: a velocidade volta e o motor cala.
5. R com a caixa gasta: a caixa cai no chão, entra outra pela mão esquerda (4,5 s).
6. Guarde: fica atravessada na mochila. Sem mochila: "PRESA NA MÃO".
7. Com 2 jogadores: o outro vê os canos girando e ouve o motor.
8. Confira também deitado: a caixa de munição pode encostar no chão.

## Novo na 0.41.0: animações da giratória
1. Segure o clique por uns 5 s: a fita anda, as pontas dos canos ficam laranja. Solte: esfriam em uns 7 s.
2. R com a caixa gasta e olhe pelo ombro direito: arma deita de lado, tampa abre, fita sai, caixa cai, outra entra,
   fita passa, tampa fecha (tapa) e os canos dão um giro curto. Um som em cada etapa.
3. Troque de arma no meio da recarga e volte: nenhuma peça pode ficar invisível.
4. Repita deitado (Z) e com outro jogador olhando.

## Novo na 0.42.0: escopeta de cano duplo
1. Painel (P) → ARMAS → **CANO DUPLO**, com munição calibre 12 e mochila ou colete.
2. Dois cliques rápidos: o clarão sai do cano direito, depois do esquerdo; um cão bate por tiro.
3. R vazia: abre, 2 cápsulas pulam, 2 cartuchos entram, fecha. R com 1 tiro dado: só 1 cápsula sai e 1 entra.
4. Com 1 cartucho só na reserva: entra só um e o HUD mostra 1/2.
5. Recarregue deitado (Z) e troque de arma no meio da recarga.
6. Guarde: fica deitada na lombar, por baixo da mochila.

## Novo na 0.42.1: texturas nas duas armas novas
1. Pegue a GIRATÓRIA e a CANO DUPLO e olhe de perto: nenhuma peça grande pode estar lisa (balas, bocas e miras são lisas).
2. Recarregue as duas, o fuzil e a pistola: quando o carregador, a caixa ou o cartucho some, não pode sobrar a textura
   dele flutuando no ar.

## Novo na 0.43.0: sniper
1. Painel (P) → ARMAS → **SNIPER**, munição 7,62 e mochila.
2. Segure o botão direito: a arma sobe ao rosto e a luneta abre. Solte: fecha, o zoom e a velocidade do mouse voltam.
3. Atire mirando: o retículo pula e volta para o mesmo ponto; o ferrolho corre e sai uma cápsula. O tiro vai no centro.
4. Atire sem mirar: espalha. Mirando, tente correr: não corre.
5. Deite (Z) e mire: balança bem menos.
6. R com a luneta aberta: ela fecha, troca o carregador e puxa o ferrolho. Abrir o inventário também fecha a luneta.
7. Com 2 jogadores: o outro vê a arma subir ao rosto e o ferrolho.
8. **Todas as armas:** atire em rajada com o fuzil. A vista tem que subir e VOLTAR; antes ela ia subindo sozinha.

## Novo na 0.44.0: bazuca
1. Painel (P) → ARMAS → **BAZUCA** (vêm 3 foguetes), com mochila.
2. Atire longe: o foguete sai do tubo, faz rastro e explode **onde o desenho dele bate** (não antes nem depois).
3. Atire para o céu: explode sozinho depois de uns 3,5 s.
4. Atire num grupo de zumbis: voam e perdem membros. Atire no pé: você se machuca.
5. Chame um zumbi, fique de costas para ele e atire: o sopro de trás machuca.
6. Atire colado numa parede: explode nela, não atravessa.
7. R: o tubo sai do ombro, o foguete vem do cinto, entra pela frente e trava girando. Teste também deitado (Z).
8. Botão direito: zoom leve; soltar volta. Com 2 jogadores: o outro vê o foguete e a labareda.
9. Craft: foguete caseiro na bancada.

## Novo na 0.45.0: lançador teleguiado
1. Painel (P) → ARMAS → **TELEGUIADA** (vêm 2 mísseis), com mochila. Chame alguns zumbis.
2. Segure o botão direito com um zumbi longe na tela: PROCURANDO → TRAVANDO % → TRAVADO, com bipe acelerando.
3. Atire travado: o míssil sobe e cai em cima dele, mesmo correndo. O desenho tem que estar **liso** e a explosão no alvo.
4. Esconda o zumbi atrás de uma parede por mais de meio segundo: perde a trava. Zumbi colado: PERTO DEMAIS.
5. Atire sem travar: vai reto. Trave debaixo de um teto: vai reto até o alvo, sem bater no teto.
6. R: o tubo vazio cai, vem outro por cima do ombro, encaixa, as luzes piscam e bipa. Repita deitado (Z).
7. Solte o botão direito: o zoom e a velocidade do mouse voltam.
8. **Todas as armas novas** (giratória, cano duplo, sniper, bazuca) de novo: o código das animações mudou de lugar.

## Novo na 0.46.0: mapa novo (escola e 6 ruas)
Os roteiros de cima que falam de farmácia, hotel, shopping, favela, estrada e elevado são do mapa antigo
(`Config.MAPA_ESTILO = "cidade"`).
1. Você nasce no pátio, com a escola atrás e o portão na frente. Fogueira, bancada, poço e caixas não podem estar enfiados em nada.
2. Portão: segure E de dentro e de fora. Abre para dentro sem prender você; fechado, zumbi não passa.
3. Entre no prédio, suba pelas duas escadas, entre em todas as salas (a câmera não pode travar nas portas).
4. Suba nas torres de vigia pela escada de mão. Tente pular o muro de fora: não pode dar.
5. Saia com a viatura do estacionamento pelo portão.
6. Painel (P) → IR PARA: as 6 ruas e o fim de cada uma. Veja se o asfalto pisca nas quinas da avenida e se as placas estão certas.
7. No fim de cada rua tem zumbi dormindo na ruína.
8. Com zumbis chamados e o portão fechado: eles se juntam no muro; nenhum entra.

## Novo na 0.47.0: bueiros e esgoto
1. Painel (P) → IR PARA → **BUEIRO (NA RUA)**. Segure E na tampa: ela corre para o lado e aparece a escada.
2. Desça e suba pela escada de mão. **É o ponto mais importante:** o corpo tem que passar no buraco sem entalar.
3. Feche a tampa por dentro, no alto da escada, e abra de novo.
4. Ande por uma rua inteira embaixo, passe para a avenida e saia por outra rua. A câmera não pode ficar presa no teto.
5. Entre no canal (água no joelho) e saia pelos degraus.
6. **ESGOTO: PERTO DO NINHO**: os zumbis acordam só com você lá embaixo, não andando na rua em cima.
7. Com um bueiro aberto, chame zumbis: veja se eles descem ou sobem pela escada.
8. Passe de moto e de viatura por cima de um bueiro fechado e de um aberto.
9. Ande pelo mapa: o chão não pode ter fresta nem buraco fora dos bueiros. Granada e bazuca lá embaixo.

## Novo na 0.48.0: Rua do Mercado e Rua do Morro
1. Painel (P) → IR PARA → **SHOPPING**, **PARQUE DA ALEGRIA**, **FAVELA (CAMPINHO NO TOPO)** e os botões das ruas 2 e 5.
2. Nas duas ruas (elas são em diagonal): paredes, portas e calçada alinhadas, sem vão nem parede atravessada.
3. Farmácia e shopping: entre, suba as escadas e pegue loot.
4. Rua do Morro: suba a favela inteira a pé e **de moto**. As rampas têm que encaixar no chão, sem degrau.
5. Carros nas ruas em diagonal: vasculhe, veja as portas abrirem no lugar certo, quebre o vidro e ouça o alarme.
6. Zumbis: entram na farmácia e no shopping atrás de você? Nascem dentro de parede?
7. Desempenho: olhe a fluidez no meio da Rua do Mercado e no topo da favela (o mapa tem perto de 21 mil blocos).

## Novo na 0.49.0: quartel
1. Painel (P) → IR PARA → **QUARTEL (PORTÃO)**. Abra e feche o portão com E, dos dois lados. Confira também o portão da escola (o código mudou).
2. Entre pelo **rombo da grade**, no lado esquerdo, com o portão fechado.
3. **ARSENAL**: pegue armas das mesas, passe pela grade arrombada e veja a arma pesada na jaula. Volte depois de 7 min (15 na pesada): tem outra.
4. **ENFERMARIA**: curas nas mesas e no chão. Rancho e depósito: suprimentos.
5. **COMANDO**: suba a escada até o 1º andar; pela lateral, a escada de mão leva ao terraço. Suba numa torre de vigia.
6. Zumbis: fique atrás da grade com eles do outro lado. Eles têm que dar a volta pelo portão aberto ou pelo rombo, sem ficar empacados. Atire pela grade.
7. Pegue a viatura e saia pelo portão. Veja se as barreiras em zigue-zague deixam passar.
8. Desempenho no meio do pátio (o mapa tem perto de 25 mil blocos).

## Novo na 0.50.0: quartel refeito
1. Painel (P) → IR PARA → **ARSENAL**. Chegue perto de um fuzil na estante e aperte E: ele vai para você.
2. Segure uma arma e aperte E num gancho vazio: ela fica pendurada. Pegue de novo: tem que voltar com as mesmas balas e acessórios.
3. Tente pendurar uma pistola na estante de fuzil e a faca em qualquer lugar: aparece "ESSA ARMA NÃO CABE AQUI".
4. Com dois jogadores: um pendura, o outro pega. Os dois apertando E juntos, só um leva.
5. **ENFERMARIA**: no armário com a cruz, E pega 1 e F guarda 1. Cheio (4), o F some; sem o item, avisa.
6. Garagem: tire as duas viaturas, volte com elas para dentro. Pilote as motos ao lado da garagem.
7. Vasculhe a picape, o carro da polícia e a kombi. Portas e porta-malas têm que abrir no lugar certo.
8. Entre nas barracas do pátio e na da saúde: não pode enroscar na lona. Ande entre os beliches.
9. Olhe se alguma arma pendurada ficou torta, afundada ou flutuando.
10. Desempenho no pátio (o quartel tem perto de 9 mil blocos e o mapa, 30 mil).

## Novo na 0.50.1: helicóptero caído
1. No quartel, heliponto à direita do portão. Entre pela porta aberta, a do lado do portão: tem que subir andando, sem pular.
2. Dentro: pegue a arma e a munição. A câmera e o corpo não podem enroscar no teto nem nos bancos.
3. Curas e suprimentos ficam perto da cauda partida.

## Novo na 0.51.0: Rua do Hospital
1. P > IR PARA > HOSPITAL (ENTRADA). Entre pela porta da frente ou pela EMERGENCIA (à esquerda).
2. Suba pela escada no fundo do saguão até o telhado: o boneco não pode travar nos degraus nem no patamar.
3. Poço do elevador: no térreo tem escada de mão até o 1º andar. No 2º, dá para entrar na cabine parada.
4. Armários de remédio (farmácia, pronto-socorro, enfermaria, UTI, 2º andar): pegar e guardar curas.
5. Ala desabada no 2º andar: não pode dar para cair para fora do mapa nem ficar preso no entulho.
6. Zumbis: os grupos nascem dentro das salas e nos andares certos? Eles sobem a escada atrás de você?
7. FPS no celular dentro do hospital e na rua (o mapa ganhou umas 7 mil peças).

## Novo na 0.52.0: portas, móveis e hospital
1. Olhe o painel de teste (P): não pode ter erro de início de `Portas` nem de `Vasculhar`.
2. Hospital: abra e feche as portas das salas dos dois lados. Elas têm que abrir para longe de você, sem te empurrar.
3. Fique no meio do vão e tente fechar: aparece "TEM ALGUÉM NA PORTA".
4. Farmácia do hospital: com o armário fechado não dá para pegar; abra e pegue. Depois carrinho, gaveteiro, geladeira e caixas.
5. Abra uma gaveta, pegue uma coisa, feche e abra de novo: o resto continua lá. Vazia: "NÃO TEM NADA AÍ".
6. Necrotério: puxe as gavetas do meio. Elevador: abra a porta de aço nos três andares.
7. Entre numa sala, feche a porta e chame um zumbi: ele tem que vir até a porta, bater e arrombar. Não pode te morder antes.
8. Entre numa casa, numa loja (porta de aço), num predinho e em umas 3 casas da favela. Vasculhe os móveis.
9. Escola, quartel (porta blindada, grade, garagem) e shopping (porta de aço das lojas): abra e feche tudo.
10. Com dois jogadores: os dois veem a mesma porta aberta, e o mesmo item só um leva.
11. FPS no celular: o mapa foi de 41 mil para perto de 62 mil peças. Se pesar, me fale onde.

## Novo na 0.53.0: Rua da Fábrica
1. **P > IR PARA > FÁBRICA (PORTÃO):** entre pelo portão de caminhão e pelo de pedestre.
2. Suba a rampa de um caminhão e entre no baú. O personagem não pode travar na rampa.
3. Abra os dois portões de enrolar do galpão e confira se dá para passar por baixo.
4. Suba a escada, passe pela sala de cima, pela passarela e saia no telhado da administração.
5. Escritório, vestiário, refeitório e almoxarifado: abra as portas e vasculhe. Nos armários de ferramentas tem que vir sucata e reparo.
6. Chame zumbis dentro do galpão: eles contornam as máquinas? Sobem a escada atrás de você?
7. **FERRO-VELHO:** passe pelos corredores entre os carros, abra o contêiner e o cofre.
8. Entre em uns dois galpões e numa oficina da rua.
9. FPS no galpão e na rua, principalmente no celular: esta rua somou perto de 13 mil peças.

## Novo na 0.54.0: Av. da Escola
1. Saia pelo portão da escola e ande a avenida inteira: entre em umas três casas e três lojinhas.
2. **P > IR PARA > PRAÇA:** suba no coreto, abra a banca de jornal, ande pelo parquinho.
3. **IGREJA:** abra a porta dupla, vá até o altar e entre na sacristia. O cofre abre?
4. Torre do sino: entre pela porta do lado esquerdo da igreja e suba a escada de mão. Dá para sair dela lá em cima e pegar a arma? E descer?
5. **POSTO:** passe entre as bombas, abra a conveniência, as geladeiras, a registradora, o banheiro e a porta da troca de óleo.
6. À noite: as hordas chegam ao portão normalmente, sem travar nas construções novas?
7. FPS: esta rua somou perto de 7 mil peças; o mapa está com uns 83 mil.

## Novo na 0.55.0: gasolina e posto maior
1. Suba na moto: o painel mostra GASOLINA e a barra? Desce conforme anda?
2. **P > EQUIPAMENTO > TANQUE SECO** (em cima da moto): ela só anda bem devagar, sem som de motor nem fumaça? Na viatura: não anda?
3. **P > IR PARA > POSTO**, traga a moto pelo menu, encoste numa bomba e aperte **B**: a mangueira liga na moto, o visor conta os
   litros, o tanque enche e solta sozinho? Teste também sentado na moto.
4. Aperte B e saia andando: a mangueira solta?
5. Pegue um galão no chão do posto, segure **N** na bomba, vá até um veículo e USE no inventário: +10 L e o galão vazio volta?
6. Entre com a viatura entre as bombas e atravesse o lava-rápido até os fundos: passa sem enroscar?
7. Com 2 jogadores: um abastece e o outro vê a mangueira e os litros subindo?

## Novo na 0.56.0: bombas que explodem
1. **P > IR PARA > POSTO**. De longe (uns 40 passos), dê 3 tiros de pistola numa bomba: pega fogo, avisa e explode em 5 s?
2. As outras explodem em sequência? O jogo trava nessa hora (principalmente no celular)?
3. Chame zumbis pelo painel, atraia para o posto e exploda: eles morrem e voam?
4. Entre no fogo que ficou: machuca? O fogo apaga depois de uns 40 s?
5. Teste também com sniper (na hora), granada, bazuca e a metralhadora da viatura.
6. Olhe a bomba de perto: o visor está no lugar certo dos dois lados? Ao abastecer (B), o bico sai do berço e aparece na moto?
7. Depois de 8 min a bomba nova volta e abastece?

## Novo na 0.57.0: caminhão da fábrica
1. **P > IR PARA > CAMINHÃO DA FÁBRICA**. Atrás dele, E: as portas abrem e a rampa desce até o chão? Dá para subir a pé?
2. Com o baú aberto, F: a tela abre? Clicar passa o item para o outro lado? PEGAR TUDO e GUARDAR TUDO funcionam?
3. Vá na porta do motorista e aperte E: o baú fecha sozinho? Acelere: sai pelo portão sem bater? Vira bem na rua?
4. A câmera mostra a rua por cima do baú? As 6 rodas giram e as da frente viram?
5. Desça (E ou Espaço): você sai do lado da porta, e não preso na cabine? E encostado num muro?
6. Com 2 jogadores: um dirige e o outro vai na carona e depois dentro do baú fechado. Quem está dentro fica firme?
7. Os dois mexendo na carga ao mesmo tempo: some ou duplica alguma coisa?
8. Atropele zumbis, abasteça no posto (tecla B) e confira se passa embaixo da cobertura.

## Novo na 0.58.0: caminhão-tanque do posto
- [ ] Painel de teste > CAMINHÃO-TANQUE: ele está do lado da cobertura do posto; E dirige, F vai de carona.
- [ ] Moto do lado dele, B na caixa de válvulas: a mangueira liga e a moto enche; o visor mostra os litros.
- [ ] N com galão vazio enche o galão. Encostar numa bomba do posto e apertar B enche a carga (CARGA no painel do motorista).
- [ ] Uns 6 tiros de pistola no tanque: pega fogo e explode 8 s depois. Dá para pular e deixar ele descer em cima dos zumbis.
- [ ] Bazuca no tanque: explode quase na hora. A carcaça fica queimando e outro caminhão nasce no posto 10 min depois.

## Novo na 0.59.0: texturas em tudo
- [ ] Game Settings > Security > Allow Mesh / Image APIs ligado (sem isso o jogo fica sem textura e avisa no Output).
- [ ] Posto, hospital, fábrica, quartel, escola e praça: parede, chão, móvel, porta, teto e veículo com textura, na mesma cor de antes.
- [ ] Pneu, tambor e o tanque do caminhão (redondos): a textura dá a volta sem ficar torta.
- [ ] Vidro das lojas e dos carros continua dando para ver através.
- [ ] Armas nos cabides, no chão e nas costas com textura.
- [ ] No celular: andar pela cidade sem travar (se travar, baixar TEXTURA_MAX_CELULAR em Config).
- [ ] 0.59.1: tijolo da fábrica pequeno, na proporção do boneco.

## Novo na 0.60.0: galões de gasolina
- [ ] Posto: estante GALOES na frente da loja com 5 galões em cima das prateleiras (não flutuando nem atravessando).
- [ ] Pegar um, ir na bomba e segurar N: vira galão cheio no inventário.
- [ ] Largar o cheio e o vazio no chão: dá para diferenciar (tampa amarela fechada x tampa aberta e ferrugem).
- [ ] USAR o cheio perto da moto: +10 L e o vazio volta.
- [ ] Fábrica, ferro-velho e quartel: tem galão no pátio, às vezes cheio.

## Novo na 0.61.0: animação de encher o galão
- [ ] Com galão vazio, N na bomba: agacha, põe o galão no chão, pega o bico, enche, devolve, fecha e levanta com ele cheio.
- [ ] A mão fica em cima da alça e do bico; os pés não afundam nem flutuam; a mangueira liga a bomba ao bico.
- [ ] Testar dos dois lados da ilha e nas válvulas do caminhão-tanque (dos dois lados).
- [ ] Andar no meio cancela: o galão continua vazio e a bomba não gasta.
- [ ] Com 2 jogadores: um vê a animação do outro.

## Novo na 0.62.0: jogadores em R15
- [ ] O boneco parado está igual ao de antes (tamanho, roupa, cabeça) e os pés encostam no chão.
- [ ] Andar, correr, pular, cair e subir escada: joelho e cotovelo dobram, sem peça solta nem buraco na dobra.
- [ ] Cada arma na mão: a mão fica no cabo e a outra no apoio; atirar, recarregar, sacar e guardar.
- [ ] Deitar (Z), rastejar e atirar deitado; rolar (C): os joelhos encolhem.
- [ ] Beber, comer, curar, vasculhar, bancada, encher galão: a mão chega no lugar e os pés não saem do chão.
- [ ] Moto, viatura, tanque e metralhadora: sentado na altura certa (nem afundado nem flutuando).
- [ ] Colete, capacete, cinto, mochila, roupas, lanterna do peito e armas guardadas no lugar.
- [ ] Morrer com granada: o membro sai inteiro. Com 2 jogadores: um vê o outro direito.

## Novo na 0.63.0: zumbis em R15
- [ ] Os quatro tipos estão com a mesma cara e tamanho; brutamontes com o pé no chão (nem afundado nem flutuando).
- [ ] Andando: joelhos dobram, uma perna arrasta, braços para a frente com as mãos caídas. No golpe os braços sobem.
- [ ] Ninho: dormem curvados, acordam gritando e vêm. Um deles escala um carro.
- [ ] Tiro na perna até arrancar: sai inteira e o zumbi rasteja com os braços. Tiro na cabeça: ela voa.
- [ ] Morto, desmonta em cabeça, tronco, braços e pernas inteiros. Atropelar com a moto também.
- [ ] Morrer infectado: o zumbi do jogador levanta.
- [ ] Horda de noite, de preferência no celular: olhar o FPS.

## Novo na 0.64.0: zumbis de longe com menos peças
- [ ] Chegar devagar num zumbi: rosto e detalhes voltam no lugar certo (nada solto, torto ou piscando na divisa).
- [ ] Olhar um zumbi longe com a luneta: o rosto aparece.
- [ ] Matar e arrancar membro de longe e chegar perto: os pedaços estão completos.
- [ ] Horda de noite no celular: comparar o FPS com a versão anterior.

## Novo na 0.65.0: zumbis novos
- [ ] Vários do mesmo tipo juntos: cada um com roupa, cabelo e feridas diferentes; nada solto.
- [ ] Chegar por trás andando, longe: não percebe. Correndo: escuta e vem.
- [ ] Se esconder atrás de uma parede: ele vai até onde te viu, olha em volta e desiste.
- [ ] Um te vê: grita e os outros vêm. Vários perto: cercam em vez de fazer fila.
- [ ] Corredor pula em você; rolar para o lado escapa.
- [ ] Brutamontes bate no peito e investe: sair da frente; se bater na parede fica tonto. Se pegar, você cai e levanta.
- [ ] Andarilho agarra: rolar (C) solta. Operário levanta os braços e dá a pancada.
- [ ] Escopeta de perto derruba; pistola faz cambalear; brutamontes só cai com explosão.
- [ ] Amanheceu: a horda corre para longe e some.
- [ ] FPS no celular com a horda cheia.

## Novo na 0.66.0: ondas (painel P, MUNDO, botões ONDA 1, 5, 8 e 10: anoitece em ~10 s)
- [ ] De dia: "ONDA 1 EM m:ss"; faltando 30 s pisca, toca o alarme e avisa.
- [ ] Onda 1: 12 andarilhos em 3 levas; o contador desce a cada morte; os 5 últimos brilham.
- [ ] Matar todos: "ONDA 1 LIMPA!" e a noite corre. De manhã a caixa desce de paraquedas no pátio; abrir com E.
- [ ] Ficar dentro da escola com o portão fechado: eles batem e arrombam; fechar de novo funciona.
- [ ] Onda 8: só corredores, uns de colete e capacete.
- [ ] Onda 10: o gigante chega na segunda leva, com barra de vida; morto, deixa 3 prêmios.
- [ ] Sobrar zumbi ao amanhecer: fogem, e a caixa vem do mesmo jeito.
- [ ] Dois ou mais jogadores: mais zumbis, divididos entre eles.
- [ ] FPS no celular na onda 8 ou 10.

## Novo na 0.67.0: 20 chefes e o homem de terno (painel P, seção CHEFES)
- [ ] Cada botão põe o chefe na frente: nome e vida no topo; círculos no chão avisam antes de estourar; rolar salva.
- [ ] Chefes grandes (GIGANTE, COLOSSO, REI DA PRAGA) passam pelas ruas e pelo portão sem travar.
- [ ] TROPA DE CHOQUE: tiro de frente quase não tira vida; pelas costas tira. HOMEM-BOMBA explode depois de morto.
- [ ] ONDA 5: a tela mostra "ELE MANDOU: ..." e a horda obedece.
- [ ] Escola com portão fechado e todos dentro: ele abre o portão.
- [ ] ONDA 100: limpa, aparece "VOCÊS VENCERAM" e a próxima é a 1.
- [ ] FPS com chefe, ele e 40 zumbis, principalmente no celular.

## Novo na 0.68.0: Paciente Zero e pegada das pistolas
- [ ] Pistola, .40, caseira e revólver: o cabo dentro da mão e os dedos em volta, parado, andando, recarregando e na moto.
- [ ] Painel P, CHEFES, PACIENTE ZERO: vem com a chave inglesa na mão, fica longe e só olha. ELE ATACA JÁ: parte para cima.
- [ ] Onda 1 em diante: ele aparece em todas, e ataca em horas diferentes.
- [ ] De arma na mão perto dele: ele rouba e atira com ela. Ferido, larga a arma com brilho roxo; dá para pegar de volta.
- [ ] Arma boa jogada no chão perto dele: ele vai buscar.
- [ ] Golpear de faca ou machado: às vezes pula para trás.

## Novo na 0.68.1: pegada de todas as armas
- [ ] Escopeta, cano duplo, sniper, fuzil e 5,56: a mão esquerda por baixo da madeira, com os dedos subindo do outro lado.
- [ ] Giratória, bazuca e teleguiada: uma mão em cada cabo.
- [ ] Faca, machado e granada: dedos fechados em volta, também durante o golpe e o arremesso.
- [ ] Recarregar cada uma: as mãos chegam no carregador, na tampa e na boca do tubo, sem dedo solto no ar.
- [ ] Sniper e lançadores com o botão direito: a mira continua na altura do olho.
- [ ] Subir na moto com uma arma na mão e descer: os dedos da mão esquerda somem e voltam.

## Novo na 0.69 (tamanho das armas e movimentos)
- [ ] Todas as armas na mão: tamanho bom perto do boneco, cabo dentro da mão, nada solto.
- [ ] Botão direito com pistola, revólver, escopetas e fuzis: a arma sobe até o olho; soltar volta. Outro jogador também vê.
- [ ] Atirar com cada uma: o coice leva as mãos junto; o revólver e a de cano duplo pulam mais.
- [ ] Escopeta: a mão vai com a bomba; na recarga, um cartucho por vez sai do cinto e entra por baixo; atirar no meio interrompe.
- [ ] Faca (3 golpes) e machado (2): o corpo gira, os pés ficam no chão, o machado não entra no chão.
- [ ] Parado: pés afastados; começou a andar, as pernas andam normal (sem tranco na troca).
- [ ] Deitado, na escada e em rampa com arma: nada torto.
- [ ] Coldre da perna, coldres do peito e bainha: a arma cabe dentro.

## Novo na 0.69.1 (mãos sem dedos)
- [ ] Nenhuma arma com dedos, na sua mão, na dos outros jogadores e na do Paciente Zero; nada flutuando.

## Novo na 0.70 (Rua do Quartel)
- [ ] Andar a rua toda, da avenida ao portão do quartel, a pé e de viatura: nada tapando a rua, passa pela barreira.
- [ ] Vila militar: portão abre e fecha, entrar nas 4 casas, abrir portas, gavetas, geladeira e guarda-roupa.
- [ ] Caixa-d'água: subir pela escada e pegar a arma lá em cima.
- [ ] Campo de evacuação: entrar no ônibus pela frente e sair por trás; barracas, banheiros; zumbis usam o rombo dos fundos.
- [ ] Clube de tiro: tirar e pôr arma nos painéis e na estante; cofre; sair para o estande e atirar nos alvos.
- [ ] Desempenho: comparar o FPS aqui com o das outras ruas (celular também).

## Novo na 0.71 (miudezas somem de longe)
- [ ] Painel (P), MUNDO, botão MIUDEZAS: comparar o FPS (Shift+F5 no Studio) com SOMEM e com TODAS, na mesma vista, no PC e no celular.
- [ ] Andar e dirigir rápido pela rua: as coisas pequenas aparecem antes de dar para notar, sem engasgo.
- [ ] Entrar nos prédios: nada faltando de perto. Na luneta, o que está longe na mira aparece com detalhe.
- [ ] Letreiros continuam legíveis de longe; nenhuma placa em branco perto.
- [ ] A antena do quartel e as cancelas continuam aparecendo de longe, do começo da Rua do Quartel.

## Novo na 0.72 (texturas da Rua do Quartel)
- [ ] Game Settings > Security > Allow Mesh / Image APIs ligado (sem isso o jogo fica liso).
- [ ] Barracas camufladas, sacos de areia de juta, muro de gabião com tela, chão de taco nas casas e no clube de tiro.

## Novo na 0.73 (texturas nos zumbis)

- [ ] Chegar perto de cada tipo (andarilho, operário, corredor, brutamontes): pele manchada, roupa com rasgo, rosto limpo.
- [ ] Zumbi blindado, um chefe e o de terno: o terno fica liso e bem passado.
- [ ] Afastar e voltar: a textura some e volta sem travar (uns 45 studs no PC, 31 no celular).
- [ ] Arrancar um braço e a cabeça: nada de textura flutuando no corpo, e o pedaço no chão tem a dele.
- [ ] Onda cheia à noite: olhar o FPS no PC e no celular.

## Novo na 0.73.1 (texturas nos chefes)

- [ ] Chefe grande (Gigante, Colosso, Rei da Praga): desenho do tamanho dele, não miudinho.
- [ ] Capuz do Carrasco e capacete da Tropa de Choque são lisos, sem risco de cabelo; o Colosso tem entulho de concreto.
- [ ] Chefe no meio da horda continua com textura.

## Novo na 0.74 (texturas nos personagens)

- [ ] Meu personagem: pele quase lisa, camiseta com dobra, jeans, botina e cabelo em mechas; rosto limpo.
- [ ] Trocar pele, cabelo e calça na customização: a textura acompanha a cor nova.
- [ ] Vestir e tirar camisa, jaqueta, calça e calçado: a textura troca junto, sem sobrar nada.
- [ ] Mirar com o sniper e sair da mira; encostar a câmera no corpo: nada de textura flutuando nem corpo sem textura depois.
- [ ] Com amigo: ver o personagem dele de perto e de longe.
- [ ] Morrer com membro arrancado: o pedaço no chão tem a textura certa.

## Novo na 0.75 (texturas nas motos e nos carros)

- [ ] Moto de cada cor e desgaste (nova, rodada, enferrujada): tanque, motor, banco e painel com desenho.
- [ ] Andar de moto: o desenho do pneu gira junto e não some em nenhum lado.
- [ ] Carros abandonados: farol, grade e calota certos; ferrugem só embaixo; nenhuma porta com cara de zinco.
- [ ] Abrir porta, capô e porta-malas: a peça que abre tem a mesma pintura do carro.
- [ ] 4x4, caminhão e caminhão-tanque de perto; FPS numa rua cheia de carros, no celular.

## Novo na 0.76 (texturas nos móveis e objetos)

- [ ] Quartel: beliche, armário, baú e caixotes de perto. Hospital: cama, criado-mudo, armário de remédio.
- [ ] Abrir gaveta, armário e porta: o desenho anda junto com a peça.
- [ ] Itens no chão, na prateleira e dentro do móvel com desenho; pegou o item, some tudo junto.
- [ ] Andar pelo hospital no celular: FPS e se as paredes perto continuam com textura.

## Novo na 0.77 (tela de entrada e genética)

- [ ] Entrar: aparece a tela com o boneco; os outros HUDs, o chat e a lista ficam escondidos e voltam depois do JOGAR.
- [ ] Esperar 3 minutos sem apertar nada: nasce sozinho. Morrer: renasce sem ver a tela.
- [ ] PERSONAGEM muda o boneco da tela; M continua funcionando dentro do jogo.
- [ ] Genética: rolar, travar, faltar rolagem, confirmar antes de perder um épico ou lendário.
- [ ] Osso Duro, Coração de Boi ou Fênix aumentam a vida; morrer e voltar mantém, sem acumular.
- [ ] Sobreviver a uma onda dá rolagem. Sair e entrar mantém os genes (com "API Services" ligado).
- [ ] Celular: botões fáceis de tocar, nada embaixo do entalhe da tela.

## Novo na 0.78 (interface Caderno de madeira)

- [ ] Molduras, botões e letras pixelados e nítidos, sem letra normal aparecendo atrás da pixelada.
- [ ] Em tela grande (1080p), os cantos das molduras crescem junto com o painel, sem deformar.
- [ ] Abrir tudo: entrada, personagem (M), genética (N), inventário e abas (I), baú, painel de teste (P), carro e metralhadora.
- [ ] Botões descem ao apertar; os desligados ficam cinza.
- [ ] Barras, relógio, onda, colete, capacete, chefe e munição não ficam um em cima do outro.
- [ ] Celular: nada embaixo do analógico, do pulo ou dos botões da arma.
- [ ] Com "Allow Mesh / Image APIs" desligado: cores lisas, tudo legível e funcionando.
- [ ] Controle (gamepad): dá para navegar e apertar os botões.

## Novo na 0.79 (porta-carregadores e limite de armas)

- [ ] Com munição na mochila, vestir o colete: ela passa para os 3 bolsos e os carregadores aparecem no corpo.
- [ ] Recarregar gasta dos bolsos e o número no canto continua certo.
- [ ] O colete quebra: a munição não some.
- [ ] Com o fuzil 5,56 na mochila, pegar a giratória: avisa que não tem lugar. LARGAR o 5,56 e pegar de novo: agora vai.
- [ ] Aba ARMAS: tocar duas vezes num bolso larga a munição dele no chão.

## Novo na 0.80 (2 armas grandes nas costas)

- [ ] Com mochila e duas armas grandes, pegar a terceira: avisa que não cabe e ela fica no chão.
- [ ] Largar uma na aba ARMAS (mostra COSTAS 2/2) e pegar a outra: agora vai. Machado e pistolas continuam cabendo.

## Novo na 0.81 (troca rápida e kit num botão)

- [ ] 1, 2, 3 e 4 sacam a arma certa; apertar de novo passa para a outra do mesmo número. Q volta para a última e X guarda.
- [ ] A barra do Roblox não aparece junto com a nova.
- [ ] Atirar e recarregar muda os números da barra.
- [ ] Machucado, apertar 5 (ou tocar no kit): a mão vai ao colete, tira o kit e se trata; no fim a arma volta para a mão.
- [ ] Celular: os espaços não ficam em cima do analógico, do pulo nem dos botões R e MIRA.

## Novo na 0.82 (botões e avisos de combate)

- [ ] Acertar um zumbi mostra o X na mira; errar não mostra. O que derruba fica vermelho e aparece o aviso no canto.
- [ ] Granada e bazuca que derrubam também avisam, só para quem atirou.
- [ ] Zumbi batendo por trás: arco vermelho embaixo da mira. Girar a câmera faz o arco acompanhar.
- [ ] Com 30% das balas ou menos, o número aparece ao lado da mira e some ao recarregar.
- [ ] Celular: segurar o botão vermelho dá rajada, arrastar nele gira a câmera, e mexer o outro dedo não para o tiro.
- [ ] Celular: mirar, recarregar, rolar e deitar funcionam e não ficam em cima do pulo nem do analógico.
- [ ] Celular: abrir o inventário esconde os botões; fechar traz de volta. Tocar na tela não atira.

## Novo na 0.83 (texturas e partículas no que faltava)
- [ ] Poço, bancada, caixa do colete e mochila no chão com textura (chegue perto)
- [ ] Comida, kit e martelo na mão com textura
- [ ] Atire em madeira, vidro, tijolo, metal, pano e mato: cada um solta uma lasca diferente
- [ ] Carro na terra levanta poeira; na chuva espirra água; freada brusca solta fumaça clara
- [ ] Zumbi da onda brota com terra; de manhã some numa nuvem; na porta solta lascas
- [ ] Rolar, deitar e revirar gaveta soltam poeira; folhas voam na rua com vento
- [ ] No celular o jogo continua liso (se pesar, baixe PARTICULAS_MAX_CELULAR no Config)

## Novo na 0.84 (escritório e apartamentos, Rua do Mercado)
- [ ] O Edifício Atlas e o Residencial Ipê aparecem frente a frente, com textura
- [ ] Escritório: subir a escada do térreo ao telhado e entrar em todas as salas
- [ ] Escritório: abrir o elevador no térreo, subir a escada de mão e sair no 1º andar
- [ ] Apartamentos: entrar pelo portão, subir os dois blocos até o telhado e abrir a porta de cada apartamento
- [ ] Gavetas, geladeira, forno, armários, máquina de lavar e máquina de lanches abrem e têm coisa dentro
- [ ] Os zumbis saem dos ninhos e conseguem subir e descer as escadas
- [ ] O jogo não trava ao chegar perto dos dois prédios no celular

## Novo na 0.85 (ruas menores, becos, vielas e supermercado)
- [ ] Ir de uma rua grande a outra pela rua menor, de moto e a pé, sem engasgar na esquina
- [ ] Atravessar um beco inteiro; o portão do quintal abre; subir a escada de mão até a laje
- [ ] Entrar numa viela a pé e de moto e sair no largo do beco; na do Morro, subir a escadaria
- [ ] Mercadão: geladeiras, freezers, caixas, gavetas e cofre abrem e têm coisa dentro
- [ ] O Açougueiro está dormindo no açougue com três ajudantes, acorda, luta e a barra de vida aparece
- [ ] Ele passa entre as gôndolas sem ficar preso e volta para o mercado se você for embora
- [ ] Morto, ele deixa três prêmios raros
- [ ] O jogo não trava andando pelas ruas novas no celular

## Novo na 0.86 (parque e prateleiras)
1. Painel (P) → IR PARA → **PARQUE DA ALEGRIA**: entre pelo portão, suba no castelinho (escada de tábua ou de mão), passe a
   ponte e desça pelos dois escorregadores. Atravesse a ponte do lago. Não pode ter item nem zumbi nascendo ali.
2. Vá ao **supermercado**: mire num produto da gôndola e aperte E. Vai 1 para o inventário e some 1 da prateleira.
3. Mexa a câmera entre as prateleiras de cima e de baixo: o aviso tem de seguir o produto que você olha.
4. Geladeira e freezer fechados: só aparece ABRIR. Abertos: dá para pegar cada bebida ou congelado.
5. Balcão do açougue, padaria, hortifrúti, câmara fria, estoque e carcaças (segure E para cortar carne).
6. Use pão, refrigerante e leite. No craft, faça bandagem com álcool e kit de reparo com fita.
7. Esvazie um lugar da prateleira: depois de 8 minutos ele enche de novo.

## Novo na 0.87 (Rio Tietê)
1. Painel (P) → IR PARA → **RIO TIETE E PONTE**. Atravesse a ponte a pé, de moto e de caminhão, desviando do buraco.
2. Caia no rio: o boneco tem de nadar. Saia pela escada e também subindo o barranco.
3. Atravesse a passarela de ferro e a adutora por cima do cano.
4. Suba na draga pela escada de ferro e pegue o suprimento.
5. Jogue a moto na água e desça: ela volta para a beira. Nadando, chame a moto: ela aparece na margem.
6. Atire de cima da ponte em alguém na água: o tiro tem de passar pela superfície.
7. Zumbi atrás de você: ele atravessa a ponte ou nada? Fica preso em algum lugar?
8. No celular, olhe o rio inteiro da ponte e veja se trava.

## Novo na 0.88 (a outra margem)
1. Painel (P) → IR PARA → **OUTRA MARGEM** (ou atravesse a ponte dirigindo): dá para passar pela barricada de viatura?
2. Ande a Av. Marginal de ponta a ponta, entre nas casas, lojas e galpões e pegue itens.
3. Tente sair do mapa: atrás dos prédios, nas duas pontas e nadando rio abaixo. Não pode dar.
4. Passe uma noite lá: a onda tem de chegar pela avenida ou pela ponte.
5. No celular, veja se trava na avenida.

## Novo na 0.89 (mapa fechado)
1. Vá até o fim de cada rua: tem de dar num paredão de prédios, sem fresta.
2. Dê a volta na favela e no quartel por fora dos muros deles.
3. Nade até as comportas dos dois lados do rio: não pode passar nem subir.
4. Tente subir nos prédios do paredão (carro encostado, laje da favela, guarita do quartel). Anote por onde deu.
5. Passe uma noite perto do paredão: os zumbis têm de vir de dentro da cidade.

## Novo na 0.90 (árvores e gramas)
1. Painel (P) → IR PARA → **RIO TIETE E PONTE**: veja ipê, mangueira e coqueiro na ciclovia. O tronco segura, a copa não.
2. Passe por dentro da grama e do capim: não pode prender o boneco nem a moto.
3. Ande pelos terrenos vazios atrás das ruas: tem árvore e mato, e nenhum em cima de rua, casa ou beco.
4. No celular, veja se a grama some de longe sem ficar piscando e se trava.

## Novo na 0.91 (flamboyant, arbusto e grama no mapa todo)
1. Saia da rua para um terreno vazio: chão verde com grama em pé em volta de você, sem furar rua, calçada ou piso de casa.
2. Corra e ande de moto: a grama tem de aparecer na frente sem engasgar e não pode segurar ninguém.
3. Atire através da grama e do arbusto: a bala passa.
4. Painel (P) → MUNDO → **GRAMA: LIGADA**: desligue e ligue olhando o FPS, principalmente no celular.
5. Entre no esgoto: não pode ter grama lá dentro.

## Novo na 0.92 (bairrinhos, casas que funcionam e portas)
1. Painel (P) → IR PARA → **BAIRRINHO (SOBRADO)**: entre na casa, suba a escada até o quarto e desça. Não pode prender.
2. Leve dano, deite na **cama** e veja a vida subir; ande para levantar. O boneco tem de ficar de barriga para cima no colchão.
3. Sente no **sofá**, beba na **torneira** até secar, esquente uma comida no **fogão**, acenda a **luz**.
4. Feche a porta, **T** por dentro para trancar e chame zumbis: tem de aguentar bem mais pancada. Abrir destranca.
5. Na **horta** ali perto: colha e beba na bomba.
6. Abra portas de casa, gavetas, porta de carro e tampa de bueiro: movimento liso, fechando no lugar certo.
7. Aperte R e troque de arma: ao voltar, a arma não pode estar cheia. Role recarregando: cancela.
8. Na escopeta: R, atire, R de novo: um cartucho de cada vez.
9. Recarregue sentado na moto: o carregador não pode ficar no ar. Olhe o FPS no celular andando pelos bairrinhos.

## Novo na 0.93.0: mapa fechado e mãos no volante
- [ ] Viatura, caminhão e caminhão-tanque: virar para os dois lados; o volante gira para o lado certo e as mãos vão junto.
- [ ] Moto: as mãos no guidão ao virar; sentado no banco, sem flutuar nem afundar.
- [ ] Dirigir com arma na mão: só a esquerda segura. Descer: o corpo volta ao normal.
- [ ] Com 2 jogadores: um vê o volante e as mãos do outro mexendo.
- [ ] Painel de teste, PREDIOS FALSOS: andar pelo miolo; não sobra terreno vazio e as vielas têm saída.
- [ ] Atrás das ruas de fora, em volta da favela e do outro lado do rio: fechado de prédio.
- [ ] À noite as ondas continuam vindo (zumbi nasce mesmo com o mapa cheio) e acham o caminho pelas vielas.
- [ ] Celular: o jogo continua liso perto das torres.

## Novo na 0.94.0

- **Chão pavimentado**: o mato entre os prédios e nas vielas novas virou piso de pedra. Continua verde só no parque, nas pracinhas, nos canteiros e na beira do rio.
- **Calçada com meio-fio** em volta de todos os prédios falsos.
- **Postes** nas quinas das vielas; eles e os das ruas grandes e menores acendem de noite (alguns estão queimados).
- **Bocas de lobo** nos dois lados das ruas grandes e menores, com grelha no asfalto, e tampas redondas no chão das vielas.
- **Ratos** que atravessam correndo de uma boca de lobo à outra, de um buraco ao outro nas vielas e nos canos do esgoto. Param para farejar, às vezes vão em fila e disparam quando alguém chega perto. São só enfeite.
- **Entrada mais leve**: a conta que planeja a cidade ficou mais de dez vezes mais rápida e, em cada jogador, é feita aos poucos.

Testar: ficar parado perto de uma boca de lobo na Rua do Mercado e esperar um rato; entrar numa viela de noite; ver no celular se a entrada no jogo travou.

## Novo na 0.95.0

- **Ratos com textura**: pelo em tufos no corpo, olho nos dois lados da cabeça, escaminhas no rabo e nas orelhas.
- **Bocas de lobo com textura**: laje de concreto manchada de água, ferro gasto na grelha, tijolo molhado no fundo e lodo ao lado. Os buracos dos ratos no esgoto ganharam o mesmo tijolo.

Testar: chegar perto de uma boca de lobo na Rua do Mercado e esperar um rato passar.
