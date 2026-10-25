-- ItemAnims (Tab, v96): plays the item animations (uploaded R6 + R15 versions, ids in ItemDefs.Anims) on a Humanoid.
-- Client: a player's own Animator replicates to everyone. Tracks are cached per Humanoid.
local Defs = require(script.Parent:WaitForChild("ItemDefs"))
local ItemAnims = {}
local cache = setmetatable({}, { __mode = "k" })

local function rigOf(hum) return hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15" end

function ItemAnims.track(hum, name)
	if not hum or not name then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local c = cache[hum]
	if not c then c = {} cache[hum] = c end
	if c[name] ~= nil then return c[name] or nil end
	local idv = Defs.Anims[rigOf(hum)][name]
	if not idv then c[name] = false return nil end
	local a = Instance.new("Animation")
	a.AnimationId = idv
	local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
	c[name] = ok and tr or false
	return ok and tr or nil
end

function ItemAnims.play(hum, name, fade, speed, weight)
	local tr = ItemAnims.track(hum, name)
	if tr then tr:Play(fade or 0.12, weight or 1, speed or 1) end
	return tr
end

function ItemAnims.stop(hum, name, fade)
	local c = hum and cache[hum]
	local tr = c and c[name]
	if tr then tr:Stop(fade or 0.15) end
end

function ItemAnims.stopAll(hum, fade)
	local c = hum and cache[hum]
	if not c then return end
	for _, tr in pairs(c) do if tr then pcall(function() tr:Stop(fade or 0.15) end) end end
end

return ItemAnims
