-- ClientErrorReporter (Tab, v196): sends this device's script errors to the server so they can be read later
-- (e.g. iPad-only bugs). At most 20 per minute, the same message at most once per 30 s, strings cut short.
local Players = game:GetService("Players")
local ScriptContext = game:GetService("ScriptContext")
local RS = game:GetService("ReplicatedStorage")
local ev = RS:WaitForChild("ClientErrorReport", 30)
if not ev then return end
local UIS = game:GetService("UserInputService")
local device = (UIS.TouchEnabled and not UIS.MouseEnabled) and "touch" or (UIS.GamepadEnabled and not UIS.MouseEnabled) and "gamepad" or "pc"
local sent, lastSame = {}, {}
ScriptContext.Error:Connect(function(message, trace, scr)
	local t = os.clock()
	while sent[1] and t - sent[1] > 60 do table.remove(sent, 1) end
	if #sent >= 20 then return end
	local msg = string.sub(tostring(message or ""), 1, 300)
	if lastSame[msg] and t - lastSame[msg] < 30 then return end
	lastSame[msg] = t
	table.insert(sent, t)
	local where = ""
	pcall(function() where = scr and scr:GetFullName() or "" end)
	pcall(function() ev:FireServer(msg, string.sub(tostring(trace or ""), 1, 600), string.sub(where, 1, 120), device) end)
end)
