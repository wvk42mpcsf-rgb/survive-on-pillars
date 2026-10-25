local Utils = {}

function Utils.ExpSmoothing(speed: number, dt: number)
	return 1 - math.exp(-speed * dt)
end

function Utils.ClampVelocity(root: BasePart, maxSpeed: number)
	local velocity = root.AssemblyLinearVelocity
	local speed = velocity.Magnitude

	if speed > maxSpeed then
		root.AssemblyLinearVelocity = velocity.Unit * maxSpeed
	end
end

function Utils.HeightLiftFactor(root: BasePart, maxHeight: number)
	local groundDist = Utils.GetGroundDistance(root, maxHeight)

	local t = math.clamp(groundDist / maxHeight, 0, 1)

	return 1 - t
end

function Utils.GetGroundDistance(root: BasePart, maxDistance: number)
	local origin = root.Position
	local direction = Vector3.new(0, -maxDistance, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {root.Parent}

	local result = workspace:Raycast(origin, direction, params)

	if result then
		return (origin - result.Position).Magnitude
	end

	return maxDistance
end

function Utils.UpdateRopeVisual(visual: BasePart, p0: Vector3, p1: Vector3, thickness: number)
	local delta = p1 - p0
	local length = delta.Magnitude

	if length < 0.05 then
		return
	end

	local dir = delta.Unit
	local mid = (p0 + p1) * 0.5

	local up = Vector3.yAxis
	if math.abs(dir:Dot(up)) > 0.98 then
		up = Vector3.xAxis
	end

	local right = up:Cross(dir).Unit
	local back = dir:Cross(right).Unit

	visual.Size = Vector3.new(length, thickness, thickness)
	visual.CFrame = CFrame.fromMatrix(mid, dir, right, back)
end

function Utils.UpdateTargetLength(targetLength, reelSpeed, minLength, dt)
	return math.max(
		minLength,
		targetLength - reelSpeed * dt
	)
end

function Utils.CalculateDesiredLength(
	targetLength,
	distance,
	radialVelocity,
	minLength,
	maxLength,
	slackScale
)
	local desired = math.max(targetLength, distance + 2)

	if radialVelocity < 0 then
		desired += -radialVelocity * slackScale
	end

	return math.clamp(desired, minLength, maxLength)
end

function Utils.CalculateForce(
	direction,
	moveDirection,
	acceleration,
	pullForce,
	root,
	liftStrength,
	maxLiftHeight
)
	local force = direction * pullForce

	if moveDirection.Magnitude > 0 then
		force += moveDirection.Unit * acceleration
	else
		force += direction * (acceleration * 0.6)
	end

	local liftFactor = Utils.HeightLiftFactor(root, maxLiftHeight)
	force += Vector3.new(0, liftFactor * liftStrength, 0)

	return force
end

function Utils.GetRadialVelocity(root: BasePart, direction: Vector3)
	return root.AssemblyLinearVelocity:Dot(direction)
end

function Utils.UpdateRopeLength(rope, desiredLength, dt)
	local alpha = Utils.ExpSmoothing(12, dt)
	rope.Length += (desiredLength - rope.Length) * alpha
end

function Utils.Merge(defaults, config)
	local merged = table.clone(defaults)

	if config then
		for k,v in pairs(config) do
			merged[k] = v
		end
	end

	return merged
end

function Utils.GetMotor6D(character: Model, name: string)
	for _, v in ipairs(character:GetDescendants()) do
		if v:IsA("Motor6D") and v.Name == name then
			return v
		end
	end
end

function Utils.SmoothCFrame(a: CFrame, b: CFrame, alpha: number)
	return a:Lerp(b, alpha)
end

return Utils