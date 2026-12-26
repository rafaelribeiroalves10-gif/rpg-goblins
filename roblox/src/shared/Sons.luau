--!strict
-- Catálogo central de sons (nome -> ids, volume, alcance). Quem toca é o Controllers/Audio (cliente).
-- Depois da mudança de privacidade de áudio da Roblox (2022) só tocam áudios PÚBLICOS: aqui só entram áudios das
-- bibliotecas licenciadas pela Roblox e liberadas para qualquer jogo — ProSoundEffects (usuário 7462895450) e
-- Audioscape (grupo 34159607) —, conferidos no Creator Store (lista e links em roblox/NOTAS_SOM_PARTICULAS.md).
-- Nome sem id (ids = {}) é ignorado sem erro. Para trocar um som: troque o número aqui (ou ponha o seu áudio).
--   ids: sorteia um (sem repetir o último); vol: volume (0..10, 1 = normal); alcance: some a partir daí (studs);
--   perto: até aí toca no volume cheio; tom: PlaybackSpeed base; var: variação sorteada do tom (0,06 = ±6%);
--   cauda: outro som tocado junto (eco/cauda do tiro, que vai mais longe); max: quantos desse nome ao mesmo tempo.
export type Def = {
	ids: { number },
	vol: number,
	alcance: number,
	perto: number?,
	tom: number?,
	var: number?,
	cauda: string?,
	max: number?,
}

local Sons = {}

-- ids das bibliotecas (ver NOTAS): AS_ = Audioscape, o resto ProSoundEffects
local AS_TIRO = { 77455268208044, 128598607431847, 86036041526253, 124764074117990 } -- AS_gun_shot-01..04
local AS_CAUDA = { 90852446208160, 70527882874881, 79289354458541, 111187749925677 } -- AS_gun_tail-01..04
local AS_FUZIL = { 128650101411844, 127619198178554, 86903016850225, 72333449737130 } -- AS_rifle_shot-01..04
local AS_ESCOPETA = { 99008924129683, 82409501948316, 106454770387605, 84039532799719 } -- AS_shotgun_shot-01..04
local AS_ESCOPETA_CAUDA = { 75302784250672, 116468550696572, 125311341637563, 99323994116525 } -- AS_shotgun_tail-01..04
local AS_SILENCIADO = { 138728682241099, 83499239189264, 128372311890958, 78217892181882 } -- AS_silenced_pistol_shot-01..04

