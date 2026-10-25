local HttpService=game:GetService("HttpService"); local SS=game:GetService("ServerStorage")
local where={}; local n=0
for _,d in game:GetDescendants() do if d.Name=="RevampGlow" then local t=d:FindFirstAncestorOfClass("Tool"); local k=(t and t.Name or "?").."@"..(d:IsDescendantOf(SS) and (SS:FindFirstChild("SOPv267_Removed") and d:IsDescendantOf(SS.SOPv267_Removed) and "removed" or "SS") or "other"); where[k]=(where[k] or 0)+1; n+=1 end end
return HttpService:JSONEncode({n=n,where=where})
