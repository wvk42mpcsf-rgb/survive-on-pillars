local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
local ws=game:GetService("Workspace")
for _,p in {"PlayerCharacterDestroyBehavior","SignalBehavior","StreamingEnabled","RejectCharacterDeletions","FilteringEnabled","Retargeting","ModelStreamingBehavior"} do
  local ok,v=pcall(function() return ws[p] end) print(p, ok and tostring(v) or "?")
end
local pl=game:GetService("Players"); for _,p in {"CharacterAutoLoads","RespawnTime","MaxPlayers"} do local ok,v=pcall(function() return pl[p] end) print(p, ok and tostring(v) or "?") end
local sp=game:GetService("StarterPlayer"); for _,p in {"LoadCharacterAppearance","CharacterWalkSpeed","DevComputerMovementMode"} do local ok,v=pcall(function() return sp[p] end) print(p, ok and tostring(v) or "?") end
