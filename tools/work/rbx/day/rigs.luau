local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
local f=game:GetService("ServerStorage"):FindFirstChild("KitRigs")
local t={} for _,c in f:GetChildren() do table.insert(t,c.Name) end print(table.concat(t,", "))
