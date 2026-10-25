local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local GrappleUtils = require(script.Parent:WaitForChild("grappleUtils"))

local grapple = {}
grapple.__index = grapple

function grapple.new(character: Model, config)
	local self = setmetatable({}, grapple)

	self.Character = character
	self.Root = character:WaitForChild("HumanoidRootPart")

	self.Attachment0 = Instance.new("Attachment")
	self.Attachment0.Name = "GrappleAttachment"
	self.Attachment0.Parent = self.Root

	self.Acceleration = config.Acceleration
	self.PullForce = config.PullForce
	self.MaxSpeed = config.MaxSpeed
	self.MaxLength = 700
	self.ReelSpeed = config.ReelSpeed
	self.MinLength = config.MinLength
	self.ArriveDistance = config.ArriveDistance
	self.InitialSlack = config.InitialSlack
	self.RopeThickness = config.RopeThickness
	self.LaunchBoost = config.LaunchBoost or 60
	self.LaunchUp = config.LaunchUp or 25
	self.JumpUsed = false
	self.JumpConn = nil

	self.Attachment1 = nil
	self.Anchor = nil
	self.Rope = nil
	self.Force = nil
	self.RopeVisual = nil
	self.Connection = nil

	self.TargetLength = nil
	self.HookPosition = nil

	return self
end

