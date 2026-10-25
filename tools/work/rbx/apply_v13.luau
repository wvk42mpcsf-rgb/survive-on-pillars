-- apply_v13.luau (Tab, Oct 10 2026): shop v13 on top of TEST = published v12.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local Instance = roblox.Instance
local P = "/home/user/tab/work/rbx/patch_shop/v13/"
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local RS = game:GetService("ReplicatedStorage"); local SSS = game:GetService("ServerScriptService"); local SG = game:GetService("StarterGui")
local function set(inst, file) assert(inst, file) inst.Source = fs.readFile(P .. file) print("set", inst:GetFullName()) end
local function mk(cls, name, parent, src)
	local old = parent:FindFirstChild(name) if old then old:Destroy() end
	local s = Instance.new(cls) s.Name = name if src then s.Source = src end s.Parent = parent print("created", s:GetFullName())
	return s
end
set(RS:FindFirstChild("ShopConfig"), "ShopConfig.lua")
set(RS:FindFirstChild("ShopService"), "ShopService.lua")
set(SSS:FindFirstChild("LeaderboardManager"), "LeaderboardManager.lua")
local gl = SSS:FindFirstChild("GlobalLuck"); assert(gl and gl.ClassName == "Script", "GlobalLuck script")
set(gl, "GlobalLuck.lua")
mk("ModuleScript", "GlobalLuckService", SSS, fs.readFile(P .. "GlobalLuckService.lua"))
if not RS:FindFirstChild("GlobalLuckEndsAt") then mk("NumberValue", "GlobalLuckEndsAt", RS, nil) end
local shop = SG:FindFirstChild("ShopGui"); assert(shop, "ShopGui missing")
mk("ModuleScript", "ShopHud", shop, fs.readFile(P .. "ShopHud.lua"))
set(shop:FindFirstChild("ShopView"), "ShopView.lua")
set(shop:FindFirstChild("ShopFX"), "ShopFX.lua")
set(shop:FindFirstChild("ShopRewardFX"), "ShopRewardFX.lua")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
