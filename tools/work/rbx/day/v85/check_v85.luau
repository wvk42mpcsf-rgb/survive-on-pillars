local fs=require("@lune/fs"); local luau=require("@lune/luau")
local src=fs.readFile("/home/user/tab/work/rbx/day/v85/CrosshairBuilder.lua")
print("compile", pcall(luau.compile, src))
-- mini harness: run with mocks for both flag values
local function run(flag)
  local built=0; local mouseIcon=nil
  local attrs={CrosshairEnabled=flag}
  local gui={Enabled=true}
  function gui:IsA(c) return c=="ScreenGui" end
  function gui:GetAttribute(k) return attrs[k] end
  function gui:GetChildren() return {} end
  function gui:GetPropertyChangedSignal() return {Connect=function() end} end
  local UIS=setmetatable({MouseEnabled=true, GetMouseLocation=function() return Vector2 and nil end},{__newindex=function(t,k,v) if k=="MouseIconEnabled" then mouseIcon=v end rawset(t,k,v) end})
  local env=setmetatable({
    game={GetService=function(_,n) if n=="UserInputService" then return UIS elseif n=="Players" then return {LocalPlayer={}} else return {RenderStepped={Connect=function() end}} end end},
    script={Parent=gui},
    Instance={new=function() built+=1 return setmetatable({},{__newindex=function(t,k,v) rawset(t,k,v) end}) end},
    Vector2={new=function() return {} end}, UDim2={fromScale=function() return {} end, fromOffset=function() return {} end},
    Color3={fromRGB=function() return {} end},
    Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function() return {} end}) end}),
    pcall=pcall, ipairs=ipairs, pairs=pairs, workspace={},
  },{__index=_G})
  local fn=luau.load(src,{environment=env})
  fn()
  return built, gui.Enabled, mouseIcon
end
print("flag=false -> instances built, gui.Enabled, MouseIconEnabled:", run(false))
print("flag=true  -> instances built, gui.Enabled, MouseIconEnabled:", run(true))
print("flag=nil   -> instances built, gui.Enabled, MouseIconEnabled:", run(nil))
