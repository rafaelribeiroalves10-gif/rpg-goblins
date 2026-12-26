# Notas de modelagem 3D

> Desde a 0.69 o tamanho de toda arma fica em `Config.ARMA_TAMANHO` (studs por px em largura, altura e comprimento); os nomes `*_ESCALA` e
> `*_GROSSURA` de armas citados abaixo não existem mais.

Responsável: modelagem (caixas em `src/shared/*Modelo.luau`). Aqui ficam a revisão dos modelos, as sugestões que
ainda não foram feitas e como ligar os modelos novos (não foram ligados ainda porque Armas/Efeitos/Inventário estavam
sendo mexidos por outros agentes).

## Vitrine de modelos (ferramenta)

`ferramentas/vitrine/foto_modelos.sh pasta id[:tex] ...` (precisa do `luau` CLI em `$LUAU` e do Playwright).
Monta todos os `*Modelo.luau` + `Config`, exporta as caixas em studs (`modelos.luau`) e tira uma foto de 4 vistas
(lado direito de quem segura, lado esquerdo, cima e 3/4) com os pontos do código (PEGA, CANO...) em vermelho.
`:tex` pinta cada peça pela textura que o jogo daria (cópia das regras de `TexturasMundo.luau`; cinza = lisa).
`:-grupo` esconde uma lista (ex.: `pistola:-ferrolho`). Para incluir um modelo novo, uma linha na tabela `L` de
`modelos.luau`. Fotos: `fotos/modelos/` (depois) e `fotos/modelos/antes/` (antes da revisão).

## Revisão (dez/2026)

Corrigido (sem mudar pontos, nomes de listas nem identidade):
- **PistolaModelo**: o cabo eram caixas mais compridas que altas, então o `texturaDeArma` dava "polímero" no cabo e o
  pontilhado ia para a frente do guarda-mato. Cabo refeito em colunas (mesma silhueta, perde só um degrauzinho de
  trás) → agora o cabo pega `grip_pontilhado`. O ferrolho era uma caixa só com a boca dentro, então ele **inteiro**
  ganhava a fuligem do cano; agora a ponta (3 px) é uma caixa à parte e só ela leva `cano_fuligem`.
- **Pistola1911Modelo**: mesma separação da ponta do ferrolho (fuligem só na frente).
- **RevolverModelo**: o cabo terminava reto, solto atrás da armação (vão entre o cabo e o cão). Dorso do cabo subindo
  até embaixo do cão (não encosta no cão nem no tambor).
- **MachadoModelo**: bisel `#a9adb3` não pegava textura nenhuma → `#989ca3` (pega `aco_escovado`); voltas da fita do
  cabo `#2c2c30` não pegavam `fita_isolante` → `#242427`.

Revisados e sem problema claro: Fuzil, IA2, Escopeta, Faca, Granada, Metralhadora, Moto, Viatura, Carros (sedã,
picape, kombi, polícia), Mochila, Colete, Cinto, Capacete, Fogueira.

Sugestões (não feitas):
- **Granada**: 0,57 × 0,95 × 0,54 studs — grande para a mão do R6; dá para baixar `Config.ARMA_TAMANHO.granada` para ~0,055
  (mexe no arremesso/porte, por isso não mexi).
- **Viatura**: a antena tem ~8 studs (a viatura inteira fica com 11 de altura); 5 studs já lê como antena e não
  atravessa tanto teto/viaduto.
- **Pistola (Glock)**: a frente do guarda-mato (0,8 × 3,8 px) ainda pega `grip_pontilhado` por ser alta e fina;
  resolver no `texturaDeArma` (exigir largura mínima) em vez de no modelo.
- **Faca**: chanfro `#aeb3ba` (0,43 stud) fica liso; se quiser textura, aproximar de `#8d9198`.
- **Carros**: rodas são caixas quadradas (estilo); um octógono de 3 caixas (como o tambor do revólver e a lanterna)
  daria roda redonda sem custo grande — mas são muitas peças por carro × muitos carros.

## Modelo novo: PistolaSucataModelo (pistola caseira de sucata)

