# Masmorra do Rei Goblin — Pedravale

Jogo de RPG 3D em um único arquivo: `index.html` (~5.000 linhas, ~770 KB). Idioma do jogo e dos comentários: português (pt-BR). Sempre responda em português.

## Como rodar
- Servidor local: `python3 -m http.server 8000` e abrir http://localhost:8000
- Recarregar a página (F5) depois de cada mudança.
- Erros: ver o console do navegador (F12).

## Estrutura (verificada no arquivo atual)
- Sem bibliotecas externas: o 3D é WebGL puro, escrito à mão (funções como `persp`, `prog`, shaders em template strings). NÃO é Three.js. Só a fonte do Google (Cinzel e Pixelify Sans) vem da internet.
- `<style id="estilo">` no topo: todo o CSS, com variáveis em `:root` (paleta vinho/carmesim/ouro/pergaminho).
- `<div id="jogo">`: o HTML da interface (HUD, menu, minimapa, botões).
- Um `<script>` grande no final, com a lógica: armas/itens (`WP`), raças (`RACAS`), mapa e castelo (luzes, velas, colisões `COL`, navegação `NAV`), NPCs (`NPCI`), projéteis/efeitos (`PROJ`, `FX`), aliados, magias, menu de heróis, balsas/porto, missões.
- Salvamento: heróis ficam no `localStorage`, chave `pedravale_herois_v1` (`heroisLer`/`heroisGravar`).
- Auto-cópia: no início do script, `JOGO_HTML`, `ESTILO` e `SCRIPT_TXT` guardam uma cópia do próprio jogo para o botão de baixar (`FONTE()` remonta o HTML). Se mexer na estrutura do `<head>`, do `#estilo`, do `#jogo` ou do script, mantenha `FONTE()` coerente.
- Downloads: usa `window.claude.use('downloads')` só se existir (ambiente de artefatos do Claude). Fora dele cai no modo `local` automaticamente. Não remover esse fallback.
- Multiplayer: este arquivo NÃO tem multiplayer por sala (não há WebSocket nem servidor). Se for pedido, precisa de um servidor Node com WebSocket, em uma pasta `server/` separada.

## Regras de trabalho
1. Antes de editar, leia a parte do código que será alterada (use busca por nome de função, o arquivo é grande).
2. Faça mudanças pequenas e localizadas; não reescreva o arquivo inteiro.
3. Não quebre o que já funciona: combate, passagens secretas, bloqueio através de paredes, salvamento de heróis.
4. Reaproveite funções e estilos existentes (por exemplo, as que montam salas, velas, mesas, goblins).
5. Depois de cada mudança, diga o que alterou e como testar no navegador.
6. Faça commit no git antes de mudanças grandes.
7. Mantenha o código em português, no mesmo estilo (compacto, uma função por linha quando já for assim).

