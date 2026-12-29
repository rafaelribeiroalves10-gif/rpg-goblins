# Roteiro do Fim do Mundo — o mapa do que vamos fazer

> Documento de planejamento. Nada aqui é código. A ideia é seguir de cima para baixo, marcando `[x]` quando terminar.
> Versão atual do jogo: **0.39.0-beta**. Nada foi testado ainda no Roblox Studio de verdade.

---

## 1. A ideia do jogo em uma frase

**Você nasce numa zona segura no centro da cidade, sai para buscar loot nos pontos iluminados em volta e precisa voltar
antes da próxima onda de zumbis — e cada onda é mais difícil que a anterior.**

### O ciclo que o jogador repete

```
  ZONA SEGURA ──► PREPARAÇÃO (tempo para sair) ──► LOOT nos pontos iluminados
       ▲                                                   │
       │                                                   ▼
  DESCANSO / CRAFT ◄── SOBREVIVEU À ONDA ◄── ONDA DE ZUMBIS (vêm até os jogadores)
```

1. **Dia = preparação**: o sol está no céu e um contador mostra quanto falta para anoitecer ("ONDA 3 EM 2:00").
   Hora de sair, lootear e voltar.
2. **Noite = onda**: ao escurecer, os zumbis nascem a uma distância média dos jogadores e vão atrás deles.
3. **Amanhecer = fim da onda**: quem sobreviveu até o sol nascer passa de onda, ganha recompensa e prepara a próxima.
   Os zumbis da onda que sobraram saem correndo e somem (os que vagam pelo mapa e os ninhos continuam).
4. Repete. Cada onda sobe a dificuldade.

---

## 2. O mapa

**DECIDIDO:** o centro é uma **escola murada** com um portão na frente (a zona segura), e **6 ruas** saem dela.

```
        RUA DO MERCADO     AV. DA ESCOLA     RUA DO QUARTEL
                  \\             |             //
                    \\        [portão]      //
                      \\  ┌───────────┐  //
                          │  ESCOLA   │        <- avenida em hexágono em volta
                      //  └───────────┘  \\
                    //            |           \\
        RUA DO HOSPITAL    RUA DA FÁBRICA    RUA DO MORRO
```

