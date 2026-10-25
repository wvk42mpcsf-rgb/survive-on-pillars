#!/usr/bin/env python3
"""apply_itemhandler_patch.py — Tab, lane C, Oct 14 2026. Two additive edits in ServerScriptService.ItemHandler so a raised
Shield pays meter for each blocked hit: (1) one line in push() where a push meets a protected target (the existing early
return), (2) a thin wrapper on the ItemFX remote that sees every "block" effect the server already fires (192 sites: AOE
blasts, zones, beams...). Both only CALL CombatUtil.onShieldBlock (set by MeterItemServer; nil = nothing happens).
Force, hit detection, cooldowns, targets and every return value are unchanged; the client still gets the same events.
Usage: python3 apply_itemhandler_patch.py <ItemHandler source .lua>   (in place; the anchor must match exactly once)"""
import sys
OLD = """	if CombatUtil.isProtected(model) then
		-- v134: the Paper Airplane sneaks past a raised Shield, but never past other immunity
		local onlyShield = ignoreShield and model:FindFirstChild(CombatUtil.SHIELD_NAME) and not model:GetAttribute("SlothImmune")
			and not (Players:GetPlayerFromCharacter(model) and Players:GetPlayerFromCharacter(model):GetAttribute("SlothImmune"))
		if not onlyShield then return false end"""
NEW = """	if CombatUtil.isProtected(model) then
		-- v134: the Paper Airplane sneaks past a raised Shield, but never past other immunity
		local onlyShield = ignoreShield and model:FindFirstChild(CombatUtil.SHIELD_NAME) and not model:GetAttribute("SlothImmune")
			and not (Players:GetPlayerFromCharacter(model) and Players:GetPlayerFromCharacter(model):GetAttribute("SlothImmune"))
		if not onlyShield and CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, knocker, power) end -- [lane C] meter item: a blocked hit costs Shield meter
		if not onlyShield then return false end"""
OLD2 = """local fxEvent = remote(remotes, "ItemFX")
"""
NEW2 = """local fxEvent = remote(remotes, "ItemFX")
do -- [lane C] meter item: every "block" effect the server shows is a blocked hit, so a raised Shield pays meter for it
	local realFx = fxEvent
	fxEvent = {
		FireAllClients = function(_, kind, a, b, ...)
			if kind == "block" and CombatUtil.onShieldBlock and typeof(b) == "Instance" then pcall(CombatUtil.onShieldBlock, b, nil, nil) end
			return realFx:FireAllClients(kind, a, b, ...)
		end,
		FireClient = function(_, ...) return realFx:FireClient(...) end,
	}
end
"""
if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    p = sys.argv[1]
    src = open(p, encoding="utf-8").read()
    if "[lane C] meter item" in src:
        print("ItemHandler: already patched, skipped"); sys.exit(0)
    for old in (OLD, OLD2):
        n = src.count(old)
        if n != 1: sys.exit(f"ItemHandler: anchor found {n} times (need 1), nothing written:\n{old}")
    src = src.replace(OLD, NEW, 1).replace(OLD2, NEW2, 1)
    open(p, "w", encoding="utf-8").write(src)
    print("ItemHandler: 1 line in push() + the ItemFX 'block' tap (10 lines) added")
