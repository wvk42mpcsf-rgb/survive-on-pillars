-- ClientErrorLog (Tab, v196): keeps the last 200 client script errors players' devices reported (ClientErrorReport).
-- Each player may send at most 20 per minute; every field is type-checked and cut short; nothing is ever run or
-- echoed back. Readable from the server: require(ServerScriptService.ClientErrorLog).recent() or _G.SOPClientErrors.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ev = RS:FindFirstChild("ClientErrorReport")
if not ev then ev = Instance.new("RemoteEvent") ev.Name = "ClientErrorReport" ev.Parent = RS end
local Log = { buffer = {}, max = 200, perMin = 20, dropped = 0 }
local rate = {}
local function clean(v, n)
	if type(v) ~= "string" then return "" end
	return (string.gsub(string.sub(v, 1, n), "[%c]", " "))
end
function Log.add(player, msg, trace, where, device)
	local uid = player and player.UserId or 0
	local now = os.clock()
	local r = rate[uid]
	if not r or now - r.t0 > 60 then r = { t0 = now, n = 0 } rate[uid] = r end
	r.n += 1
	if r.n > Log.perMin then Log.dropped += 1 return false end
	local e = {
		t = os.time(), user = uid, name = player and string.sub(player.Name, 1, 40) or "?",
		msg = clean(msg, 300), trace = clean(trace, 600), where = clean(where, 120),
		device = (device == "touch" or device == "gamepad" or device == "pc") and device or "?",
	}
	table.insert(Log.buffer, e)
	while #Log.buffer > Log.max do table.remove(Log.buffer, 1) end
	warn(string.format("[ClientError] %s (%s): %s | %s", e.name, e.device, e.msg, e.where))
	return true
end
function Log.recent(n)
	local out = {}
	local b = Log.buffer
	for i = math.max(1, #b - (n or 50) + 1), #b do table.insert(out, b[i]) end
	return out
end
ev.OnServerEvent:Connect(function(player, msg, trace, where, device)
	pcall(Log.add, player, msg, trace, where, device)
end)
Players.PlayerRemoving:Connect(function(p) rate[p.UserId] = nil end)
_G.SOPClientErrors = Log
return Log
