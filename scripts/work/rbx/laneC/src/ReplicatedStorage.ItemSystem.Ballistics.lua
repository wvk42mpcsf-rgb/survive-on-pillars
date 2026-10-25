-- Ballistics (Tab, v96 item overhaul): the ONE projectile path every ranged item uses, shared by the server
-- (authoritative hits), the client aim arc and the client projectile visuals, so what you see is what flies.
-- Path: p(t) = origin + v0*t + 0.5*g*t^2 with g = (0, -gravity, 0) (each item picks its own lighter gravity).
local Ballistics = {}

function Ballistics.position(origin: Vector3, v0: Vector3, gravity: number, t: number): Vector3
	return origin + v0 * t + Vector3.new(0, -0.5 * gravity * t * t, 0)
end

function Ballistics.velocity(v0: Vector3, gravity: number, t: number): Vector3
	return v0 + Vector3.new(0, -gravity * t, 0)
end

-- speed for a charge 0..1 (eased so a half draw is clearly weaker than a full one)
function Ballistics.speedFor(proj, charge: number): number
	local c = math.clamp(charge, 0, 1)
	return proj.speedMin + (proj.speedMax - proj.speedMin) * (c ^ 0.85)
end

-- Exact Beam control points for the parabola from t=0 to t=t1 (a parabola is a quadratic Bezier; a Beam is a cubic one).
-- Returns curveSize0, curveSize1, cframe0, cframe1 (world CFrames for Attachment0/Attachment1 on an origin-aligned part).
function Ballistics.beamCurve(origin: Vector3, v0: Vector3, gravity: number, t1: number)
	local g = Vector3.new(0, -gravity, 0)
	local p3 = origin + v0 * t1 + g * (0.5 * t1 * t1)
	local v1 = v0 + g * t1
	local p1 = origin + v0 * (t1 / 3)
	local p2 = p3 - v1 * (t1 / 3)
	local curve0 = (p1 - origin).Magnitude
	local curve1 = (p2 - p3).Magnitude
	local b = p3 - origin
	if b.Magnitude < 1e-3 then b = Vector3.new(0, 0, -1) end
	b = b.Unit
	local r1 = (p1 - origin)
	r1 = r1.Magnitude > 1e-4 and r1.Unit or b
	local r2 = (p2 - p3)
	r2 = r2.Magnitude > 1e-4 and r2.Unit or -b
	local u1 = r1:Cross(b)
	if u1.Magnitude < 1e-4 then u1 = Vector3.new(0, 1, 0):Cross(r1) end
	if u1.Magnitude < 1e-4 then u1 = Vector3.new(1, 0, 0) end
	u1 = u1.Unit
	local u2 = r2:Cross(b)
	if u2.Magnitude < 1e-4 then u2 = u1 end
	u2 = u2.Unit
	local b1 = u1:Cross(r1).Unit
	local b2 = u2:Cross(r2).Unit
	local cf0 = CFrame.fromMatrix(origin, r1, u1, b1)
	local cf1 = CFrame.fromMatrix(p3, r2, u2, b2)
	return curve0, -curve1, cf0, cf1
end

-- Walk the path in small steps with a cast function cast(from, to) -> (hitPos, hitInstance, normal) | nil.
-- Returns hitTime, hitPos, hitInstance, normal (hitTime = maxTime and nil instance when nothing was hit).
function Ballistics.trace(origin: Vector3, v0: Vector3, gravity: number, maxTime: number, step: number, cast)
	local t, prev = 0, origin
	while t < maxTime do
		local nt = math.min(t + step, maxTime)
		local p = Ballistics.position(origin, v0, gravity, nt)
		local hitPos, inst, normal = cast(prev, p)
		if hitPos then
			local seg = (p - prev).Magnitude
			local frac = seg > 1e-4 and math.clamp((hitPos - prev).Magnitude / seg, 0, 1) or 0
			return t + (nt - t) * frac, hitPos, inst, normal
		end
		prev, t = p, nt
	end
	return maxTime, prev, nil, nil
end

-- Launch direction (unit) from origin to hit target with speed under gravity. Picks the low arc.
-- Returns nil when the target is out of reach at that speed.
function Ballistics.solve(origin: Vector3, target: Vector3, speed: number, gravity: number, high: boolean?)
	local d = target - origin
	local flat = Vector3.new(d.X, 0, d.Z)
	local x = flat.Magnitude
	local y = d.Y
	if x < 1e-3 then return (y >= 0 and Vector3.new(0, 1, 0) or Vector3.new(0, -1, 0)) end
	if gravity <= 1e-3 then return d.Unit end -- v194: no gravity = a straight line (the old formula divided 0 by 0)
	local v2 = speed * speed
	local disc = v2 * v2 - gravity * (gravity * x * x + 2 * y * v2)
	if disc < 0 then return nil end
	local root = math.sqrt(disc)
	local tanA = high and (v2 + root) / (gravity * x) or (v2 - root) / (gravity * x)
	local ang = math.atan(tanA)
	local f = flat.Unit
	return (f * math.cos(ang) + Vector3.new(0, math.sin(ang), 0)).Unit
end

