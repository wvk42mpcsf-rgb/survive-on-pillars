-- apply_v322.luau <place.rbxl> [newdir|-] [--skip-missing] (Tab, Oct 18 2026): SOP Test v322 = custom SLOTH animations
-- (Nguyen 12:06 PM Oct 18: "For sloth, all the animations should be like lazy and sluggish ... then import it in the game").
-- Only ServerStorage.KitRigs.Sloth.Animate (the Sloth morph's own R6 Animate, new in v321) changes:
--  * its default animation table gets our 6 uploaded R6 animations (idle 4:1 lazy yawn, walk, run, jump, fall) and the
--    5 config StringValues that would override them (idle/walk/run/jump/fall) are taken off the live Animate,
--  * its source gets: run anim while sprinting (speed > 22, back to walk < 20.5), walk/run playback scaled to the real speed,
--    and Sloth's Hibernate blessing anim (flop onto pillow, sleep loop, wake) driven by the player's SlothImmune attribute (read only).
-- Original Animate kept as ServerStorage.SOPv322_Removed.Sloth_Animate_v321. No other instance or script changes. Looks only.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local PATH = assert(process.args[1], "usage: lune run apply_v322.luau <place.rbxl> [newdir|-] [--skip-missing]")
local SKIP = false
for _, a in process.args do if a == "--skip-missing" then SKIP = true end end
local W = "/home/user/tab/tasks/bf834b25-7b82-4c98-9e6a-a81fb39ba5da/w/v322"
local OLD = fs.readFile(W .. "/Sloth.Animate.v321.lua")
local NEW = fs.readFile(W .. "/Sloth.Animate.v322.lua")
local game = roblox.deserializePlace(fs.readFile(PATH))
local SS = game:GetService("ServerStorage")
local function bail(msg) if SKIP then print("SKIP v322: " .. msg) process.exit(0) end print("ABORT " .. msg) process.exit(1) end
if SS:FindFirstChild("SOPv322_Removed") then bail("already applied (ServerStorage.SOPv322_Removed exists)") end
local KR = SS:FindFirstChild("KitRigs")
local rig = KR and KR:FindFirstChild("Sloth")
if not rig then bail("no ServerStorage.KitRigs.Sloth (v321 not applied)") end
local an = rig:FindFirstChild("Animate")
if not an or not an:IsA("LocalScript") then bail("KitRigs.Sloth.Animate missing") end
if an.Source ~= OLD then bail("KitRigs.Sloth.Animate source is not the v321 one") end
local CFGS = { "idle", "walk", "run", "jump", "fall" }
for _, cfg in CFGS do if not an:FindFirstChild(cfg) then bail("Animate." .. cfg .. " missing") end end
local folder = roblox.Instance.new("Folder")
folder.Name = "SOPv322_Removed"
local keep = an:Clone()
keep.Name = "Sloth_Animate_v321"
keep.Disabled = true
keep.Parent = folder
-- the 5 config StringValues (idle/walk/run/jump/fall) leave the live Animate so its in-source Sloth defaults play
-- (Lune cannot write Animation.AnimationId reliably); the originals stay inside the kept copy above.
for _, cfg in CFGS do an[cfg]:Destroy() print("v322 removed Animate." .. cfg .. " config (kept in SOPv322_Removed.Sloth_Animate_v321)") end
an.Source = NEW
folder.Parent = SS
fs.writeFile(PATH, roblox.serializePlace(game))
print("APPLIED v322: Sloth custom animations in KitRigs.Sloth.Animate")
