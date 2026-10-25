-- harness_n74_lb.luau [new|old]: name lookups + leaderboard writes per 5 minutes, REAL LeaderboardManager in srvmock
local fs = require("@lune/fs"); local process = require("@lune/process")
local M = require("../bugfix/srvmock")
local roblox = require("@lune/roblox")
local MODE = process.args[1] or "new"
local SRC = fs.readFile("/home/user/tab/work/rbx/night/v74/" .. (MODE == "new" and "new" or "old") .. "/LeaderboardManager.lua")
local game = M.world()
local SSS, RS, WS = game.ServerScriptService, game.ReplicatedStorage, game.Workspace
local nameCalls, writes = 0, 0
game.Players.GetNameFromUserIdAsync = function(_, id) nameCalls += 1 M.task.wait(0.05) return "U" .. id end
local function ods()
	local d = {}
	return { SetAsync = function(_, k, v) writes += 1 d[k] = v end,
		GetSortedAsync = function() local list = {} for i = 1, 10 do table.insert(list, { key = tostring(1000 + i), value = 100 - i }) end
			return { GetCurrentPage = function() return list end } end }
end
game.DataStoreService.GetOrderedDataStore = function() return ods() end
local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) end
stub(RS, "ShopProducts", { getByProductId = function() return nil end, getByGamePassId = function() return nil end })
stub(SSS, "ServerUtil", {})
local rs = M.new("BindableEvent"); rs.Name = "RollSpent"; rs.Parent = SSS
game.MarketplaceService.PromptGamePassPurchaseFinished = M.Signal()
local hub = M.new("Model"); hub.Name = "LeaderboardHub"; hub.Parent = WS
for _, bn in ipairs({ "Leaderboard_MostRolls", "Leaderboard_MostWins", "Leaderboard_MostRobux" }) do
	local b = M.new("Model"); b.Name = bn; b.Parent = hub
	local d = M.new("Part"); d.Name = "DisplayBoard"; d.Parent = b
	local ui = M.new("SurfaceGui"); ui.Name = "UI"; ui.Parent = d
	local list = M.new("Frame"); list.Name = "List"; list.Parent = ui
	for i = 1, 10 do local r = M.new("Frame"); r.Name = "Row_" .. i; r.Parent = list
		local pn = M.new("TextLabel"); pn.Name = "PlayerName"; pn.Parent = r; local v = M.new("TextLabel"); v.Name = "Value"; v.Parent = r end
end
local players = {}
for i = 1, 8 do local p = M.player(game, "P" .. i, 2000 + i, roblox.Vector3.new(0, 480, 0)) p:SetAttribute("TotalRolls", 50 + i) table.insert(players, p)
	local ls = M.new("Folder"); ls.Name = "leaderstats"; ls.Parent = p; local w = M.new("IntValue"); w.Name = "Wins"; w.Value = 3; w.Parent = ls end
local h = M.new("Script"); h.Name = "LeaderboardManager"; h.Parent = SSS
M.run(game, SRC, h, {})
M.advance(300)
local row = hub.Leaderboard_MostRolls.DisplayBoard.UI.List.Row_1
print(MODE, "5 min: name lookups", nameCalls, "board writes", writes, "row1", row.PlayerName.Text)
M.check(row.PlayerName.Text == "U1001", "board still shows the right name")
if MODE == "new" then M.check(nameCalls <= 30, "name lookups <= 30 (" .. nameCalls .. ")") M.check(writes <= 16, "board writes <= 16 (" .. writes .. ")") end
print(MODE, "FAILS", M.fails, "ERRORS", #M.errors)
