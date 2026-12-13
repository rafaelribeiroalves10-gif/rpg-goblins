# ARCA-7 — Gerenciamento de nave (3D)

Jogo de gerenciamento 3D dentro de uma nave de resgate no espaço, com câmera de cima.
Feito com Three.js (copiado em `lib/`, funciona offline).

## Como rodar
```
cd nave
python3 -m http.server 8000
```
Abra http://localhost:8000 (precisa de servidor: módulos JS não abrem direto pelo arquivo).

## Arquivos
- `index.html` — interface (HUD, painéis, radar) e CSS.
- `js/dados.js` — salas, regras, nomes, tipos de sinais de socorro.
- `js/cena.js` — todo o 3D: nave, salas e móveis, espaço, planeta, câmera.
- `js/jogo.js` — simulação (comida, O₂, energia, moral, saúde), rotina da tripulação, resgates, eventos, salvamento.

Salvamento no `localStorage`, chave `arca7_salvamento_v1`. No console: `ARCA.E` (estado), `ARCA.avancar(horas)`.

## Câmera e indicadores
- Mouse: arrastar move, botão direito gira/inclina, roda dá zoom no ponto do cursor, clique duplo aproxima da sala.
- Toque: 1 dedo move, pinça dá zoom, girar 2 dedos gira, toque duplo aproxima. Cada dedo mostra um círculo e o toque deixa uma onda na tela e no chão.
- Barra de câmera na tela (segure para movimento contínuo): zoom, girar, inclinar, vista de cima, centralizar, visão geral, rótulos. No celular, 🎥 recolhe a barra.
- Teclado: WASD/setas, Q/E girar, +/- zoom, R/F inclinar, T vista de cima, C centralizar, H visão geral, L rótulos.
- Rótulos sobre cada sala mostram o que ela gera (comida, O₂, MW, peças, cura, sinais), a equipe e o gasto de energia; números flutuam quando algo é produzido.
- Toque num recurso da barra de cima para ver de onde ele vem e para onde vai.

## Frota: mineração e guerra
- **Doca de Mineração** (50 peças, Minerador): o radar acha alvos (asteroide metálico, cometa de gelo, campo de destroços, veio de cristal). Clique no alvo ou em "Enviar mineradora": a nave decola, mina com laser e volta com peças/O₂/rações. Há risco de acidente.
- **Hangar de Combate** (70 peças, Piloto de combate): a partir do dia 3 chegam hostis (drones, saqueadores, corsário). Intercepte pelo radar; se o hangar estiver pronto quando eles chegarem, ele defende sozinho. Sem defesa: roubam recursos, ferem gente e podem furar o casco.
- **Melhorias das naves** (painel da doca → "Melhorias da nave", 3 níveis cada, pagas em peças; aparecem no modelo 3D):
  - Mineradora: Broca de plasma (+carga), Motores de dobra (+velocidade), Casco reforçado (−risco), Scanner de longo alcance (mais alvos, duram mais).
  - Guerra: Canhões pesados (+poder), Blindagem (+poder, −dano na derrota), Pós-combustores (+velocidade, combate mais curto), Torre de defesa (+força ao defender a ARCA).
  - Demolir a doca devolve metade do que foi gasto (sala + melhorias).
- Nave derrotada ou acidentada fica em reparo algumas horas. A Lançadeira de resgate continua igual.

## Construir salas novas
Botão **🏗 Construir sala** (aba Setores, ou aba Construir no celular), ou clique num lote livre
(holograma tracejado). As alas norte e sul têm 8 lotes; cada obra leva 12 h de jogo e custa peças.
Tipos: Estufa, Reciclador de Ar, Gerador Auxiliar, Alojamento, Armazém, Clínica, Oficina (produz peças)
e Sala de Lazer (moral). Salas construídas podem ser melhoradas e demolidas (devolve metade das peças).

## Android
Veja `../nave-android/README.md` — o APK pronto fica em `nave-android/ARCA-7.apk`.
