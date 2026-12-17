--!strict
-- Lista única de remotes. O servidor cria, o cliente só espera a pasta "Remotes".
export type NomeRemote = "AtualizarAparencia" | "TrazerMoto" | "Atirar" | "Recarregar" | "EfeitoTiro"
local NOMES: { NomeRemote } = { "AtualizarAparencia", "TrazerMoto", "Atirar", "Recarregar", "EfeitoTiro" }
return NOMES
