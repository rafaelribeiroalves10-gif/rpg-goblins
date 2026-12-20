# Notas de jogabilidade — movimento e tiro (agente de jogabilidade)

Tudo aqui é **só visual, nos clientes** (Motor6D.Transform e câmera). Nada muda dano, mira, alcance, velocidade
ou o que o servidor valida. A mira continua saindo do centro da tela (`CameraOmbro.mira`).

## O que mudou

### Novo: `src/client/Controllers/Locomocao.luau`
Estado de movimento de todos os jogadores, calculado uma vez por quadro (o `EfeitosArma` chama `Locomocao.passo(dt)`
no começo do `PreSimulation`, antes das poses). Não mexe em junta nenhuma, só calcula:
- velocidade e aceleração no espaço do personagem, **suavizadas** (o Humanoid acelera quase na hora, a aceleração
  crua seria um pico de 1 quadro);
- velocidade de giro (pela diferença de ângulo entre quadros — o `CameraOmbro` gira a raiz direto no CFrame);
- inclinação para a frente (`pitch`) e para o lado (`rolo`) já suavizadas;
- pouso: caiu rápido (vy < -12) e parou de cair = pousou; a força vem da velocidade da queda; `agacha` = studs que o
  corpo desce (desce rápido, volta devagar);
- fase do passo (para o balanço da arma);
- **molas** do coice do corpo (braços, tronco, torção, recuo). Mola amortecida com solução exata (estável em qualquer
  fps); `Locomocao.empurra(mola, pico)` calcula o impulso para o deslocamento máximo dar `pico`.

### `AnimCorpo.luau` (blocos de andar/correr/cansado)
- O bloco "correndo" (inclinava 0,16 rad fixo) virou **andando/correndo/pouso**, para todo mundo, armado ou não:
  - o corpo inclina para a frente com a velocidade (andando ~0,04 rad, correndo ~0,14) **e com a aceleração**
    (arrancar inclina mais, frear joga para trás), em volta do quadril;
  - deita para dentro das curvas e para o lado quando anda de lado (strafe), em volta dos pés;
  - o quadril desfaz a inclinação do tronco: **as pernas continuam retas** (antes o corpo todo tombava junto);
  - **armado andando de lado/diagonal** (câmera no ombro: o corpo aponta para a mira e anda para outro lado), as
    pernas giram para o lado do passo (até `PERNAS_LADO_MAX`) e o tronco continua apontando a arma. Na escopeta e
    no fuzil (tronco girado 45°), andando para a frente as pernas agora andam para a frente;
  - **pouso** de pulo/queda: o corpo desce (até 0,32 stud) e inclina um pouco, e volta em ~0,3 s;
  - correndo **sem arma**, o balanço dos braços do Animate fica até 30% maior.
- Helper `sobre(junta, f)`: mexe **em cima** do que o Animator ou a pose de arma escreveram no quadro; se ninguém
  reescreveu a junta desde o nosso último quadro, usa a base guardada (não acumula).
- O bloco de cansado não faz mais `continue` (andando cansado também inclina); cansado parado continua com a pose de
  mãos nas coxas e as pernas voltam retas.
- O reset de quem parou de comer/beber/vasculhar continua igual (controle separado `loco`/`locoAnt`), e agora volta
  também os quadris.

### `EfeitosArma.luau` (onde as poses de arma se combinam)
- `posar(...)` ganhou `extraTronco` (espaço da raiz) e `extraBracos` (giro dos **dois** braços juntos em volta da
  linha dos ombros — as mãos continuam na arma, a recarga continua encaixando). A cabeça desfaz só o giro do tronco.
- **Coice no corpo** a cada tiro (de qualquer jogador, pelo evento `EfeitoTiro`): os braços levantam a arma, o
  tronco joga para trás em volta do quadril e torce para um lado sorteado; proporcional à arma (`COICE_CORPO`) e
  menor com empunhadura/silenciador (mesmo `Acessorios.efeitos(t).coice` da câmera). Em rajada as molas somam.
- **Balanço da arma** ao andar (sobe/desce 2x por passada e gira 1x), respiração parado; mirando (botão direito),
  30% do balanço.
- **Atraso do tronco ao virar** (dá peso ao girar a câmera rápido).
- **Arma baixa correndo** (sprint pose): correndo armado, a arma abaixa 36° e o tronco desfaz metade da torção de
  tiro; volta para a mira em 0,1 s ao atirar (o clique de quem joga já levanta a arma, sem esperar a rede), mirar,
  recarregar, sacar/golpear ou parar de correr; segura a mira 0,6 s depois de um tiro.
- Deitado: só o coice nos braços (metade).

### `ControleArmas.luau`
- O coice da câmera virou **molas** (levantar, desvio de lado e um tiquinho de rolar): sobe em ~0,03 s e volta
  sozinho em ~0,15 s, quase sem passar do ponto (amortecimento 0,8 — não enjoa). Em rajada soma até
  `CAMERA_COICE_MAX`. As forças por arma saíram do código para `Config.COICE_CAMERA` (mesmos números de antes).

### `CameraOmbro.luau`
- `CameraOmbro.estaMirando()` (lido pelo EfeitosArma).
- No pouso a câmera desce junto (metade da descida do corpo) e olha um tiquinho para baixo, e volta.

