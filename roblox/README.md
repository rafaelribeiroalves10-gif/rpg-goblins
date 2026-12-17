# Fim do Mundo — versão Roblox Studio

Porte do `personagem.html` para o Roblox: sobrevivente quadrado (R6 com cabeça em cubo), customização completa,
moto 160 em blocos para pilotar e um mapa de terra arrasada.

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
| **1** pega/guarda a escopeta | **E** ou **Espaço** desce |
| **Clique** atira, **R** recarrega | |

### Escopeta
Escopeta de bomba em blocos (coronha com fita adesiva, cano com ferrugem). Segurada com **as duas mãos**: o corpo fica de lado (45°) como numa postura de tiro,
mão direita no cabo e esquerda na bomba (`PoseEscopeta.luau`); montado na moto, volta para uma mão. 6 cartuchos, 8 chumbos por tiro,
recarga de um cartucho por vez. Animação: coice, bomba vai e volta cuspindo o cartucho vermelho, arma deita de lado
na recarga. Efeitos em cubos: clarão, fumaça, rastros, poeira ou sangue no impacto.
Três **bonecos de treino** ficam na frente do nascimento: piscam ao levar tiro, desmontam e voltam em 6 s.
### Zumbis
Quatro tipos em blocos R6, pele verde e o rosto clássico do Roblox (olhos ovais + sorriso) em pixel art:
**Andarilho** (sorriso com sangue, camisa azul rasgada), **Operário** (boca aberta, capacete e colete),
**Corredor** (caolho, moletom com capuz, rápido) e **Brutamontes** (bravo, sem camisa, costelas expostas, 1,35x maior).
Nascem longe dos jogadores (até 18 no mapa), vagam, correm atrás de quem chega a 80 studs (220 depois de levar tiro)
e atacam de perto. Ao morrer, desmontam em blocos. Animação nos clientes: braços para a frente, pernas arrastando,
cabeça torta e golpe. Números em `Config.luau` (ZUMBIS_*) e vida/velocidade/dano por tipo em `ZumbiModelo.luau`.

### Dia, noite e hordas
O relógio anda (6 min de dia, 4 de noite; começa às 16h, a 1ª noite chega em ~1min15). À noite o céu escurece
azulado, o farol da moto acende e vem a **horda**: aviso "NOITE N — A HORDA ESTÁ CHEGANDO", até 26 zumbis na
1ª noite (+8 por noite, máx. 60), nascendo mais perto, mais rápidos, mais corredores (brutamontes a partir da 2ª)
e todos sabendo onde você está. Ao amanhecer os zumbis da horda pegam fogo (chamas em blocos) e morrem:
"VOCÊ SOBREVIVEU À NOITE N". Relógio e contador da horda no topo da tela. Números em `Config.luau` (HORA_*, DIA_*,
NOITE_*, HORDA_*).

### Atropelar zumbi
De moto acima de ~12 km/h, zumbi na frente (ou atrás, de ré) é atropelado: dano = (velocidade − 8) × 4,5
(a 60 km/h ≈ 234, mata todos menos o Brutamontes). Quem morre voa em blocos para a frente; quem sobrevive é
arremessado e fica caído ~1 s. A moto perde velocidade (bem mais no Brutamontes), a câmera dá um tranco e o
velocímetro conta os atropelados. Sangue e poeira em cubos para todo mundo. Moto e zumbi ficam em grupos de
colisão que não se tocam (`Motos`/`Zumbis`), então a moto não quica no corpo: o impacto é calculado no servidor.

Sem som por padrão: coloque um `rbxassetid://` seu em `Config.SOM_TIRO` / `Config.SOM_BOMBA`.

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
  ZumbiModelo.luau    tipos de zumbi e as peças de cada um (rosto pixel art, roupas, ferimentos)
  PoseEscopeta.luau   pose de duas mãos (ângulos do tronco, ombros, pescoço e Grip)
src/server   → ServerScriptService.Server (único Script)
  Systems/Rede.luau         cria os remotes e limita a frequência dos pedidos
  Systems/Mapa.luau         chão, entulho, ruínas, barris, luz empoeirada
  Systems/Personagens.luau  R6 com cabeça em cubo, aplica o visual, salva no DataStore
  Systems/Motos.luau        cria a moto de cada jogador, banco, física, "Pilotar"
  Systems/Armas.luau        monta a escopeta, entrega no nascimento, tiro e recarga no servidor
  Systems/Alvos.luau        bonecos de treino
  Systems/Zumbis.luau       nascer, vagar, perseguir, atacar e desmontar os zumbis; hordas à noite
  Systems/Ciclo.luau        relógio dia/noite, luz da noite e contagem das hordas
  Util/Caixas.luau          transforma caixa em pixels em Part soldada
  Util/VisualR6.luau        rig R6 com cabeça em cubo + cola as caixas (usado por jogador e zumbi)
src/client   → StarterPlayerScripts.Client (único LocalScript)
  Controllers/Menu.luau       menu de customização
  Controllers/Pilotagem.luau  física da moto de quem está pilotando + velocímetro
  Controllers/Rodas.luau      gira rodas e guidão de todas as motos
  Controllers/Escopeta.luau   clique/R, mira, HUD de cartuchos, coice na câmera
  Controllers/EfeitosArma.luau efeitos e animação da escopeta de todos os jogadores
  Controllers/AnimZumbi.luau  animação em blocos de todos os zumbis (e chamas ao amanhecer)
  Controllers/HudCiclo.luau   relógio, contador da horda e avisos de noite/amanhecer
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
