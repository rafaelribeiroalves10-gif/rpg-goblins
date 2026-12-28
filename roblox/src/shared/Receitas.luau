--!strict
-- Receitas de craft com sucata e pano. "bancada" = só dá para fazer perto da bancada de trabalho (perto do
-- nascimento); sem isso faz em qualquer lugar. O resultado vai para o inventário (a mochila vai para as costas).
local Itens = require(script.Parent.Itens)

export type Receita = {
	id: string,
	nome: string,
	desc: string,
	resultado: string, -- id do item, ou "mochila"
	qtd: number,
	ingredientes: { { id: string, qtd: number } },
	bancada: boolean,
	tempo: number, -- segundos fazendo
	icone: Itens.Icone?, -- só para o que não é item do inventário (mochila)
}

local hex = Color3.fromHex

local Receitas = {}

-- ícone do cinto com suspensório (também não é item do inventário)
local ICONE_CINTO: Itens.Icone = {
	{ 1, 9, 14, 3, hex("#4a4f35") }, { 4, 1, 2, 8, hex("#4a4f35") }, { 10, 1, 2, 8, hex("#4a4f35") },
	{ 7, 9, 2, 3, hex("#7d7f78") }, { 1, 12, 3, 4, hex("#1e1f1c") }, { 11, 12, 4, 3, hex("#555c3a") },
	{ 5, 12, 2, 2, hex("#555c3a") },
}

-- ícone da mochila (ela não é item do inventário)
local ICONE_MOCHILA: Itens.Icone = {
	{ 3, 4, 10, 11, hex("#7a5f3e") }, { 2, 2, 12, 3, hex("#4a5a6a") }, { 3, 5, 10, 3, hex("#5e472d") },
	{ 5, 10, 6, 4, hex("#8f7550") }, { 4, 5, 1, 4, hex("#3d2a1a") }, { 11, 5, 1, 4, hex("#3d2a1a") },
}

