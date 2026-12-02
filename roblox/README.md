# Masmorra do Rei Goblin — versão Roblox

Projeto Roblox feito em arquivos de texto (Luau) e levado para o Roblox Studio pelo **Rojo**.
O jogo do navegador (`../index.html`) continua sendo a referência de design.

## O que já tem (base)
- **Herói**: vida que cresce com o nível, **vigor** (gasta ao atacar e rolar, volta sozinho), nível, XP e ouro.
- **Combate decidido no servidor** (à prova de hack): o cliente só pede; o servidor confere recarga, vigor, distância e direção.
  - Atacar: clique, tecla **F** ou botão **Atacar** na tela do celular (arco à frente, 10% de crítico).
  - Rolar: **Q** ou **Shift** ou botão **Rolar** (invencível por 0,35 s).
- **Goblins** montados por código (cabeça grande, orelhas, olhos amarelos, clava): Goblin, Lanceiro, Bruto e Hobgoblin.
  Níveis por região, **elites ★** (+2 níveis, mais vida e dano), placa com nome, nível e vida, IA de vagar/perseguir/atacar,
  +10% de dano por nível acima do herói, XP para todos que ajudaram, ouro para quem mais bateu, renascem em 45 s.
- **Salvamento** (DataStore) com novas tentativas, salvamento automático a cada 60 s e ao sair/fechar o servidor.
- **HUD** (vida, vigor, XP, nível, ouro, avisos) e números de dano.
- **Mundo provisório**: praça de Pedravale com 8 casas de enxaimel, muralha, fogueira, floresta ao norte e acampamento hobgoblin a leste.
  A cidade completa (Guilda, missões, NPCs) vem nas próximas etapas.

## Como abrir no Roblox Studio (uma vez só)
1. Instale o **Rojo**: no Roblox Studio, aba **Plugins → Gerenciar plugins / Toolbox**, procure **"Rojo"** (autor *Rojo*) e instale.
   No computador, instale o programa: baixe em https://github.com/rojo-rbx/rojo/releases (arquivo `rojo-...-windows.zip` ou `macos`), descompacte.
2. Baixe este projeto: https://github.com/rafaelribeiroalves10-gif/rpg-goblins/archive/refs/heads/claude/rpg-3d-game-analysis-gwyxsv.zip e descompacte.
3. Abra um terminal na pasta `roblox` do projeto e rode: `rojo serve` (ou arraste a pasta até o `rojo.exe` e use o terminal que abrir).
4. No Roblox Studio, crie um lugar novo (**Baseplate**), clique no plugin **Rojo → Connect**. Tudo aparece em
   ServerScriptService, StarterPlayerScripts e ReplicatedStorage.
5. Para salvar o progresso no teste: **Home → Game Settings → Security → Enable Studio Access to API Services** (o lugar precisa estar publicado).
6. Aperte **Play**.

## Estrutura
```
roblox/
├── default.project.json        (mapa do Rojo: pasta → lugar no Studio)
└── src/
    ├── shared/   → ReplicatedStorage.Shared   Config (números do jogo), Types, Net (remotes), Util/Niveis (fórmulas)
    ├── server/   → ServerScriptService.Server  init.server (único Script) + Systems: PlayerData, Stats, Mundo, Goblins, Combate
    └── client/   → StarterPlayerScripts.Client init.client (único LocalScript) + Controllers: HUD, Efeitos, Controles
```
Regras: um Script e um LocalScript só; todo o resto é ModuleScript com `init()` (liga as coisas) e `start()` (laços).
Remotes só são criados no servidor, a partir da lista em `shared/Net.luau`. Números para balancear ficam em `shared/Config.luau`.
