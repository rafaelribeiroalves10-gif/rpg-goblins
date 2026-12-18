--!strict
-- Lista única de remotes. O servidor cria, o cliente só espera a pasta "Remotes".
export type NomeRemote = "AtualizarAparencia" | "TrazerMoto" | "Atirar" | "Recarregar" | "EfeitoTiro" | "Atropelou" | "EfeitoAtropelo" | "Golpear" | "EfeitoGolpe" | "EfeitoExplosao" | "UsarItem" | "LargarItem" | "AvisoInventario" | "Craftar" | "AbrirCraft" | "Correr" | "Lanterna" | "Acessorio" | "Teste"
local NOMES: { NomeRemote } = { "AtualizarAparencia", "TrazerMoto", "Atirar", "Recarregar", "EfeitoTiro", "Atropelou", "EfeitoAtropelo", "Golpear", "EfeitoGolpe", "EfeitoExplosao", "UsarItem", "LargarItem", "AvisoInventario", "Craftar", "AbrirCraft", "Correr", "Lanterna", "Acessorio", "Teste" }
return NOMES
