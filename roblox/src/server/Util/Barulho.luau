--!strict
-- Barulho no mundo (tiros, por enquanto): quem faz chama Barulho.fazer, quem escuta (zumbis) se inscreve com
-- Barulho.ouvir. Fica em Util para as armas avisarem os zumbis sem um sistema depender do outro.
local Barulho = {}

local ouvintes: { (Vector3, number) -> () } = {}

function Barulho.ouvir(f: (Vector3, number) -> ())
	table.insert(ouvintes, f)
end

-- barulho em `pos` que dá para ouvir até `raio` studs
function Barulho.fazer(pos: Vector3, raio: number)
	raio *= 1 - 0.4 * (workspace:GetAttribute("Chuva") :: number? or 0) -- a chuva abafa
	for _, f in ouvintes do task.spawn(f, pos, raio) end
end

return Barulho
