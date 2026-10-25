# SOP Test audit, Oct 17 2026 (read-only, live v309): bugs and clutter to fix next

Sources: the v309 script dump (w/src309, 1,033 files, 392 of them in ServerStorage *_Removed folders), the real-app notes (work/realclient/NOTES.md, v299 to v309), the real-app frames (realshots/v308 and v309; I looked at x1-lobby-hud-before-round, x2-after-death-lobby-hud-spectate-back, x3-bagfull-toast-pill-chat and y1-lobby-vs-countdown-hud-hidden), the changelog tail, NIGHT-RULES and nguyen_game.md.
Nothing was edited and nothing was run against the game. Lane A's v310 only touches the hotbar (BackpackUI). None of the fixes below touch that file, so they can go in as v311 on top of v310.
Caveat: the Disabled flags come from the last scripts list on disk (w/scripts275.txt, v275). Check `Disabled == true` in v310 before moving anything.

## TOP 10: safe (client or editable scripts, nothing locked), high player impact

1. Other players' kill messages float over YOUR OWN head.
   Evidence: StarterGui.SOPClientScripts.FloatingText.lua:7-35. On every RoundUIEvent "KillFeed", "Winner", "SuddenDeath" or "RoundStart", it puts a 2.5 s billboard on the LOCAL player's head (player.Character.Head). There's no InRound check. RoundSystem.lua:851 fires "KillFeed" to all clients with "<name> was eliminated! <reason>".
   Effect on players: when someone else drowns, "Bob was eliminated!" pops up over you, which looks like YOU got eliminated. Lobby and dead players get "SUDDEN DEATH!" and "X won the round!" over their own heads. This is the leftover lobby "SUDDEN DEATH!" text from the open-items list. The kill feed, the centre popup and the win modal already say all of it.
   Fix: retire the script (move it to ServerStorage.SOPv311_Removed). Or, at minimum, drop KillFeed, Winner and RoundStart and show SuddenDeath only when LocalPlayer InRound == true.

2. The "ROUND STARTING! Starting in 1... SKIP (0/1)" box stays up on the pillar, and its SKIP button does nothing there.
   Evidence: realshots/v309/y1-lobby-vs-countdown-hud-hidden.jpg (t=2.0 s: on the pillar, box still up, People list over its right edge; gone at t=3.0). NOTES.md:369. The code is RoundUILocalScript.lua:1638-1658: the box only hides on "", "3", "2", "1" or "GO!", or on RoundBanner (l.1662). The server's last "Starting in 1..." (RoundSystem.lua:383) comes right before the pillar teleport, and the server drops the skip-vote listener after that loop (l.393), so SKIP is a dead button from then on.
   Effect on players: a stale lobby box with a dead button covers the top of the screen for the first 2-4 s on the pillar, right when v308 cleaned up the rest of the HUD.
   Fix: in RoundUILocalScript, hide the banner and skipBtn when LocalPlayer InRound turns true (the same pillar signal LobbyHUDVisibility uses since v308), and when the "Round will start..." text arrives.

3. The Seraph flight system runs inside every player's character, whatever their kit.
   Evidence: StarterPlayer.StarterCharacterScripts.Flight (Flight.lua plus 57 modules: ForgeVFX, Promise, Trove, Shake...). Flight.lua:404 binds a camera RenderStep every frame, l.967 adds a Heartbeat, and l.490 admits the step "runs in EVERY character (not only a flying Seraph)". The kit check is only inside StartFlight (l.601 HasSeraph). It reloads on every spawn and on every kit-body swap at the pillar, which is the moment the hotbar is also busy loading icons.
   Effect on players: wasted frame time and load hitches on phones and low-end PCs, for 16 of the 17 kits.
   Fix: at the top of Flight.lua, if LocalPlayer CurrentKit ~= "Seraph" then return. A kit change already gives a new character, but confirm that for the lobby equip. Re-run the v276/B flight tests.