Sons.LISTA = {
	-- ===== disparos (cada arma com seu tiro e sua cauda/eco) =====
	tiro_pistola = { ids = AS_TIRO, vol = 1.1, alcance = 260, perto = 12, tom = 1.05, var = 0.05, cauda = "cauda_pistola", max = 4 },
	tiro_pistola40 = { ids = AS_TIRO, vol = 1.25, alcance = 280, perto = 12, tom = 0.92, var = 0.04, cauda = "cauda_pistola40", max = 4 },
	tiro_revolver = { ids = { 9118163044 }, vol = 1.3, alcance = 300, perto = 12, tom = 1, var = 0.04, cauda = "cauda_revolver", max = 3 }, -- Revolver Standard Bullets 5
	tiro_fuzil = { ids = AS_FUZIL, vol = 1.2, alcance = 340, perto = 14, tom = 0.93, var = 0.04, cauda = "cauda_fuzil", max = 5 }, -- AK
	tiro_ia2 = { ids = AS_FUZIL, vol = 1.1, alcance = 320, perto = 14, tom = 1.06, var = 0.04, cauda = "cauda_ia2", max = 5 },
	tiro_giratoria = { ids = AS_FUZIL, vol = 0.8, alcance = 340, perto = 14, tom = 1.15, var = 0.05, max = 8 }, -- sem cauda por tiro (1000 por minuto)
	tiro_escopeta = { ids = AS_ESCOPETA, vol = 1.4, alcance = 320, perto = 14, tom = 1, var = 0.05, cauda = "cauda_escopeta", max = 3 },
	tiro_sucata = { ids = AS_TIRO, vol = 1.2, alcance = 260, perto = 12, tom = 0.8, var = 0.08, cauda = "cauda_sucata", max = 4 }, -- pistola caseira: mais grave e irregular
	tiro_bazuca = { ids = AS_ESCOPETA, vol = 1.6, alcance = 450, perto = 18, tom = 0.55, var = 0.03, cauda = "cauda_escopeta", max = 2 }, -- estouro grave do lançamento
	tiro_teleguiada = { ids = AS_ESCOPETA, vol = 1.1, alcance = 350, perto = 16, tom = 0.75, var = 0.03, max = 2 }, -- o míssil pula do tubo
	motor_missil = { ids = AS_ESCOPETA, vol = 1.3, alcance = 400, perto = 18, tom = 0.42, max = 3 }, -- motor acendendo no ar
	bipe_visor = { ids = { 9114480271 }, vol = 0.45, alcance = 0, tom = 2.2, max = 3 }, -- (o clique da lanterna, bem agudo)
	voo_foguete = { ids = { 9112853287 }, vol = 1.2, alcance = 220, perto = 14, tom = 2 }, -- chiado (o loop da chuva, bem agudo)
	tiro_sniper = { ids = AS_FUZIL, vol = 1.6, alcance = 500, perto = 18, tom = 0.7, var = 0.03, cauda = "cauda_fuzil", max = 3 }, -- fuzil mais grave e longe
	tiro_dupla = { ids = AS_ESCOPETA, vol = 1.5, alcance = 340, perto = 14, tom = 0.86, var = 0.05, cauda = "cauda_escopeta", max = 3 }, -- cano duplo: mais grave
	tiro_silenciado = { ids = AS_SILENCIADO, vol = 0.9, alcance = 70, perto = 6, tom = 1, var = 0.06, max = 4 },
	tiro_metralhadora = { ids = AS_FUZIL, vol = 1.4, alcance = 380, perto = 16, tom = 0.8, var = 0.03, cauda = "cauda_metralhadora", max = 5 },
	cauda_pistola = { ids = AS_CAUDA, vol = 0.55, alcance = 520, perto = 30, tom = 1.05, var = 0.05, max = 3 },
	cauda_sucata = { ids = AS_CAUDA, vol = 0.6, alcance = 500, perto = 30, tom = 0.85, var = 0.08, max = 3 },
	cauda_pistola40 = { ids = AS_CAUDA, vol = 0.65, alcance = 540, perto = 30, tom = 0.9, var = 0.04, max = 3 },
	cauda_revolver = { ids = AS_CAUDA, vol = 0.75, alcance = 580, perto = 30, tom = 0.82, var = 0.04, max = 3 },
	cauda_fuzil = { ids = AS_CAUDA, vol = 0.7, alcance = 700, perto = 40, tom = 0.78, var = 0.04, max = 3 },
	cauda_ia2 = { ids = AS_CAUDA, vol = 0.6, alcance = 650, perto = 40, tom = 0.88, var = 0.04, max = 3 },
	cauda_escopeta = { ids = AS_ESCOPETA_CAUDA, vol = 0.8, alcance = 650, perto = 40, tom = 1, var = 0.05, max = 3 },
	cauda_metralhadora = { ids = AS_CAUDA, vol = 0.8, alcance = 750, perto = 40, tom = 0.7, var = 0.03, max = 3 },
	-- ===== armas: mecânica =====
	bomba_escopeta = { ids = { 128663118150595, 111442452811059 }, vol = 0.8, alcance = 40, perto = 6 }, -- AS_shotgun_foley-01/02
	cartucho_escopeta = { ids = { 114280224323666, 103060570812555 }, vol = 0.6, alcance = 30, perto = 5, var = 0.08 }, -- AS_shotgun_foley-03/04
	recarga_pistola = { ids = { 101803348893194, 92321876028160 }, vol = 0.7, alcance = 35, perto = 5 }, -- AS_gun_foley-01/02
	recarga_pistola_fim = { ids = { 135901981148051, 73599108833500 }, vol = 0.7, alcance = 35, perto = 5 }, -- AS_gun_foley-03/04
	recarga_fuzil = { ids = { 87783544935865, 87804900931100 }, vol = 0.75, alcance = 35, perto = 5 }, -- AS_rifle_foley-01/02
	recarga_fuzil_fim = { ids = { 91536287317404, 107500628544079 }, vol = 0.75, alcance = 35, perto = 5 }, -- AS_rifle_foley-03/04
	carregador = { ids = { 9113104176, 9113104208 }, vol = 0.5, alcance = 25, perto = 4 }, -- Ammo Magazine 1/2
	lanterna = { ids = { 9114480271, 9114480269 }, vol = 0.5, alcance = 20, perto = 3, var = 0.05 }, -- Flashlight On Off Clicks 13/15
	golpe_ar = { ids = { 9120972444, 9120972321 }, vol = 0.6, alcance = 30, perto = 5, var = 0.1 }, -- Wood Whoosh Slicing Air
	golpe_faca = { ids = { 9116197520, 9116197517 }, vol = 0.8, alcance = 35, perto = 5, var = 0.08 }, -- Knife Stab 1/2
	golpe_machado = { ids = { 9113487470, 9113487341 }, vol = 1, alcance = 40, perto = 6, tom = 0.85, var = 0.08 }, -- Body Hit 1/2
	granada_pino = { ids = { 9114659662, 9114659833 }, vol = 0.8, alcance = 25, perto = 4 }, -- Grenade Pull Pin 1/2
	explosao = { ids = { 9116973350, 9116973348, 9116973611 }, vol = 2, alcance = 600, perto = 25, var = 0.06, cauda = "explosao_cauda", max = 3 }, -- Mortar Explosion
	explosao_cauda = { ids = { 9119236749 }, vol = 1, alcance = 800, perto = 40, tom = 0.8, max = 2 }, -- Small Explosion 1
	-- ===== impactos de bala =====
	ricochete = { ids = { 9118168612, 9118168610, 9118168949 }, vol = 0.6, alcance = 60, perto = 6, var = 0.12, max = 3 }, -- Ricochet Metal
	impacto_metal = { ids = { 9116684733, 9116684830 }, vol = 0.55, alcance = 50, perto = 5, var = 0.12, max = 4 }, -- Metal Impacts
	impacto_terra = { ids = { 9118598279, 9118598469, 9118598470 }, vol = 0.45, alcance = 40, perto = 5, var = 0.12, max = 4 }, -- Rock Hit Dirt Impact
	impacto_carne = { ids = { 9113487470, 9113567601 }, vol = 0.6, alcance = 45, perto = 5, tom = 1.15, var = 0.1, max = 4 }, -- Body Hit 2 / Boxing Hits 24
	impacto_colete = { ids = { 9113534108 }, vol = 0.6, alcance = 40, perto = 5, var = 0.1, max = 3 }, -- Body Pats Cloth Hits 24
	-- ===== passos (por material do chão) e queda =====
	passo_terra = { ids = { 9118686201, 9118686853, 9118687051 }, vol = 0.22, alcance = 30, perto = 4, var = 0.12, max = 6 }, -- Rocks Dirt Impacts In Ground
	passo_metal = { ids = { 9125818616, 9125818607 }, vol = 0.25, alcance = 35, perto = 4, var = 0.1, max = 6 }, -- Robot Footsteps Walking Slowly Metal Surface
	passo_agua = { ids = { 9117942768 }, vol = 0.35, alcance = 35, perto = 4, var = 0.12, max = 6 }, -- Puddle Impact Small Footsteps 1
	passo_concreto = { ids = {}, vol = 0.3, alcance = 30, perto = 4 }, -- vazio: fica o passo padrão do Roblox
	passo_madeira = { ids = {}, vol = 0.3, alcance = 30, perto = 4 },
	aterrissar = { ids = { 9113480915 }, vol = 0.45, alcance = 40, perto = 5, var = 0.1 }, -- Body Fall Thud 2
	-- ===== ações: comer, beber, curar, vasculhar, craftar =====
	mordida = { ids = { 9114225125 }, vol = 0.6, alcance = 20, perto = 3, var = 0.12, max = 3 }, -- Eating Food 1
	mordida_maca = { ids = { 9113138343 }, vol = 0.6, alcance = 20, perto = 3, var = 0.1, max = 3 }, -- Apple Chew 1
	abrir_lata = { ids = {}, vol = 0.6, alcance = 20, perto = 3 }, -- sem id confiável (ver NOTAS)
	desembrulhar = { ids = { 9118183599 }, vol = 0.45, alcance = 20, perto = 3, tom = 1.2 }, -- Ripped Chip Bag Drop 1
	abrir_garrafa = { ids = { 9118854346 }, vol = 0.5, alcance = 20, perto = 3 }, -- Screw Cap Twisting Bottle Cap 3
	gole = { ids = { 9114171855, 9114171960, 9114172109 }, vol = 0.55, alcance = 20, perto = 3, var = 0.08, max = 3 }, -- Drinking Cu Gulping
	rasgar_pano = { ids = { 9113834018, 9113834090 }, vol = 0.55, alcance = 25, perto = 3, var = 0.1 }, -- Cloth Rips Tears Fast
	bandagem = { ids = { 9113266090 }, vol = 0.5, alcance = 20, perto = 3 }, -- Bandage Peel 1
	ziper = { ids = { 9113260699 }, vol = 0.55, alcance = 20, perto = 3, var = 0.08 }, -- Bag Zipper From Nylon Bag Backpack
	frasco = { ids = { 9117267146 }, vol = 0.45, alcance = 20, perto = 3, tom = 1.3 }, -- Pebbles Movement 6 (comprimidos no frasco)
	vasculhar = { ids = { 9125969494 }, vol = 0.55, alcance = 30, perto = 4, var = 0.08 }, -- Socket Wrench Searching A Tool Box
	martelo_metal = { ids = { 9113445305, 9125362690 }, vol = 0.6, alcance = 45, perto = 5, var = 0.1, max = 3 }, -- Blacksmith Anvil Hammer Hits / Anvil Hits
	martelo_madeira = { ids = { 9114756156 }, vol = 0.6, alcance = 40, perto = 5, var = 0.1, max = 3 }, -- Hammer Nail Into Wood 9
	-- portas e móveis (batidas que já existem na lista, com o tom mudado: troque os ids se achar um rangido bom)
	porta_madeira = { ids = { 9114756156 }, vol = 0.4, alcance = 45, perto = 5, tom = 0.55, var = 0.06, max = 3 },
	porta_metal = { ids = { 9113445305 }, vol = 0.28, alcance = 45, perto = 5, tom = 0.5, var = 0.06, max = 3 },
	porta_vidro = { ids = { 9114480271 }, vol = 0.5, alcance = 35, perto = 5, tom = 0.6, var = 0.05, max = 3 },
	porta_enrolar = { ids = { 9118046636 }, vol = 0.8, alcance = 70, perto = 8, tom = 0.6, var = 0.04, max = 2 },
	caixa_papelao = { ids = { 9118183599 }, vol = 0.4, alcance = 25, perto = 4, tom = 0.8, var = 0.08, max = 3 },
	porta_batida = { ids = { 9113487470, 9113487341 }, vol = 1.1, alcance = 80, perto = 8, tom = 0.6, var = 0.08, max = 4 }, -- zumbi na porta
	serrote = { ids = { 9114770237 }, vol = 0.45, alcance = 35, perto = 4, var = 0.08 }, -- Handsaw Cuts Wood Cu Back Forth 4
	catraca = { ids = { 9118046636 }, vol = 0.5, alcance = 30, perto = 4, var = 0.08 }, -- Ratchet Wrench Gear Winding 5
	-- ===== veículos (motor em loop: o tom segue a velocidade) =====
	motor_moto = { ids = { 9112787430 }, vol = 0.5, alcance = 160, perto = 10 }, -- Go Kart Engine Constant 1
	motor_giratoria = { ids = { 9112787430 }, vol = 0.35, alcance = 90, perto = 8, tom = 1.6 }, -- motor elétrico dos canos (o mesmo loop da moto, mais agudo)
	bomba_posto = { ids = { 9112787430 }, vol = 0.22, alcance = 60, perto = 6, tom = 0.7 }, -- bomba de gasolina (o loop da moto, grave e baixo)
	motor_viatura = { ids = { 9112787519 }, vol = 0.6, alcance = 180, perto = 12, tom = 0.6 }, -- Go Kart Exhaust Constant 1
	partida = { ids = { 9112983172 }, vol = 0.7, alcance = 90, perto = 8 }, -- 1987 Jeep Wrangler Hard Start Engine Start 1
	-- ===== zumbis =====
	zumbi_gemido = { ids = { 9114624345, 9114624343, 9114624494 }, vol = 0.55, alcance = 60, perto = 6, tom = 0.72, var = 0.1, max = 4 }, -- Goblin Growl 1..3
	zumbi_grito = { ids = { 9114624343 }, vol = 1, alcance = 110, perto = 10, tom = 0.6, var = 0.06, max = 3 }, -- Goblin Growl 2 (grave)
	zumbi_mordida = { ids = { 9119055413, 9125466463 }, vol = 0.7, alcance = 40, perto = 5, tom = 0.85, var = 0.1, max = 3 }, -- Shark Bite Smaller Teeth Snaps 5 / Creature Bite Crunch
	-- ===== ondas (sons que já existem na lista, mais graves; troque os ids se achar uma sirene boa) =====
	onda_alarme = { ids = { 9120018172 }, vol = 1, alcance = 0, tom = 0.7 },
	onda_urro = { ids = { 9114624343 }, vol = 0.7, alcance = 0, tom = 0.42 },
	-- ===== tempo e fogo =====
	chuva = { ids = { 9112853287 }, vol = 0.8, alcance = 0 }, -- Rain Heavy 1 (loop, sem posição)
	trovao = { ids = { 9120016037 }, vol = 1.2, alcance = 0 }, -- Thunder Cracks Big Rumbling Blasts Booming 1
	trovao_longe = { ids = { 9120018172 }, vol = 0.9, alcance = 0 }, -- Thunder Distant Boom Thud Rapid Hits 20
	fogueira = { ids = { 9112780193 }, vol = 0.45, alcance = 45, perto = 5 }, -- Fireplace Constant Burning Flame 1 (loop)
	estalo_brasa = { ids = {}, vol = 0.3, alcance = 25, perto = 3, var = 0.2, max = 2 }, -- sem id bom: o loop da fogueira já estala
} :: { [string]: Def }

return Sons
