local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local grappleMain = require(script:WaitForChild("grappleMain"))
require(script:WaitForChild("grappleUtils"))

local DefaultConfig = {
	Acceleration = 190,
	PullForce = 300,
	MaxSpeed = 600,
	ReelSpeed = 50,
	MinLength = 15,
	ArriveDistance = 24,
	InitialSlack = 8,
	RopeThickness = 0.15,
}

return function(Player: Player, Config: {})
	if not RunService:IsClient() then
		warn("Running grapple on server!")
		return
	end

	if not Player or not Player:IsA("Player") then
		warn("Invalid player")
		return
	end

	local Character = Player.Character or Player.CharacterAdded:Wait()
	local Mouse = Player:GetMouse()

	local FinalConfig = table.clone(DefaultConfig)

	if Config then
		for k, v in pairs(Config) do
			FinalConfig[k] = v
		end
	end

	local Grapple = grappleMain.new(Character, FinalConfig)

	Mouse.Button1Down:Connect(function()
		Grapple:Attach(Mouse.Hit.Position)
	end)

	Mouse.Button1Up:Connect(function()
		Grapple:Detach()
	end)

	return Grapple
end