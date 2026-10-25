-- BPPreviewSetup (Tab, lane A, v233, Oct 14 2026): the battle pass shows the REAL Seraph morph in a ViewportFrame.
-- ServerStorage is invisible to clients, so on start this clones ServerStorage.KitRigs.Seraph into
-- ReplicatedStorage.BPPreview.Seraph as a display-only copy: no scripts, anchored, no name/health bar.
-- Nothing else reads BPPreview; deleting this script (and the folder) only makes the battle pass show the Seraph portrait.
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local ok, err = pcall(function()
	local rigs = SS:WaitForChild("KitRigs", 30)
	local src = rigs and rigs:WaitForChild("Seraph", 10)
	if not src then return end
	local folder = RS:FindFirstChild("BPPreview")
	if not folder then folder = Instance.new("Folder") folder.Name = "BPPreview" end
	local old = folder:FindFirstChild("Seraph")
	if old then old:Destroy() end
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	m.Name = "Seraph"
	m.Parent = folder
	folder.Parent = RS
end)
if not ok then warn("[BPPreviewSetup] " .. tostring(err)) end
