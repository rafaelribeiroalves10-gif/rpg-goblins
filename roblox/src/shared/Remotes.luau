--!strict
-- Lista única de remotes. O servidor cria, o cliente só espera a pasta "Remotes".
export type NomeRemote = "AtualizarAparencia" | "TrazerMoto" | "Atirar" | "Recarregar" | "EfeitoTiro" | "Atropelou" | "EfeitoAtropelo" | "Golpear" | "EfeitoGolpe" | "EfeitoExplosao" | "UsarItem" | "LargarItem" | "AvisoInventario"
local NOMES: { NomeRemote } = { "AtualizarAparencia", "TrazerMoto", "Atirar", "Recarregar", "EfeitoTiro", "Atropelou", "EfeitoAtropelo", "Golpear", "EfeitoGolpe", "EfeitoExplosao", "UsarItem", "LargarItem", "AvisoInventario" }
return NOMES
