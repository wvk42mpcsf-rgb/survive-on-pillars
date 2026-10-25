-- ItemCap (v60, Tab, Oct 10 2026): a fighter holds at most MAX items at once.
-- Nguyen: "they should only pile up to like 20". Items came every 5 s and were never used up (~36 held by the end of a round).
-- RoundSystem's 5 s grant and the centre loot skip a full fighter; a Tool picked up off the ground past the cap is put back
-- where it was (not touchable for 3 s). Spawn rate and what items do are unchanged; items stay droppable.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local ItemCap = { MAX = 20, TOAST_GAP = 15 }

local function countIn(container)
	local n = 0
	if container then
		for _, t in ipairs(container:GetChildren()) do if t:IsA("Tool") then n += 1 end end
	end
	return n
end

function ItemCap.count(player)
	return countIn(player:FindFirstChild("Backpack")) + countIn(player.Character)
end
function ItemCap.isFull(player) return ItemCap.count(player) >= ItemCap.MAX end
-- v61: a bot keeps its unequipped items in its BotBackpack (ServerStorage, like a player's Backpack), holds one at a time
local BB = nil
pcall(function() BB = require(game:GetService("ServerScriptService"):WaitForChild("BotBackpack", 5)) end)
function ItemCap.countModel(model) return countIn(model) + countIn(BB and BB.get(model, false)) end
function ItemCap.isModelFull(model) return ItemCap.countModel(model) >= ItemCap.MAX end

local lastToast = {}
function ItemCap.toast(player)
	local now = os.clock()
	if lastToast[player] and now - lastToast[player] < ItemCap.TOAST_GAP then return end
	lastToast[player] = now
	local ev = RS:FindFirstChild("RoundUIEvent")
	if ev then ev:FireClient(player, "BackpackFull", "Backpack full! (" .. ItemCap.MAX .. " items)") end
end

local function onToolAdded(player, tool)
	if not tool:IsA("Tool") then return end
	if ItemCap.count(player) <= ItemCap.MAX then return end
	local handle = tool:FindFirstChild("Handle")
	local cf = handle and handle:IsA("BasePart") and handle.CFrame
	tool.Parent = workspace
	if cf then
		handle.CFrame = cf
		handle.CanTouch = false
		task.delay(3, function() if handle.Parent then handle.CanTouch = true end end)
	end
	ItemCap.toast(player)
end

local function watch(player)
	local function hookBackpack(bp)
		if bp and bp:IsA("Backpack") then bp.ChildAdded:Connect(function(c) onToolAdded(player, c) end) end
	end
	hookBackpack(player:FindFirstChild("Backpack"))
	player.ChildAdded:Connect(hookBackpack)
	local function hookChar(ch) if ch then ch.ChildAdded:Connect(function(c) onToolAdded(player, c) end) end end
	hookChar(player.Character)
	player.CharacterAdded:Connect(hookChar)
end
for _, p in ipairs(Players:GetPlayers()) do watch(p) end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(p) lastToast[p] = nil end)

return ItemCap
