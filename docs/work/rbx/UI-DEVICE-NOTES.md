# UI device adaptation — Survive On Pillars (SOP test, v6 → v8, Oct 9 2026)

## The two new scripts
- **ReplicatedStorage.DeviceProfile** (ModuleScript): the one place that decides device + scale.
  - `Device`: Phone (touch, short side < 500) / Tablet (touch) / Desktop / Console (`GuiService:IsTenFootInterface()`).
  - `HudScale`: phone 0.62–0.8 (≈0.75 on an 844x390 iPhone), tablet 0.8–1.0, desktop 0.72–1.0 (by height), console 1.0–1.3 (1.2 at 1080p).
  - `TouchSize` (phone 60, tablet 78), `Margin`, `TopInset` (Roblox top bar), `Safe` (notch/home-bar insets, measured with two hidden probe ScreenGuis).
  - `Changed` fires (debounced) on viewport / input changes. `onChange(fn)`.
  - `hud(frame, mul)`: adds/keeps a `DeviceScale` UIScale = HudScale*mul. **Frames only.**
  - `panelFactor(w, h)`: multiplier so a centred w×h panel fits between the top bar and the bottom safe edge (console caps at 1.15, others at 1).
  - `panelOffsetY(h, scale, screenGui)`: pushes a centred panel below the top bar when needed.
  - `jumpRect()`: Roblox's real touch JumpButton rect (falls back to Roblox's own layout formula).
  - `selectFirst(gui)` / `clearSelectionIn(gui)`: gamepad selection when a menu opens/closes.
- **StarterPlayer.StarterPlayerScripts.DeviceLayout** (LocalScript): applies the profile to the HUD by GUI name and re-applies it whenever a GUI is (re)created or the screen changes. It never reparents anything.
  - Touch cluster: ControlSystem.TouchItemButton sits left of Roblox's jump button, KitAbilityUI.AbilityBtn sits above it, both at TouchSize. The "USE ITEM" hint and the ability tooltip follow them.
  - RoundUI: the kill feed starts below the "?" help button and stops above the ability button. Status pill, banner shadow and kill feed get DeviceScale. The water-level bar sits between the top bar and the thumbstick on touch screens.
  - BackpackHUD hotbar, the KitAbilityUI water/air meters, ControlSystem hint bars (moved bottom-left) and SpectateGUI.Main get DeviceScale. The help panel and SettingsGUI.Holder get fit-to-screen.
  - HUD (lobby): on phones the icon grid becomes 3x2 and the currency bar moves to the top-right. On tablets the stack is centred above the thumbstick. PC and console keep the original spot.
  - HUD guis get `ScreenInsets = DeviceSafeInsets`.

## Rules for future UI edits
1. Design at PC size in offsets as before, then:
   - HUD frame → `DP.hud(frame)` (or add it to DeviceLayout).
   - Centred panel → in its Heartbeat: `local fit = DP.panelFactor(W, H); scale.Scale = spring() * fit; main.Position = UDim2.new(0.5,0,0.5,DP.panelOffsetY(H, fit, gui))`.
   - Animated UIScale (pop-in) on a HUD frame → multiply the tween targets by `DP.HudScale` (see RoundUI `HS()`).
2. **Never put a UIScale on a TextButton/ImageButton.** UIPolishVide and HUDIconAnimator take over any UIScale on buttons. For touch buttons, set `Size` directly; for ControlSystem buttons also set attribute `DP_Size` so the press animation returns to it.
3. Bottom-right on touch belongs to Roblox's jump button + item + ability. Bottom-left belongs to the thumbstick. The top-left ~200pt of the top 58pt belongs to Roblox's buttons.
4. AbsolutePosition.Y is measured from below the top bar (it is about 58pt less than the true screen Y). DeviceLayout converts with `y - DP.TopInset - gui.AbsolutePosition.Y`.

