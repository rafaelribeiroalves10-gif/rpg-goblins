# Identidade visual — "Poeira Pintada"

Texturas em **pixel art com cara de pintado à mão** para **equipamentos, carros e prédios**.
**Personagens e zumbis não mudam** (continuam R6 com o rosto em pixel art feito de blocos).

## Referências (pesquisa de 20/12/2026)
| Referência | O que pegar |
|---|---|
| [Project Zomboid](https://store.steampowered.com/app/108600/) | Paleta dessaturada de subúrbio abandonado, sujeira em manchas grandes, ferrugem que sobe de baixo nos carros; escuro só nas frestas |
| [Unturned](https://store.steampowered.com/app/304930/) | Zumbi + blocos com texturas simples: pouco pixel por bloco basta; carro largado se lê por cor desbotada e vidro escuro |
| [Teardown](https://store.steampowered.com/app/1167630/) | Cada voxel com ±1 tom de variação; ferrugem e tinta separadas por cor, não por contorno |
| [Paleta Dead City (Lospec)](https://lospec.com/palette-list/dead-city-post-apocalyptic) | Base da paleta abaixo (cinzas, entulho, ferrugem `#c04020`, sangue seco `#882808`, verde tóxico `#5a7830`) |
| [Painted Pixels Pack](https://modrinth.com/resourcepack/painted-pixels-pack) | O "pixel pintado": pinceladas de 2–3 px com borda irregular, realce claro só no topo |
| [Dokucraft](https://dokucraft.co.uk/) | Pedra, tijolo e madeira gastos com frestas escuras — modelo de concreto e tijolo |
| [OpenGameArt — fundos pós-apocalípticos](https://opengameart.org/content/post-apocalyptic-pixel-art-backgrounds) | Estudo de rachaduras, poças, entulho (só referência; checar licença antes de usar qualquer coisa) |

## Regras do estilo
1. **Densidade:** 4 px por stud em prédios e asfalto (ladrilho de 32 px = 8 studs); 8 px por stud em carros e
   equipamentos. Nunca misturar na mesma peça.
2. **4 a 5 tons por material**, na mesma rampa (sombra, base, base+1, realce) + 1 tom de desgaste de outra família.
3. **Sem contorno preto.** O escuro vai só em frestas, juntas e cantos de baixo; luz de cima/esquerda, realce de 1 px no
   topo das formas.
4. **Desgaste a pincel:** manchas de 2–4 px com borda irregular (nunca ruído de 1 px espalhado); ferrugem escorre para
   baixo de parafusos e cantos e sobe da borda de baixo da lataria; rachadura = 1 px em zigue-zague com realce em cima.
5. **Ladrilho repete, então nada marcante nele:** parafuso, vergalhão, trinca e pichação são **adesivos à parte** (não
   repetem). Animação só em pouca coisa (neon de pichação, fumaça, lona) com 2–4 quadros ou deslizando a textura.

## Paleta (24 cores)
| Família | Cores |
|---|---|
| Concreto / reboco | `#d8d0c0` `#c9b49a` `#b8a07a` `#907060` |
| Tijolo | `#b4583a` `#8a3e2a` `#5e2a1e` |
| Asfalto | `#3c3936` `#2a2622` `#5a5550` · faixa `#d09040` |
| Metal / lataria | `#9090a8` `#607898` `#3a4250` |
| Ferrugem | `#c04020` `#6e4a32` `#882808` |
| Madeira | `#a07a50` `#6a5040` `#4a3828` |
| Vidro sujo | `#7a8a88` `#4a5654` |
| Acentos / pichação | `#5a7830` `#4f5a3a` `#e0c040` `#0c0a08` |

Tinta de carro desbotada: vinho `#8a2a24`→`#a8564a`, azul `#2f5a8a`→`#5a7898`, branco `#c9c2b5`.

## Texturas (lote completo — 31 imagens)
Geradas por `ferramentas/texturas.py` (procedural, sem copiar arte de ninguém) em `texturas/`, no tamanho original
(é assim que se sobe para o Roblox ficar nítido com `Pixelated`). Prévia de todas: `texturas/previa.png`; aplicada
numa porta de carro e num muro: `texturas/montagem.png`. Rodar de novo: `python3 ferramentas/texturas.py`.

| Grupo | Texturas (ladrilho; px por stud) |
|---|---|
| Prédios | `concreto_rachado`, `reboco` (descascado com tijolo), `tijolo`, `telha_barro`, `telha_amianto`, `compensado`, `chapa_zinco` |
| Ruas | `asfalto`, `asfalto_faixa`, `calcada` |
| Carros | `lataria_vinho/azul/branca/verde/preta/amarela`, `vidro_sujo`, `pneu`, `ferrugem_pura`, `ferrugem_borda` (faixa) |
| Equipamentos | `tecido_tatico` (colete, cinto), `lona_mochila`, `capacete_fosco`, `fita_isolante`, `madeira_cabo` |
| Adesivos (não repetem) | `trinca` (vidro quebrado pelos zumbis), `parafuso`, `pichacao_zumbis`, `pichacao_socorro`, `pichacao_fuga` (tags inventadas) |
| Animada | `lona_animada` — 4 quadros lado a lado (128x32), toldos e barracas balançando |

A lista para o jogo é `src/shared/Texturas.luau` (gerada pelo script): arquivo, tamanho, quantos studs cada ladrilho
cobre, quadros e onde vai. Cada uma tem um campo `id` vazio.

> **Desde a 0.31.0 não precisa subir:** o jogo monta as imagens na hora (EditableImage) com os pixels de
> `Shared/TexturasPixels.luau` — só ligar **Game Settings → Security → Allow Mesh / Image APIs**. Subir continua
> valendo (o id preenchido tem prioridade).

### Como subir (uma vez)
1. No Roblox Studio, com o jogo aberto: **View → Asset Manager → Bulk Import** (botão de importar) e escolher todos os
   `.png` de `roblox/texturas/` (menos `previa.png` e `montagem.png`).
2. Esperar a moderação (normalmente minutos a algumas horas).
3. Clicar com o direito em cada imagem → **Copy Asset ID** e colar no `id` dela em `src/shared/Texturas.luau`
   (só o número, ex.: `id = "1234567890"`). Rodar o script de novo não apaga os ids já preenchidos.
4. Pronto: `Controllers/TexturasMundo.luau` aplica sozinho (ver README, seção Texturas). Não precisa mexer em mais nada.

## Como entra no Roblox (pesquisado na documentação)
- **Imagem só funciona depois de subida no Roblox** (Asset Manager → importação em lote, ou Open Cloud). Toda imagem
  passa por moderação antes de aparecer no jogo publicado. Pichação: só tags inventadas, nada de marca/nome real.
- **Pixel nítido:** `Texture`/`Decal` com `ResampleMode = Pixelated`, subindo a imagem no tamanho original (32 px)
  ([docs: Textures and decals](https://create.roblox.com/docs/parts/textures-decals)). `MaterialVariant` **não** tem
  modo pixelado (fica levemente borrado mesmo subindo ampliado) — serve para o que fica longe.
- **Só nas peças certas:** `Texture` por face nas peças de carro/prédio/equipamento, ou `MaterialVariant` (sem
  override) ligado por nome em `BasePart.MaterialVariant` — nunca override global (pegaria os personagens).
- **Celular:** textura Pixelated fica sem compressão na memória e distorce depois de ~16 repetições
  ([DevForum](https://devforum.roblox.com/t/texture-with-resamplemodepixelated-distorts-heavily-over-long-distances-on-mobile/5016002))
  → peças grandes (asfalto da BR, tabuleiro do elevado) em pedaços de até 64 studs, ou MaterialVariant nelas.
- **Animação:** deslizar `OffsetStudsU/V` da Texture (barato) ou flipbook numa folha só; só no cliente, só perto.
