--!strict
-- Lista única de remotes. O servidor cria, o cliente só espera a pasta "Remotes".
export type NomeRemote = "AtualizarAparencia" | "TrazerMoto" | "Atirar" | "Recarregar" | "EfeitoTiro" | "Atropelou" | "EfeitoAtropelo" | "Golpear" | "EfeitoGolpe" | "EfeitoExplosao" | "UsarItem" | "LargarItem" | "AvisoInventario" | "Craftar" | "AbrirCraft" | "Correr" | "Lanterna" | "Acessorio" | "Teste" | "Metralhadora" | "EfeitoMetralhadora"
local NOMES: { NomeRemote } = { "AtualizarAparencia", "TrazerMoto", "Atirar", "Recarregar", "EfeitoTiro", "Atropelou", "EfeitoAtropelo", "Golpear", "EfeitoGolpe", "EfeitoExplosao", "UsarItem", "LargarItem", "AvisoInventario", "Craftar", "AbrirCraft", "Correr", "Lanterna", "Acessorio", "Teste", "Metralhadora", "EfeitoMetralhadora" }
return NOMES
