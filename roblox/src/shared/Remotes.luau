--!strict
-- Lista única de remotes. O servidor cria, o cliente só espera a pasta "Remotes".
export type NomeRemote = "AtualizarAparencia" | "TrazerMoto" | "Atirar" | "Recarregar" | "EfeitoTiro" | "Atropelou" | "EfeitoAtropelo" | "Golpear" | "EfeitoGolpe" | "EfeitoExplosao" | "UsarBandagem"
local NOMES: { NomeRemote } = { "AtualizarAparencia", "TrazerMoto", "Atirar", "Recarregar", "EfeitoTiro", "Atropelou", "EfeitoAtropelo", "Golpear", "EfeitoGolpe", "EfeitoExplosao", "UsarBandagem" }
return NOMES