## Segundo jogo: Lâmina do Norte (`norte/index.html`)
- RPG 3D de mundo aberto em terceira pessoa, sem narrador, Murim gelado, todo em estilo chinês (telhados curvos `telhado()`, pilares de laca, lanternas, portal `portal()`, hanfu). Arquivo único, WebGL puro, separado da Masmorra (não mexer no `index.html` da raiz por causa dele).
- Abrir em http://localhost:8000/norte/
- Salvamento: `localStorage`, chave `norte_salvo_v1` (`salvar`/`carregar`).
- Mundo: `altura(x,z)` (terreno), `rioX(z)` (curso do riacho), `PLANOS` (áreas aplainadas), colisões `COL` (círculos) e `CAIXAS` (paredes; `soCam` só bloqueia a câmera), interações `INTER`.
- Geometria estática montada uma vez em `montarMundo()` com `tri`/`quad`/`caixa`/`cone`/`pedra`; personagens com `boneco()` + `parte()`.
- Combate: `GOLPES` (soco/empurrão), `atacar`, `acertarGolpe`, `ferirJogador`; inimigos em `INIM` com tipos em `TIPOS` (lobo, bandido) e máquina de estados em `atualizarInimigos`. Perfil em `J.perfil` (nome, `familia`, `apar`) aplicado por `aplicarPerfil`: a família (`FAMILIAS`: Namgung, Peng, Moyong, Tang, Jegal, Baek) define os atributos; a aparência (`APAR_OPC`, `coresDoPerfil`) vira `J.visual`. Seita e estilo de luta NÃO são escolhidos na criação (vêm durante o jogo). Tela de criação com vitrine 3D: `criando`, `atualizarCamCriacao`, `montarCriacao`.
- Sobrevivência: itens em `ITENS`, inventário `INV` (salvo), coleta por `interagir`/`concluirColeta` (pontos em `INTER` com `tipo`/`cargas`), `FOGOS` (fogueiras), `atualizarSobrevivencia` (calor/fome). As 2 luzes do shader vão para os fogos mais perto do jogador.
- Personagens: `boneco()` é esqueleto (quadril, coxa/joelho, tronco, ombro/cotovelo/mão, cabeça) dirigido por um objeto de pose (`poseAndar`, `mistura`, `poseJogador`, `poseBandido`). Lobo com patas articuladas em `desenharLobo`.
- Celular: joystick flutuante (corre ao empurrar no máximo), câmera arrastando à direita, botão de ação contextual `tE`. Editor com abas (`criaAba`), poses na vitrine (`criaPose`, `animarPrevia`). Opções novas em `APAR_OPC` vão sempre no FIM das listas (saves usam índices).
- Vilarejo de Hanseol (`VX`,`VZ`, `vilarejo()`, `casa()`, `ABRIGOS`): mercador (`abrirLoja`, `LOJA_C`/`LOJA_V`), estalagem, Mestre Seo (`MAESTRIA` 3 níveis), bonecos de treino (tipo `treino`), aldeões (`NPCS` com `anda`, `atualizarVila`).
- Combate com estilos: combo de 3 com golpe final por estilo (`chute`, `corteDuplo`, `golpeMontanha` via `golpeDe(tipo, fim)`), golpes com vários acertos (`hits`), defesa perfeita (`J.bloqIni`), contra-golpe do Vento após esquiva, Montanha não é aparada, contador de combo `#combo`.
- Missões das seitas (`MISSOES` norte/lobo, `J.missao`, `missaoSeita`, `progressoMissao` chamado em `matar`): 3 por seita, a última é chefe rival (`CHEFES`, `criarChefe`; bandido com `chefe`, encadeia golpes, barra `#chefe`). Completar tudo dá `J.rank = 'interno'`.
- Clima (`CLIMA`, `atualizarClima`, `corCeu`): dia de 8 min (hora salva), sol móvel em `CLIMA.sol`, `uDia` escurece à noite, nevascas aleatórias (`nev`: névoa, neve com vento `uVen`, mais frio). Noite: mais frio e lobos enxergam mais longe. HUD `#hora` com os 12 shichen.
- Desenvolvimento em fatias: 1 cenário/câmera (feita), 2 personalização/combate básico (feita), 3 coleta/inventário/calor (feita), 4 forja/estilo verdadeiro (feita: `FORJA`/`baterForja`, `J.arma`, `ESTILOS` vento/montanha via estela e pergaminho, `golpeDe`, técnica Q), 5 Corpo de Qi/família (feita: `QI_NIV` reinos, `ganharQi`/`matar`, `meditar` tecla R, `romperReino`, `TRACOS` por família no reino 2 via `traco()`, `MEMORIAS`), 6 cavernas/seitas/reputação (feita: interior da cova em z>300 com `alturaCrua` plana e `uDia` escuro, `cavernaInterior`, lobos de gelo e alfa `unico`, `NPCS`/`figurasSeitas`, `SEITAS` norte/lobo, `J.rep`, `falarSeita`, `entrarCova`/`sairCova`).
- Equipamentos (`EQUIP`, slots capa/ombro/braco/bota, `J.equip`/`J.equipT` salvos, `equipar`, vendidos em `LOJA_C`, vestidos no inventário; efeitos em `aplicarPerfil`, `J.bloqM`). Aparência nova no fim de `APAR_OPC`: capa, cachecol, ombreira, bandagem, penteado selvagem. Tipos de arma (`ARMAS`: espada/sabre/lança/adagas) escolhidos na forja (`FORJA.tipo`, `tiposForja`), `J.arma.tipo`. Estilos novos em `ESTILOS` (cada um com `esp` e `fim`): lua (meiaLua, luaCheia) e sombra (sombraT: avança e fica intocável). Seita `lua` (Pavilhão da Lua Fria em `LX`,`LZ`, `pavilhaoLua`, NPC `seitaLua`, `J.rep.lua`, chefe `sombra`, ensina Lua ao entrar e Sombra ao virar interno).
- Viagem e segundo mapa: Desfiladeiro das Mil Lâminas em x>450 (`DX`, `dCentro`, `alturaRegiao` dentro de `alturaCrua`, `terrenoRegiao`, `desfiladeiro()`; limites em `colidir`; minimapa próprio). Postos de viagem `POSTOS`/`posto()` (vila, vale, desf; `viajar`, 8 moedas). Fortaleza Partida com o Armeiro Gu (NPC `armeiro`). Inimigos de elite (`elite`) e o Guardião (`guardiao`, `J.guardiaoMorto`, solta `acoNegro`). A janela da loja serve para os 3 modos (`lojaModo`: loja/viagem/armeiro, `desenharPainel`).
- Armas: modelos em `desenharArma` (espada, sabre, lança, adagas, alabarda `guandao`, espada `pesada`); materiais `MAT` ferro/aço/negro em `J.arma.mat` (dano, cor, fio brilhante), refundidos no armeiro (`REFINO`), que também troca a forma da arma.
- App Android (`norte/android/`): casca WebView (`MainActivity` em tela cheia, voltar = pausar, sair do app = salvar). O Gradle copia `norte/index.html` para `assets/` antes de empacotar. Gerar: criar `local.properties` com `sdk.dir=...` e rodar `gradle assembleRelease` (APK em `app/build/outputs/apk/release/`, assinado com a chave de debug).
- Casa do jogador (`CASA` em VX+9,VZ+9.5, 60 moedas; placa `casaPlaca`): `J.casa` salvo ({tem, bau, moveis, arma2}); INTER com `soCasa` (cama dorme até 7h e cura, `bauCasa` guarda itens/moedas, `estante` troca a arma guardada). Móveis em `MOVEIS`, comprados no painel `lojaModo` 'moveis'; desenhados em `desenharCasa()`. Casas com pilares de canto/varanda, forro e empenas do `telhado()` fechadas.
- Forja em 3 etapas (`FORJA.fase`: aquecer → bater → temperar → fim): segurar para o fole (`sopra`, `forjaSoltar`), zona de temperatura, 5 golpes, têmpera de um toque. Qualidade = martelo 60% + fogo `qa` 20% + têmpera `qt` 20%; mantém o `mat` da arma.
- Efeitos de golpe: `efeitoGolpe(A)` (arco luminoso por estilo em `COR_EST`, rajadas do vento, onda de choque da montanha, segunda lua, fumaça da sombra), `FANTASMAS` (rastros da sombra), passo à frente em cada corte, arco de corte largo esquerda/direita em `poseJogador`.
- `cone()` aceita `ix, iz` opcionais (padrão 0). Sem isso os pilares viravam NaN e sumiam.
- Hanseol ampliada: `cidade(R)` (rua principal para o oeste, 10 casas novas, casa de chá, feira com `barraca()` em volta do poço, `varal()` de lanternas, torre do tambor, portão oeste em VX-54) sobre os `PLANOS` dos bairros novos; `figurasCidade()` com guardas, feirantes, crianças e moradores andando por `zona`; NPC tipo `aldeao` com `fala` (frases em `FALAS`). Portões com escoras diagonais.
- Habilidades das seitas: `HABS` (4 por seita, teclas 1-4, barra `#habs` clicável também no celular). `nivelSeita()` = 1 ao entrar + 1 por missão (4 no interno). `usarHab` → anima com `J.atk` cujo `G.hab` (`efeitoHab`) roda no momento do golpe; `danoHab`, `ONDAS` (projéteis de qi, lobos fantasmas), `PEND` (efeitos atrasados), buffs em `J.buf` (def, furia, sede, luar, espelho) e recargas em `J.habCd`, atualizados em `atualizarHabs`.
- Mais inimigos (logo antes do alfa da cova): matilhas extras, lobos negros (`var: 'negro'`) perto do Pavilhão da Lua, saqueadores (`CORES_SAQ`) e cultistas do sangue (`culto`, adagas) no Desfiladeiro. Chefes do mundo em `BOSSES` (ronin, rei, viuva, wu; flag `e.boss`): barra de chefe, encadeiam golpes, `furiaBoss` com metade da vida (mais forte + 2 `capanga`), recompensa `rec` no saque, mortos salvos em `J.bossM`. Mural de recompensas `mural()` na praça (INTER `mural`).
- Armas novas em `ARMAS` (machado, bastao, miaodao; campo `tonto` soma no golpe) com modelos em `desenharArma`; material `MAT.jade` (refino no armeiro com aço negro + núcleo). Slots novos `peito` (peitoC/L/D, `o.peito` no boneco) e `cabeca` (chapeu douli / elmo, `o.elmo`); efeito `def` vira `J.defM` aplicado em `ferirJogador`. Itens novos no fim de `LOJA_C`.
- Seitas novas: `monge` (Monastério da Neve Eterna em `MX`,`MZ`, NPC `seitaM`, entra com Qi + 3 carnes, +25 vida/fôlego) e `flor` (Seita das Cem Flores em `FLX`,`FLZ`, NPC `seitaV`, entra com Qi + 20 moedas, golpes envenenam); salões com `templo()`. `MISSOES`/`HABS` próprios, chefes rivais `sacerdote` e `abade` em `CHEFES`; `J.rep.monge`/`flor`; buff `J.buf.sino` (intocável).
- Tarefas dos moradores: `QUESTS` (npc pelo nome, tipos entregar/matar/boss), `J.quests` salvo, `falarQuest` (aceitar → progresso → recompensa), `progressoQuest` em `matar`; aparecem no `#objetivo` quando não há missão de seita.
