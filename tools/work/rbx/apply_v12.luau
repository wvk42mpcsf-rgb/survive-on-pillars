-- apply_v12.luau (Tab, Oct 10 2026): the approved v4m shop look + its effects into TEST.rbxl (on top of v11 + shop backend).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local Instance = roblox.Instance
local P = "/home/user/tab/work/rbx/patch_shop/v12/"
local LEGACY = "/home/user/tab/work/rbx/patch_shop/ShopView.lua"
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
if not RS:FindFirstChild("ShopRewardGranted") then mk("RemoteEvent", "ShopRewardGranted", RS, nil) end
local shop = SG:FindFirstChild("ShopGui")
assert(shop, "ShopGui missing")
mk("ModuleScript", "ShopViewLegacy", shop, fs.readFile(LEGACY))
mk("ModuleScript", "ShopFX", shop, fs.readFile(P .. "ShopFX.lua"))
mk("ModuleScript", "ShopRewardFX", shop, fs.readFile(P .. "ShopRewardFX.lua"))
set(shop:FindFirstChild("ShopView"), "ShopView.lua")
for _, c in shop:GetChildren() do print("shop child", c.Name, c.ClassName) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
