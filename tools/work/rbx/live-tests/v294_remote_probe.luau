local HttpService=game:GetService("HttpService")
local out={}
local function snap(tag)
  local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService")
  out[tag]={ remote = RS:FindFirstChild("StarterPick") ~= nil, saveNow = SSS:FindFirstChild("DataSaveNow") ~= nil or RS:FindFirstChild("DataSaveNow") ~= nil,
    remotesN = #RS:GetChildren(), t = os.clock() }
end
snap("t0")
task.wait(12)
snap("t12")
local LS=game:GetService("LogService"); local el={}
for _,m in LS:GetLogHistory() do if string.find(m.message,"StarterPick",1,true) then table.insert(el,string.sub(m.message,1,200)) end end
out.starterLogs=el
return HttpService:JSONEncode(out)
