local V = {}
V.__index = V
local function v3(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0}, V) end
V.__add=function(a,b) return v3(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
V.__sub=function(a,b) return v3(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
V.__div=function(a,b) if type(b)=="number" then return v3(a.X/b,a.Y/b,a.Z/b) end return v3(a.X/b.X,a.Y/b.Y,a.Z/b.Z) end
V.__mul=function(a,b) if type(b)=="number" then return v3(a.X*b,a.Y*b,a.Z*b) end return v3(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
Vector3={new=v3}
local C={} C.__index=C
local function c3(r,g,b) return setmetatable({R=r,G=g,B=b},C) end
function C:Lerp(o,t) return c3(self.R+(o.R-self.R)*t,self.G+(o.G-self.G)*t,self.B+(o.B-self.B)*t) end
Color3={new=c3,fromHex=function(h) assert(type(h)=="string" and #h==7,"hex ruim: "..tostring(h)) return c3(tonumber(h:sub(2,3),16)/255,tonumber(h:sub(4,5),16)/255,tonumber(h:sub(6,7),16)/255) end}
Enum={Material=setmetatable({},{__index=function(_,k) return "Mat."..k end})}
