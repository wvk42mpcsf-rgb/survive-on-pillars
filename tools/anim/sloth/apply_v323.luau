-- apply_v323.luau <place.rbxl> [newdir|-] [--skip-missing] (Tab, Oct 18 2026): SOP Test v323 = SLOWER SLOTH + feet that slide far less.
-- Nguyen 1:16 PM Oct 18: "change his speed to match it if possible, if anything a sloth should be more slow than fast so u can change his speed".
--  * ServerScriptService.KitManager: ONE number, Sloth walkSpeedBonus 2 -> -4 (walk 16+2 = 18 -> 12). Sprint is the shared x22/16
--    multiplier (SOPSprint, untouched), so his sprint goes 24.75 -> 16.5. Jump (bonus 5 = 8.71 height), mass 0.9, Hibernate unchanged.
--  * ServerStorage.KitRigs.Sloth.Animate: walk + run anim ids -> the re-keyed longer-stride versions (uploaded by the owner, Approved),
--    run threshold 22/20.5 -> 14.7/13.7, playback walk = speed/12*2.0 and run = speed/16.5*1.6 (clamps 0.5/0.6..2.4), and the
--    groggy wake-up anim is cut short when he moves or jumps (bug: he glided along in the sit-up pose for 1.3 s).
-- Originals kept in ServerStorage.SOPv323_Removed (KitManager_v322, Sloth_Animate_v322). Nothing else changes.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local PATH = assert(process.args[1], "usage: lune run apply_v323.luau <place.rbxl> [newdir|-] [--skip-missing]")
local SKIP = false
for _, a in process.args do if a == "--skip-missing" then SKIP = true end end
local W = "/home/user/tab/tasks/bf834b25-7b82-4c98-9e6a-a81fb39ba5da/w/v323"
local OLD_AN = fs.readFile(W .. "/Sloth.Animate.v322.lua")
local NEW_AN = fs.readFile(W .. "/Sloth.Animate.v323.lua")
local OLDL = '	Sloth = {name = "Sloth", walkSpeedBonus = 2, jumpPowerBonus = 5, mass = 0.9}, -- lie down: immune, immobile'
local NEWL = '	Sloth = {name = "Sloth", walkSpeedBonus = -4, jumpPowerBonus = 5, mass = 0.9}, -- lie down: immune, immobile. v323 (Nguyen OK\'d Oct 18: "a sloth should be more slow than fast"): walk 12 (was +2 = 18), sprint 16.5'
local game = roblox.deserializePlace(fs.readFile(PATH))
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local function bail(msg) if SKIP then print("SKIP v323: " .. msg) process.exit(0) end print("ABORT " .. msg) process.exit(1) end
if SS:FindFirstChild("SOPv323_Removed") then bail("already applied (ServerStorage.SOPv323_Removed exists)") end
local km = SSS:FindFirstChild("KitManager")
if not km or not km:IsA("ModuleScript") then bail("ServerScriptService.KitManager missing") end
local src = km.Source
local s, e = string.find(src, OLDL, 1, true)
if not s then bail("KitManager Sloth line not the v322 one") end
if string.find(src, OLDL, e + 1, true) then bail("KitManager Sloth line found twice") end
local rig = SS:FindFirstChild("KitRigs") and SS.KitRigs:FindFirstChild("Sloth")
local an = rig and rig:FindFirstChild("Animate")
if not an or not an:IsA("LocalScript") then bail("KitRigs.Sloth.Animate missing") end
if an.Source ~= OLD_AN then bail("KitRigs.Sloth.Animate source is not the v322 one") end
local folder = roblox.Instance.new("Folder")
folder.Name = "SOPv323_Removed"
local k1 = km:Clone() k1.Name = "KitManager_v322" k1.Parent = folder
local k2 = an:Clone() k2.Name = "Sloth_Animate_v322" k2.Disabled = true k2.Parent = folder
km.Source = string.sub(src, 1, s - 1) .. NEWL .. string.sub(src, e + 1)
an.Source = NEW_AN
folder.Parent = SS
fs.writeFile(PATH, roblox.serializePlace(game))
print("APPLIED v323: Sloth walk 12 / sprint 16.5 + re-keyed walk/run + wake fix")
