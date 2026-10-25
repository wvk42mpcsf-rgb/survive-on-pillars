local SSS=game:GetService("ServerScriptService"); local LS=game:GetService("LogService")
local rs=SSS:FindFirstChild("RoundSystem"); local ih=SSS:FindFirstChild("ItemHandler")
local ok1 = rs and string.find(rs.Source, "v90: checked after GO", 1, true) ~= nil
local ok2 = ih and string.find(ih.Source, "v90: both randoms can be 0", 1, true) ~= nil
local errs=0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
print("v90 markers", ok1, ok2, "server modules", mods, "require fails", bad, "log errors", errs)
return (ok1 and ok2) and errs or -1
