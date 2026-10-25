#!/usr/bin/env python3
"""apply_patches.py — Tab, lane C, Oct 14 2026. Minimal, anchored edits so the mobile action HUD owns the touch buttons.
Usage: python3 apply_patches.py <ControlSystem.lua> <KitAbilityUI.lua>   (edits in place; prints what changed)
Each anchor must match exactly once, else it stops without writing (so it is safe on later versions of those scripts).
Re-running is a no-op (each patch is skipped when its marker is already there)."""
import sys

MARK = "SOPActionHUD"

def apply(path, edits, name):
    src = open(path, encoding="utf-8").read()
    if "-- [lane C] SOPActionHUD" in src:
        print(f"{name}: already patched, skipped"); return src
    out = src
    for old, new in edits:
        n = out.count(old)
        if n != 1:
            sys.exit(f"{name}: anchor found {n} times (need 1), nothing written:\n{old}")
        out = out.replace(old, new, 1)
    open(path, "w", encoding="utf-8").write(out)
    print(f"{name}: {len(edits)} edits applied")
    return out

CS = [
    # helper right after the ScreenGui is parented
    ("screen.Parent = pg\n",
     "screen.Parent = pg\n-- [lane C] SOPActionHUD owns the touch item button when it is installed (night/modules/ActionHUD)\n"
     "local function hudOwnsTouch() return pg:FindFirstChild(\"SOPActionHUD\") ~= nil end\n"),
    ("local showItem = UserInputService.TouchEnabled and tool ~= nil",
     "local showItem = UserInputService.TouchEnabled and tool ~= nil and not hudOwnsTouch()"),
    ("\titemBtn.Visible = touch and hasTool\n\tmobileItemHint.Visible = touch and hasTool\n",
     "\titemBtn.Visible = touch and hasTool and not hudOwnsTouch()\n\tmobileItemHint.Visible = touch and hasTool and not hudOwnsTouch()\n"),
    ("if UserInputService.TouchEnabled and itemBtn.Visible ~= (getTool() ~= nil) then refreshToolUI() end",
     "if UserInputService.TouchEnabled and itemBtn.Visible ~= (getTool() ~= nil and not hudOwnsTouch()) then refreshToolUI() end"),
]

KA = [
    ("\t\tbtn.Visible = inRound\n",
     "\t\t-- [lane C] SOPActionHUD: on touch the HUD's BLESSING button replaces this square\n"
     "\t\tbtn.Visible = inRound and not (UIS.TouchEnabled and pg:FindFirstChild(\"SOPActionHUD\") ~= nil)\n"),
    ("-- ===== WEB SWINGER (Web Shooter)",
     "-- [lane C] the mobile action HUD's BLESSING button uses this exact path (grapple aim, Judas target, cooldown gate)\n"
     "_G.SOPKitAbility = { use = function() tryUse() end, kit = function() return currentKit end }\n"
     "pg.ChildAdded:Connect(function(c) if c.Name == \"SOPActionHUD\" then task.defer(refreshKit) end end)\n\n"
     "-- ===== WEB SWINGER (Web Shooter)"),
]

if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    apply(sys.argv[1], CS, "ControlSystem")
    apply(sys.argv[2], KA, "KitAbilityUI")
