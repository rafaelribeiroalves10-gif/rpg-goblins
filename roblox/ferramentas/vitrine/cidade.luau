local function mat(m) if m == nil then return "SmoothPlastic" end local s = tostring(m) return (s:gsub("^Mat%.", "")) end
local C = REQ("CidadeModelo")
local res = {}
local function R(cx, cz, w, d) table.insert(res, { x0 = cx - w/2, z0 = cz - d/2, x1 = cx + w/2, z1 = cz + d/2 }) end
R(0,-79.5,30,22); R(-62,-132,28,22); R(0,-140,32,26); R(66,-136,36,28)
R(210+19.5,-150+4,114,56); R(181-2.5,-25-4,188,42); R(-215+2,-187.5+16,126,107)
R(30,-30,24,24); R(-34,-96,24,24); R(133,90,24,24); R(-30,-86,8,8)
R(0,330-26,284,256); R(340+510,-55,1020,135); R(-130,-75,20,430)
local pl = C.planta(res)
local m = C.montar(pl)
local out = {}
for _, L in { m.solido, m.visual } do
  for _, b in L do
    if b.o.X > -200 and b.o.X < 200 and b.o.Z > -260 and b.o.Z < 260 then
      table.insert(out, string.format('{"o":[%s,%s,%s],"s":[%s,%s,%s],"c":"%s","m":"%s"%s}', num(b.o.X),num(b.o.Y),num(b.o.Z),num(b.s.X),num(b.s.Y),num(b.s.Z), toHex(b.c), mat(b.mat), if b.sobe then ',"sobe":"'..b.sobe..'"' else ""))
    end
  end
end
print('['..table.concat(out, ",")..']')
