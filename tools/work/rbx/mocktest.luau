
local fs=require("@lune/fs"); local luau=require("@lune/luau"); local roblox=require("@lune/roblox")
local Vector2, UDim2, Enum = roblox.Vector2, roblox.UDim2, roblox.Enum
local function signal() local s={_c={}} function s:Connect(f) table.insert(self._c,f) return {Disconnect=function() end} end function s:Fire(...) for _,f in self._c do f(...) end end return s end
local function obj(props) props=props or {} local o=setmetatable(props,{}) 
  function o:GetPropertyChangedSignal() return signal() end
  return o end
local VP = Vector2.new(844,390)
local cam = obj({ViewportSize=VP})
local ws = obj({CurrentCamera=cam})
local attrs={}
local function mkInst(class)
  local i=obj({ClassName=class, Name=class, _attrs={}})
  function i:SetAttribute(k,v) self._attrs[k]=v end
  function i:GetAttribute(k) return self._attrs[k] end
  function i:FindFirstChild(n) return nil end
  function i:FindFirstChildOfClass(n) return nil end
  i.Event = signal()
  function i:Fire(...) self.Event:Fire(...) end
  i.AbsolutePosition=Vector2.new(0,-58); i.AbsoluteSize=Vector2.new(844,390)
  return i
end
local pg = mkInst("PlayerGui")
local lp = mkInst("Player"); function lp:FindFirstChildOfClass(c) if c=="PlayerGui" then return pg end end
local services = {
  Players = {LocalPlayer=lp},
  UserInputService = obj({TouchEnabled=true, MouseEnabled=false, GamepadEnabled=false, GetLastInputType=function() return Enum.UserInputType.Touch end}),
  GuiService = obj({IsTenFootInterface=function() return false end, GetGuiInset=function() return Vector2.new(0,58), Vector2.new(0,0) end, SelectedObject=nil}),
  RunService = {IsClient=function() return true end},
}
local env = {
  game = {GetService=function(_,n) return services[n] end},
  workspace = ws,
  Instance = {new=function(c) return mkInst(c) end},
  task = {delay=function() end, spawn=function(f,...) f(...) end, defer=function(f,...) f(...) end},
  Vector2=Vector2, UDim2=UDim2, Enum=Enum, math=math, table=table, string=string, pcall=pcall, tostring=tostring, ipairs=ipairs, pairs=pairs, setmetatable=setmetatable, print=print, type=type,
}
local src=fs.readFile("/home/user/tab/work/rbx/patch/NEW.ReplicatedStorage.DeviceProfile.lua")
local fn=luau.load(src,{environment=env})
local DP=fn()
print("device",DP.Device,"hud",DP.HudScale,"touch",DP.TouchSize,"inset",DP.TopInset)
print("BP factor",DP.panelFactor(1180,660),"offY",DP.panelOffsetY(660,DP.panelFactor(1180,660),{AbsolutePosition=Vector2.new(0,-58),AbsoluteSize=Vector2.new(844,369)}))
local p,s,real=DP.jumpRect() print("jump",p,s,real)
local fr=mkInst("Frame") local sc=DP.hud(fr,0.85) print("hud scale obj", sc and sc.Scale)
DP._schedule()
-- iPad
VP=Vector2.new(1180,820); cam.ViewportSize=VP
-- recompute by re-running module
local DP2=luau.load(src,{environment=env})()
print("ipad",DP2.Device,DP2.HudScale,DP2.panelFactor(1180,660))
services.UserInputService.TouchEnabled=false services.UserInputService.MouseEnabled=true cam.ViewportSize=Vector2.new(1920,1080)
local DP3=luau.load(src,{environment=env})() print("pc",DP3.Device,DP3.HudScale,DP3.panelFactor(1180,660), DP3.panelOffsetY(660,1))
services.GuiService.IsTenFootInterface=function() return true end services.UserInputService.MouseEnabled=false
local DP4=luau.load(src,{environment=env})() print("console",DP4.Device,DP4.HudScale,DP4.panelFactor(1180,660))

-- v8 checks (panelFit / gui lookup)
cam.ViewportSize=Vector2.new(844,390); services.UserInputService.TouchEnabled=true; services.UserInputService.MouseEnabled=false
services.GuiService.IsTenFootInterface=function() return false end
local D=luau.load(src,{environment=env})()
D.Safe={Left=47,Top=0,Right=47,Bottom=21}
for _,t in {{"shop",980,660,340},{"bless",920,580,438},{"inv",660,500,300,820},{"bp",1180,660}} do
  local f,H,W=D.panelFit(t[2],t[3],t[4],t[5]) print("phone",t[1],"old",string.format("%.3f",D.panelFactor(t[2],t[3])),"new",string.format("%.3f",f),"W",W,"H",H,"onscreen",math.floor(W*f),math.floor(H*f))
end
local fakePg={GetChildren=function() return {{Name="ControlSystem",IsA=function(_,c) return c=="LocalScript" end},{Name="ControlSystem",IsA=function(_,c) return c=="LayerCollector" or c=="ScreenGui" end, tag="gui"}} end}
print("gui lookup picks ScreenGui:", D.gui(fakePg,"ControlSystem").tag)
cam.ViewportSize=Vector2.new(1180,820)
local T=luau.load(src,{environment=env})()
print("ipad", T.Device, "shop", T.panelFit(980,660,340), "bp", T.panelFit(1180,660))
cam.ViewportSize=Vector2.new(1024,768)
local T2=luau.load(src,{environment=env})()
print("ipad1024", T2.Device, "shop", T2.panelFit(980,660,340), "bp", T2.panelFit(1180,660))
