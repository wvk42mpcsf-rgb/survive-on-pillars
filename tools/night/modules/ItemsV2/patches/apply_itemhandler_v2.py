#!/usr/bin/env python3
"""apply_itemhandler_v2.py — Tab, lane C2 (ItemsV2), Oct 14 2026. Small ADDITIVE edits to ServerScriptService.ItemHandler so
the v229 engine runs the 14-item roster. Apply AFTER ../../MeterItem/patches/apply_itemhandler_patch.py (that one adds the
2 Shield-meter hooks). No change to push(), knockback powers, hit detection, targets or cooldown rules.
  1. perform(): an item marked v2 in ItemDefs (the meter items: Shield, Phoenix Feather, Gust Fan) is handed to
     ItemHandler.v2Perform (set by ItemsV2Server) right after the existing frozen / sticky-hands check. This is how BOTS use
     meter items through the same BotUseItem path (players use them through the meter remote). Unset = refused (false).
  2. projectile hit: onHit "hookshot" (Hookshot) becomes the existing "hook" (hit a fighter: yank them) or the existing
     "grapple" (hit the world: reel yourself in).
  3. the Energy Drink branch also runs for any item with effect "energy" (Turbo Soda = the v229 Energy Drink, renamed).
  4. Freeze Ray on a shielded target fizzles WITHOUT spending the zap (ITEMS-REBUILD rule 8; the Swap Blaster already
     did this in v229). Cooldown still starts, the block effect still shows.
  5. blast(): a blocked explosion tells the Shield meter it was HEAVY (15 %, ITEMS-REBUILD 3.1). Calls a hook only.
  6. a projectile (arrow, Hookshot claw) that hits a raised Shield costs meter too (the existing "block" landing only
     showed the clank; it now also calls the same hook). Calls a hook only.
  7. melee: a swing that meets a raised Shield tells the meter who hit and whether the item is heavy (Slam Hammer = 15 %,
     anything else 8 %). Calls a hook only.
Usage: python3 apply_itemhandler_v2.py <ItemHandler source .lua>   (in place; every anchor must match exactly once)"""
import sys
EDITS = [
 ("v2 route",
  """		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, (char:GetAttribute("SOPHoneyUntil") or 0) > os.clock() and "Sticky hands!" or "Frozen!") end
		return false
	end
""",
  """		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, (char:GetAttribute("SOPHoneyUntil") or 0) > os.clock() and "Sticky hands!" or "Frozen!") end
		return false
	end
	if def.v2 then -- [ItemsV2] meter items (Shield / Phoenix Feather / Gust Fan) run in ItemsV2Server (bots come through here)
		if ItemHandler.v2Perform then return ItemHandler.v2Perform(key, player, char, knocker, id, a, tool, def) == true end
		return false
	end
"""),
 ("hookshot",
  """	local hitChar = model and model ~= pr.shooter and isFighter(model)
""",
  """	local hitChar = model and model ~= pr.shooter and isFighter(model)
	if onHit == "hookshot" then onHit = hitChar and "hook" or "grapple" end -- [ItemsV2] Hookshot: a fighter = yank them, the world = reel in
"""),
 ("energy",
  """				if id == "EnergyDrink" then
""",
  """				if id == "EnergyDrink" or def.effect == "energy" then -- [ItemsV2] Turbo Soda
"""),
 ("freeze fizzle",
  """				fxEvent:FireAllClients("ray", id, tip and tip.WorldPosition or head.Position, e.root.Position, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					freezeOn(e.model, def)
""",
  """				fxEvent:FireAllClients("ray", id, tip and tip.WorldPosition or head.Position, e.root.Position, char)
				if CombatUtil.isProtected(e.model) and Defs.VERSION and Defs.VERSION >= 300 then -- [ItemsV2] shielded = fizzle, zap kept
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					if player then fxEvent:FireClient(player, "miss", id, "Blocked by a shield") end
					return false
				end
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					freezeOn(e.model, def)
"""),
 ("heavy blast",
  """		if CombatUtil.isProtected(e.model) then
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		else
			local k = math.clamp(dist / R, 0, 1)
			local power = (p.blastMax or 55) + ((p.blastMin or 25) - (p.blastMax or 55)) * k
""",
  """		if CombatUtil.isProtected(e.model) then
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, knocker, nil, true) end -- [ItemsV2] a blocked blast is heavy
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		else
			local k = math.clamp(dist / R, 0, 1)
			local power = (p.blastMax or 55) + ((p.blastMin or 25) - (p.blastMax or 55)) * k
"""),
 ("projectile block",
  """		if CombatUtil.isProtected(model) then
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "block", model)
			return
		end
		if root and panBlocks(model, root, vel) then""",
  """		if CombatUtil.isProtected(model) then
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, pr.knocker, nil) end -- [ItemsV2] a blocked shot costs Shield meter
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "block", model)
			return
		end
		if root and panBlocks(model, root, vel) then"""),
 ("melee block",
  """					if CombatUtil.isProtected(e.model) then
						fxEvent:FireAllClients("block", hitPos, e.model)
					elseif (e.model:GetAttribute("SOPSpicyUntil") or 0) > os.clock() then""",
  """					if CombatUtil.isProtected(e.model) then
						if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, knocker, def.knock, def.heavy == true) end -- [ItemsV2] Slam Hammer = heavy
						fxEvent:FireAllClients("block", hitPos, e.model)
					elseif (e.model:GetAttribute("SOPSpicyUntil") or 0) > os.clock() then"""),
]
def apply(src):
    if "[ItemsV2]" in src: return src, "already patched"
    if "[lane C] meter item" not in src: raise SystemExit("apply MeterItem/patches/apply_itemhandler_patch.py first")
    for name, old, new in EDITS:
        n = src.count(old)
        if n != 1: raise SystemExit(f"anchor '{name}' found {n} times (expected 1)")
        src = src.replace(old, new)
    return src, "patched (7 edits)"
if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    p = sys.argv[1]
    s, msg = apply(open(p, encoding="utf-8").read())
    open(p, "w", encoding="utf-8").write(s)
    print("ItemHandler:", msg)
