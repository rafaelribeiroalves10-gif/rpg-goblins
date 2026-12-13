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

## Construir salas novas
Botão **🏗 Construir sala** (aba Setores, ou aba Construir no celular), ou clique num lote livre
(holograma tracejado). As alas norte e sul têm 8 lotes; cada obra leva 12 h de jogo e custa peças.
Tipos: Estufa, Reciclador de Ar, Gerador Auxiliar, Alojamento, Armazém, Clínica, Oficina (produz peças)
e Sala de Lazer (moral). Salas construídas podem ser melhoradas e demolidas (devolve metade das peças).

## Android
Veja `../nave-android/README.md` — o APK pronto fica em `nave-android/ARCA-7.apk`.
