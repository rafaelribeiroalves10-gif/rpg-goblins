# Masmorra do Rei Goblin — Pedravale

RPG 3D em um único arquivo (`index.html`), feito em WebGL puro.

## Jogar no navegador (sem instalar nada)
- **Versão em desenvolvimento** (atualiza a cada mudança enviada para a branch de trabalho):
  https://raw.githack.com/rafaelribeiroalves10-gif/rpg-goblins/claude/rpg-3d-game-analysis-gwyxsv/index.html
- **Versão principal** (branch `main`):
  https://raw.githack.com/rafaelribeiroalves10-gif/rpg-goblins/main/index.html

### Atalho na tela inicial (ícone do jogo)
- **Android (Chrome):** abra o link acima → menu ⋮ → **Adicionar à tela inicial** (ou **Instalar app**).
- **iPhone (Safari):** abra o link → botão Compartilhar → **Adicionar à Tela de Início**.
- **PC (Chrome/Edge):** abra o link → ícone de instalar na barra de endereço (ou menu → Salvar e compartilhar → Instalar página como app).

O ícone abre o jogo em tela cheia, sempre na versão mais nova (não fica guardado no aparelho).

A versão aparece em letras pequenas embaixo de "Criar Personagem". Se não mudou depois de uma atualização, espere 1–2 minutos e recarregue a página.

## Jogar com amigos (multijogador)
No jogo, toque no botão da **mãozinha** (menu da direita) → **Jogar com amigos**. Todos que entrarem na mesma **sala** (um código, por exemplo `GOBL`) se veem pela cidade, conversam e lutam juntos: goblin que um derrota cai para todos e quem estiver perto ganha metade da XP. Cada um continua com o próprio herói e o próprio progresso salvo. No computador, aperte **Enter** para falar. O botão **Convidar** gera um link que já entra na sala.

O multijogador precisa de um **servidor ligado** (a pasta `server/`). Duas formas:

### 1. Num computador, para quem está na mesma rede Wi-Fi
Precisa do [Node.js](https://nodejs.org) 18 ou mais novo. Na pasta do jogo:
```
node server/servidor.js
```
Ele mostra os endereços: você abre `http://localhost:8080` e os amigos abrem o endereço `http://192.168.x.x:8080` que aparecer. O servidor já entrega o jogo, então o multijogador funciona direto.

### 2. Online, para jogar de qualquer lugar (Render, plano gratuito)
1. Entre em https://render.com e crie a conta usando o GitHub.
2. Clique em **New +** → **Blueprint** e escolha o repositório `rpg-goblins` (o arquivo `render.yaml` já tem tudo configurado).
3. Clique em **Apply** e espere a publicação terminar (uns 2 minutos).
4. O Render mostra um endereço parecido com `https://masmorra-rei-goblin.onrender.com`. Esse endereço já abre o jogo com o multijogador ligado; mande para os amigos.

No plano gratuito o servidor "dorme" depois de 15 minutos sem ninguém; o primeiro a entrar espera cerca de 1 minuto (o jogo tenta de novo sozinho). Cada vez que o jogo é atualizado na branch de trabalho, o Render publica de novo sozinho.

## Jogar no computador
```
python3 -m http.server 8000
```
e abra http://localhost:8000
