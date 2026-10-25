print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local BC = require(SSS.BotChat)
print("chat", BC.MIN_GAP, BC.WINDOW_MAX, game.ReplicatedStorage:FindFirstChild("BotChatMessage") ~= nil,
  game.StarterPlayer.StarterPlayerScripts:FindFirstChild("BotChatClient") ~= nil, SSS.BotAI.Source:find('say(model, "hit")', 1, true) ~= nil,
  SSS.RoundSystem.Source:find('bce:Fire("RoundOver"', 1, true) ~= nil, SSS:FindFirstChild("DataSaveCore") ~= nil)
local m = Instance.new("Model"); m.Name = "Bot_x"; m:SetAttribute("BotName", "tyler2009"); m:SetAttribute("BotDisplayName", "tyler")
BC.register(m)
task.wait(11)
print("said", BC.event(m, "win", true))
