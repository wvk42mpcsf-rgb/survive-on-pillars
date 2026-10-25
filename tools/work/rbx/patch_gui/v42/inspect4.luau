local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local function g(o,k) local ok,v=pcall(function() return o[k] end) return ok and tostring(v) or "?" end
print("Streaming",g(game.Workspace,"StreamingEnabled"),g(game.Workspace,"StreamingTargetRadius"),g(game.Workspace,"StreamingMinRadius"),g(game.Workspace,"ModelStreamingBehavior"))
print("ArenaBarrier model? ", game.Workspace.Arena.ArenaBarrier.ClassName)
local i=game.Workspace.Arena.ArenaBarrier.Wall_N.BarrierSigns:FindFirstChildWhichIsA("ImageLabel")
for _,k in {"Image","ImageContent","ScaleType","Size","ZIndex","ImageRectSize"} do print(k,g(i,k)) end
for _,s in {game.ServerStorage.RobloxScript.Memory} do local src=s.Source local a=src:find("Barrier") print(src:sub(math.max(1,a-300),a+500)) end
