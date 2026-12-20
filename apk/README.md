# Protótipo de teste (APK) — Fim do Mundo

**Não é o jogo do Roblox.** O código do Roblox (Luau) só roda dentro do Roblox, então um APK não consegue rodá-lo.
Este é um **protótipo jogável separado** (HTML + WebGL, empacotado em APK) para você **testar a jogabilidade no celular**
sem abrir o Studio. Ele **só lê** `roblox/src/shared` e `roblox/texturas`; **nada em `roblox/` é alterado**.

## O que usa do jogo de verdade (lido direto dos módulos do Roblox)
- A **cidade** (`CidadeModelo`) com as **texturas cartoon** (mesmas regras de material + cor do `TexturasMundo`).
- As **7 armas** (`PistolaModelo`, `Pistola1911Modelo`, `PistolaSucataModelo`, `RevolverModelo`, `FuzilModelo`, `IA2Modelo`,
  `EscopetaModelo`) com os modelos, as texturas e os números do `Config` (dano, cadência, carregador, recarga, alcance,
  espalhamento, chumbos da escopeta, coice).
- Os **4 tipos de zumbi** (`ZumbiModelo`: vida, velocidade, dano, tamanho e a chance de cada um aparecer).
- Os números do jogador: andar 16, correr 24, cansado 11, fôlego (gasto/recupera), **rolar** (11 studs, custa 22,
  invencível entre 0,06 e 0,4 s, não atira por 0,6 s), **deitar** (anda 3,5; zumbi só percebe a 55%), 18 zumbis no máximo.
- Partículas com os mesmos números (faíscas, poeira, sangue, fio de fumaça do cano) e o mesmo corpo em blocos do R6.

## O que é diferente / não tem
- Sons são **sintetizados** (não há os áudios do Roblox aqui).
- Zumbis **não têm pathfinding** (andam reto e contornam parede de forma simples): não entram em prédio como no Roblox.
- Não tem inventário, fome/sede, carros, moto, craft, fogueira, loot, multiplayer nem a interface nova. Munição é infinita
  e você começa com as 7 armas (botões no topo).
- Cidade: só o `CidadeModelo` (sem favela, estrada, viaduto, ruínas nem os prédios grandes dos `PredioModelo`).
- Os números são os do Roblox, mas a física é simples (chão plano, colisão por caixas): serve para **sentir** o jogo,
  não para medir balanceamento fino.

## Controles
| | Celular | Computador (para testar) |
|---|---|---|
| Andar | joystick (toque na metade esquerda) | WASD |
| Correr | empurre o joystick até a borda, ou botão CORRER | Shift |
| Olhar | arraste na metade direita | mouse (clique na tela) |
| Atirar | ATIRAR (segure nas automáticas) | clique |
| Recarregar | RECAR. | R |
| Rolar | ROLAR (para onde está andando) | C |
| Deitar | DEITAR | Z |
| Pular | PULAR | Espaço |
| Armas | botões no topo | 1 a 7 |
| Noite / lanterna | NOITE, LANT. | N, F |

## Instalar no celular
1. Copie `saida/FimDoMundo-teste.apk` para o celular (cabo, Drive, WhatsApp, e-mail...).
2. Abra o arquivo. O Android vai pedir para **permitir a instalação de apps desta fonte** — permita (é um APK de teste,
   assinado com chave de depuração, fora da Play Store). Se o Play Protect avisar, toque em "instalar mesmo assim".
3. Abra "Fim do Mundo (teste)". Funciona em Android 7 ou superior, em paisagem.

## Gerar de novo (depois de mudar armas, números ou texturas no Roblox)
```
apk/construir_apk.sh
```
Faz tudo: exporta os dados dos módulos do Roblox (`exportar/exportar.sh`), embute as texturas (`exportar/texturas.py`),
junta o jogo (`web/construir.sh`, three.js + esbuild) e empacota o APK (`android/`, Gradle). Precisa de Node, Python com
Pillow, o `luau` CLI (`$LUAU`), JDK 17+, Gradle e o Android SDK (`$ANDROID_HOME`). Para testar no navegador do
computador, abra `apk/web/dist/index.html`.

## Pastas
- `exportar/`: lê o Roblox e gera `web/assets/dados.json` e `web/src/texdata.js` (arquivos gerados).
- `web/`: o jogo (`src/main.js` lógica e controles, `mundo.js` cidade/colisão, `entidades.js` corpos, armas e animação,
  `efeitos.js` partículas e sons).
- `android/`: projeto Android mínimo (uma tela cheia com WebView).
- `saida/`: o APK pronto.

## Testes automáticos (no navegador, sem celular)
`cd apk/web && node testes/logica.js` (acertar/matar zumbi, rolar, deitar, correr, mordida, recarga da escopeta) e
`node testes/toque.js` (joystick, olhar, botões por toque). Precisam do Playwright (`require('playwright')`).
