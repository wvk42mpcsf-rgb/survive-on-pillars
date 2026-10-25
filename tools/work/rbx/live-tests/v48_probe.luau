local RS = game:GetService("ReplicatedStorage")
task.wait(3)
print("runtime remotes: ClaimDailyRoll", RS:FindFirstChild("ClaimDailyRoll") ~= nil, "PerformRoll", RS:FindFirstChild("PerformRoll") ~= nil, "LikeRewardRemotes", RS:FindFirstChild("LikeRewardRemotes") ~= nil, "InviteRewards", RS:FindFirstChild("InviteRewards") ~= nil)
local inSaved = game:GetService("ServerScriptService").KitHandler.Source:find('Instance.new("RemoteEvent")', 1, true) ~= nil
print("players", #game:GetService("Players"):GetPlayers(), "kithandler creates remotes", inSaved)
return 1
