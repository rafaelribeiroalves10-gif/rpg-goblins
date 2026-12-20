# Protótipo de teste (APK) — Fim do Mundo

**Não é o jogo do Roblox.** O código do Roblox (Luau) só roda dentro do Roblox, então um APK não consegue rodá-lo.
Este é um **protótipo jogável separado** (HTML + WebGL, empacotado em APK) para você **testar a jogabilidade no celular**
sem abrir o Studio. Ele **só lê** `roblox/src/shared` e `roblox/texturas`; **nada em `roblox/` é alterado**.

## O que usa do jogo de verdade (lido direto dos módulos do Roblox)
- A **cidade** (`CidadeModelo`) com as **texturas cartoon** e os **pedaços de reboco quebrado** mostrando o tijolo
  (mesmas regras do `TexturasMundo`), céu em degradê e sombras no gráfico ALTO.
- **9 armas**: as 7 de fogo (`PistolaModelo`, `Pistola1911Modelo`, `PistolaSucataModelo`, `RevolverModelo`, `FuzilModelo`,
  `IA2Modelo`, `EscopetaModelo`) + **faca** e **machado** (`FacaModelo`, `MachadoModelo`, com combo de golpes), com os
  números do `Config`.
- **Aparência real** dos 4 tipos de zumbi e do jogador (`Aparencia`, `Acessorios`, `RoupaModelo`: cores e peças de cada
  um), no lugar dos bonecos genéricos.
- **Desmembramento** (os mesmos números do `Desmembramento` do Roblox): cada membro tem vida própria; sem perna o zumbi
  **rasteja** (40% da velocidade), sem braço morde mais fraco (70%), cabeça arrancada mata. Machado/faca cortam mais (×1,6),
  tiro na cabeça ×1,5. Os pedaços voam, quicam e somem em 20 s; o toco sangra.
- **Fome e sede** (`Config`): caem com o tempo e tiram vida quando zeram. **Itens** (`Itens`): lata, barra, maçã,
  bolacha, água, bandagem e kit, com os tempos de uso do jogo (comer, beber, curar). Uma mordida **cancela** a ação.
- **Loot** espalhado pela cidade (26 pontos): chegue perto para pegar; volta depois de 90 s.
- Câmera nova: **mirar** (aproxima, FOV menor, sensibilidade menor), **trocar de ombro**, suavização, coice da arma
  na câmera (números do `Config`), afundada ao cair.
- Interface nova com a paleta do `TemaUI`: painel de metal com vida/fome/sede/fôlego, cartas de papel para as armas,
  botões redondos que afundam ao tocar, fontes de HQ, aviso ao pegar item, barra de ação.
- Os números do jogador: andar 16, correr 24, cansado 11, fôlego, **rolar**, **deitar**, 18 zumbis no máximo.

## O que é diferente / não tem
- Sons são **sintetizados** (não há os áudios do Roblox aqui).
- Zumbis **não têm pathfinding** (andam reto e contornam parede de forma simples): não entram em prédio como no Roblox.
- O **jogador** só perde membros quando morre no Roblox; aqui ele não é desmembrado.
- Não tem carros, moto, craft, fogueira, roupas/coletes, mochila com peso, multiplayer. Munição é infinita.
- Cidade: só o `CidadeModelo` (sem favela, estrada, viaduto, ruínas nem os prédios grandes dos `PredioModelo`).
- A física é simples (chão plano, colisão por caixas): serve para **sentir** o jogo, não para balanceamento fino.

## Controles
| | Celular | Computador (para testar) |
|---|---|---|
| Andar | joystick (toque na metade esquerda) | WASD |
| Correr | empurre o joystick até a borda, ou CORRER | Shift |
| Olhar | arraste na metade direita | mouse (clique na tela) |
| Atirar / golpear | ATIRAR (segure nas automáticas) | clique |
| Mirar | MIRAR | botão direito |
| Trocar de ombro | OMBRO | V |
| Recarregar | RECAR. | R |
| Rolar | ROLAR | C |
| Deitar | DEITAR | Z |
| Pular | PULAR | Espaço |
| Comer / beber / curar | botões redondos embaixo à esquerda | E / Q / H |
| Armas | cartas no topo (arraste para ver todas) | 1 a 9 |
| Noite / lanterna / gráfico | NOITE, LANTERNA, GRÁF. | N, F |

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
  `efeitos.js` partículas, sons e pedaços, `hud.js` interface).
- `android/`: projeto Android mínimo (uma tela cheia com WebView).
- `saida/`: o APK pronto.

## Testes automáticos (no navegador, sem celular)
`cd apk/web && node testes/logica.js` (acertar/matar zumbi, rolar, deitar, correr, mordida, recarga da escopeta) e
`node testes/toque.js` (joystick, olhar, botões por toque) e `node testes/v2.js` (desmembramento, machado, comer,
mira, sombras). Precisam do Playwright (`require('playwright')`).
