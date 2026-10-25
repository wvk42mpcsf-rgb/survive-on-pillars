
local fs=require("@lune/fs") local roblox=require("@lune/roblox")
local g=roblox.deserializePlace(fs.readFile("live.rbxl"))
local function P(d,k) local ok,v=pcall(function() return d[k] end) return ok and tostring(v) or "?" end
local m=g:GetService("ServerStorage").KitRigs.Infinity
for _,d in m:GetChildren() do if d:IsA("MeshPart") then print(d.Name,"mesh",P(d,"MeshContent"),"tex",P(d,"TextureContent")) end end