## Per-script changes (layout only)
- RoundUILocalScript: banner/centre-popup tweens × HudScale (banner 0.85× on phone, dropped below the top bar when the screen is narrow). Winner modal uses panelFactor plus the offset.
- BlessingsGUI / BattlePassUI / IndexGUI / InventoryGUI / ShopGui: panelFactor in the Heartbeat scale line and panelOffsetY. UISizeConstraint MinSize set to 0 so it can't block shrinking.
- QuestsGUI: DeviceScale on the container (fits phone height). The hidden slide-out offset scales with it.
- RollUI: everything except the backdrop/sparkles sits on `DeviceCanvas`, a virtual canvas laid out at ≥720pt tall and scaled down on phones (1.1× on console). `reelCenterX` divides by the canvas scale.
- MobileControls: its ITEM button is gone (it duplicated ControlSystem's). Its JUMP button only shows when Roblox's own jump button is missing.
- ControlSystem: the press animation honours `DP_Size`. BackpackUI: the overflow panel pop-in honours `DP_Scale`.

Backup of v5: /home/user/tab/files/game/surviveonpillars-TEST-v5backup.rbxl. Patch sources: /home/user/tab/work/rbx/patch/ (apply with apply_device.luau).


## v7 (Oct 9 2026): leaderboards
Workspace.LeaderboardHub (3 models, 33 anchored parts, no welds, nothing repositions them at runtime) had been
80 studs under LobbyHub.MainPlatform (120x3x120 at 200,480,0; top 481.5). Raised 80 and rotated 180° about the
platform centre: they stand on the −Z edge (z≈−55, x 180/200/220), facing +Z toward the spawn (players spawn
facing −Z, so the boards are straight ahead). Script: lb_move.luau. Backup before: TEST-v6backup.rbxl.

## v8 (Oct 9 2026): round 2
- **Name-collision bug (the big one):** LocalScripts in StarterGui are copied into PlayerGui under their own
  name, so `pg:FindFirstChild("ControlSystem")` / `"MobileControls"` returned the SCRIPT, not the ScreenGui.
  In v6 every DeviceLayout rule for ControlSystem silently did nothing (ITEM button stayed at its default
  bottom-right spot, on phones on top of Roblox's jump button). **Always use `DP.gui(pg, name)`**, which
  returns the LayerCollector child.
- ControlSystem + MobileControls re-run on every respawn (StarterGui.ResetPlayerGuiOnSpawn = true) and their
  ScreenGuis are ResetOnSpawn=false, so copies piled up after each death. Both now destroy the previous copy.
- ControlSystem: the touch ITEM button + "USE ITEM" hint show only while the player has a Tool (character or
  backpack); with no Tool the button did nothing anyway. 0.5 s safety poll as well as the tool events.
- QuestsGUI: hidden position adds `DP.Safe.Right + 8`, so the panel no longer peeks into the notch strip.
- RoundUI `BY()`: measures HUD top-row buttons (daily rewards / index / brainrot) and drops the
  intermission banner 8pt below any it would overlap.
- `DP.panelFit(w, h, minH, phoneW)`: on phones a panel keeps the width-limited scale and gets SHORTER (its
  scroll area shows fewer rows) instead of shrinking to fit the height. Non-phones = panelFactor (unchanged).
  Used by Shop (980x660, minH 340), Blessings (920x580, minH 438 = detail column), Inventory/Potions
  (phone width 820, minH 300). Phone scale: Shop 0.45→0.75, Blessings 0.52→0.68, Potions 0.60→0.90.
- Tablets: PanelBoost 1.1 (menus can grow to 110% of design size when the screen has room).
- NOT done: Battle Pass and Index have fixed-height content (tier cards / stats block); on phones they still
  shrink to fit (~0.45–0.5). A real phone layout for them needs a redesign of those panels.
Backups: TEST-v6backup (before v7), TEST-v7backup (before v8), TEST-v8backup (= v8).


## v9 (Oct 9 2026): phone layouts for Battle Pass + Index
- Pattern (copy this for other panels): keep the PC build untouched, then an `applyLayout()` at the end of the
  builder with `setL(inst, {prop=value})` (records the original value the first time) and `restoreL()` (puts every
  recorded original back). Mode = DP.IsPhone and "phone" or "full"; re-run on DP.Changed. The Heartbeat fit line
  uses the current `LW, LH` (design size of the active layout). Pitfall: `{Parent = nil}` is an empty table in Luau,
  so reparenting is done by hand (Index milestone list/grid swap).
- BattlePassUI.BuilderV5 phone = 1040x426: one header row (title | season card w/ XP bar | BUY + GIFT side by side |
  close 52), description hidden, tier cards 112x140 (chip 30) scrolling sideways, preview column 260 wide with a
  104 badge (BADGE/BADGE_EMOJI vars used by selectReward). Card name text max 14.
- IndexGUI.IndexBuilder phone = 1040x426: left column = profile card (avatar 76, 2x4 stats) + milestones as a 2x2
  UIGridLayout; right column = COLLECTION + progress bar + card grid 3 wide (scrolls).
- Phone scale: Battle Pass 0.45 -> 0.70, Index 0.50 -> 0.70 (844x390; 0.71 at 874x402). Other devices unchanged.
## v10: Settings + Quests on phone
- DeviceLayout Settings: DP.panelFit(583,583,330) -> phone window 583x330 at ~0.91 (list scrolls); shadow/glow
  frames follow the height; CloseButton 42 on touch/console (was 30).
- QuestsGUI: on phones the container is shorter (clamp(avail/HudScale, 300, 490)) so it stays at HudScale 0.75
  instead of 0.61. Roll screen untouched (DeviceCanvas ~0.54 on phone; a phone redesign is not cheap).
Backups: TEST-v9backup (= v9), TEST-v10backup (= v10).

## v11 (Oct 9 2026): console + PC pass
- DeviceLayout "CONSOLE / GAMEPAD" block:
  - B (ButtonB) closes the top open menu among RollUI, ShopGui, BlessingsGUI, BattlePassUI, IndexGUI,
    InventoryGUI, SettingsGUI, BrainrotUI (highest DisplayOrder). If the ScreenGui has attribute DP_CloseHook, it
    bumps attribute DP_Close (the builder runs its own animated hide); otherwise Enabled = false (what their X does).
    Builders with the hook: BattlePassUI (sc/closeUI), IndexGUI, BlessingsGUI, ShopGui, InventoryGUI (gui/hide).
  - LB/RB page the menu's biggest scrollable ScrollingFrame by 80% of a window (horizontal for Battle Pass tiers)
    and move gamepad selection to the nearest button inside the new view.
  - pg.SelectionImageObject = DP_SelectionRing (white 4pt rounded ring + thin dark inner ring).
  - DP_GamepadMenuHints ScreenGui (DisplayOrder 400): A Select / B Close / LB RB Scroll with platform glyphs from
    UIS:GetImageForKeyCode (text fallback); shows only while a menu is open and the gamepad is the active input.
  - Every "Backdrop" button in a menu is Selectable = false (selectFirst used to pick it: A then closed the menu).
  - Selection returns to the HUD icon that opened the menu when it closes.
- DeviceProfile: console margin 54 (5% TV safe); selectFirst skips Backdrop / full-screen buttons and only falls
  back to the close X.
- ControlSystem help text (gamepad) mentions Select / A / B / LB-RB.
- PC: "F1" key cap beside the "?" help button for keyboard players; the "Q" cap on the ability button hides on
  touch/console. Hover already exists on every button (UIPolishVide).
- NOT done (needs Nguyen's OK, it's an input change): gamepad ButtonX is not bound to "use item" although the
  help/hint text says X uses the item on a controller (only keyboard X works). Ability (Q) has no gamepad key either.
- Phone scales after v11 (844x390): HUD 0.75, Shop 0.75, Blessings 0.68, Potions 0.90, Battle Pass 0.70, Index 0.70,
  Settings 0.91, Quests 0.75, winner 0.71, help 1.0, Roll 0.54 (unchanged; REEL_H 700 + buttons at 0.875/0.925 of the
  canvas height make a shorter canvas risky without a screen).
Backups: TEST-v11backup (= v11).


## Shop (Oct 10 2026): backend + swappable view (NOT published; working file only)
Nguyen rejected the mockup-v2 look (Oct 9 8:45 PM ET), so only the wiring went into TEST.rbxl (= v11 + this).
Apply: `./lune run apply_shop.luau` on a fresh copy of TEST-v11backup.rbxl. Sources: patch_shop/. Checks:
verify_shop.luau (diff vs v11 + compile), mock_shop.luau (config + codes logic), /tmp/luaubin/luau-analyze (globals).
- **ReplicatedStorage.ShopConfig**: the ONE config. GamePasses (ids/prices/ownedBy), Products (dev products:
  ids/prices/amounts), Catalog (sections + items in display order, layout hint hero/pair/tiles/codes), Art
  (rbxassetid per key), View (name of the view module, default "ShopView"), Luck, SavedPasses.
  ReplicatedStorage.ShopProducts is a one-line alias (`return require(ShopConfig)`) for older scripts.
  Shipping to the real game = re-create the 5 passes + 8 products there and paste the ids into ShopConfig.
- **ReplicatedStorage.ShopService** (client): buy/buyPass/buyProduct (Roblox prompts only), buyWithCash (legacy
  ShopPurchase remote), owns(passKey), redeem(code), cash()/rolls(), globalLuck(), format(), reducedMotion();
  signals BalanceChanged, OwnershipChanged, GlobalLuckChanged, PurchaseFinished, CashPurchaseResult.
- **StarterGui.ShopGui.ShopController**: bootstrap only; requires the view module named by ShopConfig.View and calls
  `view.mount(gui, Shop)`. The view contract is in its header comment (show on gui.Enabled, end close with
  Enabled = false, DP_CloseHook + DP_Close for controller B, DeviceProfile for fit, buy only through Shop).
- **StarterGui.ShopGui.ShopView**: the OLD v22 look moved into a view module (placeholder until the new design).
  Its VIP card now prompts the real 399 VIP pass and the cash/roll tiles prompt the real dev products.
  New passes (Global, 2x Luck, Auto, Fast) are wired but not shown by this old view.
- patch_shop/drafts/ShopView_v2.lua: the rejected v2 look as a view module (not in the file). Reusable scaffolding:
  category-tab smooth scroll, fit to the right of HUD.Icons/CurrencyContainer on iPad, phone 930x344 layout,
  pop-in/stagger/loops honouring ReducedMotion. Unpublished v2 build: work/rbx/TEST-v2visuals-unpublished.rbxl.
- Server: LeaderboardManager owns the ONLY ProcessReceipt (now: waits for DataLoaded, dedupes PurchaseId per
  server, NotProcessedYet if the grant fails, RobuxSpent only after a grant, then DataSaveNow). Gamepass
  PromptGamePassPurchaseFinished sets Pass_<name> at once; DataManager.verifyGamePasses re-checks real ownership
  on join (grant-only). DataManager saves every pass in SavedPasses (legacy FastRoll was never saved before) +
  redeemedCodes, and exposes BindableEvent ServerScriptService.DataSaveNow (coalesced to 1 save / 6 s / player).
- Effects: KitHandler.luckWeight: SuperLuck x1.5 MYTHICAL/CELESTIAL (unchanged); Pass_Luck2x x2 and
  workspace.GlobalLuck2x x2 on LEGENDARY/MYTHICAL/CELESTIAL (stack). ServerScriptService.GlobalLuck sets
  GlobalLuck2x/GlobalLuckOwner while any Pass_Global2xLuck owner is in the server. VIP = Pass_VIPPass (+50% cash,
  CoinHandler/RoundSystem). RollUI: FAST = Pass_FastRollPass or legacy Pass_FastRoll, AUTO = Pass_AutoRoll or legacy.
- Codes: ServerStorage.ShopCodes (CODE = {cash=, rolls=, active=}), ServerScriptService.CodesServer,
  ReplicatedStorage.RedeemCode (RemoteFunction, in the file). Once per player via attribute RedeemedCodes (saved).
  Seed: RELEASE -> 500 cash.
- LobbyHUDVisibility listed "ShopGUI" (wrong case) so the shop never closed at round start; "ShopGui" added.


## Shop v12 (Oct 10 2026): the approved v4m look, PUBLISHED to SOP Test as version 12
Apply: `./lune run apply_v12.luau` (on top of TEST = v11 + shop backend). Sources: patch_shop/v12/. Backups:
TEST-pre-v12.rbxl (before), TEST-v12backup.rbxl (= published v12). Art ids: files/game/shop/asset_ids_v12.json.
- StarterGui.ShopGui.ShopView: builds the v4j/v4m design in the mockup's CSS px (panel 1004x660 incl. 5 px border,
  one UIScale "Fit"); cards are absolute-positioned in the ScrollingFrame "List" (layout from ShopConfig.Catalog:
  hero / pair rows of 2 / tiles rows of 4 / codes). Phone: same width, panel 370 tall (~0.66 on 844x390).
  UIStroke is Border/outer, so a card Frame = the CSS padding box (outer minus 2x4) at +4,+4; CSS offsets apply as-is.
  Text = FredokaOne + UIStroke(Contextual) thickness = CSS stroke/2 + a drop-shadow copy (CSS text-shadow).
- ShopGui.ShopFX: one RenderStepped loop while open (clovers, bob, ray spin, glow breathe, sparkles w/ avoid rects,
  shine, header shimmer, pill pulse, NEW! wiggle) + ripple/burst pools. Lite (phone / quality<=3): 21 clovers,
  half sparkles, no ray spin. ReducedMotion: no loops (clovers parked at a static frame).
- ShopGui.ShopRewardFX: fly-to-counter (own ScreenGui RewardFX, DisplayOrder 300, pooled). Trigger:
  ReplicatedStorage.ShopRewardGranted (RemoteEvent) fired by LeaderboardManager.ProcessReceipt after a successful
  grant -> ShopService.RewardGranted(kind, amount, key). Codes: the view parses "+N Cash/Rolls" from a successful
  redeem and plays the same effect from the Redeem! button. Balance label is held during the count-up.
- ShopGui.ShopViewLegacy: the old v22 look (rollback: ShopConfig.View = "ShopViewLegacy").
- Checks: harness_v12.luau runs ShopView.mount in Lune with REAL Instances (validates every property) and dumps the
  tree to JSON; harness_v12_run.luau also simulates open / tap / grant / redeem / close. Side-by-side renders vs
  the v4j screenshots: files/game/shop/v12/sbs_*.jpg.


## Shop v13 (Oct 10 2026): centred shop + HUD hidden, lobby-only, Global 2x Luck = 1-hour product. PUBLISHED to SOP Test as version 13
Apply: `./lune run apply_v13.luau` (on top of TEST = v12). Sources: patch_shop/v13/. Backups: TEST-pre-v13.rbxl (= v12),
TEST-v13backup.rbxl (= published v13). Checks: harness_v13_server.luau (24 checks), harness_v13_view.luau <ipad|phone|pc|shot>
(33 checks each), chk_v13.luau (file == sources). Renders: render_v13.py -> files/game/shop/v13/sbs_*.jpg.
- Global 2x Luck = developer product Global2xLuck1h (id 3717583297, 2499 R$, product_ids.json). The old gamepass 2027030302 is
  untouched but no longer sold in the shop; ShopConfig.GlobalLuck.LegacyPassGivesServerLuck = false (owner-in-server luck off).
- ServerScriptService.GlobalLuckService (module; the GlobalLuck Script just starts it): MemoryStore sorted map "GlobalLuck" key
  "GlobalLuckEnd" = { endsAt (unix s), ids (last 60 PurchaseIds), by }. extend() = one UpdateAsync: end = max(now, end) + 3600,
  a PurchaseId already in ids adds nothing (idempotent across servers). Then MessagingService "GlobalLuck" publish; every server
  polls the key every 30 s. Sets workspace GlobalLuck2x (KitHandler, unchanged) + GlobalLuckEndsAt + GlobalLuckOwner, and
  ReplicatedStorage.GlobalLuckEndsAt (NumberValue). Studio without API access: applied to that server only (warns).
- LeaderboardManager.ProcessReceipt: type "globalluck" -> GlobalLuckService.extend; error -> NotProcessedYet; success fires
  ShopRewardGranted {type="globalluck", amount=3600, endsAt}. Cash/rolls path unchanged.
- ShopService: showOwned(key) (honours ShopConfig.PreviewIgnoreOwnership), buyPass skips the owned check in preview,
  globalLuck() -> on, name, secondsLeft; globalLuckEndsAt/Remaining, serverNow (workspace:GetServerTimeNow), formatTime, inRound.
- ShopConfig: PreviewIgnoreOwnership = true (TEST ONLY; real game false), LobbyOnly = true, HideHudWhenOpen = { HUD/Icons,
  HUD/CurrencyContainer, HUD/DailyRewardsButton, HUD/IndexButton, HUD/Icon, QuestsGUI/Container, @PlayerList },
  KeepHudWhenOpen = { RoundUI }. Hero item = { kind="product", key="Global2xLuck1h" }.
- ShopGui.ShopHud: slide (to nearest edge) + fade out over 0.2 s, then Visible=false and parked at its real Position /
  transparencies; restore = the value the HUD scripts want (LobbyHUDVisibility's Intermission re-shows are held while open and
  restored on close; RoundUIEvent RoundStart keeps HUD hidden like LobbyHUDVisibility). Closes on X, backdrop, DP_Close
  (console B), Humanoid.Died, CharacterAdded, InRound=true.
- ShopView fit: dead centre of the safe area; when a KeepHudWhenOpen bar (RoundUI IntermissionBar / MatchStatusContainer) is at
  the top, centred in the space below it (scale shrinks on tablet/PC; on phone the panel gets shorter down to PH_MIN 240). If that
  is < MIN_BELOW (0.72) of the full fit, it centres on the full screen and draws above RoundUI (phones: RoundUI drops the banner
  to y 64 on narrow screens, so phones take this fallback). Glides when the banner comes / goes. leftReserve (iPad beside the
  lobby buttons) removed.
- Lobby only: InRound (player attribute set by RoundSystem when teleported to a platform, cleared on elimination / round end).
- Hero: tag "NEW!" / "ACTIVE! mm:ss" (h:mm:ss over an hour), ticks on the server second, grows left from x 937. Desc
  "2x luck for EVERYONE in\nthe World for 1 hour!" (size 27 unchanged). Buy = clover burst (28 / 16 lite, gravity + spin +
  flip) + glow + sparkles + "+1 HOUR!" (ShopRewardFX.celebrate).

## Shop v14 (Oct 10 2026): shop fits BELOW Roblox's top bar + the RoundUI banner. PUBLISHED to SOP Test as version 14
Apply: `./lune run apply_v14.luau` (ShopView + ShopConfig only, on top of TEST = v13). Sources: patch_shop/v14/. Backups:
TEST-pre-v14.rbxl (= v13), TEST-v14backup.rbxl (= published v14). Checks: harness_v14_view.luau <shot|ipad|phone|pc> (41 checks),
harness_v14_server.luau (v13 server sim on v14 sources), chk_v14.luau. Renders: render_v14.py -> files/game/shop/v14/.
- v13 root cause (his iPad 10.2", 1080x810 pt, Oct 10 12:14 AM): topReserve() scanned EVERY top-area child of RoundUI;
  RoundUI.KillFeedContainer (transparent, always Visible, (1,-20,0,16), 320x300) counted as a "bar", so the reserve was
  ~316 pt, the below-fit 0.63 < 0.72 x full -> full-screen fallback at 0.97 over the banner. The v13 mock RoundUI lacked it.
- v14: ShopConfig.KeepHudBars = RoundUI/IntermissionBar, BannerShadow, MatchStatusContainer (named only), live
  AbsolutePosition/AbsoluteSize every Heartbeat while open, mapped into the shop's space (minus Backdrop.AbsolutePosition, so
  GuiInset conventions cancel), plus top bar = max(DP.TopInset, GetGuiInset().Y, TopbarInset.Max.Y). Free area = 12 px below
  the lowest, 12 px from the edges; the panel is centred horizontally on its own middle (room = W + 2*max overhang) and the
  panel+overhang box vertically. Scales: iPad 1080x810 0.789, iPad 1180x820 0.800, PC 1920x1080 1.0, phone 844x390 0.664
  (fallback: full-screen centre over the banner, as v13). gui.ScreenInsets = None set explicitly.
- Dim: Backdrop is now a clear click-catcher; Backdrop.DimTop (0.9 transp) over the top bar / banner band, DimMain 0.58 below.
- The "+" under the Global desc is the game's CrosshairUI (Nguyen), untouched.
