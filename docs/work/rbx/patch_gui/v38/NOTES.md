v38 WIP (task 20f38e57). Plan: 1) fit(): symmetric side inset capped 8% width, main X at scale 0.5, width from gui.AbsoluteSize; refit on open + delays.
2) filler buildReel (DONE in RollView.wip.lua). 3) odds popup toggle (OddsPop + OddsCatch in panel, z 60/61), close on roll start.
4) spin: custom curve p=0.7*(1-(1-u)^6)+0.3*(1-(1-u)^2.2), NORMAL 3.0 FAST/AUTO 2.0, RenderStepped driven, small landing offset then settle.
Server: AntiCheat rateLimit PerformRoll 3/1s -> no server change needed.
Harness: copy harness_v37 -> harness_v38, add L.SAFE inset sim in lib_harness (ScreenGui DeviceSafeInsets), centre checks, odds toggle, durations, filler stats.

STATUS t+14min: RollView.lua v38 done; harness_v38_roll ALL PASS shot/ipad/phone/pc + phone notch/notchbug/lopsided. v37 repro off-centre on notchbug (16 vs 134) & lopsided (74 vs 192). lib_harness has L.SAFE. Next: renders, apply_v38, compile, publish.
