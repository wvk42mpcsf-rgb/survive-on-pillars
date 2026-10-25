local SG=game:GetService("StarterGui"); local LS=game:GetService("LogService")
local cu=SG:FindFirstChild("CrosshairUI"); assert(cu,"no CrosshairUI")
local s=cu:FindFirstChild("CrosshairBuilder")
local errs=0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
task.wait(8)
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 end end
print("CrosshairEnabled attr", cu:GetAttribute("CrosshairEnabled"), "gui.Enabled(file)", cu.Enabled, "script present", s~=nil)
print("RoundSystem", game:GetService("ServerScriptService"):FindFirstChild("RoundSystem",true)~=nil, "players", #game:GetService("Players"):GetPlayers())
print("errors", errs)
return errs
