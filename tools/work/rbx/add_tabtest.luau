
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local P="/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game=roblox.deserializePlace(fs.readFile(P))
local sc=game:GetService("StarterGui"):FindFirstChild("BlessingsGUI"):FindFirstChild("Builder")
local src=sc.Source
local anchor='icon="⏳"},\n}\n'
local a,b=string.find(src, anchor, 1, true)
assert(a, "anchor not found")
assert(not string.find(src,'name="Tab Test"',1,true), "already added")
local new='icon="⏳"},\n\t{name="Tab Test", rarity="COMMON", desc="Test blessing added by Tab. Does nothing yet.", icon="🧪"},\n}\n'
sc.Source=string.sub(src,1,a-1)..new..string.sub(src,b+1)
fs.writeFile(P, roblox.serializePlace(game))
local g2=roblox.deserializePlace(fs.readFile(P))
print("ok", string.find(g2:GetService("StarterGui").BlessingsGUI.Builder.Source,'Tab Test',1,true) ~= nil)
