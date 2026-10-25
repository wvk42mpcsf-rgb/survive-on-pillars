#!/usr/bin/env python3
"""apply_view_patches.py — Tab, lane C, Oct 14 2026. Makes the EXISTING battle pass screens use the new XP curve
(BattlePassData:levelFromXP / :progress) instead of dividing by the old flat 3000. Only needed while the old
BattlePassView / IndexView are still in the game (the GUI revamp should call the same two functions).
Usage: python3 apply_view_patches.py <BattlePassView.lua> <IndexView.lua>   (in place; anchors must match exactly once)"""
import sys

def apply(path, edits, name):
    src = open(path, encoding="utf-8").read()
    if "[lane C] curve" in src:
        print(f"{name}: already patched, skipped"); return
    for old, new in edits:
        n = src.count(old)
        if n != 1:
            sys.exit(f"{name}: anchor found {n} times (need 1), nothing written:\n{old}")
        src = src.replace(old, new, 1)
    open(path, "w", encoding="utf-8").write(src)
    print(f"{name}: {len(edits)} edits applied")

VIEW = [
    ('local function playerLevel() local xp = pl:GetAttribute("BattlePassXP") or 0 return math.floor(xp / XPL) + 1, xp end',
     '-- [lane C] curve: the level math lives in BattlePassData (1,100 -> 3,170 XP per tier)\n'
     'local function playerLevel() local xp = pl:GetAttribute("BattlePassXP") or 0 return BPData:levelFromXP(xp), xp end'),
    ('\tlocal into = xp % XPL\n',
     '\tlocal _, into, need = BPData:progress(xp)\n\tneed = math.max(need, 1)\n'),
    ('xpBar.set(into / XPL, K.format(into) .. " / " .. K.format(XPL) .. " XP")',
     'xpBar.set(into / need, K.format(into) .. " / " .. K.format(need) .. " XP")'),
    ('math.min(into / XPL, 0.999)', 'math.min(into / need, 0.999)'),
]
INDEX = [
    ('statSet.level(tostring(math.floor(bpxp / XPL) + 1))',
     '-- [lane C] curve: same level as the battle pass\n'
     '\tstatSet.level(tostring((okBP and BPData and BPData.levelFromXP) and BPData:levelFromXP(bpxp) or (math.floor(bpxp / XPL) + 1)))'),
]
if __name__ == "__main__":
    if len(sys.argv) != 3: sys.exit(__doc__)
    apply(sys.argv[1], VIEW, "BattlePassView")
    apply(sys.argv[2], INDEX, "IndexView")