## Números ajustáveis (`Config.luau`, bloco "jogabilidade (agente)")
| Nome | Valor | O que faz |
|---|---|---|
| CORPO_INCLINA_ANDAR / _CORRER | 0,04 / 0,1 | inclinação para a frente andando / a mais correndo (rad) |
| CORPO_INCLINA_ACEL | 0,0012 | por stud/s² de aceleração |
| CORPO_INCLINA_CURVA | 0,035 | para dentro da curva, por rad/s de giro |
| CORPO_INCLINA_LADO | 0,05 | andando de lado |
| CORPO_INCLINA_MAX | 0,22 | teto |
| PERNAS_LADO_MAX | 50° | giro máximo das pernas no strafe armado |
| POUSO_AGACHA / _TEMPO / _DESCE | 0,32 / 0,3 / 0,22 | descida no pouso, duração, fração descendo |
| CAMERA_POUSO | 0,5 | quanto a câmera acompanha o pouso (0 desliga) |
| ARMA_BALANCO | 0,03 | balanço da arma andando (rad) |
| ARMA_ATRASO_GIRO | 0,03 | atraso do tronco por rad/s de giro |
| ARMA_CORRIDA_BAIXA / _DESTORCE | 36° / 0,5 | arma baixa correndo, quanto desfaz a torção |
| ARMA_CORRIDA_SOBE / _VOLTA / _TIRO | 0,25 / 0,1 / 0,6 s | baixar, voltar à mira, segurar a mira depois do tiro |
| COICE_BRACO / _TRONCO / _TORCE / _RECUA | 0,2 / 0,06 / 0,03 rad / 0,08 stud | picos do coice no corpo (escopeta) |
| COICE_FREQ_BRACO / _TRONCO | 4 / 2,5 Hz | rapidez das molas |
| COICE_CORPO | escopeta 1 … ia2 0,25 | fração por arma |
| COICE_CAMERA | escopeta 1 … ia2 0,24 | igual ao código antigo |
| CAMERA_COICE_PITCH / _LADO / _MAX | 0,05 / 0,012 / 0,11 rad | coice da câmera |

## Como testar no Studio (ninguém rodou o Studio aqui)
1. Play solo. **Sem arma**: ande, corra (Shift) — o corpo inclina mais ao arrancar e volta ao parar; faça curvas
   correndo — inclina para dentro; as pernas não devem tombar junto. Pule — o corpo desce ao pousar e a câmera
   acompanha de leve.
2. **Com a pistola**: ande para os lados (A/D) e na diagonal — as pernas giram para o lado do passo. Gire a câmera
   rápido — o tronco atrasa um pouco. Atire — braços sobem, tronco joga para trás, câmera sobe e volta.
3. **Com o fuzil/IA2**: segure o clique (rajada) — o coice soma, mas não sobe para sempre. Com empunhadura frontal,
   menos coice.
4. **Correndo armado**: a arma abaixa; clique — sobe na hora e atira; botão direito (com mira) — sobe; R — sobe.
5. **Escopeta**: o coice é o maior. Correndo com ela, o tronco "desgira" e as pernas andam para a frente.
6. Deitado (Z) atirando: coice leve nos braços. Rolamento (C), comer, beber, kit, vasculhar: devem estar iguais.
7. Test → Start com 2 jogadores: o coice e a inclinação aparecem no outro jogador também.
8. Se algo ficar exagerado, mude os números acima (ex.: `CAMERA_COICE_PITCH = 0` desliga o coice da câmera,
   `ARMA_CORRIDA_BAIXA = 0` desliga a arma baixa, `POUSO_AGACHA = 0` desliga o pouso).

## Riscos conhecidos
- Pernas giradas 50° no strafe: no R6 o quadril gira na quina da perna, pode encostar uma perna na outra em
  diagonal. Se ficar feio, baixe `PERNAS_LADO_MAX` para 35°.
- Pouso de outros jogadores depende da velocidade replicada (pode sair mais fraco).
- O `.rbxlx` **não** foi reconstruído (o coordenador gera depois de juntar tudo).

## Referências
- David Rosen (Wolfire), *An Indie Approach to Procedural Animation*, GDC 2014 —
  https://gdcvault.com/play/1020583/Animation-Bootcamp-An-Indie-Approach (poucas poses-chave + molas e
  inclinação pela física; base da inclinação por aceleração e do pouso).
- Squirrel Eiserloh, *Math for Game Programmers: Juicing Your Cameras With Math*, GDC 2016 —
  https://www.gdcvault.com/play/1023557/Math-for-Game-Programmers-Juicing (tranco de câmera curto, em ângulo, que
  volta sozinho; sem tremor aleatório contínuo para não enjoar).
- Jan Willem Nijman (Vlambeer), *The Art of Screenshake* — https://www.youtube.com/watch?v=AJdEqssNZ-U (coice
  na arma e no corpo, câmera no tiro).
- Steve Swink, *Game Feel* (livro) — resposta imediata ao comando (a arma sobe no clique, sem esperar a rede).
- Roblox, `Animator`: os Animators rodam antes do `Stepped`/`PreSimulation`; escrever o `Motor6D.Transform` no
  `PreSimulation` fica por cima da animação — https://roblox.github.io/avatar-evolution/api/class/Animator
