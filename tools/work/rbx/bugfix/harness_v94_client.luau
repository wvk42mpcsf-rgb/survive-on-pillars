-- harness_v94_client.luau [old|new]: the three small client fixes, run as the REAL LocalScripts in srvmock.
local fs = require("@lune/fs"); local process = require("@lune/process"); local roblox = require("@lune/roblox")
local M = require("./srvmock")
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v94/"
local function world()
	local game = M.world()
	local ev = M.new("RemoteEvent"); ev.Name = "RoundUIEvent"; ev.Parent = game.ReplicatedStorage; ev.OnClientEvent = M.Signal()
	local sam = M.player(game, "Sam", 1, roblox.Vector3.new(0, 100, 0))
	local head = M.new("Part"); head.Name = "Head"; head.Parent = sam.Character
	local other = M.player(game, "Sam_Gamer2", 2, roblox.Vector3.new(50, 100, 0))
	local h2 = M.new("Part"); h2.Name = "Head"; h2.Parent = other.Character
	game.Players.LocalPlayer = sam
	return game, ev, sam, other
end
local function partsIn(ws) local n = 0 for _, c in ipairs(ws:GetChildren()) do if c.ClassName == "Part" then n += 1 end end return n end
-- 1) confetti only for the real winner
do
	local game, ev, sam = world()
	local s = M.new("LocalScript"); s.Parent = game.StarterGui
	M.run(game, fs.readFile(B .. "CelebrationParticles." .. MODE .. ".lua"), s, {})
	local before = partsIn(game.Workspace)
	ev.OnClientEvent:Fire("Winner", "Sam_Gamer2 won the round!")
	M.check(partsIn(game.Workspace) == before, "confetti: someone ELSE (Sam_Gamer2) won -> no confetti for Sam")
	ev.OnClientEvent:Fire("Winner", "Sam won the round!")
	M.check(partsIn(game.Workspace) == before + 20, "confetti: Sam won -> Sam's confetti")
end
-- 2) death marker on the eliminated player, not on a living one with a shorter name
do
	local game, ev, sam, other = world()
	local s = M.new("LocalScript"); s.Parent = game.StarterGui
	M.run(game, fs.readFile(B .. "DeathMarker." .. MODE .. ".lua"), s, {})
	ev.OnClientEvent:Fire("KillFeed", "Sam_Gamer2 was eliminated! ")
	local marker
	for _, c in ipairs(game.Workspace:GetChildren()) do if c.ClassName == "Part" then marker = c end end
	M.check(marker ~= nil and math.abs(marker.CFrame.Position.X - 50) < 0.1, "death marker: on Sam_Gamer2 (x=50), not on living Sam (x=0)")
end
-- 3) floating texts stack instead of overlapping
do
	local game, ev, sam = world()
	local s = M.new("LocalScript"); s.Parent = game.StarterGui
	M.run(game, fs.readFile(B .. "FloatingText." .. MODE .. ".lua"), s, {})
	for i = 1, 3 do ev.OnClientEvent:Fire("KillFeed", "Bot" .. i .. " was eliminated! ") end
	local ys = {}
	for _, c in ipairs(sam.Character.Head:GetChildren()) do if c.ClassName == "BillboardGui" then ys[c.StudsOffset.Y] = true end end
	local n = 0 for _ in pairs(ys) do n += 1 end
	M.check(n == 3, "floating text: 3 eliminations at once sit at 3 different heights (got " .. n .. ")")
	M.advance(3)
	local left = 0 for _, c in ipairs(sam.Character.Head:GetChildren()) do if c.ClassName == "BillboardGui" then left += 1 end end
	M.check(left == 0, "floating text: all cleaned up after 2.5 s")
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 300)) end