- [x] **Etapa 1 (0.46.0):** escola murada com portão, avenida em volta, as 6 ruas, ninho no fim de cada uma
- [x] **Esgoto (0.47.0):** bueiros nas ruas e na avenida, galerias ligadas embaixo delas, loot e ninhos
- [ ] Decidir: a escola ganha uma saída secreta para o esgoto? Zumbi da onda pode usar o esgoto?
- [x] **Etapa 2, primeira parte (0.48.0):** Rua do Mercado (shopping, farmácia, feira, lojas) e Rua do Morro (casas e favela)
- [x] **Quartel (0.49.0):** base cercada de grade no fim da Rua do Quartel, com armas, munição, curas e suprimentos
- [x] **Quartel refeito (0.50.0):** veículos do jogo, móveis e barracas novos, suportes de arma e armários de remédio que funcionam; helicóptero caído novo (0.50.1)
- [x] **Rua do Hospital (0.51.0):** hospital de 3 andares todo aberto, farmácia, clínicas, lojas e predinhos
- [x] **Portas e móveis que abrem (0.52.0):** todas as portas, gavetas, armários e caixas; hospital com mais detalhe e mais remédio
- [x] **Rua da Fábrica (0.53.0):** metalúrgica toda aberta, ferro-velho em frente, galpões, oficinas e casas
- [x] **Av. da Escola (0.54.0):** casas, lojinhas, praça com igreja e posto de gasolina
- [x] **Gasolina (0.55.0):** posto maior com bombas que abastecem, tanque na moto e na viatura, galão
- [x] **Bombas que explodem (0.56.0):** tiro, fogo, explosão em cadeia; modelos do posto refeitos
- [x] **Caminhão da fábrica (0.57.0):** dirige, carona, baú que abre com rampa e carga dividida
- [x] Caminhão-tanque do posto (0.58.0): anda, abastece os outros veículos, enche nas bombas e explode com tiro.
- [x] Texturas em tudo que já foi feito (0.59.0): mapa, móveis, veículos, armas guardadas.
- [x] Galões de gasolina (0.60.0): modelo novo, estante no posto e espalhados pela fábrica, ferro-velho e quartel.
- [x] Animação de encher o galão na bomba e no caminhão-tanque (0.61.0).
- [x] Jogadores em R15, com cotovelo e joelho dobrando, e armas, itens e galão adaptados (0.62.0).
- [x] Zumbis em R15, com poses novas (0.63.0).
- [x] Zumbis de longe com menos peças (0.64.0).
- [x] Zumbis novos: visual variado, visão e audição, cerco, golpes por tipo, reação aos tiros (0.65.0).
- [x] Ondas de zumbis à noite: levas, especiais, chefe, caixa de suprimentos, portão que arromba (0.66.0).
- [x] Ondas de 1 a 100, 20 chefes diferentes (um a cada 5) e o homem de terno, que comanda a horda (0.67.0).
- [x] Paciente Zero em toda onda: chave inglesa, pistola, rouba e pega armas, desvia de golpes; pegada nova das pistolas (0.68.0).
- [x] Pegada de todas as armas, com os dedos das duas mãos (0.68.1).
- [x] Proporções de todas as armas e movimentos novos (mirar no olho, coice nas mãos, cartucho por cartucho, golpes com o corpo) (0.69.0).
- [x] Dedos retirados de todas as armas; o cabo entra na mão (0.69.1).
- [x] Rua do Quartel: vila militar, campo de evacuação, clube de tiro, barreira, lojas e casas (0.70.0).
- [x] Miudezas do mapa somem de longe (0.71.0).
- [x] Texturas da Rua do Quartel: camuflado, juta, gabião e taco (0.72.0).
- [x] Texturas nos zumbis: pele podre, roupa rasgada, cabelo e carne, só nos mais perto (0.73.0).
- [x] Texturas dos chefes no tamanho deles, com capuz, osso, madeira e concreto certos (0.73.1).
- [x] Texturas nos personagens e nas roupas: pele, malha, jeans, couro e cabelo (0.74.0).
- [x] Texturas nas motos, nos carros abandonados e no 4x4: pintura, farol, grade, calota, motor e banco (0.75.0).
- [x] Texturas nos móveis, portas e objetos (itens): madeira, chapa, colchão, lençol, papel (0.76.0).
- [x] Tela de entrada e genética: 16 características com raridade que viram bônus, rolagens ganhas nas ondas (0.77.0).
- [x] Interface nova em estilo RPG pixelado, "Caderno de madeira", em todas as telas (0.78.0).
- [x] Porta-carregadores do cinto e do colete funcionando, uma arma por lugar do corpo e largar arma (0.79.0).
- [x] Limite de 2 armas grandes nas costas (0.80.0).
- [x] Barra de troca rápida de arma com munição na tela e kit num botão, tirando do colete (0.81.0).
- [x] Botões de combate no celular, X de acerto, balas perto da mira, lado do dano e aviso de zumbi derrubado (0.82.0).
- [x] Texturas e partículas no que ainda estava sem (0.83.0).
- [x] Escritório (4 andares e telhado) e conjunto de apartamentos (2 blocos, 14 apartamentos) na Rua do Mercado (0.84.0).
- [x] Ruas menores, becos e vielas entre as 6 ruas grandes (0.85.0).
- [x] Supermercado na Rua do Mercado, com o Açougueiro de chefe (0.85.0).
- [x] Parque da Alegria no lugar da feira e supermercado com tudo coletável nas prateleiras (0.86.0).
- [x] Rio Tietê cruzando a Rua da Fábrica, com ponte, passarela, draga e o descampado do outro lado (0.87.0).
- [x] Outra margem do rio: Av. Marginal com construções, fechando esse lado do mapa (0.88.0).
- [x] Mapa todo fechado por prédios e comportas no rio (0.89.0).
- [x] Três árvores e três gramas, plantadas no rio e nos terrenos vazios (0.90.0).
- [x] Flamboyant, arbusto e grama no mapa todo (0.91.0).
- [x] Bairrinhos no miolo, casas que funcionam e portas lisas (0.92.0).
- [x] Volante que gira, motorista com as mãos no volante e no guidão, e o mapa fechado com prédios falsos, torres e vielas novas (0.93.0).
- [x] Chão pavimentado, calçadas, postes acesos de noite, bocas de lobo e ratos (0.94.0).
- [x] Textura nos ratos e nas bocas de lobo (0.95.0).
- [x] **Etapa 2:** os lados das 6 ruas
- [ ] **Etapa 3:** o que fica no espaço entre as ruas (carros nas diagonais: feito na 0.48.0)
- [ ] **Etapa 4:** decidir o que volta do mapa antigo (farmácia, hotel, shopping, favela, estrada, elevado)

