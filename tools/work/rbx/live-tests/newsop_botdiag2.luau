
local HttpService = game:GetService("HttpService")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local out = {}
local seenBUI, seenG, seenRem
for i = 1, 60 do
  if not seenBUI and SSS:FindFirstChild("BotUseItem") then seenBUI = time() end
  if not seenG and _G.SOPItemHandler then seenG = time() end
  if not seenRem and RS:FindFirstChild("ItemRemotes") then seenRem = time() end
  task.wait(0.5)
end
out.bui, out.g, out.remotes = seenBUI or -1, seenG or -1, seenRem or -1
out.ihEnabled = not SSS.ItemHandler.Disabled
return HttpService:JSONEncode(out)
