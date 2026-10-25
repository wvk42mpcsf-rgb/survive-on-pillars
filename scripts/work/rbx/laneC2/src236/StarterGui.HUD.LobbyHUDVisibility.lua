-- LobbyHUDVisibility: hides ALL top-level HUD elements while a round is active,
-- and restores them once the round ends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local hud = script.Parent -- the HUD ScreenGui

-- Snapshot every top-level GUI object so we hide and restore them accurately.
local hudObjects = {}
local originalVisible = {}
for _, child in ipairs(hud:GetChildren()) do
	if child:IsA("GuiObject") then
		table.insert(hudObjects, child)
		originalVisible[child] = child.Visible
	end
end

local POPUPS = {
	"IndexGUI",
	"SettingsGUI", "ShopGUI", "ShopGui", "Shop", "BrainrotUI", "SpectateGUI", -- ShopGui: real name (was never closed at round start)
	"InventoryGUI", "BattlePassUI", "BlessingsGUI",
	"QuestsGUI", "RollUI",
}
-- v15 fix (Tab, Oct 10 2026): this used to remember each popup's Enabled ONCE (at the first round start, when every
-- panel is normally closed) and then re-applied that value on EVERY "Intermission" tick, i.e. after the first round any
-- panel the player opened in the lobby was shut again within a second. Now: only what THIS script switched off at a
-- round start is put back, once, and only for the always-on guis (QuestsGUI); popup panels simply stay closed.
local PERSISTENT = { QuestsGUI = true }
local hiddenByRound = {}

local function setLobbyVisible(visible)
	for _, obj in ipairs(hudObjects) do
		if obj.Parent == hud then
			if visible then
				obj.Visible = originalVisible[obj]
			else
				obj.Visible = false
			end
		end
	end

	local pg = player:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, guiName in ipairs(POPUPS) do
			local gui = pg:FindFirstChild(guiName)
			if gui and gui:IsA("ScreenGui") then
				if visible then
					if hiddenByRound[gui] ~= nil then
						if hiddenByRound[gui] == true and PERSISTENT[gui.Name] then gui.Enabled = true end
						hiddenByRound[gui] = nil
					end
				else
					if hiddenByRound[gui] == nil then
						hiddenByRound[gui] = gui.Enabled
					end
					gui.Enabled = false
				end
			end
		end
	end
end

local event = ReplicatedStorage:WaitForChild("RoundUIEvent", 10)
if not event then return end

local roundActive = false

event.OnClientEvent:Connect(function(action)
	if action == "RoundStart" then
		roundActive = true
		-- v195 fix (Nguyen 12:37 PM Oct 12, "loaded in and I didn't see no gui"): RoundStart goes to EVERY client, but the
		-- round's players are picked several seconds earlier (before pillar placement + countdown). Anyone who joined in
		-- that window, or couldn't be placed, stayed in the lobby with the whole HUD hidden until the round ended. Only hide
		-- it for players who are actually in this round (the server sets InRound before it fires RoundStart).
		if not player:GetAttribute("AFKMode") and player:GetAttribute("InRound") == true then
			setLobbyVisible(false)
		end
	elseif action == "ResetToLobby" or action == "Intermission" then
		roundActive = false
		setLobbyVisible(true)
	end
end)

player:GetAttributeChangedSignal("AFKMode"):Connect(function()
	if roundActive then
		if player:GetAttribute("AFKMode") or player:GetAttribute("InRound") ~= true then -- v195: lobby players keep the HUD
			setLobbyVisible(true)
		else
			setLobbyVisible(false)
		end
	end
end)

-- When a player dies mid-round and respawns in the lobby, restore the lobby GUIs
-- immediately instead of waiting for the whole round to end.
player.CharacterAdded:Connect(function()
	setLobbyVisible(true)
end)

-- Restore lobby GUIs when the AFK spectate view is manually closed.
local pg = player:FindFirstChildOfClass("PlayerGui")
if pg then
	local spectateGui = pg:FindFirstChild("SpectateGUI")
	if spectateGui and spectateGui:IsA("ScreenGui") then
		spectateGui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not spectateGui.Enabled and not player:GetAttribute("InRound") then
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not root or root.Position.Y > 300 then
					setLobbyVisible(true)
				end
			end
		end)
	end
end
