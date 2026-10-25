-- test_streaks.luau — StreakServer + StreakClient with the real v229 ServerUtil, one world.
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local HERE = "/home/user/tab/files/game/night/modules/Streaks/"

local W = F.world()
local Rules = W.req(W.module(W.RS, "SOPStreaks", HERE .. "SOPStreaks.lua"))
-- rules
F.check(Rules.banner(1) == nil and Rules.banner(2) == "DOUBLE KNOCK!" and Rules.banner(3) == "TRIPLE KNOCK!" and Rules.banner(4) == "4 KNOCKS!" and Rules.banner(5) == "RAMPAGE!" and Rules.banner(12) == "12 KNOCKS!", "banners: 2 DOUBLE, 3 TRIPLE, 4 count, 5 RAMPAGE, 12 count")
F.check(Rules.bounty(2) == 0 and Rules.bounty(3) == 50 and Rules.bounty(5) == 100 and Rules.bounty(20) == 250, "bounty: 0 / 50 at 3 / +25 each / max 250")
F.check(Rules.callout("Ann", 2) == nil and Rules.callout("Ann", 4) == nil and Rules.callout("Ann", 3):find("BOUNTY") and Rules.callout("Ann", 5) == "Ann is on a RAMPAGE! (5 knocks)", "callouts only at 3 and tiers (no spam)")
F.check(Rules.payout(100, true, false) == 200 and Rules.payout(100, false, true) == 150 and Rules.payout(100, true, true) == 300, "payout uses the KO-coin pass multipliers")
local elim = F.new("BindableEvent", { Name = "PlayerEliminated" }) elim.Parent = W.SSS
W.module(W.SSS, "ServerUtil", F.SRC .. "ServerScriptService.ServerUtil.lua")
W.run(W.script(W.SSS, "StreakServer", HERE .. "StreakServer.lua"))
F.advance(0.1)
local me = W.client("Nguyen", {})
W.run(W.script(W.SSS, "StreakClient", HERE .. "StreakClient.lua", "LocalScript"))
F.advance(6)
local function head(p) local h = F.new("Part", { Name = "Head" }) h.Parent = p.Character end
head(me)
local other = W.addPlayer("Kid") head(other)
local third = W.addPlayer("Ann") head(third)
for _, p in ipairs({ me, other, third }) do
	local ls = F.new("Folder", { Name = "leaderstats" }) ls.Parent = p
	local c = F.new("IntValue", { Name = "Coins", Value = 0 }) c.Parent = ls
	p:SetAttribute("InRound", true)
end
F.advance(0.1)
local gui = me.PlayerGui.SOPStreaks
local banner, chip = gui.Root.Banner, gui.Root.News
local function bot() return F.new("Model", { Name = "Bot" }) end
local log = W.RS.SOPStreakEvent.__ev.log

elim:Fire(nil, me, bot()) F.flush()
F.check(me:GetAttribute("KnockStreak") == 1 and banner.Visible == false, "1 knock (a bot): streak 1, no banner")
elim:Fire(nil, me, bot()) F.flush()
F.check(me:GetAttribute("KnockStreak") == 2 and banner.Visible and banner.Text.Text == "DOUBLE KNOCK!", "2 knocks: DOUBLE KNOCK! banner")
F.advance(2)
F.check(banner.Visible == false, "banner leaves after 1.6 s")
elim:Fire(other, me) F.flush()
F.check(me:GetAttribute("KnockStreak") == 3 and me:GetAttribute("Bounty") == 50, "3 knocks: TRIPLE + bounty 50")
local tag = me.Character:FindFirstChild("SOPBountyTag")
F.check(tag and tag.AlwaysOnTop and tag.Pill.Text == "BOUNTY 50", "gold BOUNTY 50 tag over the head, visible through walls")
F.check(chip.Visible and chip.Text:find("BOUNTY"), "you see 'You're the BOUNTY!'")
F.check(other:GetAttribute("KnockStreak") == 0, "the victim's own streak ended")
elim:Fire(nil, me, bot()) F.flush() elim:Fire(nil, me, bot()) F.flush()
F.check(me:GetAttribute("KnockStreak") == 5 and me:GetAttribute("Bounty") == 100 and tag.Pill.Text == "BOUNTY 100" and banner.Text.Text == "RAMPAGE!", "5 knocks: RAMPAGE!, bounty 100")
local sawCallout = false
for _, e in ipairs(log) do if e[1] == "all" and e[2] == "callout" and tostring(e[3]):find("RAMPAGE") then sawCallout = true end end
F.check(sawCallout, "server-wide callout 'Nguyen is on a RAMPAGE! (5 knocks)'")
-- Ann knocks me off -> claims 100 (Double Coins -> 200)
third:SetAttribute("Pass_DoubleCoins", true)
me:SetAttribute("InRound", false)
elim:Fire(me, third) F.advance(0.1)
F.check(third.leaderstats.Coins.Value == 200, "Ann knocks the bounty off: +100 x2 (Double Coins) = 200 cash")
F.check(me:GetAttribute("Bounty") == 0 and me:GetAttribute("KnockStreak") == 0 and me.Character:FindFirstChild("SOPBountyTag") == nil, "bounty + streak + tag cleared")
F.check(chip.Text:find("claimed") ~= nil, "everyone sees 'Ann claimed Nguyen's bounty! +200'")
local claims = 0
for _, e in ipairs(log) do if e[2] == "claimed" then claims += 1 end end
F.check(claims == 1, "claimed exactly once")
local lost = 0
for _, e in ipairs(log) do if e[2] == "lost" then lost += 1 end end
F.check(lost == 0, "a claimed bounty is not also 'washed away'")
-- Ann builds a bounty and falls on her own
for _ = 1, 3 do elim:Fire(nil, third, bot()) F.flush() end
F.check(third:GetAttribute("KnockStreak") == 4 and third:GetAttribute("Bounty") == 75, "Ann: my knock-off + 3 bots = 4 in a row, bounty 75")
third:SetAttribute("InRound", false)
elim:Fire(third, nil) F.advance(0.1)
lost = 0
for _, e in ipairs(log) do if e[2] == "lost" then lost += 1 end end
F.check(lost == 1 and third:GetAttribute("Bounty") == 0 and third.leaderstats.Coins.Value == 200, "falls with nobody to credit: bounty washes away, nobody paid")
-- rules: self-knock, out-of-round knocker, lobby
elim:Fire(other, other) F.flush()
F.check(other:GetAttribute("KnockStreak") == 0, "knocking yourself never counts")
elim:Fire(nil, me, bot()) F.flush()
F.check(me:GetAttribute("KnockStreak") == 0, "a credit that lands after you're out of the round doesn't start a streak")
me:SetAttribute("InRound", true) F.advance(0.1)
elim:Fire(nil, me, bot()) F.flush() elim:Fire(nil, me, bot()) F.flush()
F.check(me:GetAttribute("KnockStreak") == 2, "new round: counting from 0 again")
-- kit morph mid-round keeps streak and moves the tag
elim:Fire(nil, me, bot()) F.flush()
W.spawn(me) head(me) F.advance(0.1)
F.check(me:GetAttribute("KnockStreak") == 3 and me.Character:FindFirstChild("SOPBountyTag") ~= nil, "body swapped mid-round (kit morph): streak kept, tag moved")
-- new round resets
me:SetAttribute("InRound", false) F.advance(0.1) me:SetAttribute("InRound", true) F.advance(0.1)
F.check(me:GetAttribute("KnockStreak") == 0 and me:GetAttribute("Bounty") == 0, "next round starts clean")
F.check(#W.warns == 0, "no warnings")
F.done("streaks")
