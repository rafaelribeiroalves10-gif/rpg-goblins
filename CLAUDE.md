# Masmorra do Rei Goblin — Pedravale

Jogo de RPG 3D em um único arquivo: `index.html` (~5.600 linhas, ~870 KB). Idioma do jogo e dos comentários: português (pt-BR). Sempre responda em português.

## Como rodar
- Link para o usuário testar (repositório público, sempre a última versão enviada da branch de trabalho): https://raw.githack.com/rafaelribeiroalves10-gif/rpg-goblins/claude/rpg-3d-game-analysis-gwyxsv/index.html (também no README). Só atualiza depois do `git push`.
- A cada atualização do jogo, mude a constante `VERSAO` (aparece no menu, embaixo de "Criar Personagem"), faça commit e push, e diga ao usuário a versão nova.
- Atalho/ícone: `manifest.json` + `icone-192.png`, `icone-512.png`, `icone-512-mascara.png` (Android) e `icone-180.png` (iPhone), ligados no `<head>` (e repetidos em `FONTE()`). Sem service worker de propósito: o ícone sempre abre a versão mais nova.
- Servidor local: `python3 -m http.server 8000` e abrir http://localhost:8000
- Recarregar a página (F5) depois de cada mudança.
- Erros: ver o console do navegador (F12).

