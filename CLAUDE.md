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

## Outro jogo: `nave/` (ARCA-7)
Jogo separado de gerenciamento 3D numa nave espacial, em `nave/` (Three.js em `nave/lib/`, código em `nave/js/`). Veja `nave/README.md`. Não mexe no `index.html` do RPG.
