# SOP bug sweep, Oct 23 2026 (find only, nothing changed, nothing published)

Checked: live **v415, PRIVATE**. Downloaded live at 01:07Z: md5 74d134f6, byte-identical to the local copy. Nobody else had published.
Chronos's look (rejected tonight) is not judged here. Only how he works is.

## Bugs, most severe first

1. **"DROWNED!" is hidden under "ELIMINATED!" when your drowning ends the round. NOTICEABLE.**
   What the player sees: you drown in the rising water as one of the last players. The blue "DROWNED!" title and the red "ELIMINATED! #3 OF 12" banner pop up together in the same spot. The banner covers the title, so you can't read why you died. Most rounds end like this.
   Where: StarterPlayerScripts.KnockoffFX line 468 `screenPop("DROWNED!")` draws its label at Position (0.5, 0.3), DisplayOrder 25 (lines 101 and 110). RoundUILocalScript line 1325 draws `triggerCenterPopup("ELIMINATED!")` in the same place at the same moment, because the round ends right away.
   Knock-offs are fine: "KNOCKED OFF!" shows first and "ELIMINATED!" about 1.5 s later. Drowning early in a round is also fine: "DROWNED! Better luck next round!" shows, then ELIMINATED in the lobby.
   Verified: real client, alt SOP_Tester8, 01:12Z. Rec 412.4–413.5 s, "DROWNED!" peeks out above the banner for the whole second. Evidence: evidence/B-drowned-hidden-under-eliminated_rec412-416.jpg (4 fps strip) and evidence/B-drowned-hidden-full-frame.jpg.
   Fix (not applied): for a drown, delay ELIMINATED by about 1.2 s the way knock-offs already work. Or move the DROWNED pop lower (Y about 0.45). Neither script is locked.

2. **The "Free Rolls!" (invite friends) menu is still white. MINOR.**
   What the player sees: every other menu is dark now (Pass, Blessings, Roll, Settings, Potions, Daily, Index, Quests), and the Shop is white on purpose. The Free Rolls panel from the smiley+ button at the top is still the old white/light style.
   Where: v392 added the "DarkSkin" look script to 7 GUIs. StarterGui.BrainrotUI (RewardsView = the Free Rolls panel) never got one.
   Verified: real client, 01:29Z. Evidence: evidence/C-free-rolls-menu-still-white.jpg. evidence/menus-tour-pc.jpg shows all 9 menus side by side.
   Fix (not applied): drop the same DarkSkin LocalScript into BrainrotUI. Look only.
   Also white, maybe on purpose (your call): the end-of-round "VICTORY!" card and the podium card.

3. **Chronos's new meshes don't actually preload, and every player gets 10 load errors at join. MINOR (no visible effect seen).**
   What happens: v414/v415 "preload" Chronos's hair, sleeve and robe meshes by passing their ids as plain strings. Roblox fetches a string as a picture, so all 10 fail: "AssetDelivery403InvalidPermission … Asset type does not match", once per id, about 9 s after joining. Nothing gets preloaded. On a slow phone his hair or sleeves could pop in a moment late. That wasn't seen here: at every spawn I checked he appeared complete, no white flash.
   Extra: the look-preload script (KangarooLookPreload) still downloads the 5 OLD Chronos textures at every join. v415 Chronos doesn't use them any more, so that's wasted download.
   Where: StarterPlayerScripts.TemporalStasis lines 56–57. KangarooLookPreload TEXTURES list, lines "-- Chronos" (5 ids).
   Verified: client log of both real-client sessions. The 10 failing ids are exactly the 10 v415 mesh ids. Evidence: evidence/A-chronos-mesh-preload-errors.txt.
   Fix (not applied): preload the rig's MeshParts (instances) instead of id strings, and drop the 5 dead texture ids. Not locked.

4. **On a phone-size screen the Blessings card cuts "Temporal Stasis" to "Temporal Stasi". TINY.**
   Where: BlessingsGUI ability-name chip at 844x390 (iPhone 14 landscape). It's fine on PC.
   Verified: real client, window resized to 844x390. Evidence: evidence/D-phone-blessings-temporal-stasi-cut.jpg and D-phone-chip-zoom.jpg.
   Fix (not applied): let that chip TextScale or give it a few px more width.

## Chronos: works (functional checks passed)
- Real client, 3 sessions, about 37 min, 8+ rounds, 9 casts (Q key and on-screen button).
- Every freeze lasted exactly 7.0 s, and the round timer stood still for all of it. ACTIVE shows during the freeze, then the cooldown counts 25 → 0 (read 24, 17, 7, 1, ready). Presses during the cooldown did nothing.
- Casting while holding an item works. He can fall off and drown during his own freeze, and the freeze still ends cleanly. Spawns showed no white flash.
- Evidence: evidence/ok-chronos-*.jpg.

## Other things checked: OK
- **Script errors:** 0 game-script errors in the client log across all 3 sessions. The only engine errors are this test client's own: PBR textures on bot accessories, and shaders. The cloud server ran 100 s with 0 errors and 0 warnings. Compile: only the 12 known Seraph Flight `const` scripts (Roblox supports them).
- **Round flow:** lobby → 3-2-1-GO → round → water → winner card → podium → next round, seen 8+ times. Knock-offs, drown labels, the kill feed and placement numbers all made sense. Bots move, fight, knock players off and chat.
- **Spectate:** opens from the lobby mid-round, and the next arrow switches player.
- **Menus:** Shop is white. Pass, Blessings, Roll, Settings, Potions, Daily, Index and Quests are dark. All open and close.
- **Items:** a used item counts down (x4 → x3).
- **Leaderboards (read-only):** the boards match the stored data. "RonaldoIsMyGoat" in the player list is KryptonationYT's display name (5 wins), not a missing entry.
- **Not a bug:** the lobby "floor looks like ocean" thing (from the Oct 22 playtest). The lobby platform is 35% see-through dark glass by design, and the lobby is locked.

## Not tested this sweep (say so plainly)
- Real-client play as Sloth, Kangaroo, Phantom, Swimmer, Tank and Infinity. Switching the alt's blessing means writing player data, which this sweep doesn't do. Their code didn't change since their last checks (v409–v412).
- A Chronos cast late in sudden death (water about 70%). I tried, but the alt won that round before the water got there.
- Real touch controls. The phone check was a resized PC window, so menus were checked but touch buttons weren't.
- Risk noted, not seen: Phantom, Infinity and Seraph bodies are white meshes coloured by a plain texture. The v412 hide-until-loaded fix only covers SurfaceAppearance bodies, so they could flash white on a slow phone. Not seen: Infinity's first spawn in the Oct 22 clip was coloured from the first frame.

Heads-up: Nguyen (as RonaldoIsMyGoat) joined the test server around 01:09Z while the alt was casting Chronos.
Raw recordings deleted. Client logs are kept in w/.
