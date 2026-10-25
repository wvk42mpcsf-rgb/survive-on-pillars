return [==[
# Project memory
## Overview
Round-based Roblox arena game (King-of-the-hill style, players spawn on pillars in Workspace.Arena.OuterN, get random items every 10s, water rises during sudden death). Round loop lives in ServerScriptService.RoundSystem. Test mode allows solo rounds (TEST_MODE=true, MIN_PLAYERS=1).

## Where things live
- Item Tool templates: ServerStorage.Items — 11 tools total. Original 7: Wind Blower, Speed Boost, Freeze Sniper, Swapper, Shield, Grapple Hook, Magnet Pull. New 4: Bomb Launcher, Bounce Trap, Laser Sword, Black Hole. All handles are now MeshParts (AI-generated) — keep Name="Handle", CanCollide=true, Massless=true.
- Item preview meshes: ReplicatedStorage.ItemPreviews — 11 MeshParts (WindBlower, FreezeSniper, SpeedBoost, Pull, Grapple, Swap, Shield, BombLauncher, BounceTrap, LaserSword, BlackHole). Used by the InventoryUI hotbar as ViewportFrame icons.
- Item logic (server): ServerScriptService.ItemHandler (listens to UseItem RemoteEvent). Handles itemName strings: WindBlower, FreezeSniper, SpeedBoost, Pull, Grapple, Swap, Shield, BombLauncher (physics bomb + explosion knockback), BounceTrap (bounce pad flings players up), LaserSword (frontal cone damage + knockback), BlackHole (suction orb pulls players).
- HUD icons: StarterGui.HUD.Icons (Frame with UIGridLayout, 2 columns, 70x70 cells, 10px padding). Icons use LayoutOrder 1..6 (Cash/Invite/Index/Shop/Roll/Settings). Every IconPanel is literally named "IconPanel" (6 duplicates), and the button child is either "Icon" or (for LayoutOrder 6) "SettingsIcon" - because of the duplicate names, dot-paths like StarterGui.HUD.Icons.IconPanel.X resolve to the FIRST match, so always iterate panels and match by LayoutOrder / child name. Each button has an IconLabel (TextLabel, AnchorPoint 0.5,1, Position {0.5,0},{1,-2}, Size {1.2,0},{0.28,0}, Font GothamBold, TextScaled, white text) with a black UIStroke (thickness 3, Contextual, Round) for the caption under the icon.
- Settings GUI: imported ScreenGui at StarterGui.SettingsGUI (Enabled=false, ResetOnSpawn=false, DisplayOrder=200, ZIndexBehavior=Sibling). LocalScript StarterGui.HUD.Icons.IconPanel.SettingsIcon.OpenSettings toggles it on click via playerGui:FindFirstChild("SettingsGUI").Enabled.
- Inventory hotbar: StarterGui.InventoryUI (ScreenGui). Bottom-center Hotbar Frame with UIListLayout (AutomaticSize.X centered). Uses HotbarController LocalScript that watches Backpack+Character and renders one 68x68 slot per Tool with a ViewportFrame showing the ItemPreviews mesh (spinning), themed UIStroke color per item, slot number, and item name. HideDefaultBackpack LocalScript disables Roblox's default CoreGui backpack. HotbarTitle label sits above the bar.
- Round UI: StarterGui.RoundUILocalScript (countdown, water bar, kill feed etc.). Listens on ReplicatedStorage.RoundUIEvent RemoteEvent.
- Shop / DailyRewards / BrainrotUI live under StarterGui as separate ScreenGuis.

## Conventions
- Item internal names (used by ItemHandler) differ from Tool display names: WindBlower->Wind Blower, FreezeSniper->Freeze Sniper, SpeedBoost->Speed Boost, Pull->Magnet Pull, Grapple->Grapple Hook, Swap->Swapper, Shield->Shield.
- Tool.RequiresHandle is default true; Handles currently plain 1x2x1 Parts (blue). Replacing handles with MeshParts requires keeping the Part name `Handle`.
- ScreenGuis use ZIndexBehavior.Sibling and IgnoreGuiInset=true.
- Icons in HUD.Icons use Size {1,0},{1,0} + Fit + UIScale for visual tuning.

## Key systems
- RoundSystem loop: intermission -> teleport to platforms -> freeze -> 3-2-1 -> fight -> item drops every 10s -> 60s timer -> sudden death (water rises).
- ItemHandler dispatches on the itemName that the client fires; client scripts inside each Tool must fire the matching string.
- KitManager (require in RoundSystem) handles player kit selection via ReplicatedStorage.SelectKit.

## Decisions & gotchas
- To swap a Tool Handle to a MeshPart, must keep Name="Handle", CanCollide=true (or set via Tool), and re-weld nothing (Tool auto-welds to hand).
- ReplicatedStorage.ItemPreviews meshes are anchored/positioned in the workspace as showcase pieces — check before repositioning.

## User preferences
- Wants polished, appealing, iconic mesh art for gameplay items.
- Prefers proactive completion of long tasks without pausing for confirmations.
- Prefers colorful themed UI (per-item accent colors on hotbar slots).

## Open questions / TODO
- (done) Custom meshes for all round items.
- (done) Inventory hotbar with mesh-preview icons.
- (done) 4 new items with meshes + server logic (Bomb Launcher, Bounce Trap, Laser Sword, Black Hole).
]==]