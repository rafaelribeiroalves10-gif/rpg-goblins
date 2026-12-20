# Som, partículas e animações de ações — notas do agente

Tudo só no cliente (visual/áudio), sem mudar regra de jogo. Nenhuma mudança no servidor: o craft já marcava
`CraftReceita`/`CraftFim` no personagem (Systems/Craft.luau), o que bastou para a animação.

## Arquivos
- **NOVO `src/shared/Sons.luau`** — catálogo central: nome → ids, volume, alcance (RollOffMaxDistance), `perto`
  (RollOffMinDistance), tom, variação de tom, `cauda` (som tocado junto: eco do tiro/explosão) e `max` (simultâneos
  do mesmo nome). Nome com `ids = {}` é ignorado sem erro.
- **NOVO `src/client/Controllers/Audio.luau`** — toca o catálogo: sorteia id sem repetir, varia o tom, som 3D preso na
  peça/attachment ou parado num ponto (Attachment no Terrain), `nil` = 2D; limite total `Config.SOM_MAX` e por nome;
  som além do alcance nem é criado; SoundGroup "Jogo" (`Config.SOM_VOLUME`); pré-carrega tiros e caudas.
  `Audio.tiro(tool, origem, silenciado)`: tiro de cada arma; longe do alcance do estampido só chega a cauda (eco).
  `Audio.loop/ajustar` para motor, chuva, fogo; `Audio.tocarId` para os `Config.SOM_*` antigos (continuam valendo
  como substitutos se o dono do jogo puser um id).
- **NOVO `src/client/Controllers/SonsMundo.luau`** — liga os sons ao jogo: tiro (EfeitoTiro, silenciador = tiro
  abafado), golpe no ar de faca/machado e pino da granada (EfeitoGolpe), explosão (EfeitoExplosao), metralhadora da
  viatura (EfeitoMetralhadora), recarga começo/fim e cartucho a cartucho na escopeta (atributos `Recarregando`/
  `Municao` da arma), clique da lanterna (peito e arma, atributo `LanternaLigada`), passos por material do chão
  (terra/areia/grama, metal, água e chão encharcado com `Umidade` > 0,45) com poeirinha, queda forte (baque + anel de
  poeira), moto/viatura (partida + motor em loop com tom pela velocidade), zumbis (gemido a cada 5–12 s, menos os que
  dormem; mordida no `Ataque`; grito no `Acordou`).
- **NOVO `src/client/Controllers/Particulas.luau`** — cubinhos com física simples (gravidade, quique no chão), peças
  reaproveitadas (pool), máx. `Config.PARTICULAS_MAX` vivas e só a menos de `Config.PARTICULAS_RAIO` da câmera.
  Atalhos: faiscas, poeira, migalhas, gotas, sangue, serragem, fiapos, brasa. Liga sozinho: faíscas + ricochete
  quando a bala bate em metal (raio curto até o ponto para ler material e normal), poeira + som em terra/concreto,
  sangue discreto (3–5 cubinhos que caem e quicam) em tiro/golpe que pega carne.
- **`Chuva.luau`** — chuva em loop do catálogo (mais baixa embaixo de teto) e trovão perto/longe pela distância.
- **`Fogueiras.luau`** — fogo crepitando em loop perto da fogueira (volume pelo fogo) e brasas que estalam, pulam e
  caem apagando no chão.
- **`EfeitosArma.luau`** (só som) — `require` do Audio; a função local `som()` virou atalho para o Audio; tiradas as
  chamadas de som do tiro e da explosão (agora no SonsMundo, pelos mesmos remotes); a bomba da escopeta chama
  `som("bomba_escopeta", Config.SOM_BOMBA, corpo)` no tempo da animação. Nenhuma animação de arma mexida.
