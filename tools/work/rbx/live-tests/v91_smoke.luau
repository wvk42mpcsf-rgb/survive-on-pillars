-- v91 live smoke. NOTE: place Scripts don't start in a Luau-execution server, so this checks the published sources, that every
-- server module requires, 0 log errors, and runs v91's pull math (copied verbatim from ItemHandler) under the REAL physics engine.
local SSS=game:GetService("ServerScriptService"); local LS=game:GetService("LogService"); local Debris=game:GetService("Debris")
local nc=SSS:FindFirstChild("Necromancer"); local ih=SSS:FindFirstChild("ItemHandler")
local ok1 = nc and string.find(nc.Source, "local function grantFromDeathOf(victim)", 1, true) ~= nil
local ok2 = ih and string.find(ih.Source, "pullToward(oroot, root.Position, 70, knocker) -- v91", 1, true) ~= nil
local ok3 = ih and string.find(ih.Source, "v90: both randoms can be 0", 1, true) ~= nil
local errs = 0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
-- physics check of the pull
local PULL_GAP, PULL_MAX_TIME, PULL_BRAKE = 4, 0.55, 0.15
local function pullToward(targetRoot, toPos, power)
	local flat = Vector3.new(toPos.X - targetRoot.Position.X, 0, toPos.Z - targetRoot.Position.Z)
	local dist = flat.Magnitude
	local dir = flat
	if dir.Magnitude < 0.1 then dir = Vector3.new(math.random(-1,1),0,math.random(-1,1)) end
	if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
	dir = dir.Unit
	local s = 1
	local speed = math.abs(power) * s
	local travel = dist - PULL_GAP
	if speed <= 0 or travel <= 0 then return end
	local t = math.min(PULL_MAX_TIME, travel / speed)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * speed + Vector3.new(0, math.abs(power) * 0.35 * s, 0)
	bv.MaxForce = Vector3.new(1e5,1e5,1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	task.delay(t, function() if bv.Parent then bv.Velocity = Vector3.new(0, 0, 0) bv.MaxForce = Vector3.new(1e5, 0, 1e5) end end)
	Debris:AddItem(bv, t + PULL_BRAKE)
end
local Y = 3000
local floor = Instance.new("Part") floor.Anchored = true floor.Size = Vector3.new(200, 2, 200) floor.Position = Vector3.new(0, Y, 0) floor.Parent = workspace
local results = {}
for _, d in ipairs({ 8, 20, 38, 0 }) do
	local user = Vector3.new(0, Y + 3, 0)
	local tg = Instance.new("Part") tg.Size = Vector3.new(2, 2, 1) tg.Position = Vector3.new(d * 0.8, Y + 2, d * 0.6) tg.Anchored = false tg.Parent = workspace
	task.wait(0.3)
	local s = tg.Position
	pullToward(tg, user, 70)
	task.wait(2)
	local e = tg.Position
	local fd = Vector3.new(e.X - user.X, 0, e.Z - user.Z)
	local along = d > 0 and fd:Dot(Vector3.new(s.X - user.X, 0, s.Z - user.Z).Unit) or 0
	table.insert(results, string.format("d=%d end %.1f studs from user, %.1f in front, nan=%s", d, fd.Magnitude, along, tostring(e.X ~= e.X)))
	tg:Destroy()
end
floor:Destroy()
print("v91 markers", ok1, ok2, ok3, "server modules", mods, "require fails", bad, "log errors", errs)
print("pull physics: " .. table.concat(results, " | "))
return (ok1 and ok2 and ok3 and bad == 0) and errs or -1
