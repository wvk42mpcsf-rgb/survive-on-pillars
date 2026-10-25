local HttpService=game:GetService("HttpService")
local o={}
o.t0=type(_G.SOPItemsV2)
for i=1,20 do if type(_G.SOPItemsV2)=="table" and _G.SOPItemsV2.inHand then break end task.wait(0.5) end
local v=_G.SOPItemsV2
o.t=type(v); o.inHand=v and v.inHand~=nil; o.skip=v and v.skipHand~=nil; o.give=v and type(v.giveId)
o.time=workspace.DistributedGameTime
local LS=game:GetService("LogService"); local errs=0; local el={} for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end
o.logErrors=errs; o.errList=el
return HttpService:JSONEncode(o)