## Estrutura (verificada no arquivo atual)
- Sem bibliotecas externas: o 3D é WebGL puro, escrito à mão (`persp`, `prog`, shaders em template strings). NÃO é Three.js. Só as fontes do Google (Cinzel e Pixelify Sans) vêm da internet.
- `<style id="estilo">` no topo: todo o CSS, com variáveis em `:root` (paleta vinho/carmesim/ouro/pergaminho).
- `<div id="jogo">`: o HTML da interface (canvas `#c`, HUD `#ui`, menu, minimapa, painéis `#inv`, `#stp`, `#dlg`, `#forja`, `#mapa`).
- Um `<script>` grande no final, dividido em seções marcadas com `// ================= nome =================` (use `grep -n '// =====' index.html` para achar cada parte). Principais nomes:
  - Dados: `WP` (fábrica de armas), `CLS` + `CLSN` (16 classes: Guerreiro, Samurai, Arqueiro, Mago, Ladino, Clérigo, Necromante + 9 de D&D), `RACAS` (50 raças com sub-raças e habilidades raciais).
  - Mundo: `COL` (lista de caixas de colisão; `COLG` é a grade espacial, `resolver()` empurra para fora), `NAV` (grade de navegação + A*), `LUZES`, `vela()`, `estante()`, `lustre()`, `vitral()`, `estatua()`.
  - Casas: `casa()` monta a casa padrão (20×18, porta no +x local, paredes com `parede: 1` que seguram a câmera). `predioG()` monta prédios maiores com tamanho livre (`hx`, `hz`, `alt`, telhado com cumeeira em x ou z); `casaEm()` usa `C.hx`/`C.hz`/`C.r` quando existem. Não confundir com `predio()` (prédios sem interior do Bairro do Rio).
  - Prédios grandes: `igreja()` (Igreja de Pedravale, `CC`, com torre do sino, vitrais, órgão, velas votivas) e `ferraria()` (Ferraria do Gunnar, `CF2`). O minijogo da forja usa coordenadas locais de `CF2` (bigorna em (-3, 2.6), boca da fornalha em x -6.45): não mova esses pontos.
  - Bairros novos (11 casas: olaria, escola, quartel, botica, estábulo, tecelã, carpintaria, Helena, cartógrafo, Jonas, Zé) com `enfeitar()` na frente. Esse bloco salva e restaura `SEED`, e `igreja()`/`ferraria()` gastam 8 sorteios cada, para o `srnd()` do resto do mapa (floresta, grama) continuar igual.
  - Skins das armas: `SKIN[k]` desenha cada tipo de arma de mão (espada, montante, machado, maça, katana, adaga, cajado, foice) em 3 desenhos; `arcoSkin` e `escudoDesenho` fazem o mesmo para arco e escudo. `visArma(it)` decide desenho (`it.estilo`, ou sorteado pelo nome), cor do cabo (`it.cabo`, chaves de `CABOS`), adorno (`it.adorno`, `ADORNOS`), runas (épica ou +3) e brilho de lenda (lendária ou +5). Lâmina é metal (mat 6); quem brilha é o fio (`fio()`, cor do elemento), as runas e o engaste da gema. As armas de classe em `ARMAX` continuam com o desenho próprio.
  - Forja: abas Forjar / Aprimorar / Desmontar. Forjar: escolhe desenho, cabo e adorno (prévia 3D girando sobre a bigorna, `itemPrevia` em `IT.__previa`); com gema há a 4ª etapa "encantar" (repetir 3 runas, `FG.enc` → `it.ep` de 30% a 90%; `epDe(it)` lê a chance do elemento). No fim dá para batizar a arma. Aprimorar: `aprimorar(id)` até +5 (+8% de dano; arma que não era forjada vira uma cópia forjada). Desmontar: `matsDesmontar`. O 3º desenho pede Forjaria 3; adorno de ouro, nível 2; ônix, nível 4.
  - Controles no celular: arrastar na metade esquerda cria o analógico (`joy`, `joyComeca`/`joyMove`/`joySolta`, elemento `#stick`); o herói anda na direção do analógico em relação à câmera (`moverJogador`). Arrastar à direita gira a câmera; tocar em pessoa/inimigo/baú continua funcionando, mas tocar no chão só move o herói com mouse (`tocar(sx, sy, toque)`).
  - Casa padrão também tem cantos de pedra alternada (`E.quinas`, desligar com 0) e sacada de madeira com grade em X no andar de cima (`E.sacada`, cor `E.madSac`), inspirados nas peças `Corner_Exterior_Brick` e `Balcony_Cross` do kit Medieval Village (só a ficha .gltf foi enviada; as malhas .bin e texturas não estão no projeto). Porto: deck de tábuas, barracas, cargas, boias, botes e faixas de água rasa/espuma (mat 12, animado) no bloco `reforma do porto`.
  - Árvores e arbustos: `arvore(x, z, k, s, cor)`: k 0 = folhosa procedural (`arvoreFolhosa` → `arvoreProcedural`, tradução do gerador "Árvore 3D Procedural" em Three.js que o usuário mandou: tronco em segmentos com `cilEntre`, raízes, galhos em 5 níveis, copa de tufos em 5 tons; sorteio próprio semeado por `hxz`, escala F = 1,9 × tamanho); k 1 = pinheiro em camadas e `arbusto()` (Bush_Common, ~35% com flores, e trevos em volta), inspirados no Stylized Nature MegaKit (só a ficha .gltf foi enviada). A variação usa `hxz(x, z, n)` e NÃO `srnd()`, e `arbusto` mantém exatamente 9 chamadas de `srnd()`, para nada mudar de lugar no mapa. As maçãs da `macieira` ficam na superfície da copa procedural (centro ~6,1F).
  - Interações de objetos: em `OBJS`, um objeto com `usar(o)` e `rotulo(o)` já funciona no botão Usar/E e no toque (ex.: sino, velas votivas, rebolo de afiar).
  - Visão/bloqueio através de paredes: `losXZ()` (usada no alvo do ataque, na IA dos goblins e nos aliados).
  - Níveis dos inimigos: `nivelar(e)` roda dentro de `gob()` e dá `e.nv` pela região (`faixaNivel`: floresta 2–6 pela distância da vila, acampamentos 7–9, ilha 6–8, covil 8–10, trono 11–13, Rei 15), `e.fd` (multiplicador de dano, usado em `atacarJogador`) e escala `e.mx`. Elites (★, ~12%): `e.elite`, `e.titulo`, +2 níveis, vida ×1,8, dano ×1,3, espólio garantido. Sorteio fixo por índice (`hashI`), igual para todos no multijogador. Recompensa: `xpDe(e)` (nível + diferença para o herói) e `ouroNv(e)`. Cor do nível: `corNivel`. O Rei mostra nível 15 mas mantém os números originais.
  - Personagens: `NPCS`/`NPCI` (aldeões, mestres de habilidade; falas em `VL[papel]`, nome do papel em `PAPEL`, ícone em `ICP`), `INIM` (goblins), `ALIX` (aliados/companheiros das classes).
  - Animais: `GALINHAS` e `ANIMAIS` (`bicho()`, tipos em `BICHO`: cão, gato, porco, leitão, ovelha, vaca, cavalo, pato, pombo). `atualizarBichos()` e `bichoDesenho()`; `usarBicho()` alimenta (comida da mochila), faz carinho ou tosquia.
  - Missões: `QS` (+ `QD` liga papel do NPC à missão). Campos opcionais: `oferta` (o NPC oferece no diálogo), `pronto()`/`prog()`/`entrega()` (missões de juntar material), `para` + `resp` (levar carta a outro NPC), `obg` (fala ao entregar). `ACHADOS` são itens que só aparecem com a missão aberta (o que foi pego fica em `P.qs[id].got`).
  - Efeitos: `PROJ`, `FX`, `NUMS`, `PART` (declarados juntos), `PROJX` (projéteis das classes novas).
  - Mapa: Vila de Pedravale, Floresta Sombria, a baía com ilhas e piratas goblins, Costa dos Coqueiros, rio com pontes, Bairro do Rio, estaleiro, Forte da Barra, porto com barco/balsa. O "castelo" antigo virou o **covil goblin no Monte Cinzento** (caverna + salão do trono); internamente a zona ainda se chama `'castelo'`.
  - Sistemas: combate corpo a corpo e à distância, habilidades com custo/recarga/nível e árvore com mestres, coleta e mineração, forja, lojas (comprar/vender), missões e missão principal, diário com páginas da história, conversas com escolhas, chefe Rei Goblin, rank de combate.