`src/shared/PistolaSucataModelo.luau`. Corpo de metalon soldado, cano galvanizado com luva rosqueada e braçadeira,
talas de madeira com fita isolante, guarda-mato de vergalhão enferrujado, gatilho de chapa, porcas e cordões de solda,
carregador reaproveitado que sobra para fora do cabo (puxador de fita prateada), massa de mira de prego, manopla de
porca soldada no ferrolho (lado direito). ~1,19 × 0,88 × 0,27 studs com escala 0,06 e grossura 1,6.
Mesmo formato da `PistolaModelo`: listas `corpo`, `ferrolho`, `carregador`; pontos `PEGA`, `CANO`, `JANELA`,
`CENTRO_CARREGADOR`, `CURSO_FERROLHO` (4 px). Texturas: aço escuro → `aco_oxidado`, cano → `aco_escovado`, luva da
boca → `cano_fuligem`, talas → `madeira_coronha`, fitas → `fita_isolante`/`fita_prata`, vergalhão → `ferrugem_arma`.

Como ligar (tipo sugerido `"sucata"`, munição 9 mm `m9`):
1. **Config.luau**: `SUCATA_ESCALA = 0.06, SUCATA_GROSSURA = 1.6, SUCATA_CAPACIDADE = 8, SUCATA_CADENCIA = 0.3,
   SUCATA_ESPALHAMENTO = 0.03, SUCATA_ALCANCE = 120, SUCATA_DANO = 22, SUCATA_RECARGA = 2.1` (mais fraca e
   imprecisa que a pistola de fábrica); `ARMAS_NO_MAPA.sucata = 3`; `MUNICAO.sucata = "m9"`.
2. **Armas.luau**: `local PistolaSucataModelo = require(Shared.PistolaSucataModelo)` e uma entrada igual à `pistola`
   trocando `Config.PISTOLA_*` por `Config.SUCATA_*`, `pega/cano = PistolaSucataModelo.PEGA/.CANO`,
   `partes = PistolaSucataModelo.montar`, `pose = PosesArma.pistola`, mesmos `moveis` (ferrolho e carregador);
   pôr `"sucata"` em `ORDEM`. Se o código do ferrolho usa `CURSO_FERROLHO` do modelo, ele vem de lá (4 px).
3. **PosesArma.luau**: `PosesArma.sucata = PosesArma.pistola`.
4. **TexturasMundo.luau** (tabela de escalas, linha ~442): `sucata = Config.SUCATA_ESCALA`.
5. **ControleArmas / EfeitosArma / Inventario / Teste**: onde houver `tipo == "pistola" or tipo == "pistola40"`
   (recuo, clarão, ejeção pela `JANELA`, lista `ARMAS_FOGO`), incluir `"sucata"`.
6. **Porte**: `PorteModelo` (`ANCORAS.sucata = { "colete", "cinto" }` e as vagas da pistola) e `Porte.luau`
   (`sucata = Vector3.new(0, 2, 5)`); `Acessorios.luau` se tiver encaixe de acessório.
7. **Receitas.luau** (opcional, combina com a identidade): craftar com cano de ferro + sucata + fita + madeira.

## Modelo novo: LanternaModelo (lanterna de mão)

`src/shared/LanternaModelo.luau`. Tubo de alumínio escuro octogonal, cabeça larga com coroa serrilhada e aletas,
lente com refletor e LED, anéis de borracha, botão de borracha vermelho com orelhas, tampa com argola e cordão de
paracord verde; remendo de fita isolante, etiqueta de fita prateada, tinta descascada.
**Escala própria**: `LanternaModelo.ESCALA = 0.05` stud/px (uniforme) → 0,93 stud de comprimento (1,04 com o
cordão), cabeça de 0,28 stud, tubo de 0,2 stud. Frente (luz) = +Z, botão em +Y.
Listas: `corpo`, `lente` (separada: trocar o material para `Neon` / cor `#fff6d8` quando acesa), `botao` (afunda
`CURSO_BOTAO` = 0,25 px em -Y ao clicar), `cordao`. Pontos: `LUZ` (meio da lente), `DIRECAO_LUZ` (0, 0, 1),
`PEGA`, `BOTAO`, `CENTRO` (para o item solto no chão).

Como ligar:
1. **Itens.luau**: item `lanterna` (nome "Lanterna", empilha 1, peso leve; pilhas como item de consumo se quiser).
2. Montar as caixas com `Caixas.criar(cx, quadro, Vector3.one * LanternaModelo.ESCALA, ...)`, quadro =
   mão * `CFrame.new(-LanternaModelo.PEGA * ESCALA)`; criar um `Attachment` "Luz" em `LUZ * ESCALA` com uma
   `SpotLight` (Face = Front do attachment olhando para `DIRECAO_LUZ`: no Roblox a frente +Z do modelo vira -Z,
   igual às armas — usar `CFrame.lookAt(luz, luz - Vector3.zAxis)` como nas armas), Range ~40, Angle ~45, Brightness 2.
