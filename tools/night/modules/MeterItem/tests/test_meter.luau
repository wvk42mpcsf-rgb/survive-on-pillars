-- test_meter.luau — the pure meter math against lane B's canonical Shield numbers (ITEMS-REBUILD 3.1).
local F = require("../../_testlib/fake")
local HERE = "/home/user/tab/files/game/night/modules/MeterItem/"
local W = F.world()
local Meter = W.req(W.module(W.RS, "SOPMeterItem", HERE .. "SOPMeterItem.lua"))
local S = Meter.Items.Shield
local near = F.near

F.check(S.mode == "recharge" and S.seconds == 7 and S.minToUse == 15 and S.hitCost == 8 and S.heavyCost == 15
	and S.rechargeDelay == 1.25 and S.rechargePerSec == 12.5 and S.breakLockout == 2.5 and S.walkMult == 0.6 and S.jumpMult == 0.8 and S.noSprint,
	"Shield config = lane B's numbers (7 s, >=15 %, 8/15 %, 1.25 s delay, 12.5 %/s, 2.5 s broken, x0.6 walk, x0.8 jump, no sprint)")

do -- full drain = exactly 7 s, then BROKEN 2.5 s, then 8 s back to full (10.5 s)
	local m = Meter.new(S, 0)
	F.check(m:start(0) == true and m:state(0) == "active", "raise at 100 %")
	F.check(near(m:percent(), 50, 1e-6) or (m:step(3.5) and false) or near(m:percent(), 50, 1e-6), "3.5 s raised = 50 %")
	m:step(6.99)
	F.check(m.active and m:percent() > 0, "still up at 6.99 s")
	local ev = m:step(7.01)
	F.check(ev == "broke" and not m.active and m:state(7.01) == "broken", "7.0 s: meter empty -> BROKEN, auto-lowered")
	local ok, why = m:start(8)
	F.check(not ok and why == "broken", "can't raise while broken")
	F.check(m:state(9.49) == "broken" and m:state(9.51) ~= "broken", "broken lasts exactly 2.5 s")
	m:step(9.5 + 4)
	F.check(near(m:percent(), 50, 1e-6), "recharges 12.5 %/s right after the lockout (no extra delay)")
	m:step(17.5)
	F.check(near(m:percent(), 100, 1e-6) and m:state(17.5) == "ready", "back to full 10.5 s after breaking")
end

do -- lowering: 1.25 s delay, then 12.5 %/s; min 15 % to raise
	local m = Meter.new(S, 0)
	m:start(0) m:stop(6) -- 6/7 used
	local p = m:percent()
	F.check(near(p, 100 - 600 / 7, 1e-6), "6 s raised -> 14.29 % left")
	F.check(m:state(6.5) == "waiting" and near(m:percent(), p, 1e-9), "no recharge for 1.25 s after lowering")
	local ok, why = m:start(6.6)
	F.check(not ok and why == "low", "can't raise under 15 % (14.3 %)")
	m:step(7.25 + 0.06)
	F.check(m:state(7.31) == "recharging", "recharging after 1.25 s")
	F.check(m:start(7.31) == true, "15 % reached -> can raise again")
end

do -- blocked hits
	local m = Meter.new(S, 0)
	m:start(0)
	local cost = m:hit(0, false)
	F.check(cost == 8 and near(m:percent(), 92, 1e-9), "blocked hit: -8 %")
	cost = m:hit(0, true)
	F.check(cost == 15 and near(m:percent(), 77, 1e-9), "blocked explosion / slam: -15 %")
	m:stop(0)
	F.check(m:hit(0.1, true) == 0 and near(m:percent(), 77, 1e-9), "a hit while lowered costs nothing (it isn't blocked)")
	m.value = 10 m:start(1)
	F.check(not m.active, "(10 % < 15 %: refused)")
	m.value = 15 m:start(1)
	local _, ev = m:hit(1, true)
	F.check(ev == "broke" and m:state(1) == "broken" and m.value == 0, "a hit that empties the meter breaks it")
	F.check(m:state(3.49) == "broken" and m:state(3.51) == "recharging", "...2.5 s lockout from the hit")
end

do -- step is exact: many small steps == one big one
	local a, b = Meter.new(S, 0), Meter.new(S, 0)
	a:start(0) b:start(0)
	for i = 1, 300 do a:step(i * 0.017) end
	b:step(300 * 0.017)
	a:stop(5.1) b:stop(5.1)
	for i = 1, 400 do a:step(5.1 + i * 0.02) end
	b:step(5.1 + 400 * 0.02)
	F.check(near(a:percent(), b:percent(), 1e-6), "frame-by-frame == one step (no drift)")
end

do -- refill + fuel mode
	local m = Meter.new(S, 0)
	m:start(0) m:step(7.5)
	m:refill(8)
	F.check(m:state(8) == "ready" and m:percent() == 100, "duplicate grant: refill to 100 % (and un-breaks)")
	local f = Meter.new(Meter.Items.GustFan, 0)
	f:start(0) f:stop(1)
	f:step(100)
	F.check(near(f:percent(), 100 - 100 / 3, 1e-6), "fuel mode: never refills")
	f:start(100)
	local ev = f:step(110)
	F.check(ev == "empty" and f:state(110) == "empty" and not f:start(111), "fuel mode: empty = used up, can't start")
end
F.check(Meter.text("active", 72.4) == "72%" and Meter.text("recharging", 40) == "RECHARGING 40%" and Meter.text("broken", 0, 1.26) == "BROKEN 1.3", "pill text: 72% / RECHARGING 40% / BROKEN 1.3")
F.done("meter math")
