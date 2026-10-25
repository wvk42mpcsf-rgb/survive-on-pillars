-- polish_apply.luau (Tab, Oct 14 2026): the SOP Test polish install as a function, used by apply_polish.luau and the tests.
-- apply(game, srcDir, N): N = the version number lane A publishes this as. Originals -> ServerStorage.SOPv<N>_Removed.
-- Changes: Lighting form-shading/contrast values (lighting.json), ServerScriptService.BotAI source, NEW
-- StarterPlayerScripts.ImpactFX (client visuals), NEW Workspace.SOPAmbience (sea glints outside the barriers).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local Color3, Vector3, CFrame, Instance = roblox.Color3, roblox.Vector3, roblox.CFrame, roblox.Instance
local NumberSequence, NumberSequenceKeypoint, NumberRange, ColorSequence, Vector2, Enum =
	roblox.NumberSequence, roblox.NumberSequenceKeypoint, roblox.NumberRange, roblox.ColorSequence, roblox.Vector2, roblox.Enum

local M = {}
M.LIGHT_AFTER = {
	OutdoorAmbient = Color3.fromRGB(156, 166, 186),
	EnvironmentDiffuseScale = 0.3,
	ShadowSoftness = 0.3,
}
M.CC_AFTER = { Contrast = 0.18, Saturation = 0.34 }
M.CENTER = Vector3.new(200, 0, 0)
M.BOX = 362 -- barrier half-size incl. margin (walls at +-355 from the centre); every ambience part is outside this
-- 12 glint patches (100x100) on the open sea, centred 430 studs out on each side of the square: their nearest edge is
-- 380 studs out, always outside the barrier box
M.GLINTS = {}
for _, a in ipairs({ -250, 0, 250 }) do
	table.insert(M.GLINTS, Vector3.new(200 + 430, 1.2, a)); table.insert(M.GLINTS, Vector3.new(200 - 430, 1.2, a))
	table.insert(M.GLINTS, Vector3.new(200 + a, 1.2, 430)); table.insert(M.GLINTS, Vector3.new(200 + a, 1.2, -430))
end

function M.apply(game, D, N)
	assert(type(N) == "number" and N > 240, "need the version number")
	local SS = game:GetService("ServerStorage")
	local name = "SOPv" .. N .. "_Removed"
	local bk = SS:FindFirstChild(name)
	if not bk then bk = Instance.new("Folder"); bk.Name = name; bk.Parent = SS end
	assert(not bk:FindFirstChild("LightingBefore_polish"), "polish already applied")
	local L = game:GetService("Lighting")
	-- 1. lighting: remember the old values, then set the new ones
	local before = Instance.new("Configuration"); before.Name = "LightingBefore_polish"
	for k in pairs(M.LIGHT_AFTER) do before:SetAttribute(k, L[k]) end
	before.Parent = bk
	local cc = L:FindFirstChild("MainColor")
	assert(cc and cc.ClassName == "ColorCorrectionEffect", "Lighting.MainColor missing")
	local ccOld = cc:Clone(); ccOld.Name = "MainColor_before_polish"; ccOld.Enabled = false; ccOld.Parent = bk
	for k, v in pairs(M.LIGHT_AFTER) do L[k] = v end
	for k, v in pairs(M.CC_AFTER) do cc[k] = v end
	-- 2. BotAI source swap (original kept, as a disabled-by-location copy)
	local SSS = game:GetService("ServerScriptService")
	local bot = SSS:FindFirstChild("BotAI")
	assert(bot and bot.ClassName == "ModuleScript", "BotAI missing")
	local old = bot:Clone(); old.Name = "BotAI_before_polish"; old.Parent = bk
	bot.Source = fs.readFile(D .. "/ServerScriptService.BotAI.lua")
	-- 3. ImpactFX (new client script)
	local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	assert(SPS and not SPS:FindFirstChild("ImpactFX"), "StarterPlayerScripts.ImpactFX already exists")
	local fx = Instance.new("LocalScript"); fx.Name = "ImpactFX"
	fx.Source = fs.readFile(D .. "/StarterPlayer.StarterPlayerScripts.ImpactFX.lua")
	fx.Parent = SPS
	-- 4. sea glints outside the barriers (non-collidable, invisible emitter pads; Settings Low Detail turns them off)
	local W = game:GetService("Workspace")
	assert(not W:FindFirstChild("SOPAmbience"), "Workspace.SOPAmbience already exists")
	local amb = Instance.new("Model"); amb.Name = "SOPAmbience"
	pcall(function() amb.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
	for i, p in ipairs(M.GLINTS) do
		local pad = Instance.new("Part"); pad.Name = "Glints" .. i
		pad.Anchored = true; pad.CanCollide = false; pad.CanQuery = false; pad.CanTouch = false; pad.CastShadow = false
		pad.Transparency = 1; pad.Size = Vector3.new(100, 0.2, 100); pad.CFrame = CFrame.new(p)
		pad.Material = Enum.Material.SmoothPlastic
		local e = Instance.new("ParticleEmitter"); e.Name = "SeaGlint"
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Rate = 4; e.Lifetime = NumberRange.new(0.5, 1.1); e.Speed = NumberRange.new(0, 0)
		e.EmissionDirection = Enum.NormalId.Top; e.LightEmission = 0.7; e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 2.6), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.6) })
		e.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		e.Rotation = NumberRange.new(0, 360)
		e.Parent = pad
		pad.Parent = amb
	end
	amb.Parent = W
	return { lighting = before, bot = old, fx = fx, ambience = amb }
end
return M
