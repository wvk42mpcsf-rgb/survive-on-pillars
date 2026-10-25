local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local sp=game:GetService("StarterPlayer")
for _,p in {"EnableMouseLockOption","DevComputerMovementMode","DevTouchMovementMode","CharacterWalkSpeed","CharacterUseJumpPower","AutoJumpEnabled"} do print(p, sp[p]) end
local ws=game:GetService("Workspace") print("SignalBehavior", ws.SignalBehavior)
local rs=game:GetService("ReplicatedStorage")
for _,c in rs:GetChildren() do if c:IsA("RemoteEvent") or c:IsA("RemoteFunction") then io.write(c.Name," ") end end print()
