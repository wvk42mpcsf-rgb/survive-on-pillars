
local SSS=game:GetService("ServerScriptService")
print("before: GlobalLuck2x", workspace:GetAttribute("GlobalLuck2x"))
local c=SSS.GlobalLuck:Clone(); c.Name="GlobalLuck_CloneTest"; c.Parent=SSS
task.wait(3)
print("after clone+3s: GlobalLuck2x", workspace:GetAttribute("GlobalLuck2x"), "GlobalLuckEndsAt", workspace:GetAttribute("GlobalLuckEndsAt"), "RunContext", c.RunContext)
local c2=SSS.GlobalLuck:Clone(); c2.RunContext=Enum.RunContext.Server; c2.Name="GlobalLuck_CloneTest2"; c2.Parent=workspace
task.wait(3)
print("after RunContext=Server clone in workspace +3s: GlobalLuck2x", workspace:GetAttribute("GlobalLuck2x"))
