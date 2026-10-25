local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local g=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local P="/home/user/tab/work/rbx/patch_shop/v14/"
local map={ ["ReplicatedStorage.ShopConfig"]="ShopConfig.lua", ["ReplicatedStorage.ShopService"]="ShopService.lua", ["ServerScriptService.LeaderboardManager"]="LeaderboardManager.lua",
 ["ServerScriptService.GlobalLuck"]="GlobalLuck.lua", ["ServerScriptService.GlobalLuckService"]="GlobalLuckService.lua", ["StarterGui.ShopGui.ShopHud"]="ShopHud.lua",
 ["StarterGui.ShopGui.ShopView"]="ShopView.lua", ["StarterGui.ShopGui.ShopFX"]="ShopFX.lua", ["StarterGui.ShopGui.ShopRewardFX"]="ShopRewardFX.lua" }
for _,d in g:GetDescendants() do if d:IsA("LuaSourceContainer") and map[d:GetFullName()] then print(d.Source==fs.readFile(P..map[d:GetFullName()]) and "same" or "DIFF", d:GetFullName(), d.ClassName) end end