3. Se passar a lanterna pelo `texturaDeArma`, mandar `cano = nil` (não tem boca): o alumínio pega `aco_oxidado`,
   os anéis `borracha_soleira`, o cordão `fita_oliva`; a lente fica lisa (como deve).
4. Porte: cabe no cinto/colete na vaga da faca ou da pistola (comprimento parecido com a pistola).

## Modelo novo: GiratoriaModelo (metralhadora giratória de mão)

`src/shared/GiratoriaModelo.luau`. Carcaça de aço escuro chanfrada, motor elétrico atrás com 5 aletas e eixo pintado
de amarelo, **6 canos** em volta de um eixo com rotor e 3 braçadeiras (massa de mira na da boca), alça de transporte
com fita isolante, cabo de pistola com frisos e gatilho, botão vermelho do motor, empunhadura dianteira num trilho,
bateria presa com fita prateada e cabos até o motor, caixa de munição verde-oliva do lado esquerdo (tampa, alça,
trava, estêncil, tira de couro) com a calha da fita e os cartuchos entrando na carcaça. Ferrugem e faixa amarela.
**Escala própria**: `GiratoriaModelo.ESCALA = 0.1` stud/px (uniforme) → 1,13 × 1,53 × 4,56 studs.
Listas: `corpo` (fixo), `canos` e `pontas` (GIRAM em volta de Z passando por `EIXO`; as pontas ficam em brasa), `caixa`
(cai na recarga), `fita` (anda `PASSO_FITA` por tiro), `tampa` (abre em Z em volta de `DOBRADICA`). Pontos: `PEGA` (mão direita), `MAO_E` (empunhadura dianteira), `EIXO`, `CANO` (boca do
feixe; o tiro sai do cano de cima, a `RAIO_CANOS` px do eixo), `JANELA` (cápsulas, lado direito), `CENTRO_CAIXA`.

Ligada no jogo na 0.40.0: `Config.GIRATORIA_*`, `Armas.DEFS.giratoria`, `PosesArma.giratoria`, `animarGiratoria` no
`EfeitosArma`, porte só na mochila e prêmio épico no `LootRaro`. Sem encaixe de acessório. A caixa não balança ao andar.

## Modelo novo: DuplaModelo (escopeta de cano duplo)

`src/shared/DuplaModelo.luau`, na escala da escopeta de bomba (0,48 × 1,14 × 3,67 studs). Listas: `corpo`, `canos`
(giram em X em volta de `DOBRADICA`), `cart_d`/`cart_e` (cartuchos, giram com os canos e deslizam `CURSO_CARTUCHO`),
`cao_d`/`cao_e` (cães, giram em X em volta de `CAO`). Já ligada no jogo (0.42.0).

## Modelo novo: SniperModelo (sniper de ferrolho)

`src/shared/SniperModelo.luau`, na escala da escopeta (0,62 × 1,51 × 4,71 studs). Listas: `corpo`, `ferrolho` (gira em Z
em volta de `FERROLHO` e desliza `CURSO_FERROLHO`; a mão pega em `BOLA`), `carregador` (`CENTRO_CARREGADOR`) e `luneta`
(alta de propósito: com a arma no rosto a ocular, `OLHO`, chega ao olho do boneco). Já ligada no jogo (0.43.0).

## Modelo novo: BazucaModelo (lança-foguetes de ombro)

`src/shared/BazucaModelo.luau`, `ESCALA = 0.1`. Listas: `corpo`, `foguete` (sai no tiro, entra `CURSO_FOGUETE` pela
frente) e `cao`. `voando()` = foguete com aletas (no ar e no item do chão). Pontos: `CANO`, `TRAS` (sopro), `BASE_FOGUETE`.
Já ligada no jogo (0.44.0).

## Modelo novo: GuiadaModelo (lançador teleguiado)

`src/shared/GuiadaModelo.luau`, `ESCALA = 0.1`. Listas: `corpo` (berço, visor, cabos), `tubo` (cai e é trocado), `tampa`
(membrana, some no tiro) e `led` (a cor muda com o estado). `voando()` = míssil com asas. Já ligado no jogo (0.45.0).
**EfeitosArma:** arma nova entra num bloco `do ... end` próprio (`local animarX: Animar`): o arquivo chegou ao limite do
Luau de 200 locais.