4. 14 switched-off old scripts still ship to every player.
   Evidence: disabled in scripts275.txt, still live in src309, and nothing references them except "ROLLBACK" comments. RollUI.RollViewV36/V37/V38 and RollUI.BuilderLegacy (3,105 lines), IndexGUI.IndexBuilderLegacy, BlessingsGUI.BuilderLegacy, QuestsGUI.BuilderLegacy, InventoryGUI.InventoryUISetupLegacy, StarterPlayerScripts CharacterHighlight and LikeForRewardClient, SOPClientScripts BarrierAlert, CombatFXLocalScript, LowHealthWarning, DamageNumbers, MobileControls and DamageShake. About 4,700 lines.
   Effect on players: extra download and memory. The StarterGui ones are copied into PlayerGui again on respawn. Pure clutter.
   Fix: move them to ServerStorage.SOPv311_Removed (the house rule: moved, never deleted). This is not the Shop or Battle Pass legacy copies; those are in the OK section.

5. ScreenTransition is dead code.
   Evidence: SOPClientScripts.ScreenTransition.lua:11-16 parents a full-screen Frame straight to PlayerGui with no ScreenGui, and Roblox never draws a GuiObject outside a ScreenGui. So its RoundStart, SuddenDeath and Winner fades have never shown.
   Effect on players: none visible. It's clutter, and it also means the "red flash" open item isn't coming from here. In v309 code, the remaining red flashes (WaterRisingEffects l.91-107 and the CenterPopup "SUDDEN DEATH!") are both gated to InRound. If a lobby red flash shows up again, it needs a fresh frame, because the code no longer explains it.
   Fix: move it to ServerStorage.SOPv311_Removed.

6. Two ReplicatedStorage modules that nothing loads.
   Evidence: ReplicatedStorage.ThemeModule (290 lines) and ReplicatedStorage.KitAvatarRigger (129 lines). There are 0 references anywhere in the live scripts. The only "Theme" string is in the disabled QuestsGUI.BuilderLegacy.
   Effect on players: downloaded by every client for nothing.
   Fix: move both to ServerStorage.SOPv311_Removed.

7. Leftover debug output and a diagnostic pass on every join.
   Evidence: StarterGui.UITextScaler.TextScaler.lua:8, 382, 405 and 408 print "[Framewisp] ..." lines. The block before l.405 measures "play vs edit" layout drift on every join, which is a dev diagnostic.
   Effect on players: they don't see it, but it clutters the F9 console, which is where real errors get read, and it costs a small amount of work at load.
   Fix: delete the 4 prints and the play-vs-edit measuring block. Keep the scaling itself.

8. The item-pickup burst can silently never work.
   Evidence: SOPClientScripts.ItemPickupEffects.lua:27 uses RS:FindFirstChild("RoundUIEvent") once, with no wait. If the script runs before the remote has replicated, the connection is never made for that session.
   Effect on players: the green pickup burst is sometimes missing for a whole session (worse on slow joins, which is when the real-app runs saw lag).
   Fix: change it to RS:WaitForChild("RoundUIEvent", 10).

9. The SUDDEN DEATH sound plays for dead and lobby players.
   Evidence: RoundUILocalScript.lua:1702. The banner was gated to InRound in v304, but roundSnd("SuddenDeath", ...) right below it still plays for everyone.
   Effect on players: a dead player in the lobby (shopping, rolling) gets a dramatic sting with no banner and no context.
   Fix: move roundSnd inside the same InRound check, or play it quieter for spectators.

10. A stale comment and toast say "20-item cap".
   Evidence: RoundUILocalScript.lua:1747 comments "v60: 20-item cap". The real cap is ItemCap.MAX = 6 (ServerScriptService.ItemCap.lua:8).
   Effect on players: none directly. It misleads whoever fixes the bag-full issue below.
   Fix: correct the comment while in the file for #2 and #9.

