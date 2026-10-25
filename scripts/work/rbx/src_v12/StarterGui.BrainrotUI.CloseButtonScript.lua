local gui = script.Parent
local close = gui:WaitForChild("LikeFrame", 10)
if close then close = close:WaitForChild("Top", 10) end
if close then close = close:WaitForChild("Main", 10) end
if close then close = close:WaitForChild("Close", 10) end

if close then
	close.MouseButton1Click:Connect(function()
		gui.Enabled = false
	end)
end