- Salvamento (dois, no `localStorage`):
  - Fichas de herói: chave `pedravale_herois_v1` (`heroisLer`/`heroisGravar`, até 6). Só nome, classe, aparência e pontos de atributo.
  - Progresso da partida: chave `pedravale_partidas_v1` (`partidasLer`/`partidasGravar`/`partidaGravar`/`partidaAplicar`, até 8, cada uma com id `P.pid`). Salva sozinho a cada 20 s e ao sair/esconder a aba; o menu mostra "Continuar partida". Guarda os campos de `P` listados em `PCAMPOS`, as armas forjadas (`IT` com `forjado`), `FORJADOS`, baús abertos e móveis vasculhados (pela posição, `chaveXZ`) e goblins mortos que não renascem (só os índices `< INIM0`). Ao criar um campo novo de progresso em `P`, acrescente-o em `PCAMPOS`.
- Auto-cópia: no início do script, `JOGO_HTML`, `ESTILO` e `SCRIPT_TXT` guardam uma cópia do próprio jogo para o botão de baixar (`FONTE()` remonta o HTML, repetindo o `<head>` à mão). Se mexer no `<head>`, no `#estilo`, no `#jogo` ou no script, mantenha `FONTE()` coerente.
- Downloads: usa `window.claude.use('downloads')` só se existir (ambiente de artefatos do Claude). Fora dele cai no modo `local` automaticamente. Não remover esse fallback.
- Multijogador (salas):
  - Servidor: `server/servidor.js` (Node 18+, sem dependências, WebSocket escrito à mão). Entrega só os arquivos do jogo (lista `PUBLICOS`), põe `<meta name="mp-servidor">` no index.html que entrega, e repassa mensagens entre quem está na mesma sala (máx. 8). Rodar: `node server/servidor.js` (porta 8080 ou `PORT`). Publicação: `render.yaml` (Render, plano gratuito) e `package.json` (`npm start`).
  - Cliente (seção `// ================= multijogador` no index.html): objeto `MP`, `mpConectar`, `mpMsg`, `mpTick` (chamado no `quadro()`, mesmo em pausa), painel `#mp` (botão `#bMp`), fala rápida `#mpFala` (Enter). `SERVIDOR_PADRAO` = endereço do servidor online (vazio até o usuário publicar). Convite: `?sala=XXXX&srv=...` entra sozinho quando a partida começa. Configuração salva em `pedravale_mp_v1`.
  - Cada jogador simula o próprio mundo. O que vai para a sala: posição, aparência e equipamento (armas forjadas vão como definição), animações (`P.anim`), conversa, aceno, dano (`mpGolpe` em `danoInimigo`) e morte de goblins (`mpMorte` em `matar`), só para índices `< INIM0`. Morte vinda de amigo usa `morteRemota` (metade da XP para quem está perto); o Rei Goblin usa `matar(e, 'grupo')`.
  - Não sincroniza ainda: posição/IA dos goblins (cada um vê os seus andando), baús, missões, animais.
  - Testar: servidor local + duas abas/contextos do navegador na mesma sala.
- Passagens secretas: NÃO existem no arquivo atual (nenhum código para isso).

## Regras de trabalho
1. Antes de editar, leia a parte do código que será alterada (use busca por nome de função, o arquivo é grande).
2. Faça mudanças pequenas e localizadas; não reescreva o arquivo inteiro.
3. Não quebre o que já funciona: combate, colisão e bloqueio através de paredes (`resolver`, `losXZ`), navegação (`NAV`), salvamento de heróis.
4. Reaproveite funções e estilos existentes (por exemplo, as que montam salas, velas, estantes, goblins).
5. Depois de cada mudança, diga o que alterou e como testar no navegador.
6. Faça commit no git antes de mudanças grandes.
7. Mantenha o código em português, no mesmo estilo (compacto, uma função por linha quando já for assim).
