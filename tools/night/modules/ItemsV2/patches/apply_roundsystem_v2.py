#!/usr/bin/env python3
"""apply_roundsystem_v2.py — Tab, lane C2 (ItemsV2), Oct 14 2026. OPTIONAL, 1 line in ServerScriptService.RoundSystem (was 2 until 11:10Z Oct 14).
Why it exists: RoundSystem picks the random item itself (uniformly, from ServerStorage.Items) and fires the generic
"You got an item!" toast. The rarity WEIGHTING (Common 10 / Rare 6 / Epic 3) and the item's own receive card can only
replace that pick if RoundSystem asks ItemsV2 for it. Everything else of the new giving rule lives outside RoundSystem:
the 10 s interval was already RoundSystem's (v191, unchanged), the cap of 6 is ItemCap.MAX (ItemsV2/ItemCap.lua) and the
duplicate-refill + card for any tool are in ItemsV2Server. Without this patch the game still works: uniform picks among
the 14 (the starter Sword included; a Sword grant only "refills" it, so 1 grant in 14 is wasted).
The ONE line hands giveRandomItemToModel (players AND bots) to _G.SOPItemsV2.giveToModel when it exists. giveRandomItem
is NOT touched, so its cap check (ItemCap) and RoundUIEvent "ItemReceived" (FirstItemTip, ItemPickupEffects, the
kill-feed toast) still run exactly as before. (An earlier 2nd line returned before "ItemReceived"; dropped.)
The line only hands off to _G.SOPItemsV2 when it exists (nil = the v229 code runs exactly as before). No timing,
round flow, water/rise, placement or kill-credit line changes.
Usage: python3 apply_roundsystem_v2.py <RoundSystem source .lua>   (in place)"""
import sys
EDITS = [
 ("model grant",
  """local function giveRandomItemToModel(model)
	if not model then return end -- v47: a participant with no body at that moment used to kill the item loop for the round
""",
  """local function giveRandomItemToModel(model)
	if not model then return end -- v47: a participant with no body at that moment used to kill the item loop for the round
	if _G.SOPItemsV2 and _G.SOPItemsV2.giveToModel then _G.SOPItemsV2.giveToModel(model) return end -- [ItemsV2] weighted pick + refill + card
"""),
]
if __name__ == "__main__":
    if len(sys.argv) != 2: sys.exit(__doc__)
    path = sys.argv[1]
    src = open(path, encoding="utf-8").read()
    if "[ItemsV2]" in src: print("RoundSystem: already patched"); sys.exit(0)
    for name, old, new in EDITS:
        n = src.count(old)
        if n != 1: sys.exit(f"anchor '{name}' found {n} times (expected 1)")
        src = src.replace(old, new)
    open(path, "w", encoding="utf-8").write(src)
    print("RoundSystem: patched (1 line)")
