--!strict
-- A grama do mapa todo: onde nasce cada moitinha do gramado (o chão "Chao") e como ela é. Quem desenha é o cliente
-- (Controllers/GramaMundo), só em volta do jogador; aqui é só a conta.
--   * O mapa é uma grade de quadrados de CELA studs. O mesmo quadrado dá sempre a mesma grama, para todo mundo.
--   * Não nasce em rua, calçada, lote, beco, viela, rio, tronco nem fora do mapa fechado.
local RuasModelo = require(script.Parent.RuasModelo)
local BairrosModelo = require(script.Parent.BairrosModelo)
local FechoModelo = require(script.Parent.FechoModelo)

local GramaModelo = {}

GramaModelo.CELA = 8
GramaModelo.PECAS = 3 -- por moitinha

export type Folha = { cf: CFrame, s: Vector3, c: Color3 }
export type Moita = { p: Vector3, folhas: { Folha } }

local hex = Color3.fromHex
local rad, sin, cos = math.rad, math.sin, math.cos
local VERDES = { hex("#6f8a40"), hex("#7f9c48"), hex("#5e7a38"), hex("#94a24e") }
local FLORES = { hex("#ece6d4"), hex("#f0c02e"), hex("#a878c0") }

function GramaModelo.pode(p: Vector3): boolean
	return not RuasModelo.naRua(p, 0.8) and FechoModelo.dentro(p, 1) and not BairrosModelo.dentro(p, 0.6)
end

function GramaModelo.cela(cx: number, cz: number, quantas: number): { Moita }
	local s = (cx * 73856093 + cz * 19349663) % 2147483648
	local function r(a: number, b: number): number
		s = (s * 1103515 + 12345) % 2147483648
		return a + (b - a) * s / 2147483648
	end
	for _ = 1, 3 do r(0, 1) end
	local moitas: { Moita } = {}
	for _ = 1, quantas do
		local p = Vector3.new((cx + r(0, 1)) * GramaModelo.CELA, 0, (cz + r(0, 1)) * GramaModelo.CELA)
		local giro, e, tem = r(0, 6.28), r(0.75, 1.3), r(0, 1) < 0.07
		local cor, flor = VERDES[math.floor(r(1, 4.99))], FLORES[math.floor(r(1, 3.99))]
		if not GramaModelo.pode(p) then continue end
		local folhas: { Folha } = {}
		for k = 0, 2 do
			local a, t = giro + k * 2.09, rad(r(10, 30))
			local h = (if k == 0 then 1.15 else 0.8) * e
			if k == 2 and tem then -- em vez da terceira folha, uma flor na ponta da primeira
				local f = folhas[1]
				table.insert(folhas, { cf = f.cf * CFrame.new(0, f.s.Y / 2, 0), s = Vector3.new(0.34, 0.22, 0.34), c = flor })
				continue
			end
			local d = 0.12 + sin(t) * h / 2
			table.insert(folhas, {
				cf = CFrame.new(p.X + sin(a) * d, cos(t) * h / 2 - 0.05, p.Z + cos(a) * d) * CFrame.Angles(0, a, 0) * CFrame.Angles(t, 0, 0),
				s = Vector3.new(0.42 * e, h, 0.1), c = cor:Lerp(VERDES[k + 1], 0.35),
			})
		end
		table.insert(moitas, { p = p, folhas = folhas })
	end
	return moitas
end

return GramaModelo
