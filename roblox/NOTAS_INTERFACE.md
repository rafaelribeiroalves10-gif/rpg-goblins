# Notas da interface — tema atual: "caderno de madeira" em pixels

- `FolhaUI.luau`: UMA folha 256x256 (256 KB) desenhada por código num EditableImage, criada uma vez. Tem molduras de 9 fatias,
  botões (normal, apertado, desligado), espaços, abas, ícones, letras (lisas e com contorno) e o letreiro. 1 pixel do desenho = 2 da tela.
- `TemaUI.luau`: as telas só falam com ele. `titulo`/`tituloPapel` = letra em pixels (sobre o jogo / sobre o pergaminho);
  `texto`/`escrito` = Fredoka One nos textos compridos. Letra que falta na folha ou texto que não cabe cai na Fredoka One.
- Plano B: sem EditableImage tudo vira cor lisa com borda, na mesma paleta, com um único aviso no console (`[FolhaUI]`).
- As peças de letra são reaproveitadas: mudar número não cria nem destrói instância. Mudar o conjunto de letras: `LETRAS` em FolhaUI.
- Escala em meios (1, 1,5, 2). Tela com menos de 500 de altura (`TemaUI.celular()`) usa a arrumação de celular, no tamanho 1.
- Os HUDs contam do topo da tela (IgnoreGuiInset): plaquinha do relógio e da onda, barras embaixo, chefe embaixo delas.
- Ficaram de fora: visor da teleguiada (Travamento), Luneta, mira (CameraOmbro) e Chuva, que são efeitos; avisos "E" do Roblox.
- Conferir no Studio: tamanho dos cantos das molduras em 1920x1080 (UIScale 1,5), `MaxVisibleGraphemes = 0` escondendo a letra
  normal, posição dos botões de toque, e a permissão de EditableImage da experiência.

---
O que segue é o histórico do tema anterior (quadrinho), trocado pelo de cima.

# Notas da interface (agente de UI) — redesenho "quadrinho pós-apocalíptico"

Redesenho visual, sem tirar nada: todas as informações, botões, atalhos (I, H, M, P, Shift, botões de toque) e as telas
marcadas com o atributo `Tela` (inventário, menu, painel de teste) continuam iguais. Sem imagens externas.

## O que mudou
| Arquivo | Mudança |
|---|---|
| `src/client/Controllers/TemaUI.luau` (novo) | Tema compartilhado. Paleta de 12 cores de `texturas/quadrinho/CORES.md` (traço sempre no **nanquim** `#1c1714`, nunca preto puro) + cores de status puxadas para ela. Fontes: **Luckiest Guy** (títulos, números, avisos: letra de HQ) e **Fredoka One** (texto corrido, legível no celular). Peças: `painel` (metal gasto com volume, contorno grosso, filete claro e rebites), `etiqueta` (papel velho meio torto), `fita` (fita adesiva amarela), `botao` (cor chapada, contorno, afunda ao apertar), `ligar` (aba/opção ligada), `selo` (ícone redondo), `barra` (barra de status: desce suave com Tween, rastro claro que cai atrasado mostrando o que perdeu, contorno que pisca em vermelho e selo que bate quando crítico), `texto`/`titulo` (UIStroke no texto, como balão de HQ), `sumir`/`estourar`/`pular` (animações leves), `corItem` (cor do tipo do item), `escalar` (UIScale pelo tamanho da tela). Não tem `init/start`: o carregador dá `require` e ignora. |
| `HudSobrevivencia.luau` | Barras de vida/fome/sede/fôlego/infecção/temperatura/molhado no tema: selo redondo com o ícone em blocos (os mesmos desenhos), barra que desce suave com rastro, crítico pisca o contorno + selo bate (fome/sede < 25, vida < 25% ou sangrando muito, cansado, infecção grave, insolação/hipotermia). Marca de até onde a vida volta continua. Efeitos de tela (bordas, clarão, cor, borrão, tontura) iguais. Linha encolhe no celular. |
| `HudColete.luau` | Colete/capacete em cartão com selo, gomos arredondados num trilho; caixa pisca vermelho e dá um pulo ao levar dano; aviso (QUEBROU/VESTIDO/OUTRO EM N S) estoura em letra de HQ. A lista desce para baixo das barras quando a tela é estreita a ponto de bater nelas (ex.: 1280x720). |
| `HudCiclo.luau` | Relógio numa plaquinha de metal com selo de **sol/lua** em blocos (troca sozinho); "ANOITECE EM", tempo e vento embaixo. Aviso grande (NOITE N / AMANHECEU) entra estourando, meio torto, com contorno grosso. |
| `Inventario.luau` | Painel de metal com fitas, abas e botões do tema (USAR verde, LARGAR ferrugem, X vermelho), espaços com cantos redondos, **faixinha colorida pelo tipo do item** (munição latão, acessório aço, roupa madeira, comida oliva, usável vermelho, material concreto), **cadeado** em blocos nos espaços trancados (antes era "+"), seleção em amarelo-alerta com pulo, quantidade em letra de HQ, avisos (pegar/cheio) pulando. Craft/Armas/Roupas com as mesmas linhas, recoloridas. Botão da mochila redondo com etiqueta "I". No celular o painel fica do maior tamanho que cabe. |
| `Menu.luau` | Painel do tema, títulos em etiqueta de papel, botões e ciclos do tema, amostras de cor redondas (a escolhida com contorno amarelo), botão ☰ desenhado com três traços (não depende do símbolo da fonte). No celular encolhe a largura e compensa a altura. |
| `PainelTeste.luau` | Painel do tema, seções com etiqueta de papel, botões do tema (texto se ajusta), caixa de erros com contorno. Versão no canto com a fonte nova. Mesmas seções/comandos. |

