# junta o shim + módulos de src/shared (require(script.Parent.X) -> REQ("X")) + o principal, para o luau CLI
import re,sys,os
AQUI=os.path.dirname(os.path.abspath(__file__))
SH=os.path.join(AQUI,'..','..','src','shared')+'/'
def mod(nome):
    s=open(SH+nome+'.luau').read()
    s=re.sub(r'require\(script\.Parent\.(\w+)\)',r'REQ("\1")',s)
    s=re.sub(r'^export type',r'type',s,flags=re.M)
    s=s.replace('--!strict','')
    return 'MODS["%s"]=function()\n%s\nend\n'%(nome,s)
shim=open(os.path.join(AQUI,'shim.luau')).read()
extra='''
local function toHex(c) local f=function(v) return string.format("%02x", math.clamp(math.floor(v*255+0.5),0,255)) end return "#"..f(c.R)..f(c.G)..f(c.B) end
local function num(v) return (string.format("%.3f", v):gsub("0+$",""):gsub("%.$","")) end
do local mt=getmetatable(Vector3.new(0,0,0)) mt.__unm=function(a) return Vector3.new(-a.X,-a.Y,-a.Z) end end
Vector3.xAxis=Vector3.new(1,0,0) Vector3.yAxis=Vector3.new(0,1,0) Vector3.zAxis=Vector3.new(0,0,1) Vector3.zero=Vector3.new(0,0,0) Vector3.one=Vector3.new(1,1,1)
do local W={} W.__index=W
 local function v2(x,y) return setmetatable({X=x or 0,Y=y or 0},W) end
 W.__add=function(a,b) return v2(a.X+b.X,a.Y+b.Y) end W.__sub=function(a,b) return v2(a.X-b.X,a.Y-b.Y) end
 W.__mul=function(a,b) if type(b)=="number" then return v2(a.X*b,a.Y*b) end return v2(a.X*b.X,a.Y*b.Y) end
 W.__unm=function(a) return v2(-a.X,-a.Y) end
 function W:Dot(o) return self.X*o.X+self.Y*o.Y end
 Vector2={new=v2,zero=v2(0,0)} end
do local mt=getmetatable(Vector3.new(0,0,0))
 local metodos={Min=function(a,b) return Vector3.new(math.min(a.X,b.X),math.min(a.Y,b.Y),math.min(a.Z,b.Z)) end,
  Max=function(a,b) return Vector3.new(math.max(a.X,b.X),math.max(a.Y,b.Y),math.max(a.Z,b.Z)) end,
  Cross=function(a,b) return Vector3.new(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end,
  Dot=function(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end,
  Lerp=function(a,b,t) return Vector3.new(a.X+(b.X-a.X)*t,a.Y+(b.Y-a.Y)*t,a.Z+(b.Z-a.Z)*t) end}
 mt.__index=function(v,k) if k=="Magnitude" then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) elseif k=="Unit" then local m=math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) return Vector3.new(v.X/m,v.Y/m,v.Z/m) end return metodos[k] end end
-- CFrame mínimo (posição + matriz 3x3 por colunas X, Y, Z), só o que o PorteModelo usa
do local F={} F.__index=function(c,k) if k=="Position" then return rawget(c,"p") end return F[k] end
 local function cf(p,x,y,z) return setmetatable({p=p,x=x,y=y,z=z},F) end
 local function rot(c,v) return c.x*v.X+c.y*v.Y+c.z*v.Z end
 F.__mul=function(a,b) if b.X then return a.p+rot(a,b) end return cf(a.p+rot(a,b.p),rot(a,b.x),rot(a,b.y),rot(a,b.z)) end
 function F:GetComponents() local p,x,y,z=self.p,self.x,self.y,self.z return p.X,p.Y,p.Z,x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z end
 function F:Inverse() local x,y,z,p=self.x,self.y,self.z,self.p local r=cf(Vector3.new(0,0,0),Vector3.new(x.X,y.X,z.X),Vector3.new(x.Y,y.Y,z.Y),Vector3.new(x.Z,y.Z,z.Z)) return cf(rot(r,Vector3.new(-p.X,-p.Y,-p.Z)),r.x,r.y,r.z) end
 CFrame={new=function(a,b,c) local p=type(a)=="table" and a or Vector3.new(a or 0,b or 0,c or 0) return cf(p,Vector3.new(1,0,0),Vector3.new(0,1,0),Vector3.new(0,0,1)) end,
  fromMatrix=function(p,x,y,z) z=z or x:Cross(y) return cf(p,x,y,z) end}
 CFrame.Angles=function(a,b,c) local ca,sa,cb,sb,cc,sc=math.cos(a),math.sin(a),math.cos(b),math.sin(b),math.cos(c),math.sin(c)
  local X=cf(Vector3.new(),Vector3.new(1,0,0),Vector3.new(0,ca,sa),Vector3.new(0,-sa,ca)) local Y=cf(Vector3.new(),Vector3.new(cb,0,-sb),Vector3.new(0,1,0),Vector3.new(sb,0,cb)) local Z=cf(Vector3.new(),Vector3.new(cc,sc,0),Vector3.new(-sc,cc,0),Vector3.new(0,0,1)) return X*Y*Z end
 CFrame.identity=CFrame.new() end
MODS={} local CACHE={}
function REQ(n) if CACHE[n]==nil then CACHE[n]=MODS[n]() end return CACHE[n] end
'''
nomes=sys.argv[2].split(',')
out=shim+extra+''.join(mod(n) for n in nomes)+open(sys.argv[1]).read()
open(os.path.join(AQUI,'bundle.luau'),'w').write(out)
