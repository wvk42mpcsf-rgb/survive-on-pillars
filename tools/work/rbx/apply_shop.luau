-- apply_shop.luau (Tab, Oct 10 2026): shop BACKEND + swappable view. Run on a clean v11 copy.
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local Instance=roblox.Instance
local P="/home/user/tab/work/rbx/patch_shop/"
local FILE="/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game=roblox.deserializePlace(fs.readFile(FILE))
local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService"); local SS=game:GetService("ServerStorage")
local SG=game:GetService("StarterGui")
local function set(inst, file) assert(inst, file) inst.Source=fs.readFile(P..file) print("set", inst:GetFullName()) end
local function mk(cls, name, parent, file)
	local old=parent:FindFirstChild(name) if old then old:Destroy() end
	local s=Instance.new(cls) s.Name=name if file then s.Source=fs.readFile(P..file) end s.Parent=parent print("created", s:GetFullName())
	return s
end
-- config + client wiring
mk("ModuleScript","ShopConfig",RS,"ShopConfig.lua")
set(RS:FindFirstChild("ShopProducts"), "ShopProducts.lua")
mk("ModuleScript","ShopService",RS,"ShopService.lua")
if not RS:FindFirstChild("RedeemCode") then mk("RemoteFunction","RedeemCode",RS,nil) end
-- server
set(SSS:FindFirstChild("KitHandler"), "KitHandler.lua")
set(SSS:FindFirstChild("DataManager"), "DataManager.lua")
set(SSS:FindFirstChild("LeaderboardManager"), "LeaderboardManager.lua")
mk("Script","GlobalLuck",SSS,"GlobalLuck.lua")
mk("Script","CodesServer",SSS,"CodesServer.lua")
mk("ModuleScript","ShopCodes",SS,"ShopCodes.lua")
-- client
set(SG:FindFirstChild("RollUI"):FindFirstChild("Builder"), "RollUI.Builder.lua")
set(SG:FindFirstChild("HUD"):FindFirstChild("LobbyHUDVisibility"), "LobbyHUDVisibility.lua")
local shop=SG:FindFirstChild("ShopGui")
set(shop:FindFirstChild("ShopController"), "ShopController.lua")
mk("ModuleScript","ShopView",shop,"ShopView.lua")
for _,c in shop:GetChildren() do print("shop child", c.Name, c.ClassName) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
