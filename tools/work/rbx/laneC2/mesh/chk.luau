local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local t=roblox.deserializeModel(fs.readFile("/home/user/tab/files/game/night/modules/ItemsV2/ItemsV2-Tools.rbxm"))[1]
local p=t:FindFirstChild("Shield_rim_1C1C22")
local w=p:FindFirstChildOfClass("WeldConstraint")
local m=roblox.Instance.new("MeshPart")
w.Parent=m
print("after move", w.Part1, w.Part1==p)
w.Part1=m
print("after set", w.Part1, w.Part1==m)
p.Parent=nil
print("after unparent", w.Part1)
m.Parent=t
print("after parent", w.Part1)