Receitas.LISTA = {
	{
		id = "bandagem", nome = "Bandagem", desc = "Rasga e enrola o pano.", resultado = "bandagem", qtd = 1,
		ingredientes = { { id = "pano", qtd = 2 } }, bancada = false, tempo = 2,
	},
	{
		id = "bandagem_alcool", nome = "Bandagem com álcool", desc = "Pano limpo no álcool rende o dobro.", resultado = "bandagem", qtd = 2,
		ingredientes = { { id = "pano", qtd = 2 }, { id = "alcool", qtd = 1 } }, bancada = false, tempo = 2,
	},
	{
		id = "fogueira_alcool", nome = "Kit de fogueira com álcool", desc = "Com álcool pega fogo com metade da lenha.",
		resultado = "fogueira", qtd = 1, ingredientes = { { id = "lenha", qtd = 2 }, { id = "alcool", qtd = 1 } }, bancada = false, tempo = 2,
	},
	{
		id = "reparo_fita", nome = "Kit de reparo com fita", desc = "A fita segura o remendo: metade da sucata e sem bancada.",
		resultado = "reparo", qtd = 1, ingredientes = { { id = "sucata", qtd = 2 }, { id = "fita", qtd = 1 } }, bancada = false, tempo = 3,
	},
	{
		id = "kit", nome = "Kit de primeiros socorros", desc = "Junta bandagens e analgésico numa bolsa de pano.",
		resultado = "kit", qtd = 1,
		ingredientes = { { id = "bandagem", qtd = 2 }, { id = "remedio", qtd = 1 }, { id = "pano", qtd = 2 } },
		bancada = true, tempo = 4,
	},
	{
		id = "fogueira", nome = "Kit de fogueira", desc = "Amarra a lenha com um pano para acender onde precisar.",
		resultado = "fogueira", qtd = 1, ingredientes = { { id = "lenha", qtd = 4 }, { id = "pano", qtd = 1 } },
		bancada = false, tempo = 2,
	},
	{
		id = "reparo", nome = "Kit de reparo", desc = "Chapa, rebite e retalho para remendar colete e capacete.",
		resultado = "reparo", qtd = 1, ingredientes = { { id = "sucata", qtd = 4 }, { id = "pano", qtd = 2 } },
		bancada = true, tempo = 3,
	},
	{
		id = "granada", nome = "Granada caseira", desc = "Lata cheia de pregos e pólvora, com pavio de pano.",
		resultado = "granada", qtd = 1, ingredientes = { { id = "sucata", qtd = 6 }, { id = "pano", qtd = 1 } },
		bancada = true, tempo = 4,
	},
	{
		id = "foguete", nome = "Foguete caseiro", desc = "Cano, chapa e pólvora para a bazuca.",
		resultado = "foguete", qtd = 1, ingredientes = { { id = "sucata", qtd = 10 }, { id = "pano", qtd = 2 } },
		bancada = true, tempo = 6,
	},
	{
		id = "missil", nome = "Míssil improvisado", desc = "Um foguete com o cérebro de uma lanterna e muita fé.",
		resultado = "missil", qtd = 1, ingredientes = { { id = "foguete", qtd = 1 }, { id = "lanterna", qtd = 1 }, { id = "sucata", qtd = 8 } },
		bancada = true, tempo = 8,
	},
	{
		id = "mochila", nome = "Mochila", desc = "Costura uma mochila: +8 espaços no inventário (vai para as costas).",
		resultado = "mochila", qtd = 1, ingredientes = { { id = "pano", qtd = 8 }, { id = "sucata", qtd = 3 } },
		bancada = true, tempo = 5,
		icone = ICONE_MOCHILA,
	},
	{
		id = "cinto", nome = "Cinto com suspensório", desc = "Coldre, bainha e porta-carregadores: +2 espaços (vai no corpo).",
		resultado = "cinto", qtd = 1, ingredientes = { { id = "pano", qtd = 6 }, { id = "sucata", qtd = 4 } },
		bancada = true, tempo = 5,
		icone = ICONE_CINTO,
	},
	{
		id = "silenciador", nome = "Silenciador caseiro", desc = "Cano de sucata recheado de pano.",
		resultado = "silenciador", qtd = 1, ingredientes = { { id = "sucata", qtd = 6 }, { id = "pano", qtd = 3 } },
		bancada = true, tempo = 5,
	},
	{
		id = "lanterna", nome = "Lanterna de arma", desc = "Lanterna velha com abraçadeira de sucata.",
		resultado = "lanterna", qtd = 1, ingredientes = { { id = "sucata", qtd = 3 }, { id = "pano", qtd = 1 } },
		bancada = true, tempo = 3,
	},
	{
		id = "empunhadura", nome = "Empunhadura frontal", desc = "Cabo de sucata com fita de pano.",
		resultado = "empunhadura", qtd = 1, ingredientes = { { id = "sucata", qtd = 3 }, { id = "pano", qtd = 1 } },
		bancada = true, tempo = 3,
	},
	{
		id = "carregador_ext", nome = "Carregador estendido", desc = "Dois carregadores soldados num só.",
		resultado = "carregador_ext", qtd = 1, ingredientes = { { id = "sucata", qtd = 7 } },
		bancada = true, tempo = 4,
	},
	{
		id = "m9", nome = "Recarregar 9mm x10", desc = "Estojos de sucata, pólvora de fogos velhos.",
		resultado = "m9", qtd = 10, ingredientes = { { id = "sucata", qtd = 4 } }, bancada = true, tempo = 4,
	},
	{
		id = "m762", nome = "Recarregar 7,62 x10", desc = "Estojos grandes de sucata.",
		resultado = "m762", qtd = 10, ingredientes = { { id = "sucata", qtd = 6 } }, bancada = true, tempo = 5,
	},
	{
		id = "m556", nome = "Recarregar 5,56 x10", desc = "Estojos finos de sucata.",
		resultado = "m556", qtd = 10, ingredientes = { { id = "sucata", qtd = 5 } }, bancada = true, tempo = 5,
	},
	{
		id = "m12", nome = "Cartuchos calibre 12 x5", desc = "Chumbo de sucata e bucha de pano.",
		resultado = "m12", qtd = 5, ingredientes = { { id = "sucata", qtd = 3 }, { id = "pano", qtd = 1 } },
		bancada = true, tempo = 4,
	},
} :: { Receita }

Receitas.POR_ID = {} :: { [string]: Receita }
for _, r in Receitas.LISTA do Receitas.POR_ID[r.id] = r end

return Receitas
