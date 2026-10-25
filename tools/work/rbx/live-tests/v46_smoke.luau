print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
print("killstreak gone", SSS:FindFirstChild("KillStreakSystem") == nil)
local sg = game:GetService("StarterGui")
print("fav AES", sg.BrainrotUI.RewardsView.Source:find("PromptSetFavorite", 1, true) ~= nil, game.StarterPlayer.StarterPlayerScripts.LikeForRewardClient.Source:find("PromptSetFavorite", 1, true) ~= nil, "no SetCore fav", sg.BrainrotUI.RewardsView.Source:find('"PromptFavorite"', 1, true) == nil)
print("daily utc", sg.DailyRewardsGUI.DailyView.Source:find('os.date("!%Y-%m-%d")', 1, true) ~= nil, sg.HUD.DailyRewards.DailyRewardHandler.Source:find("os.time() % 86400", 1, true) ~= nil, "free roll", sg.DailyRewardsGUI.DailyView.Source:find("ClaimDailyRoll", 1, true) ~= nil)
print("server daily date (UTC)", os.date("%Y-%m-%d"), os.date("!%Y-%m-%d"))
print("v45 kept", SSS.KitHandler.Source:find("rank > currentRank", 1, true) ~= nil, "v44", SSS.KitAbilityHandler.Source:find("FAIL_MSG", 1, true) ~= nil)
return game.PlaceVersion
