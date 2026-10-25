local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local M = require("../bugfix/srvmock")
local MODE = process.args[1] or "new"
local SRC = fs.readFile("/home/user/tab/work/rbx/night/v74/" .. MODE .. "/AirWalk.lua")
local game = M.world()
local km = M.new("ModuleScript"); km.Name = "KitManager"; km.Parent = game.ServerScriptService
rawset(km, "__stub", { getKitName = function() return "Keyboard Warrior" end })
local p = M.player(game, "KW", 1, roblox.Vector3.new(0, 100, 0))
local h = M.new("Script"); h.Name = "AirWalk"; h.Parent = game.ServerScriptService
local env, req = M.run(game, SRC, h, {})
local writes = 0
p:GetAttributeChangedSignal("AirMeter"):Connect(function() writes += 1 end)
p:SetAttribute("AirMeter", 0) writes = 0
for i = 1, 60 * 8 do M.advance(1 / 60) game.RunService.Heartbeat:Fire(1 / 60) end
print(MODE, "AirMeter writes during an 8 s refill:", writes, "final", p:GetAttribute("AirMeter"))
M.check(p:GetAttribute("AirMeter") == 4, "meter refills to full (4)")
if MODE == "new" then M.check(writes <= 100, "<= 100 writes (" .. writes .. ")") end
print(MODE, "FAILS", M.fails, "ERRORS", #M.errors)
