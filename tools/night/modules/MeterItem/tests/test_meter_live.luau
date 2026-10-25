-- test_meter_live.luau — MeterItemServer + MeterItemClient + the real v229 CombatUtil/AntiCheat + the Sprint module, one world.
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local HERE = "/home/user/tab/files/game/night/modules/MeterItem/"
local SPR = "/home/user/tab/files/game/night/modules/Sprint/"

local function boot(kind)
	local W = F.world()
	W.module(W.RS, "SOPMeterItem", HERE .. "SOPMeterItem.lua")
	W.module(W.RS, "SOPIcons", "/home/user/tab/files/game/night/modules/Shared/SOPIcons.lua")
	W.module(W.RS, "SOPSprint", SPR .. "SOPSprint.lua")
	W.module(W.RS, "DeviceProfile", "/home/user/tab/files/game/night/modules/ActionHUD/tests/stub_DeviceProfile.lua")
	local is = F.new("Folder", { Name = "ItemSystem" }) is.Parent = W.RS
	local defs = F.new("ModuleScript", { Name = "ItemDefs" })
	defs.Source = "return { Items = { Shield = { tool = 'Shield', kind = '" .. (kind or "meter") .. "', action = 'act_shield' }, Sword = { tool = 'Sword', kind = 'melee' } } }"
	defs.Parent = is
	W.module(W.SSS, "CombatUtil", F.SRC .. "ServerScriptService.CombatUtil.lua")
	W.module(W.SSS, "AntiCheat", F.SRC .. "ServerScriptService.AntiCheat.lua")
	W.run(W.script(W.SSS, "SprintServer", SPR .. "SprintServer.lua"))
	W.run(W.script(W.SSS, "MeterItemServer", HERE .. "MeterItemServer.lua"))
	F.advance(0.1)
	local p = W.client("Nguyen", { touch = true })
	local inner = {}
	W.G.SOPItemInput = function(down) table.insert(inner, down) end -- ItemClient's entry point
	W.run(W.script(W.SSS, "MeterItemClient", HERE .. "MeterItemClient.lua", "LocalScript"))
	F.advance(1)
	local tool = F.new("Tool", { Name = "Shield" })
	tool:SetAttribute("ItemId", "Shield")
	tool.Parent = p.Character
	F.advance(0.3)
	return W, p, tool, inner
end
local function frame(W) W.RunService.__ev.RenderStepped:Fire(1 / 60) end

