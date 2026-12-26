--!strict
-- Letreiro em pixels: letras de 3 x 5 (M, N e W com 5 ou 4 de largura), em caixas. Usado nas placas do mapa.
local Types = require(script.Parent.Types)

type Caixa = Types.Caixa

local Letras = {}

local F: { [string]: { string } } = {
	A = { "010", "101", "111", "101", "101" }, B = { "110", "101", "110", "101", "110" }, C = { "011", "100", "100", "100", "011" },
	D = { "110", "101", "101", "101", "110" }, E = { "111", "100", "110", "100", "111" }, F = { "111", "100", "110", "100", "100" },
	G = { "011", "100", "101", "101", "011" }, H = { "101", "101", "111", "101", "101" }, I = { "1", "1", "1", "1", "1" },
	J = { "001", "001", "001", "101", "010" }, K = { "101", "101", "110", "101", "101" }, L = { "100", "100", "100", "100", "111" },
	M = { "10001", "11011", "10101", "10001", "10001" }, N = { "1001", "1101", "1011", "1001", "1001" }, O = { "010", "101", "101", "101", "010" },
	P = { "110", "101", "110", "100", "100" }, Q = { "01100", "10010", "10010", "10110", "01111" }, R = { "110", "101", "110", "101", "101" },
	S = { "011", "100", "010", "001", "110" }, T = { "111", "010", "010", "010", "010" }, U = { "101", "101", "101", "101", "111" },
	V = { "101", "101", "101", "101", "010" }, W = { "10001", "10001", "10101", "11011", "10001" }, X = { "101", "101", "010", "101", "101" },
	Y = { "101", "101", "010", "010", "010" }, Z = { "111", "001", "010", "100", "111" }, ["."] = { "0", "0", "0", "0", "1" },
	["1"] = { "010", "110", "010", "010", "111" }, ["2"] = { "110", "001", "010", "100", "111" }, ["3"] = { "110", "001", "010", "001", "110" },
	["4"] = { "101", "101", "111", "001", "001" }, ["5"] = { "111", "100", "110", "001", "110" }, ["6"] = { "011", "100", "110", "101", "010" },
	[" "] = { "00", "00", "00", "00", "00" },
}

-- largura do texto em pixels
function Letras.largura(txt: string): number
	local w = 0
	for i = 1, #txt do
		local g = F[string.sub(txt, i, i)] or F[" "]
		w += #g[1] + 1
	end
	return math.max(0, w - 1)
end

-- escreve `txt` centrado em (cx, cy) num plano de z fixo; `sentido` = +1 se quem lê vê +X à direita (olhando para -Z),
-- -1 se vê -X à direita (olhando para +Z). Junta os pixels vizinhos da linha numa caixa só.
function Letras.escrever(L: { Caixa }, txt: string, cx: number, cy: number, z: number, px: number, esp: number, sentido: number, cor: Color3, mat: Enum.Material?)
	local u = -Letras.largura(txt) / 2
	for i = 1, #txt do
		local g = F[string.sub(txt, i, i)] or F[" "]
		local w = #g[1]
		for l = 1, 5 do
			local c = 1
			while c <= w do
				if string.sub(g[l], c, c) == "1" then
					local fim = c
					while fim < w and string.sub(g[l], fim + 1, fim + 1) == "1" do fim += 1 end
					local a, b = (u + c - 1) * px * sentido, (u + fim) * px * sentido
					table.insert(L, { o = Vector3.new(cx + math.min(a, b), cy + (2.5 - l) * px, z), s = Vector3.new((fim - c + 1) * px, px, esp), c = cor, mat = mat, letra = true })
					c = fim
				end
				c += 1
			end
		end
		u += w + 1
	end
end

return Letras
