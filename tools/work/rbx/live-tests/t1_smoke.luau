
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local SS=game:GetService("ServerStorage")
local SG=game:GetService("StarterGui")
local RunService=game:GetService("RunService")
print("PlaceVersion", game.PlaceVersion, "PlaceId", game.PlaceId, "GameId", game.GameId, "JobId", game.JobId)
print("IsServer", RunService:IsServer(), "IsStudio", RunService:IsStudio(), "IsRunning", RunService:IsRunning())
print("players", #game:GetService("Players"):GetPlayers())
local function find(name)
  for _,d in ipairs(game:GetDescendants()) do
    if d.Name==name and d:IsA("LuaSourceContainer") then return d end
  end
end
for _,n in ipairs({"GlobalLuckService","GlobalLuck","ShopService","ShopConfig","ShopProducts","KitHandler","RoundSystem","LeaderboardManager","ShopView","ShopController","ShopHud","ShopFX","ShopRewardFX","LobbyHUDVisibility","DataManager","CodesServer"}) do
  local d=find(n)
  print("script", n, d and (d.ClassName.." @ "..d:GetFullName()) or "MISSING", d and d:IsA("BaseScript") and ("Enabled="..tostring(d.Enabled)) or "")
end
print("RS.GlobalLuckEndsAt", RS:FindFirstChild("GlobalLuckEndsAt") and RS.GlobalLuckEndsAt.ClassName, RS:FindFirstChild("GlobalLuckEndsAt") and RS.GlobalLuckEndsAt.Value)
print("RS.ShopRewardGranted", RS:FindFirstChild("ShopRewardGranted") and RS.ShopRewardGranted.ClassName)
print("workspace attr GlobalLuck2x", workspace:GetAttribute("GlobalLuck2x"), "GlobalLuckEndsAt", workspace:GetAttribute("GlobalLuckEndsAt"), "GlobalLuckOwner", workspace:GetAttribute("GlobalLuckOwner"))
local gl2=workspace:FindFirstChild("GlobalLuck2x"); print("workspace.GlobalLuck2x child", gl2 and gl2.ClassName, gl2 and gl2:IsA("ValueBase") and gl2.Value)
local ok,cfg=pcall(require, RS:WaitForChild("ShopConfig",5))
print("require ShopConfig", ok, ok and "" or cfg)
if ok then
  print("PreviewIgnoreOwnership", cfg.PreviewIgnoreOwnership, "LobbyOnly", cfg.LobbyOnly)
  local g=cfg.GlobalLuck
  if g then for k,v in pairs(g) do print("GlobalLuck."..tostring(k), v) end end
  local hide=cfg.HideHudWhenOpen; if hide then print("HideHudWhenOpen", table.concat(hide, ", ")) end
  local p = cfg.Products and cfg.Products.Global2xLuck1h
  if p then for k,v in pairs(p) do print("Products.Global2xLuck1h."..tostring(k), v) end end
  if cfg.getByProductId then local e=cfg:getByProductId(3717583297); print("getByProductId(3717583297)", e and e.key, e and e.def and e.def.type, e and e.def and e.def.seconds) end
end
local ok2,gls=pcall(require, SSS:FindFirstChild("GlobalLuckService"))
print("require GlobalLuckService", ok2, ok2 and ("endsAt="..tostring(gls.endsAt).." active="..tostring(gls.active())) or gls)
print("now", DateTime.now().UnixTimestamp, "ServerTimeNow", workspace:GetServerTimeNow())
-- startup log history
local hist=game:GetService("LogService"):GetLogHistory()
print("LOGHISTORY count", #hist)
for i,m in ipairs(hist) do
  if i>400 then break end
  print("LOG", tostring(m.messageType), m.timestamp, m.message)
end
return game.PlaceVersion