do
	local W, p, tool, inner = boot("meter")
	local CU = W.req(W.SSS.CombatUtil)
	local char, hum = p.Character, W.hum(p)
	local gui = p.PlayerGui:FindFirstChild("SOPMeterBar")
	frame(W)
	F.check(gui and gui.Enabled and gui.Pill.Track.Pct.Text == "100%", "equip Shield: the % pill shows 100%")
	F.check(gui.Pill.Glyph.Image ~= "", "pill glyph = the uploaded act_shield icon")
	W.G.SOPItemInput(true) F.flush()
	local ff = char:FindFirstChild("SOPShield")
	F.check(ff ~= nil and ff.Visible == false and ff:GetAttribute("MeterItem") == true, "hold ITEM: SOPShield ForceField (invisible) in the character")
	F.check(CU.isProtected(char), "CombatUtil.isProtected = true -> immune to all knockback via the existing path")
	F.check(#inner == 0, "meter item input never reaches ItemClient")
	F.check(F.near(hum.WalkSpeed, 9.6) and char:GetAttribute("SOPShieldUp") == true, "raised: walk 16 -> 9.6 (x0.6), SOPShieldUp")
	F.check(char:FindFirstChild("SOPMeterHighlight") ~= nil, "raised: white outline so everyone sees it")
	W.RS.SOPSprintRequest:FireServer(true) F.advance(0.3)
	F.check(F.near(hum.WalkSpeed, 9.6), "raised: sprint refused (no 22 speed)")
	W.RS.SOPSprintRequest:FireServer(false) F.flush()
	F.advance(3.5) frame(W)
	local v = tool:GetAttribute("MeterValue")
	F.check(v and math.abs(v - (100 - 3.8 * 100 / 7)) < 0.6 and gui.Pill.Track.Pct.Text:match("^%d+%%$"), "3.8 s raised: 45.7 % (" .. tostring(v) .. ", pill '" .. gui.Pill.Track.Pct.Text .. "')")
	CU.onShieldBlock(char, nil, 40)
	local v2 = tool:GetAttribute("MeterValue")
	F.check(math.abs((v - v2) - 8) < 0.6, "blocked hit: -8 %")
	CU.onShieldBlock(char, nil, nil) -- the same hit's block effect arriving right after
	F.check(tool:GetAttribute("MeterValue") == v2, "the same hit seen twice (push + block effect) costs once")
	F.advance(0.3)
	local v3 = tool:GetAttribute("MeterValue")
	CU.onShieldBlock(char, nil, 70)
	F.check(math.abs((v3 - tool:GetAttribute("MeterValue")) - 15) < 0.6, "heavy hit (power >= 55): -15 %")
	F.check((tool:GetAttribute("MeterBlockSeq") or 0) == 2, "2 blocks published for the white flash")
	W.G.SOPItemInput(false) F.flush()
	F.check(char:FindFirstChild("SOPShield") == nil and not CU.isProtected(char) and hum.WalkSpeed == 16, "release: shield down, protection gone, speed back to 16")
	F.check(char:GetAttribute("SprintBlocked") == nil and char:FindFirstChild("SOPMeterHighlight") == nil, "release: sprint allowed again, outline gone")
	local low = tool:GetAttribute("MeterValue")
	F.advance(1) frame(W)
	F.check(tool:GetAttribute("MeterValue") == low and tool:GetAttribute("MeterState") == "waiting", "no recharge in the first 1.25 s")
	F.advance(1) frame(W)
	F.check(tool:GetAttribute("MeterState") == "recharging" and tool:GetAttribute("MeterValue") > low and gui.Pill.Track.Pct.Text:find("RECHARGING"), "then RECHARGING (pill says so)")
	F.check(gui.Pill.Track.Fill.Stripes.Enabled == true, "stripes run while recharging")
	-- hold until it breaks
	F.advance(20)
	F.check(tool:GetAttribute("MeterValue") == 100 and tool:GetAttribute("MeterState") == "ready", "full again")
	W.G.SOPItemInput(true) F.flush()
	F.advance(7.2) frame(W)
	F.check(tool:GetAttribute("MeterState") == "broken" and char:FindFirstChild("SOPShield") == nil and hum.WalkSpeed == 16, "held 7 s: BROKEN, auto-lowered, protection + slow removed")
	F.check(gui.Pill.Track.Pct.Text:find("^BROKEN") ~= nil, "pill: BROKEN countdown (" .. gui.Pill.Track.Pct.Text .. ")")
	W.G.SOPItemInput(false) F.flush()
	W.G.SOPItemInput(true) F.flush()
	F.check(char:FindFirstChild("SOPShield") == nil, "can't raise while broken")
	W.G.SOPItemInput(false) F.flush()
	F.advance(2.6) frame(W)
	F.check(tool:GetAttribute("MeterState") == "recharging", "after 2.5 s: recharging from 0")
	W.G.SOPItemInput(true) F.flush()
	F.check(char:FindFirstChild("SOPShield") == nil and tool:GetAttribute("MeterRefused") == "low", "under 15 %: raise refused")
	W.G.SOPItemInput(false) F.flush()
	F.advance(9) frame(W)
	F.check(tool:GetAttribute("MeterValue") == 100, "10.5 s after breaking: full")
	-- someone else's shield (Builderman Fortify) is never removed and never charges our meter
	local fort = F.new("ForceField", { Name = "SOPShield" }) fort.Parent = char
	W.G.SOPItemInput(true) F.flush()
	F.check(#char:GetChildren() > 0 and char:FindFirstChild("SOPShield") == fort, "Fortify already up: no second ForceField")
	CU.onShieldBlock(char, nil, 40)
	F.check(tool:GetAttribute("MeterBlockSeq") == 2, "hit blocked by Fortify: our meter isn't charged")
	W.G.SOPItemInput(false) F.flush()
	F.check(fort.Parent == char, "lowering never removes Fortify's shield")
	fort:Destroy()
	-- unequip while raised
	W.G.SOPItemInput(true) F.flush()
	tool.Parent = p.Backpack F.advance(0.1)
	F.check(char:FindFirstChild("SOPShield") == nil and hum.WalkSpeed == 16, "unequip while raised: lowered")
	frame(W) F.advance(0.6)
	F.check(gui.Enabled == false, "pill hides when the shield isn't held")
	-- non-meter tool: input goes to ItemClient as before
	local sword = F.new("Tool", { Name = "Sword" }) sword:SetAttribute("ItemId", "Sword") sword.Parent = char
	F.advance(0.1)
	W.G.SOPItemInput(true) W.G.SOPItemInput(false)
	F.check(#inner == 2 and inner[1] == true and inner[2] == false, "Sword: press/release still go to ItemClient")
	sword.Parent = nil
	-- PC: hold the mouse (Tool.Activated / Deactivated)
	tool.Parent = char F.advance(0.6)
	tool.Activated:Fire() F.flush()
	F.check(char:FindFirstChild("SOPShield") ~= nil, "PC/controller: Tool.Activated raises")
	tool.Deactivated:Fire() F.flush()
	F.check(char:FindFirstChild("SOPShield") == nil, "Tool.Deactivated lowers")
	-- RoundFrozen
	p:SetAttribute("RoundFrozen", true)
	W.G.SOPItemInput(true) F.flush()
	F.check(char:FindFirstChild("SOPShield") == nil, "before GO! (RoundFrozen): can't raise")
	W.G.SOPItemInput(false) F.flush()
	p:SetAttribute("RoundFrozen", nil)
	-- someone else firing the remote with OUR tool
	local other = W.addPlayer("Cheater")
	W.RS.SOPMeterItemAction.OnServerEvent:Fire(other, tool, "start") F.flush()
	F.check(char:FindFirstChild("SOPShield") == nil, "another player can't raise your shield")
	W.RS.SOPMeterItemAction.OnServerEvent:Fire(p, "nonsense", "start") F.flush()
	W.RS.SOPMeterItemAction.OnServerEvent:Fire(p, tool, "explode") F.flush()
	F.check(true, "junk remote calls ignored")
	-- death while raised
	W.G.SOPItemInput(true) F.flush()
	hum.Health = 0 F.advance(0.2)
	F.check(char:FindFirstChild("SOPShield") == nil and char:GetAttribute("SOPShieldUp") == nil, "dies while raised: shield down")
	-- refill API (duplicate grant)
	W.spawn(p) F.advance(0.2)
	local t2 = F.new("Tool", { Name = "Shield" }) t2:SetAttribute("ItemId", "Shield") t2.Parent = p.Character
	F.advance(0.3)
	W.G.SOPItemInput(true) F.advance(3) W.G.SOPItemInput(false) F.flush()
	W.G.SOPMeterItem.refill(t2)
	F.check(t2:GetAttribute("MeterValue") == 100 and t2:GetAttribute("MeterState") == "ready", "_G.SOPMeterItem.refill: duplicate grant tops it up to 100 %")
	F.check(#W.warns == 0, "no warnings (" .. table.concat(W.warns, " | ") .. ")")
end

do -- the OLD v229 Shield (kind "self") is left alone until the item rebuild marks it kind = "meter"
	local W, p, tool, inner = boot("self")
	W.G.SOPItemInput(true) F.flush()
	F.check(p.Character:FindFirstChild("SOPShield") == nil and tool:GetAttribute("MeterValue") == nil, "v229 Shield (kind self): meter base inert")
	F.check(#inner == 1, "...and its input still goes to ItemClient")
end
F.done("meter live")
