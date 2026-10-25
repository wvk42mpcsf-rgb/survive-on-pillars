-- test_polish_place.luau <place.rbxl> [N] (Tab, Oct 14 2026): applies the polish IN MEMORY to a real backup and checks it.
-- lune run test_polish_place.luau ../../../surviveonpillars-TEST-v24Xbackup.rbxl 245     (from this tests/ directory)
-- Proves: the lighting values land exactly (and brightness/exposure/bloom/sunrays/sky/water don't move), originals are in
-- ServerStorage.SOPv<N>_Removed, only BotAI's source changed (RoundSystem, items, knock, DataStore, Shop byte-identical),
-- pillars/lobby/leaderboards untouched, ambience pads are all outside the barriers and can't be touched, a second apply
-- is refused, and the place still serializes.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local P = require("../polish_apply")
local PATH, N = process.args[1], tonumber(process.args[2] or "245")
local fails = 0
local function check(c, m) if c then print("PASS", m) else fails += 1 print("FAIL", m) end return c end
local game = roblox.deserializePlace(fs.readFile(PATH))
local L, W, SS = game:GetService("Lighting"), game:GetService("Workspace"), game:GetService("ServerStorage")
local function g(o, p) local ok, v = pcall(function() return o[p] end) return ok and tostring(v) or "?" end

-- snapshot
local LPROPS = { "Technology", "Brightness", "ExposureCompensation", "TimeOfDay", "GeographicLatitude", "GlobalShadows", "ShadowSoftness", "Ambient",
	"OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "FogEnd", "FogStart", "FogColor" }
local before = {}
for _, p in ipairs(LPROPS) do before[p] = g(L, p) end
local function fxSnap()
	local t = {}
	for _, c in ipairs(L:GetChildren()) do
		local s = c.ClassName .. ":" .. c.Name
		for _, p in ipairs({ "Enabled", "Intensity", "Size", "Threshold", "Spread", "Brightness", "Contrast", "Saturation", "TintColor", "SkyboxUp", "SkyboxBk", "SunAngularSize" }) do s ..= "|" .. g(c, p) end
		t[c.Name] = s
	end
	return t
end
local fxBefore = fxSnap()
local terrain = W:FindFirstChildOfClass("Terrain")
local function waterSnap() local s = "" for _, p in ipairs({ "WaterColor", "WaterReflectance", "WaterTransparency", "WaterWaveSize", "WaterWaveSpeed" }) do s ..= g(terrain, p) .. "|" end return s end
local waterBefore = waterSnap()
local function partsSnap(root)
	local t = {}
	for _, d in ipairs(root:GetDescendants()) do
		local s = d.ClassName
		if d:IsA("BasePart") then s ..= g(d, "CFrame") .. g(d, "Size") .. g(d, "Color") .. g(d, "Material") .. g(d, "Transparency") .. g(d, "CanCollide") end
		if d:IsA("PointLight") or d:IsA("ParticleEmitter") then s ..= g(d, "Brightness") .. g(d, "Range") .. g(d, "Rate") .. g(d, "Enabled") end
		table.insert(t, d:GetFullName() .. "=" .. s)
	end
	table.sort(t)
	return table.concat(t, "\n")
end
local arenaBefore, lobbyBefore, lbBefore = partsSnap(W.Arena), partsSnap(W.LobbyHub), partsSnap(W.LeaderboardHub)
local srcBefore = {}
for _, d in ipairs(game:GetDescendants()) do
	if d:IsA("LuaSourceContainer") and not d:IsDescendantOf(SS) then srcBefore[d:GetFullName()] = d.Source end
end
local botBefore = game:GetService("ServerScriptService").BotAI.Source
local ccBefore = { Contrast = L.MainColor.Contrast, Saturation = L.MainColor.Saturation, Brightness = L.MainColor.Brightness }

-- apply
local res = P.apply(game, "../src", N)

-- 1. lighting
local near = function(a, b) return math.abs(a - b) < 1e-4 end
local oa = L.OutdoorAmbient
check(math.floor(oa.R * 255 + 0.5) == 156 and math.floor(oa.G * 255 + 0.5) == 166 and math.floor(oa.B * 255 + 0.5) == 186, "OutdoorAmbient 180,188,204 -> 156,166,186 (darker pillar sides)")
check(near(L.EnvironmentDiffuseScale, 0.3) and near(L.ShadowSoftness, 0.3), "EnvironmentDiffuseScale .4 -> .3, ShadowSoftness .2 -> .3")
check(near(L.MainColor.Contrast, 0.18) and near(L.MainColor.Saturation, 0.34), "ColorCorrection contrast .15 -> .18, saturation .30 -> .34")
local same = true
for _, p in ipairs(LPROPS) do
	if p ~= "OutdoorAmbient" and p ~= "EnvironmentDiffuseScale" and p ~= "ShadowSoftness" and g(L, p) ~= before[p] then same = false print("  changed", p) end
end
check(same, "every other Lighting value unchanged: Brightness " .. before.Brightness .. ", Exposure " .. before.ExposureCompensation .. ", time, shadows tech, ambient, colour shift, fog")
check(near(L.MainColor.Brightness, ccBefore.Brightness), "no brightness bump: ColorCorrection brightness stays " .. tostring(ccBefore.Brightness))
local fxAfter = fxSnap()
local fxSame = true
for k, v in pairs(fxBefore) do if k ~= "MainColor" and fxAfter[k] ~= v then fxSame = false print("  changed", k) end end
for k in pairs(fxAfter) do if fxBefore[k] == nil then fxSame = false print("  added", k) end end
check(fxSame, "Bloom, SunRays, Sky identical; no Atmosphere/DOF/new effect added")
check(waterSnap() == waterBefore, "Terrain water colour/reflectance/transparency/waves identical (water look unchanged)")

-- 2. originals
local bk = SS:FindFirstChild("SOPv" .. N .. "_Removed")
local lb = bk and bk:FindFirstChild("LightingBefore_polish")
local okB = lb ~= nil
if lb then for _, p in ipairs({ "OutdoorAmbient", "EnvironmentDiffuseScale", "ShadowSoftness" }) do if tostring(lb:GetAttribute(p)) ~= before[p] then okB = false end end end
check(okB, "old Lighting values saved as attributes on ServerStorage.SOPv" .. N .. "_Removed.LightingBefore_polish")
local cco = bk and bk:FindFirstChild("MainColor_before_polish")
check(cco ~= nil and near(cco.Contrast, ccBefore.Contrast) and near(cco.Saturation, ccBefore.Saturation) and cco.Enabled == false, "old ColorCorrection kept (disabled copy) in the same folder")
local bo = bk and bk:FindFirstChild("BotAI_before_polish")
check(bo ~= nil and bo.Source == botBefore, "old BotAI kept in the same folder, byte-identical")

-- 3. sources: only BotAI changed, ImpactFX added
local changed, added = {}, {}
for _, d in ipairs(game:GetDescendants()) do
	if d:IsA("LuaSourceContainer") and not d:IsDescendantOf(SS) then
		local fn = d:GetFullName()
		if srcBefore[fn] == nil then table.insert(added, fn) elseif srcBefore[fn] ~= d.Source then table.insert(changed, fn) end
	end
end
check(#changed == 1 and changed[1] == "ServerScriptService.BotAI", "only ServerScriptService.BotAI's source changed (" .. table.concat(changed, ",") .. ")")
check(#added == 1 and added[1] == "StarterPlayer.StarterPlayerScripts.ImpactFX", "one new script: StarterPlayerScripts.ImpactFX (" .. table.concat(added, ",") .. ")")
local guarded = 0
for fn in pairs(srcBefore) do
	if fn:find("RoundSystem") or fn:find("ItemHandler") or fn:find("ItemsV2") or fn:find("ItemDefs") or fn:find("CombatUtil") or fn:find("KnockTag")
		or fn:find("DataSave") or fn:find("DataStore") or fn:find("Shop") or fn:find("WaterDeath") or fn:find("Lobby") then guarded += 1 end
end
check(guarded >= 8, ("RoundSystem / items / knock / DataStore / Shop / water scripts are among the byte-identical ones (%d of them)"):format(guarded))
local fx = res.fx
check(fx.ClassName == "LocalScript" and fx.Parent and fx.Parent.Name == "StarterPlayerScripts", "ImpactFX is a LocalScript in StarterPlayerScripts")

-- 4. geometry untouched
check(partsSnap(W.Arena) == arenaBefore, "Arena (pillars: colour, material, size, place, lights, sparkles; barriers; water controller) untouched")
check(partsSnap(W.LobbyHub) == lobbyBefore and partsSnap(W.LeaderboardHub) == lbBefore, "lobby (see-through floor) and leaderboards untouched")

-- 5. ambience
local amb = W:FindFirstChild("SOPAmbience")
local cnt, okA, okE, worst = 0, true, true, 1e9
for _, d in ipairs(amb:GetDescendants()) do
	if d:IsA("BasePart") then
		cnt += 1
		local p, s = d.CFrame.Position, d.Size
		local out = math.max(math.abs(p.X - 200) - s.X / 2, math.abs(p.Z) - s.Z / 2)
		worst = math.min(worst, out)
		if out < 362 or d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored or d.Transparency ~= 1 or d.CastShadow then okA = false end
	elseif d:IsA("ParticleEmitter") then
		if d.Rate > 6 or d.Texture:sub(1, 11) ~= "rbxasset://" then okE = false end
	end
end
check(cnt == 12 and okA, ("12 glint pads, every one fully outside the barriers (nearest edge %.0f studs from the centre, barrier 355-362), anchored, invisible, no collide/query/touch/shadow"):format(worst))
check(okE, "glint emitters are gentle (<= 6/s) and use built-in particle art (no uploads)")
check(g(amb, "ModelStreamingMode") == "Enum.ModelStreamingMode.Persistent", "SOPAmbience streams persistently (" .. g(amb, "ModelStreamingMode") .. ")")

-- 6. guard + serialize
local ok2 = pcall(P.apply, game, "../src", N)
check(not ok2, "a second apply is refused")
local okS, bytes = pcall(roblox.serializePlace, game)
check(okS and #bytes > 1000000, "the place still serializes (" .. (okS and #bytes or 0) .. " bytes)")
print(fails == 0 and "ALL PASS" or ("FAILS " .. fails))
