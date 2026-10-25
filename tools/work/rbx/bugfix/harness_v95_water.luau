-- harness_v95_water.luau [old|new]: REAL WaterDeath script. A lobby (not-in-round) player who lands in the water is quietly put back
-- on the lobby spawn: no "X drowned!" to everyone, no death. A round player still drowns exactly as before (message + death after 3 s).
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local M = require("./srvmock")
local V = roblox.Vector3
local MODE = process.args[1] or "new"
local SRC = fs.readFile("/home/user/tab/work/rbx/bugfix/v95/WaterDeath." .. MODE .. ".lua")
local game = M.world()
local RS, SSS, WS = game.ReplicatedStorage, game.ServerScriptService, game.Workspace
local ev = M.new("RemoteEvent"); ev.Name = "RoundUIEvent"; ev.Parent = RS
local lobby = M.new("Folder"); lobby.Name = "LobbyHub"; lobby.Parent = WS
local sp = M.new("SpawnLocation"); sp.Name = "LobbySpawn"; sp.CFrame = roblox.CFrame.new(200, 482, 0); sp.Parent = lobby
local mods = {}
local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
local swimMods = {}
stub("WaterImmune", { trySurvive = function() return false end })
stub("CombatUtil", { setMod = function(_, h, k) swimMods[k] = (swimMods[k] or 0) + 1 end, clearMod = function(_, h, k) swimMods[k] = (swimMods[k] or 0) - 1 end })
local lob, lobChar = M.player(game, "Lia", 1, V.new(200, 482, 0))
local rnd, rndChar = M.player(game, "Rex", 2, V.new(0, 30, 0))
rnd:SetAttribute("InRound", true)
local s = M.new("Script"); s.Name = "WaterDeath"; s.Parent = SSS
M.run(game, SRC, s, mods)
M.advance(0.5)
local function msgs() local t = {} for _, f in ipairs(rawget(ev, "__fired")) do if f[1] == "WaterDeath" then table.insert(t, f[2]) end end return t end
-- both fall into the water
lobChar.HumanoidRootPart.CFrame = roblox.CFrame.new(230, -2, 40)
rndChar.HumanoidRootPart.CFrame = roblox.CFrame.new(10, -2, 10)
M.advance(0.3)
local m1 = msgs()
local lobMsg, rexMsg = false, false
for _, t in ipairs(m1) do if t:find("Lia") then lobMsg = true end if t:find("Rex") then rexMsg = true end end
M.check(not lobMsg, "lobby player in the water: no \"Lia drowned!\" sent to everyone")
M.check(rexMsg, "round player in the water: \"Rex drowned!\" still sent (unchanged)")
local lp = lobChar.HumanoidRootPart.Position
M.check(lp.Y > 480 and math.abs(lp.X - 200) < 1 and math.abs(lp.Z) < 1, "lobby player is back on the lobby spawn (" .. tostring(lp) .. ")")
M.check(lob:GetAttribute("Drowning") == nil, "lobby player never marked Drowning")
M.advance(4)
M.check(lobChar.Humanoid.Health > 0, "lobby player is alive (no death = no stat / Necro / round change)")
M.check(rndChar.Humanoid.Health == 0, "round player drowned after the 3 s flail (unchanged)")
M.check(lob:GetAttribute("InRound") == nil and rnd:GetAttribute("InRound") == true, "InRound untouched by WaterDeath")
-- a player who was just eliminated (InRound false) and is mid-drown is NOT pulled out (drown already running)
local p3, c3 = M.player(game, "Kai", 3, V.new(0, 30, 0))
p3:SetAttribute("InRound", true)
c3.HumanoidRootPart.CFrame = roblox.CFrame.new(5, -2, 5)
M.advance(0.2)
p3:SetAttribute("InRound", false)
M.advance(4)
M.check(c3.Humanoid.Health == 0, "a drown that started in the round still finishes")
-- bots still drown instantly
local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
local b = M.character("Bot1", V.new(0, -2, 0), bots)
M.advance(0.3)
M.check(b.Humanoid.Health == 0, "bots in the water still drown instantly (unchanged)")
print("FAILS", M.fails)
