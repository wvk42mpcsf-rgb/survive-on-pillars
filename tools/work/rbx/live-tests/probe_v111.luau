
local MPS=game:GetService("MarketplaceService")
local CP=game:GetService("ContentProvider")
local HS=game:GetService("HttpService")
local ids={9113263647,9113263649,9112872239,9112872437,9120698415,9114374049,9113763590,9113763589,9119807688,9125550012,9114237487,9114236564,9126082854,9119669074,9113537815}
local out={}
local folder=Instance.new("Folder") folder.Name="SndProbe" folder.Parent=workspace
local sounds={}
local pending=0
for _,id in ipairs(ids) do
  local r={id=tostring(id)} out[tostring(id)]=r
  pending+=1
  task.spawn(function()
    local ok,info=pcall(function() return MPS:GetProductInfo(id) end)
    if ok and info then r.type=info.AssetTypeId r.name=info.Name r.creator=info.Creator and info.Creator.Name r.creatorId=info.Creator and info.Creator.CreatorTargetId r.pd=info.IsPublicDomain
    else r.err=tostring(info) end
    pending-=1
  end)
  local s=Instance.new("Sound") s.SoundId="rbxassetid://"..id s.Name=tostring(id) s.Parent=folder
  sounds[#sounds+1]=s
end
local t0=os.clock()
CP:PreloadAsync(sounds,function(cid,status) local id=string.match(cid,"%d+") if out[id] then out[id].fetch=status.Name end end)
local t1=os.clock()
while pending>0 and os.clock()-t0<60 do task.wait(0.2) end
for _,s in ipairs(sounds) do
  local w=0 while not s.IsLoaded and w<20 do task.wait(0.1) w+=1 end
  out[s.Name].len=s.TimeLength out[s.Name].loaded=s.IsLoaded
end
folder:Destroy()
return HS:JSONEncode({pre=t1-t0,out=out})
