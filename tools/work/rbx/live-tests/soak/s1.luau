-- soak_bots.luau (Tab, day shift Oct 11 2026): live bot soak on SOP Test inside a Luau execution task.
-- Execution tasks don't run the place's Scripts (no RoundSystem), so this drives the bot side of a round itself:
-- the REAL BotManager + BotAI (+ BotBackpack/BotNames/BotAvatars) fill the 8 outer pillars, fight, and fall; a bot whose
-- root drops below the water line counts as out and is removed (stands in for WaterDeath). Engine errors/warnings tallied.
local ROUNDS, ROUND_SECS = 1, 40
local SSS = game:GetService("ServerScriptService")
local errs, warns = {}, {}
game:GetService("ScriptContext").Error:Connect(function(m, tb, s) table.insert(errs, tostring(m) .. " @" .. tostring(s and s:GetFullName())) end)
game:GetService("LogService").MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageWarning then table.insert(warns, m) end end)
print("PlaceVersion", game.PlaceVersion)
local okBM, BM = pcall(require, SSS:WaitForChild("BotManager", 10))
if not okBM then print("BotManager require failed", BM) return -1 end
local WATER_Y = -3
local totals = { rounds = 0, bots = 0, out = 0, survivors = 0, winners = 0, draws = 0 }
for r = 1, ROUNDS do
	local t0 = os.clock()
	local okF, created = pcall(function() return BM:fillEmptyPillars({}) end)
	if not okF then print("round", r, "fill failed", created) break end
	local fillSecs = os.clock() - t0
	local startPos = {}
	for _, b in ipairs(created) do local rt = b:FindFirstChild("HumanoidRootPart") if rt then startPos[b] = rt.Position end end
	pcall(function() BM:startBots() end)
	local out, moved = 0, 0
	local t1 = os.clock()
	while os.clock() - t1 < ROUND_SECS do
		task.wait(0.25)
		local alive = 0
		for _, b in ipairs(BM:getBots()) do
			local rt = b:FindFirstChild("HumanoidRootPart")
			local hum = b:FindFirstChildOfClass("Humanoid")
			if rt and hum and hum.Health > 0 then
				if rt.Position.Y < WATER_Y then
					out += 1
					b:Destroy()
				else
					alive += 1
				end
			end
		end
		if alive <= 1 then break end
	end
	for b, p in pairs(startPos) do
		local rt = b.Parent and b:FindFirstChild("HumanoidRootPart")
		if rt and (rt.Position - p).Magnitude > 4 then moved += 1 end
	end
	local alive = #BM:getBots()
	totals.rounds += 1 totals.bots += #created totals.out += out totals.survivors += alive
	if alive == 1 then totals.winners += 1 else totals.draws += 1 end
	print(string.format("round %d: bots %d (fill %.1fs), knocked out %d, still standing %d, moved %d, %.0fs, errors so far %d, warnings %d",
		r, #created, fillSecs, out, alive, moved, os.clock() - t1, #errs, #warns))
	pcall(function() BM:clearBots() end)
	task.wait(1)
end
print(string.format("TOTAL rounds %d bots %d out %d survivors %d one-winner %d draw %d | errors %d warnings %d",
	totals.rounds, totals.bots, totals.out, totals.survivors, totals.winners, totals.draws, #errs, #warns))
local seen = {}
for _, e in ipairs(errs) do local k = string.sub(e, 1, 160) if not seen[k] then seen[k] = 0 end seen[k] += 1 end
for k, n in pairs(seen) do print("ERR x" .. n, k) end
local seenW = {}
for _, e in ipairs(warns) do local k = string.sub(e, 1, 160) if not seenW[k] then seenW[k] = 0 end seenW[k] += 1 end
for k, n in pairs(seenW) do print("WARN x" .. n, k) end
return #errs
