--!strict
-- Quais peças do mapa são miudeza (somem de longe) e de que tamanho. Usado por Controllers/MiudezasMundo.
--   Conta o tamanho que se VÊ: a raiz da maior face. 1 = miúda, 2 = pequena, 3 = média, nil = fica sempre.
--   Peça que colide nunca some (ninguém bate nem se esconde no que não vê). Luz (Neon) fica: de noite se vê de longe.
local Config = require(script.Parent.Config)

local Miudeza = {}

function Miudeza.nivel(s: Vector3, mat: Enum.Material, colide: boolean, letra: boolean): number?
	if colide or mat == Enum.Material.Neon then return nil end
	local maior, menor = math.max(s.X, s.Y, s.Z), math.min(s.X, s.Y, s.Z)
	if maior > Config.MIUDEZA_COMPRIDA then return nil end -- fio, faixa, calha: a ponta pode estar perto
	if letra then return 3 end -- letreiro: a placa não fica em branco
	local visto = math.sqrt(maior * (s.X + s.Y + s.Z - maior - menor))
	for n, t in Config.MIUDEZA_TAMANHO do
		if visto < t then
			return if mat == Enum.Material.Glass then math.min(3, n + 1) else n -- vidro some por último: tapa a janela
		end
	end
	return nil
end

return Miudeza
