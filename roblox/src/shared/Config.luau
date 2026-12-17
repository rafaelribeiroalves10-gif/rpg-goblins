--!strict
-- Números de ajuste do jogo (o cliente também lê; validação de verdade fica no servidor).
local Config = {
	-- personagem
	RESPAWN_SEGUNDOS = 3,
	CABECA_STUDS = 1.6, -- cabeça em cubo (8 px de 0,2 stud)

	-- moto (1 px do modelo = MOTO_ESCALA studs)
	MOTO_ESCALA = 0.21,
	MOTO_VEL_MAX = 60, -- studs/s (~60 km/h)
	MOTO_ACEL = 24,
	MOTO_FREIO = 50,
	MOTO_RE_MAX = 8,
	MOTO_GIRO = 1.9, -- rad/s de curva no máximo
	MOTO_INCLINACAO = 0.38,
	MOTO_DESCANSO = 0.09, -- inclinação parada no descanso lateral
	STUD_KMH = 1.008, -- 1 stud ≈ 0,28 m

	-- rede
	INTERVALO_APARENCIA = 0.3,
	INTERVALO_TRAZER_MOTO = 3,

	-- mapa
	MAPA_SEMENTE = 7,
	MAPA_RAIO = 900,
	MAPA_ENTULHO = 450,
	MAPA_RUINAS = 28,
	MAPA_BARRIS = 30,
}
return Config