- **`AnimCorpo.luau`** (só blocos de ações + bloco novo) — requires de Receitas/Audio/Particulas; ajudantes
  `umaVez` (cada momento de som uma vez por ação), `maoNoMundo`, `bocaNoMundo`; `migalhas` usa o Particulas;
  **bebendo**: corpo inclina para trás a cada gole, caneca com as duas mãos, tampa da garrafa, som de gole, gotinha
  escorrendo da boca e o "ah" (fumacinha) no fim; **comendo**: som de mordida (maçã própria), migalhas que quicam no
  chão, som/pedacinhos ao desembrulhar a barra, gole do caldo da lata; **se tratando**: frasco e engolir (remédio,
  antibiótico), pano rasgando, bandagem e fiapos, zíper nos dois trancos do kit e respiração de alívio no fim;
  **vasculhando**: barulho de coisas e poeirinha a cada 1,6 s; **craftando (novo)**: função `craftar()` antes de
  `AnimCorpo.aplicar` e chamada logo depois do bloco de vasculhar. Na bancada: curvado sobre o tampo, martelo na mão
  direita (peça só no cliente), esquerda segurando a peça, golpe sobe devagar e desce rápido (0,5 s), pausa para
  ajeitar a cada 4 golpes (catraca/serrote); cada batida faz faísca (receita com sucata) ou serragem, e fiapos de pano.
  Sem bancada (bandagem, kit de fogueira): mãos puxando/amarrando na frente do peito com pano rasgando e fiapos.
  Armado só soa (não mexe no corpo). Limpeza no fim do quadro: `tirarMartelo` e `marcas[char] = nil`.
- **`Config.luau`** — bloco "-- som e partículas (agente)" no fim: SONS_LIGADOS, SOM_VOLUME, SOM_MAX, SOM_PASSOS,
  SOM_ZUMBI_INTERVALO, PARTICULAS_MAX, PARTICULAS_RAIO.

## Dormir
Não existe "dormir" para jogadores no jogo (só zumbis "Dormindo" nos ninhos). Proposta, se quiserem: item/saco de
dormir ou cama dos prédios com ProximityPrompt; o servidor marca `Dormindo` (hora) no personagem, recupera fôlego e
passa a noite mais rápido só se todos dormirem; o AnimCorpo deita de costas (reaproveitando `troncoDeitado` virado),
respiração lenta com "Zzz" em cubinhos; acorda com dano ou barulho (Util/Barulho). Não foi feito.

## Sons (100 ids, todos conferidos)
Depois da mudança de privacidade de áudio de 2022 só tocam áudios públicos. Usei só as bibliotecas licenciadas pela
Roblox e liberadas para qualquer jogo: **ProSoundEffects** (usuário 7462895450) e **Audioscape** (grupo 34159607).
Cada id foi conferido na API do Creator Store (`apis.roblox.com/toolbox-service/v1/items/details`): existe, é áudio
(typeId 3), é gratuito/publicado, criador certo e não está "[ Content Deleted ]". **Ninguém ouviu os sons**: os
nomes vêm da loja; vale ouvir no Studio e trocar o número em `Shared/Sons.luau` se algum não combinar.

