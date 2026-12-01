# Masmorra do Rei Goblin — Pedravale

Jogo de RPG 3D em um único arquivo: `index.html` (~5.050 linhas, ~770 KB). Idioma do jogo e dos comentários: português (pt-BR). Sempre responda em português.

## Como rodar
- Servidor local: `python3 -m http.server 8000` e abrir http://localhost:8000
- Recarregar a página (F5) depois de cada mudança.
- Erros: ver o console do navegador (F12).

## Estrutura (verificada no arquivo atual)
- Sem bibliotecas externas: o 3D é WebGL puro, escrito à mão (`persp`, `prog`, shaders em template strings). NÃO é Three.js. Só as fontes do Google (Cinzel e Pixelify Sans) vêm da internet.
- `<style id="estilo">` no topo: todo o CSS, com variáveis em `:root` (paleta vinho/carmesim/ouro/pergaminho).
- `<div id="jogo">`: o HTML da interface (canvas `#c`, HUD `#ui`, menu, minimapa, painéis `#inv`, `#stp`, `#dlg`, `#forja`, `#mapa`).
- Um `<script>` grande no final, dividido em seções marcadas com `// ================= nome =================` (use `grep -n '// =====' index.html` para achar cada parte). Principais nomes:
  - Dados: `WP` (fábrica de armas), `CLS` + `CLSN` (16 classes: Guerreiro, Samurai, Arqueiro, Mago, Ladino, Clérigo, Necromante + 9 de D&D), `RACAS` (50 raças com sub-raças e habilidades raciais).
  - Mundo: `COL` (lista de caixas de colisão; `COLG` é a grade espacial, `resolver()` empurra para fora), `NAV` (grade de navegação + A*), `LUZES`, `vela()`, `estante()`, casas montadas por funções.
  - Visão/bloqueio através de paredes: `losXZ()` (usada no alvo do ataque, na IA dos goblins e nos aliados).
  - Personagens: `NPCS`/`NPCI` (aldeões, mestres de habilidade), `INIM` (goblins), `ALIX` (aliados/companheiros das classes).
  - Efeitos: `PROJ`, `FX`, `NUMS`, `PART` (declarados juntos), `PROJX` (projéteis das classes novas).
  - Mapa: Vila de Pedravale, Floresta Sombria, a baía com ilhas e piratas goblins, Costa dos Coqueiros, rio com pontes, Bairro do Rio, estaleiro, Forte da Barra, porto com barco/balsa. O "castelo" antigo virou o **covil goblin no Monte Cinzento** (caverna + salão do trono); internamente a zona ainda se chama `'castelo'`.
  - Sistemas: combate corpo a corpo e à distância, habilidades com custo/recarga/nível e árvore com mestres, coleta e mineração, forja, lojas (comprar/vender), missões e missão principal, diário com páginas da história, conversas com escolhas, chefe Rei Goblin, rank de combate.
- Salvamento (dois, no `localStorage`):
  - Fichas de herói: chave `pedravale_herois_v1` (`heroisLer`/`heroisGravar`, até 6). Só nome, classe, aparência e pontos de atributo.
  - Progresso da partida: chave `pedravale_partidas_v1` (`partidasLer`/`partidasGravar`/`partidaGravar`/`partidaAplicar`, até 8, cada uma com id `P.pid`). Salva sozinho a cada 20 s e ao sair/esconder a aba; o menu mostra "Continuar partida". Guarda os campos de `P` listados em `PCAMPOS`, as armas forjadas (`IT` com `forjado`), `FORJADOS`, baús abertos, móveis vasculhados e goblins mortos que não renascem (só os índices `< INIM0`). Ao criar um campo novo de progresso em `P`, acrescente-o em `PCAMPOS`.
- Auto-cópia: no início do script, `JOGO_HTML`, `ESTILO` e `SCRIPT_TXT` guardam uma cópia do próprio jogo para o botão de baixar (`FONTE()` remonta o HTML, repetindo o `<head>` à mão). Se mexer no `<head>`, no `#estilo`, no `#jogo` ou no script, mantenha `FONTE()` coerente.
- Downloads: usa `window.claude.use('downloads')` só se existir (ambiente de artefatos do Claude). Fora dele cai no modo `local` automaticamente. Não remover esse fallback.
- Multiplayer: este arquivo NÃO tem multiplayer (não há WebSocket nem servidor). Se for pedido, precisa de um servidor Node com WebSocket, em uma pasta `server/` separada.
- Passagens secretas: NÃO existem no arquivo atual (nenhum código para isso).

## Regras de trabalho
1. Antes de editar, leia a parte do código que será alterada (use busca por nome de função, o arquivo é grande).
2. Faça mudanças pequenas e localizadas; não reescreva o arquivo inteiro.
3. Não quebre o que já funciona: combate, colisão e bloqueio através de paredes (`resolver`, `losXZ`), navegação (`NAV`), salvamento de heróis.
4. Reaproveite funções e estilos existentes (por exemplo, as que montam salas, velas, estantes, goblins).
5. Depois de cada mudança, diga o que alterou e como testar no navegador.
6. Faça commit no git antes de mudanças grandes.
7. Mantenha o código em português, no mesmo estilo (compacto, uma função por linha quando já for assim).
