--!strict
-- Lista única de remotes. O servidor cria, o cliente só espera a pasta "Remotes".
export type NomeRemote = "AtualizarAparencia" | "TrazerMoto"
local NOMES: { NomeRemote } = { "AtualizarAparencia", "TrazerMoto" }
return NOMES
