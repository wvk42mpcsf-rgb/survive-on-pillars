-- apply_savefix.luau (Tab, Oct 10 2026): save-wipe fix. TEST = v29 (= TEST-presavefix.rbxl).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local sss = game:GetService("ServerScriptService")
local dm = sss:FindFirstChild("DataManager")
assert(dm and dm:IsA("Script"), "no DataManager")
assert(dm.Source:find('GetDataStore%("SurviveOnPillars_PlayerData_v1"%)'), "unexpected DataManager")
local core = sss:FindFirstChild("DataSaveCore")
if not core then core = roblox.Instance.new("ModuleScript") core.Name = "DataSaveCore" core.Parent = sss end
core.Source = fs.readFile("/home/user/tab/work/rbx/patch_save/DataSaveCore.lua")
dm.Source = fs.readFile("/home/user/tab/work/rbx/patch_save/DataManager.lua")
print(core:GetFullName(), #core.Source, dm:GetFullName(), #dm.Source, dm.Disabled)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