- **Anéis de distância** (quanto mais longe do centro, melhor o loot e maior o risco):
  - **Anel 1 (perto da escola)**: comida, água, bandagem, munição comum.
  - **Anel 2 (meio das ruas)**: armas comuns, roupas, mochila, cinto, peças de craft.
  - **Anel 3 (fim das ruas)**: os ninhos com loot raro/épico, colete, armas boas.
- **Luzes**: cada ponto de loot tem uma luz que se vê de longe. A luz apaga quando o ponto foi pego e acende de novo
  quando o loot volta.

---

## 3. As ondas (waves)

### Como os zumbis chegam
- Nascem a uma **distância média** dos jogadores (fora da tela, mas não tão longe que demorem demais).
- Vão até o jogador mais próximo, cercando por vários lados.
- Os que vagam pelo mapa e os ninhos continuam existindo entre as ondas (o mapa nunca fica 100% seguro).

### Como cada onda fica mais difícil (sobe tudo junto, aos poucos)
| Onda | Quantidade | Tipos | Velocidade | Extra |
|---|---|---|---|---|
| 1–2 | poucos | andarilhos | normal | aprendizado |
| 3–4 | mais | + corredores | um pouco mais rápidos | — |
| 5 | **especial** | horda grande | — | primeira "onda especial" |
| 6–9 | muitos | + operários, brutamontes | rápidos | zumbis com colete/capacete |
| 10 | **chefe** | brutamontes gigante | — | loot épico garantido |
| 11+ | escala sem fim | tudo misturado | — | ondas especiais a cada 5 |

**Ondas especiais** (ideias para sortear): onda de corredores, onda na neblina, onda à noite sem luz,
onda de brutamontes, onda que vem toda de um lado só.

### Recompensa por onda
- Caixa de suprimentos que cai na zona segura (melhor a cada onda).
- Pontos/placar da rodada.

---

## 4. Decisões que você precisa tomar (antes de começar)

- [ ] **Zumbi entra na zona segura?** Opções: (a) nunca entra; (b) entra, mas a zona tem muros/barricadas para
      defender; (c) só entra em ondas especiais. *Sugestão: (b) — vira defesa de base e o craft ganha sentido.*
- [x] **As ondas trocam o dia/noite atual?** ✅ **DECIDIDO: de noite vêm as ondas, de dia é a preparação.**
      Cada noite = uma onda (o sistema de hordas do `Ciclo` vira o sistema de ondas).
- [x] **O que acontece com os zumbis da onda quando amanhece?** ✅ **DECIDIDO: saem correndo e desaparecem.**
- [ ] **O que acontece quando todos morrem?** Fim da partida e volta para a onda 1, ou renasce e continua?
- [ ] **Quanto tempo de preparação entre ondas?** Agora é o tamanho do dia (hoje 6 min de dia e 4 de noite).
      *Sugestão: manter 6 min de dia no começo e encurtar o dia um pouco a cada onda.*
- [x] **Solo, cooperativo ou os dois?** ✅ **DECIDIDO: online, todo mundo junto no mesmo servidor do Roblox.**
      As ondas crescem com a quantidade de jogadores no servidor; quem entra no meio da partida nasce na zona segura.
- [ ] **Quantos jogadores por servidor?** *Sugestão: até 6–8, para as ondas não ficarem pesadas demais.*
- [ ] **O que fica salvo entre partidas?** Só a aparência (como hoje) ou também nível/desbloqueios?