-- ===== v194 aim (Nguyen: guns + bows hit where you aim, thrown things drop) =====
-- The launch direction for a shot from origin toward the aimed point. Before v194 every item flew straight AT the
-- aimed point and gravity pulled it down, so everything landed low. Now each item's proj.assist (Defs.Ballistics)
-- says how much of that drop the launch corrects: the elevation is blended from the straight line (assist 0) to the
-- exact solve that passes through the point (assist 1). Out of reach: the max-distance throw toward it, blended the
-- same way. Gravity 0 (guns, rockets, magic bolts): the straight line itself, exact.
local function elevDir(flat: Vector3, e: number): Vector3
	return (flat * math.cos(e) + Vector3.new(0, math.sin(e), 0)).Unit
end
function Ballistics.aimDir(proj, origin: Vector3, target: Vector3, speed: number, assistOverride: number?): Vector3?
	local d = target - origin
	if d.Magnitude < 1e-3 then return nil end
	local straight = d.Unit
	local g = proj.gravity or 0
	local a = assistOverride or proj.assist
	if a == nil then a = 1 end
	if proj.path or g <= 1e-3 or a <= 0 then return straight end
	local flat = Vector3.new(d.X, 0, d.Z)
	local x = flat.Magnitude
	if x < 0.5 then return straight end
	flat = flat / x
	local e0 = math.atan2(d.Y, x)
	local sol = Ballistics.solve(origin, target, speed, g, proj.arc == "high")
	local e1 = sol and math.asin(math.clamp(sol.Y, -1, 1)) or (math.pi / 4 + e0 / 2)
	local e = e0 + a * (e1 - e0)
	return elevDir(flat, math.clamp(e, -1.45, 1.45))
end

-- Bots use the same table but aim like a beginner: they aim at the body (where the shot should land) and guess the
-- lead themselves. lead = how much of the drop they correct (1 = perfect); jitter is added by the caller.
function Ballistics.botDir(proj, origin: Vector3, target: Vector3, speed: number, lead: number): Vector3?
	local g = proj.gravity or 0
	if proj.path or g <= 1e-3 then return Ballistics.aimDir(proj, origin, target, speed) end
	return Ballistics.aimDir(proj, origin, target, speed, math.clamp(lead, 0, 1.15))
end

-- rotate a direction by yaw/pitch errors in degrees (bot aim error). Explicit yaw/pitch (no CFrame.lookAt: its
-- straight-along-Z case is degenerate in some runtimes).
function Ballistics.jitter(dir: Vector3, yawDeg: number, pitchDeg: number): Vector3
	if dir.Magnitude < 1e-6 then return dir end
	local u = dir.Unit
	local yaw = math.atan2(-u.X, -u.Z)
	local pitch = math.asin(math.clamp(u.Y, -1, 1))
	return CFrame.fromEulerAnglesYXZ(math.clamp(pitch + math.rad(pitchDeg), -1.55, 1.55), yaw + math.rad(yawDeg), 0).LookVector
end

-- ===== v107 Boomerang path (shared by the server hits, the aim preview and every client's visual) =====
-- v0's direction is where it's thrown and its LENGTH is how far out it goes (R studs). It curves out to the thrower's
-- right and swings back on a wider line (a teardrop), landing back on the throw spot at t = boomerangTime(R).
local G_PEAK = 0.5785 -- max of f*sin(pi f) on 0..1 (at f ~ 0.645)
function Ballistics.boomerangTime(R: number): number
	return 0.75 + R * 0.018
end
function Ballistics.boomerangPos(origin: Vector3, v0: Vector3, bulge: number, t: number): Vector3
	local R = v0.Magnitude
	local T = Ballistics.boomerangTime(R)
	local f = math.clamp(t / T, 0, 1)
	local d = R > 1e-3 and v0 / R or Vector3.new(0, 0, -1)
	local flat = Vector3.new(d.X, 0, d.Z)
	if flat.Magnitude < 1e-3 then flat = Vector3.new(0, 0, -1) end
	flat = flat.Unit
	local dy = math.clamp(d.Y, -0.35, 0.35)
	local right = Vector3.new(-flat.Z, 0, flat.X)
	local s = math.sin(math.pi * f)
	return origin + (flat + Vector3.new(0, dy, 0)) * (R * s) + right * (bulge * f * s / G_PEAK)
end

-- one entry point for any item's path: the parabola for most things, the boomerang loop for path = "boomerang"
function Ballistics.pathPos(proj, origin: Vector3, v0: Vector3, t: number): Vector3
	if proj.path == "boomerang" then return Ballistics.boomerangPos(origin, v0, proj.bulge or 6, t) end
	return Ballistics.position(origin, v0, proj.gravity, t)
end
function Ballistics.pathVel(proj, origin: Vector3, v0: Vector3, t: number): Vector3
	if proj.path == "boomerang" then
		local h = 1 / 120
		local a = Ballistics.boomerangPos(origin, v0, proj.bulge or 6, math.max(0, t - h))
		local b = Ballistics.boomerangPos(origin, v0, proj.bulge or 6, t + h)
		return (b - a) / (2 * h)
	end
	return Ballistics.velocity(v0, proj.gravity, t)
end
function Ballistics.pathLife(proj, v0: Vector3): number
	if proj.path == "boomerang" then return Ballistics.boomerangTime(v0.Magnitude) end
	return proj.life or 3
end

return Ballistics
