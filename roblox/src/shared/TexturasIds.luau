--!strict
-- IDs (rbxassetid) das texturas CARTOON depois de subidas no Roblox (Asset Manager > Bulk Import das PNGs de
-- texturas/cartoon/). Este arquivo é editado À MÃO (não é gerado). Com id preenchido, o jogo usa a imagem subida;
-- vazio, monta a imagem na hora com EditableImage (que num servidor público depende de "Allow Mesh / Image APIs").
-- Os ids da Poeira Pintada ficam em Shared/Texturas.luau (campo id).
local TexturasIds: { [string]: string } = {
	-- exemplo: tijolo = "1234567890",
}
return TexturasIds