---

## 5. O que já existe no jogo (não precisa fazer de novo)

- [x] Personagem com customização, roupas, colete, capacete, mochila, cinto, armas presas no corpo
- [x] 9 armas + granada + metralhadora da viatura, acessórios (mira de ponto vermelho, luneta, silenciador...)
- [x] 4 tipos de zumbi, grupos/ninhos com loot raro, zumbis sobem em carros e entram em prédios
- [x] Desmembramento
- [x] Fome, sede, frio/calor, chuva, infecção, sangramento
- [x] Fogueira, craft, inventário
- [x] Carros, motos, viatura
- [x] Dia e noite com hordas
- [x] Mapa: cidade, favela, estrada, viaduto, ruínas, prédios
- [x] Texturas cartoon, partículas, sons, animações
- [x] Protótipo APK para testar fora do Roblox

---

## 6. As fases (a ordem de fazer)

### Fase 0 — Fechar as decisões (seção 4)
- [ ] Responder as perguntas da seção 4
- [ ] Desenhar (mesmo à mão) onde fica a zona segura e os pontos de loot no mapa atual

### Fase 1 — Zona segura
- [ ] Marcar a área da zona segura no centro (borda visível no chão + aviso "ZONA SEGURA" ao entrar/sair)
- [ ] Juntar fogueira, caixa de colete e uma bancada de craft dentro dela (acampamento base)
- [ ] Regra dos zumbis na zona (conforme a decisão)
- [ ] Se tiver defesa: muros/barricadas que dá para consertar

### Fase 2 — Pontos de loot iluminados
- [ ] Escolher os pontos em 3 anéis (perto, médio, longe)
- [ ] Luz em cada ponto (acende com loot, apaga quando pegam)
- [ ] Tabela de loot por anel (o que sai em cada um)
- [ ] Tempo para o loot voltar
- [ ] Marcador no mapa/bússola dos pontos ainda com loot

### Fase 3 — Sistema de ondas (noite = onda, dia = preparação)
- [x] Transformar as hordas noturnas do `Ciclo` no sistema de ondas (número da onda = número da noite)
- [x] Contador de preparação durante o dia ("ONDA 3 EM 2:00")
- [x] Spawn a distância média dos jogadores, vindo de vários lados
- [x] Tabela de dificuldade por onda (quantidade, tipos, velocidade)
- [x] Ao amanhecer: aviso "ONDA 3 SOBREVIVIDA" + recompensa
- [x] Ao amanhecer, os zumbis da onda que sobraram **saem correndo para longe e desaparecem** (✅ decidido)
- [x] Ondas especiais e onda de chefe (a cada 5 / 10)
- [x] Ajuste pela quantidade de jogadores no servidor (mais gente = mais zumbis por onda)
- [x] Zumbis da onda escolhem alvos espalhados entre os jogadores (não vão todos no mesmo)
- [ ] Quem entra com a partida rolando nasce na zona segura e pega a onda atual

### Fase 4 — Progressão e recompensa
- [x] Caixa de suprimentos após cada onda
- [ ] Placar da partida (onda alcançada, abates, tempo)
- [ ] O que salva entre partidas (conforme decisão)

### Fase 5 — Interface e sensação
- [x] HUD da onda (número, zumbis restantes, contador)
- [ ] Sons de alarme antes da onda, música de tensão durante
- [ ] Tela de fim de partida
- [ ] Tutorial curto na primeira vez (sair, lootear, voltar)

### Fase 6 — Teste e lançamento
- [ ] Testar o loop no protótipo APK primeiro (mais rápido de mexer)
- [ ] Testar no Roblox Studio (sozinho e com vários jogadores, no modo de teste de servidor com 2+ clientes)
- [ ] Ajustar números (tempo de preparação, dificuldade)
- [ ] Beta fechado → publicar

---

## 7. Depois (ideias para o futuro, sem pressa)
- Classes/profissões (médico, mecânico, atirador)
- Mais mapas/zonas com outras zonas seguras
- Eventos (helicóptero de resgate, avião largando suprimentos)
- Missões curtas entre as ondas
- Ranking global de onda mais alta