| Nome no catálogo | Id | Nome na loja | Conta | Link |
|---|---|---|---|---|
| `tiro_pistola` | 77455268208044 | AS_gun_shot-01 | Audioscape | https://create.roblox.com/store/asset/77455268208044 |
| `tiro_pistola` | 128598607431847 | AS_gun_shot-02 | Audioscape | https://create.roblox.com/store/asset/128598607431847 |
| `tiro_pistola` | 86036041526253 | AS_gun_shot-03 | Audioscape | https://create.roblox.com/store/asset/86036041526253 |
| `tiro_pistola` | 124764074117990 | AS_gun_shot-04 | Audioscape | https://create.roblox.com/store/asset/124764074117990 |
| `tiro_pistola40` | 77455268208044 | AS_gun_shot-01 | Audioscape | https://create.roblox.com/store/asset/77455268208044 |
| `tiro_pistola40` | 128598607431847 | AS_gun_shot-02 | Audioscape | https://create.roblox.com/store/asset/128598607431847 |
| `tiro_pistola40` | 86036041526253 | AS_gun_shot-03 | Audioscape | https://create.roblox.com/store/asset/86036041526253 |
| `tiro_pistola40` | 124764074117990 | AS_gun_shot-04 | Audioscape | https://create.roblox.com/store/asset/124764074117990 |
| `tiro_revolver` | 9118163044 | Revolver Standard Bullets 5 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118163044 |
| `tiro_fuzil` | 128650101411844 | AS_rifle_shot-01 | Audioscape | https://create.roblox.com/store/asset/128650101411844 |
| `tiro_fuzil` | 127619198178554 | AS_rifle_shot-02 | Audioscape | https://create.roblox.com/store/asset/127619198178554 |
| `tiro_fuzil` | 86903016850225 | AS_rifle_shot-03 | Audioscape | https://create.roblox.com/store/asset/86903016850225 |
| `tiro_fuzil` | 72333449737130 | AS_rifle_shot-04 | Audioscape | https://create.roblox.com/store/asset/72333449737130 |
| `tiro_ia2` | 128650101411844 | AS_rifle_shot-01 | Audioscape | https://create.roblox.com/store/asset/128650101411844 |
| `tiro_ia2` | 127619198178554 | AS_rifle_shot-02 | Audioscape | https://create.roblox.com/store/asset/127619198178554 |
| `tiro_ia2` | 86903016850225 | AS_rifle_shot-03 | Audioscape | https://create.roblox.com/store/asset/86903016850225 |
| `tiro_ia2` | 72333449737130 | AS_rifle_shot-04 | Audioscape | https://create.roblox.com/store/asset/72333449737130 |
| `tiro_escopeta` | 99008924129683 | AS_shotgun_shot-01 | Audioscape | https://create.roblox.com/store/asset/99008924129683 |
| `tiro_escopeta` | 82409501948316 | AS_shotgun_shot-02 | Audioscape | https://create.roblox.com/store/asset/82409501948316 |
| `tiro_escopeta` | 106454770387605 | AS_shotgun_shot-03 | Audioscape | https://create.roblox.com/store/asset/106454770387605 |
| `tiro_escopeta` | 84039532799719 | AS_shotgun_shot-04 | Audioscape | https://create.roblox.com/store/asset/84039532799719 |
| `tiro_sucata` | 77455268208044 | AS_gun_shot-01 | Audioscape | https://create.roblox.com/store/asset/77455268208044 |
| `tiro_sucata` | 128598607431847 | AS_gun_shot-02 | Audioscape | https://create.roblox.com/store/asset/128598607431847 |
| `tiro_sucata` | 86036041526253 | AS_gun_shot-03 | Audioscape | https://create.roblox.com/store/asset/86036041526253 |
| `tiro_sucata` | 124764074117990 | AS_gun_shot-04 | Audioscape | https://create.roblox.com/store/asset/124764074117990 |
| `tiro_silenciado` | 138728682241099 | AS_silenced_pistol_shot-01 | Audioscape | https://create.roblox.com/store/asset/138728682241099 |
| `tiro_silenciado` | 83499239189264 | AS_silenced_pistol_shot-02 | Audioscape | https://create.roblox.com/store/asset/83499239189264 |
| `tiro_silenciado` | 128372311890958 | AS_silenced_pistol_shot-03 | Audioscape | https://create.roblox.com/store/asset/128372311890958 |
| `tiro_silenciado` | 78217892181882 | AS_silenced_pistol_shot-04 | Audioscape | https://create.roblox.com/store/asset/78217892181882 |
| `tiro_metralhadora` | 128650101411844 | AS_rifle_shot-01 | Audioscape | https://create.roblox.com/store/asset/128650101411844 |
| `tiro_metralhadora` | 127619198178554 | AS_rifle_shot-02 | Audioscape | https://create.roblox.com/store/asset/127619198178554 |
| `tiro_metralhadora` | 86903016850225 | AS_rifle_shot-03 | Audioscape | https://create.roblox.com/store/asset/86903016850225 |
| `tiro_metralhadora` | 72333449737130 | AS_rifle_shot-04 | Audioscape | https://create.roblox.com/store/asset/72333449737130 |
| `cauda_pistola` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_pistola` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_pistola` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_pistola` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `cauda_sucata` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_sucata` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_sucata` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_sucata` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `cauda_pistola40` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_pistola40` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_pistola40` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_pistola40` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `cauda_revolver` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_revolver` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_revolver` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_revolver` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `cauda_fuzil` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_fuzil` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_fuzil` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_fuzil` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `cauda_ia2` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_ia2` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_ia2` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_ia2` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `cauda_escopeta` | 75302784250672 | AS_shotgun_tail-01 | Audioscape | https://create.roblox.com/store/asset/75302784250672 |
| `cauda_escopeta` | 116468550696572 | AS_shotgun_tail-02 | Audioscape | https://create.roblox.com/store/asset/116468550696572 |
| `cauda_escopeta` | 125311341637563 | AS_shotgun_tail-03 | Audioscape | https://create.roblox.com/store/asset/125311341637563 |
| `cauda_escopeta` | 99323994116525 | AS_shotgun_tail-04 | Audioscape | https://create.roblox.com/store/asset/99323994116525 |
| `cauda_metralhadora` | 90852446208160 | AS_gun_tail-01 | Audioscape | https://create.roblox.com/store/asset/90852446208160 |
| `cauda_metralhadora` | 70527882874881 | AS_gun_tail-02 | Audioscape | https://create.roblox.com/store/asset/70527882874881 |
| `cauda_metralhadora` | 79289354458541 | AS_gun_tail-03 | Audioscape | https://create.roblox.com/store/asset/79289354458541 |
| `cauda_metralhadora` | 111187749925677 | AS_gun_tail-04 | Audioscape | https://create.roblox.com/store/asset/111187749925677 |
| `bomba_escopeta` | 128663118150595 | AS_shotgun_foley-01 | Audioscape | https://create.roblox.com/store/asset/128663118150595 |
| `bomba_escopeta` | 111442452811059 | AS_shotgun_foley-02 | Audioscape | https://create.roblox.com/store/asset/111442452811059 |
| `cartucho_escopeta` | 114280224323666 | AS_shotgun_foley-03 | Audioscape | https://create.roblox.com/store/asset/114280224323666 |
| `cartucho_escopeta` | 103060570812555 | AS_shotgun_foley-04 | Audioscape | https://create.roblox.com/store/asset/103060570812555 |
| `recarga_pistola` | 101803348893194 | AS_gun_foley-01 | Audioscape | https://create.roblox.com/store/asset/101803348893194 |
| `recarga_pistola` | 92321876028160 | AS_gun_foley-02 | Audioscape | https://create.roblox.com/store/asset/92321876028160 |
| `recarga_pistola_fim` | 135901981148051 | AS_gun_foley-03 | Audioscape | https://create.roblox.com/store/asset/135901981148051 |
| `recarga_pistola_fim` | 73599108833500 | AS_gun_foley-04 | Audioscape | https://create.roblox.com/store/asset/73599108833500 |
| `recarga_fuzil` | 87783544935865 | AS_rifle_foley-01 | Audioscape | https://create.roblox.com/store/asset/87783544935865 |
| `recarga_fuzil` | 87804900931100 | AS_rifle_foley-02 | Audioscape | https://create.roblox.com/store/asset/87804900931100 |
| `recarga_fuzil_fim` | 91536287317404 | AS_rifle_foley-03 | Audioscape | https://create.roblox.com/store/asset/91536287317404 |
| `recarga_fuzil_fim` | 107500628544079 | AS_rifle_foley-04 | Audioscape | https://create.roblox.com/store/asset/107500628544079 |
| `carregador` | 9113104176 | Ammo Magazine 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113104176 |
| `carregador` | 9113104208 | Ammo Magazine 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113104208 |
| `lanterna` | 9114480271 | Flashlight On Off Clicks 13 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114480271 |
| `lanterna` | 9114480269 | Flashlight On Off Clicks 15 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114480269 |
| `golpe_ar` | 9120972444 | Wood Whoosh Slicing Air Quick Swings 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9120972444 |
| `golpe_ar` | 9120972321 | Wood Whoosh Slicing Air Quick Swings 4 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9120972321 |
| `golpe_faca` | 9116197520 | Knife Stab 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116197520 |
| `golpe_faca` | 9116197517 | Knife Stab 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116197517 |
| `golpe_machado` | 9113487470 | Body Hit 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113487470 |
| `golpe_machado` | 9113487341 | Body Hit 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113487341 |
| `granada_pino` | 9114659662 | Grenade Pull Pin 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114659662 |
| `granada_pino` | 9114659833 | Grenade Pull Pin 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114659833 |
| `explosao` | 9116973350 | Mortar Explosion 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116973350 |
| `explosao` | 9116973348 | Mortar Explosion 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116973348 |
| `explosao` | 9116973611 | Mortar Explosion 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116973611 |
| `explosao_cauda` | 9119236749 | Small Explosion 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9119236749 |
| `ricochete` | 9118168612 | Ricochet Metal 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118168612 |
| `ricochete` | 9118168610 | Ricochet Metal 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118168610 |
| `ricochete` | 9118168949 | Ricochet Metal 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118168949 |
| `impacto_metal` | 9116684733 | Metal Impacts 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116684733 |
| `impacto_metal` | 9116684830 | Metal Impacts 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9116684830 |
| `impacto_terra` | 9118598279 | Rock Hit Dirt Impact 14 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118598279 |
| `impacto_terra` | 9118598469 | Rock Hit Dirt Impact 15 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118598469 |
| `impacto_terra` | 9118598470 | Rock Hit Dirt Impact 16 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118598470 |
| `impacto_carne` | 9113487470 | Body Hit 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113487470 |
| `impacto_carne` | 9113567601 | Boxing Hits 24 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113567601 |
| `impacto_colete` | 9113534108 | Body Pats Cloth Hits 24 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113534108 |
| `passo_terra` | 9118686201 | Rocks Dirt Impacts In Ground 23 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118686201 |
| `passo_terra` | 9118686853 | Rocks Dirt Impacts In Ground 30 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118686853 |
| `passo_terra` | 9118687051 | Rocks Dirt Impacts In Ground 34 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118687051 |
| `passo_metal` | 9125818616 | Robot Footsteps Walking Slowly Metal Surface (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9125818616 |
| `passo_metal` | 9125818607 | Robot Footsteps Walking Slowly Metal Surface (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9125818607 |
| `passo_agua` | 9117942768 | Puddle Impact Small Footsteps 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9117942768 |
| `passo_concreto` | — (sem id: ignorado) | | | |
| `passo_madeira` | — (sem id: ignorado) | | | |
| `aterrissar` | 9113480915 | Body Fall Thud 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113480915 |
| `mordida` | 9114225125 | Eating Food 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114225125 |
| `mordida_maca` | 9113138343 | Apple Chew 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113138343 |
| `abrir_lata` | — (sem id: ignorado) | | | |
| `desembrulhar` | 9118183599 | Ripped Chip Bag Drop 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118183599 |
| `abrir_garrafa` | 9118854346 | Screw Cap Twisting Bottle Cap 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118854346 |
| `gole` | 9114171855 | Drinking Cu Gulping 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114171855 |
| `gole` | 9114171960 | Drinking Cu Gulping 5 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114171960 |
| `gole` | 9114172109 | Drinking Cu Gulping 6 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114172109 |
| `rasgar_pano` | 9113834018 | Cloth Rips Tears Fast Mostly Short 7 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113834018 |
| `rasgar_pano` | 9113834090 | Cloth Rips Tears Fast Mostly Short 11 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113834090 |
| `bandagem` | 9113266090 | Bandage Peel 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113266090 |
| `ziper` | 9113260699 | Bag Zipper From Nylon Bag Backpack Luggage 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113260699 |
| `frasco` | 9117267146 | Pebbles Movement 6 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9117267146 |
| `vasculhar` | 9125969494 | Socket Wrench Searching A Tool Box Hurriedly (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9125969494 |
| `martelo_metal` | 9113445305 | Blacksmith Anvil Hammer Hits 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9113445305 |
| `martelo_metal` | 9125362690 | Anvil Hits Ringing Metal Clinks Some Muted 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9125362690 |
| `martelo_madeira` | 9114756156 | Hammer Nail Into Wood 9 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114756156 |
| `serrote` | 9114770237 | Handsaw Cuts Wood Cu Back Forth Cutting 4 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114770237 |
| `catraca` | 9118046636 | Ratchet Wrench Gear Winding 5 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9118046636 |
| `motor_moto` | 9112787430 | Go Kart Engine Constant 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9112787430 |
| `motor_viatura` | 9112787519 | Go Kart Exhaust Constant 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9112787519 |
| `partida` | 9112983172 | 1987 Jeep Wrangler Hard Start Engine Start 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9112983172 |
| `zumbi_gemido` | 9114624345 | Goblin Growl 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114624345 |
| `zumbi_gemido` | 9114624343 | Goblin Growl 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114624343 |
| `zumbi_gemido` | 9114624494 | Goblin Growl 3 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114624494 |
| `zumbi_grito` | 9114624343 | Goblin Growl 2 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9114624343 |
| `zumbi_mordida` | 9119055413 | Shark Bite Smaller Teeth Snaps 5 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9119055413 |
| `zumbi_mordida` | 9125466463 | Creature Bite Pterodactyl Crunch Flying Bug  (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9125466463 |
| `chuva` | 9112853287 | Rain Heavy 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9112853287 |
| `trovao` | 9120016037 | Thunder Cracks Big Rumbling Blasts Booming 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9120016037 |
| `trovao_longe` | 9120018172 | Thunder Distant Boom Thud Rapid Hits 20 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9120018172 |
| `fogueira` | 9112780193 | Fireplace Constant Burning Flame 1 (SFX) | ProSoundEffects | https://create.roblox.com/store/asset/9112780193 |
| `estalo_brasa` | — (sem id: ignorado) | | | |

## Riscos / a conferir no Studio
- Sons não ouvidos (ver acima). Os mais duvidosos: passos de metal ("Robot Footsteps", podem soar pesados), motor
  da viatura (go-kart com tom baixo), gemido de zumbi (rosnado de goblin com tom baixo), clipes da ProSound com 2–4 s
  que podem ter mais de um golpe (recorte com `TimePosition` se precisar).
- Passos: com id próprio o "Running" padrão do Roblox (RbxCharacterSounds) é posto em volume 0 naquele chão e volta
  ao sair; se uma versão nova do script padrão mexer no Volume, os dois podem tocar juntos.
- Concreto e madeira ficaram sem id (fica o passo padrão); abrir lata e estalo da brasa também sem id.
- O tiro e a explosão agora soam no SonsMundo, não no EfeitosArma: se alguém juntar e voltar o `som(Config.SOM_TIRO…)`
  no EfeitosArma, o som sai dobrado quando o Config tiver id.
- Partículas e sons são criados por cada cliente para todos os jogadores perto (raio 40–180 studs conforme o tipo);
  tudo com limite.