Nada foi mexido em AnimCorpo, EfeitosArma, ControleArmas (a caixa de munição continua no visual antigo), CameraOmbro,
PosesArma, sons/partículas, servidor, `Config.luau`, `VERSAO`, README ou TESTE_BETA.

## Como testar no Studio
1. Gerar o lugar com o Rojo (o `.rbxlx` desta pasta **não** foi regenerado por este agente) e dar Play.
2. Topo: plaquinha do relógio com sol (de dia) e lua (à noite, painel de teste → NOITE). Avisos de noite/amanhecer estouram.
3. Painel de teste (P): TOMAR 20 DE DANO → barra de vida desce suave e o rastro claro cai depois; TOMAR 60 → contorno da
   vida pisca vermelho e o coração bate; FOME E SEDE EM 10 → fome e sede piscando; CANSAR (segurar Shift) → fôlego.
   INFECÇÃO GRAVE → barra verde aparece e pisca. MEIO-DIA / MADRUGADA → temperatura pisca em insolação/hipotermia.
4. COLETE/CAPACETE → cartões aparecem com o aviso "VESTIDO"; tomar dano → caixa pisca e pula.
5. I → inventário: clicar item (pulo + contorno amarelo), USAR/LARGAR, abas CRAFT/ARMAS/ROUPAS, espaços trancados com
   cadeado (sem mochila). H continua usando cura. Com o inventário aberto o cursor solta (atributo `Tela`).
6. M / botão ☰ → menu do personagem com as etiquetas e amostras redondas.
7. Celular: *Test → Device* (iPhone/Android paisagem): tudo encolhe; inventário, menu e painel de teste ficam legíveis.

## Prévias
`fotos/interface/previa_pc.png`, `previa_pc_inventario.png`, `previa_celular.png`, `previa_celular_inventario.png`,
feitas de `fotos/interface/previa.html` (HTML que imita o layout, print com Playwright). São só referência: a caixa de
munição (ControleArmas) aparece como está hoje.

## Riscos / o que conferir no Studio (ninguém rodou o Roblox aqui)
- Conferido: `luau-lsp analyze` (strict) sem erro e `luau-compile` em todos os scripts. O TemaUI volta como `any` nos
  controllers (como o resto do projeto faz com módulos), então chamadas a ele não são checadas pelo tipo.
- `UIScale`: assumido que escala em volta do `AnchorPoint` (é o que o Roblox faz pela posição âncora). Um só UIScale
  por objeto: por isso botões que precisam encolher ficam dentro de um Frame "suporte" e o `pular` reaproveita o
  UIScale da escala de tela quando existe.
- `UIStroke` no texto não some com `TextTransparency`: os avisos usam `TemaUI.sumir` (anima os dois).
- Fontes Luckiest Guy/Fredoka One são do Roblox (`Enum.Font`); acentos do pt-BR devem sair (Latin-1). Emojis do menu
  (🎲 🏍) dependem do fallback do Roblox, como antes.
- Agora são 78 ModuleScripts (o README fala em 77): atualizar a contagem quando for mexer no README.

## Referências (pesquisa de 20/12/2026)
- Wasteland HUD Kit (metal gasto, barras e ícones de sobrevivência): https://antahonist.itch.io/wasteland-hud-kit/devlog
- Post-apocalyptic Game HUD Design (DeviantArt): https://www.deviantart.com/red888guns/art/Post-apocalyptic-Game-HUD-Design-828908745
- Survival Strategy Game UI Kit, mobile casual (Behance): https://www.behance.net/gallery/224444437/Survival-Strategy-Game-UIUX-Kit-Casual-Mobile-Game
- Don't Starve Together — UX do inventário no celular (ArtStation): https://www.artstation.com/artwork/6vven5
- Don't Starve HUD (contorno grosso, selos redondos): https://www.deviantart.com/ladyglitch/art/Don%27t-Starve-HUD-515469573
- Project Zomboid — interfaces da comunidade (inventário/loot limpos): https://steamcommunity.com/sharedfiles/filedetails/?l=english&id=3659783279
- Roblox UI/UX (Scale x Offset, UIAspectRatioConstraint, UIScale): https://theaigamedev.com/news-updates/roblox-ui-ux/
- DevForum — escala que mantém a posição (âncoras): https://devforum.roblox.com/t/how-to-make-ui-scale-but-stay-in-original-pos/2887371
- Base de cor e traço: `texturas/quadrinho/identidade.png` e `texturas/cartoon/folha.png` deste repositório.

## Para o servidor (anotação, nada mudado)
- Nenhum dado novo é necessário. Ideia futura: um atributo de raridade nos itens deixaria a faixinha do espaço mostrar
  raro/épico (hoje mostra o tipo).

## Tela de entrada e genética (0.77.0)

- Entrada: fundo de Frames na tela inteira (DisplayOrder 50) e conteúdo na área segura (51); boneco num ViewportFrame com a
  aparência atual. Fecha quando o servidor tira o atributo `NaEntrada` do jogador.
- Genética: três cartões com faixa da cor da raridade, travar em cada um, chances ao lado. `TemaUI.escalarDentro` ajusta as duas.