## THE REST (lower impact, still safe)
- 73 ServerStorage SOPvNNN_Removed folders hold 392 scripts, about 10.5 MB of source in an 11.6 MB place (w/src309; 62 from v276, 60 from v280). They're server-only, so players don't download them, but they slow Studio, publish and every gate dump. The move needs OK (see below).
- ServerStorage.RobloxScript.Memory, StarCode.Memory and ZeroScript.Memory are old AI-tool notes stored as scripts (server-only, harmless clutter). Fold them into the archive.
- ReplicatedFirst.HUD (5 unused icons, noted at v293) is downloaded first, before the loading screen. Move it to ServerStorage if it's still unused.
- Legacy remote SpendRoll (KitHandler.lua:211-218) is still created, but no client fires it and no server listens (PotionManager.lua:95). Harmless. Remove it with the next KitHandler change.
- RoundSystem fires "TimerWarning" (RoundSystem.lua:721, 780) but no client handles it. It's wasted network, and it's in a locked script, so leave it unless RoundSystem is opened for something else.
- The Roblox "People" player list is open over the top-right in every real-app frame (lobby and in-round). It overlaps the ROUND STARTING box and the board (y1 frame; NOTES.md:300). It's Roblox's own panel, so see the OK section.
- Not game bugs, nothing to fix in code: the "Ready to playtest?" popup (Roblox shows it because the place is private/playtest), "Chat translation is on" and the "Roblox summarizes messages..." chat line. They're Roblox's own and go away once dismissed or when the game is public.
- Per-frame work is otherwise reasonable. ItemClient has 3 top-level per-frame hooks (l.165, 713, 930; the 930 one scans every 0.2 s), plus SOPActionHUD l.868, KitAbilityUI l.500 and 2 in SOPKitSoundFeel. No unbounded connection leaks found: BackpackUI destroys its old HUD (l.103) and its connections die with the character. #3 is the big one.

## NEEDS NGUYEN'S OK (locked scripts, gameplay, or his own past calls)
A. Knock streaks and bounty are LIVE (ReplicatedStorage.SOPStreaks, ServerScriptService.StreakServer, StarterPlayerScripts.StreakClient: DOUBLE KNOCK / RAMPAGE / GODLIKE banners plus a cash bounty at 3 knocks), but on Oct 10 he said "REMOVE kill streak" and v46 removed them. A night lane re-added them as a "surprise" in v234 (Oct 14). Ask him: keep or remove? If remove, move all 3 to SOPv311_Removed. It's a cash/gameplay change, so his call.
B. BAG FULL at 5 items + Sword ("Backpack full! (6 items)", seen in all 3 real-app sessions of v307, v308 and v309; realshots/v308/x3-bagfull-toast-pill-chat.jpg shows 6 slots including the Sword). The code says the Sword shouldn't count (ItemCap.lua:12 skips SOPStarter tools; ItemsV2Server prepTool sets SOPStarter), so something the hotbar doesn't show is being counted. My best guess: a used-up or hidden tool still parented, since ItemCap.counts doesn't skip UsedUp, or the item in hand in that frame. Unproven. Fix: count what ItemCap sees in one real round (read-only debug) before changing anything. The cap value stays 6.
C. Old Shop, Battle Pass and purchase copies: StarterGui.ShopGui.ShopViewLegacy, StarterGui.BattlePassUI.BuilderV5Legacy (disabled), ServerScriptService.PurchaseHandler (disabled). Shop, Battle Pass and purchase logic are locked, so moving them out needs his OK.
D. Roblox player list ("People" panel with Wins/Coins). Hiding it (SetCoreGuiEnabled PlayerList false) clears the right side, but players lose the leaderboard. It's a look/UX call.
E. Archive the 73 *_Removed folders into one ServerStorage.SOP_Archive, or to an offline .rbxm, which shrinks the place by about 90%. The standing rule is "moved, never deleted", so ask first.

## FOR NGUYEN (short)
- People who die make "X was eliminated!" pop over YOUR head. Looks like you died. Fixing that.
- The "Starting in 1... SKIP" box sticks on the pillar with a SKIP button that does nothing. Hiding it the moment you land.
- The Seraph flying code runs for every kit, every frame. Turning it off unless you're Seraph = smoother on phones.
- About 20 old turned-off scripts still get sent to every player. Moving them out (kept as backups, not deleted).
- Question: kill streaks + bounty are back in the game (a night update re-added them) even though you said remove them on Oct 10. Keep or kill?
- Bag still says full at 5 items + sword. The code says the sword shouldn't count, so I'm finding out what's sneaking in before touching anything.
