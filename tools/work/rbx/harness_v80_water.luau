-- harness_v80_water.luau <old|new>: WaterRisingEffects re-run on respawn after dying in the rising water
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local MODE = process.args[1] or "new"
L.setup({ vp = roblox.Vector2.new(844, 390), touch = true, mouse = false, attrs = { InRound = true } })
local D = "/home/user/tab/work/rbx/day/v80/" .. MODE .. "/"
local RS = L.game:GetService("ReplicatedStorage")
if not RS:FindFirstChild("RoundUIEvent") then local e = roblox.Instance.new("RemoteEvent") e.Name = "RoundUIEvent" e.Parent = RS end
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local function run(name, file)
	local s = roblox.Instance.new("LocalScript") s.Name = name s.Source = fs.readFile(file) s.Parent = holder
	L.runLocalScript(s)
end
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
local Lighting = L.game:GetService("Lighting")
local function tally()
	local fx, blur, gui, maxBlur = 0, 0, 0, 0
	for _, c in Lighting:GetChildren() do
		if c.Name == "WaterFX" then fx += 1 end
		if c.Name == "WaterRisingBlur" then blur += 1 maxBlur = math.max(maxBlur, c.Size) end
	end
	for _, c in L.playerGui:GetChildren() do if c.Name == "WaterDangerFlash" then gui += 1 end end
	return fx, blur, gui, maxBlur
end
run("WaterRisingEffects", D .. "WaterRisingEffects.lua") L.advance(0.1)
L.fire(key, "SuddenDeath", "") L.fire(key, "WaterLevel", "80") L.advance(0.3)
print("dying at 80%:", tally())
for i = 1, 3 do run("WaterRisingEffects", D .. "WaterRisingEffects.lua") L.advance(0.7) end -- 3 respawns
local fx, blur, gui, mb = tally()
print("after 3 respawns: WaterFX", fx, "blur", blur, "flash guis", gui, "strongest blur", mb)
L.check(fx == 1 and blur == 1 and gui == 1, "one set of water effects after respawns")
L.check(mb == 0, "lobby not blurred after dying in the rising water (blur " .. mb .. ")")
print("FAILS", L.fails)