function grapple:Attach(position: Vector3)
	self:Detach()

	self.HookPosition = position

	self.Anchor = Instance.new("Part")
	self.Anchor.Name = "GrappleAnchor"
	self.Anchor.Anchored = true
	self.Anchor.CanCollide = false
	self.Anchor.CanQuery = false
	self.Anchor.CanTouch = false
	self.Anchor.Transparency = 1
	self.Anchor.Size = Vector3.one
	self.Anchor.CFrame = CFrame.new(position)
	self.Anchor.Parent = workspace

	self.Attachment1 = Instance.new("Attachment")
	self.Attachment1.Parent = self.Anchor

	local distance = (self.Root.Position - position).Magnitude
	if distance > self.MaxLength then
		self:Detach()
		return
	end
	-- NO physical RopeConstraint: we steer velocity directly, so a constraint would
	-- just fight the movement and cause shake. The rope below is VISUAL only.

	self.RopeVisual = Instance.new("Part")
	self.RopeVisual.Name = "GrappleRope"
	self.RopeVisual.Shape = Enum.PartType.Cylinder
	self.RopeVisual.Anchored = true
	self.RopeVisual.CanCollide = false
	self.RopeVisual.CanQuery = false
	self.RopeVisual.CanTouch = false
	self.RopeVisual.Material = Enum.Material.SmoothPlastic
	self.RopeVisual.Color = Color3.fromRGB(245, 245, 245)
	self.RopeVisual.Size = Vector3.new(distance, self.RopeThickness, self.RopeThickness)
	self.RopeVisual.Parent = workspace

	-- TAUT from the start: the web catches you IMMEDIATELY. (Slack made you free-fall
	-- until it caught = the 'heavy, immediately go down' feel.)
	self.RopeLength = distance

	-- Spider-Man leap: a forward + up kick on attach so it feels fast and dashy
	local startVel = self.Root.AssemblyLinearVelocity
	local flat = Vector3.new(startVel.X, 0, startVel.Z)
	local forward
	if flat.Magnitude > 2 then
		forward = flat.Unit
	else
		local lv = self.Root.CFrame.LookVector
		forward = Vector3.new(lv.X, 0, lv.Z)
		if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) else forward = forward.Unit end
	end
	-- CRITICAL: PlatformStand = true. While standing on a pillar the humanoid is in its
	-- grounded Running state and its ground-mover forces velocity back to WalkSpeed every
	-- frame - that was the 'stuck in place' bug. PlatformStand disables that mover so our
	-- swing velocity actually sticks.
	local hum0 = self.Character:FindFirstChildOfClass("Humanoid")
	self.Humanoid = hum0
	if hum0 then
		-- Disable the grounded states so the humanoid's ground-mover stops overriding our
		-- velocity, then force Freefall. This is what makes the swing actually take off.
		hum0:SetStateEnabled(Enum.HumanoidStateType.Running, false)
		hum0:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		hum0:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	self.Root.AssemblyLinearVelocity = startVel + forward * self.LaunchBoost + Vector3.new(0, self.LaunchUp, 0)

	-- ONE jump per swing: press space for a single mid-air boost
	self.JumpUsed = false
	if self.JumpConn then self.JumpConn:Disconnect() end
	if RunService:IsClient() then
		self.JumpConn = UIS.InputBegan:Connect(function(input, gp)
			if gp then return end
			if input.KeyCode == Enum.KeyCode.Space and not self.JumpUsed and self.Root and self.Root.Parent then
				self.JumpUsed = true
				self.Root.AssemblyLinearVelocity = self.Root.AssemblyLinearVelocity + Vector3.new(0, 60, 0)
			end
		end)
	end

	-- SPIDER-MAN PENDULUM SWING (client-side): we keep the player's TANGENTIAL momentum
	-- (the swing arc) and only cancel the velocity pulling them AWAY from the anchor, so
	-- they swing past the web instead of stopping at it. Gravity + the arc = the classic
	-- sling. No force/constraint = no shake, no lag.
	self.StartTime = os.clock()
	self.MaxLifetime = 4
	self.Connection = RunService.RenderStepped:Connect(function(dt)
		local root = self.Root
		local humanoid = self.Character:FindFirstChildOfClass("Humanoid")

		-- always release after a short lifetime so a swing can never get stuck
		if os.clock() - self.StartTime > self.MaxLifetime then
			self:Detach()
			return
		end

		if not root or not root.Parent or not humanoid then
			self:Detach()
			return
		end

		-- keep them in Freefall every frame so the mover never fights the swing
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

		local offset = self.HookPosition - root.Position
		local dist = offset.Magnitude

		if dist < 4 then
			self:Detach()
			return
		end

		local dir = offset.Unit -- toward the anchor
		local vel = root.AssemblyLinearVelocity

		-- FLOAT: cancel most of gravity so the swing feels LIGHT and agile, not heavy.
		-- (The engine applies gravity between frames; we push back up by 85% of it.)
		vel = vel + Vector3.new(0, workspace.Gravity * dt * 0.85, 0)

		-- pendulum: only when the web is taut. Cancel the OUTWARD radial velocity (the
		-- part trying to fly away from the web) and keep all the swing momentum.
		if dist >= self.RopeLength then
			-- cancel the outward radial velocity (flying AWAY from the web) so you keep all
			-- your tangential momentum and arc around the anchor
			local radial = vel:Dot(dir)
			if radial < 0 then
				vel = vel - dir * radial
			end
			-- reel in a touch so the rope stays taut and you gain height
			vel = vel + dir * (self.ReelSpeed * dt)
			-- extra tangential push so the swing keeps its speed around the arc
			local tang = vel - dir * vel:Dot(dir)
			if tang.Magnitude > 0.1 then
				vel = vel + tang.Unit * (self.Acceleration * 1.5 * dt)
			end
		end

		-- player steering (aim your arc with WASD)
		if humanoid.MoveDirection.Magnitude > 0 then
			vel = vel + humanoid.MoveDirection * (self.Acceleration * dt)
		end

		-- clamp so it stays fast but controllable
		if vel.Magnitude > self.MaxSpeed then
			vel = vel.Unit * self.MaxSpeed
		end

		root.AssemblyLinearVelocity = vel

		GrappleUtils.UpdateRopeVisual(
			self.RopeVisual,
			self.Attachment0.WorldPosition,
			self.Attachment1.WorldPosition,
			self.RopeThickness
		)
	end)
end

function grapple:Detach()
	
	if self.Connection then
		self.Connection:Disconnect()
		self.Connection = nil
	end

	if self.JumpConn then
		self.JumpConn:Disconnect()
		self.JumpConn = nil
	end

	-- hand control back to the humanoid when the swing ends
	if self.Humanoid and self.Humanoid.Parent then
		self.Humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, true)
		self.Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	end

	if self.Force then
		self.Force:Destroy()
	end

	if self.Rope then
		self.Rope:Destroy()
	end

	if self.RopeVisual then
		self.RopeVisual:Destroy()
	end

	if self.Attachment1 then
		self.Attachment1:Destroy()
	end

	if self.Anchor then
		self.Anchor:Destroy()
	end

	self.Force = nil
	self.Rope = nil
	self.RopeVisual = nil
	self.Attachment1 = nil
	self.Anchor = nil
	self.TargetLength = nil
	self.HookPosition = nil
end

return grapple