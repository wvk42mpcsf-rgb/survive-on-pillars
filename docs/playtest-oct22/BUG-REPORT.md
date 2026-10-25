# SOP Test v391: real-client blessing playtest, Oct 22 2026

**Read-only.** Nothing in the game was changed, fixed or published. The place is still private.
Client: the real Roblox client (Sober) on this box, alt **SOP_Tester8**, live **SOP Test version 391** (local copy md5 5bff7c53).
Run: 11:39–12:25 UTC. One session of about 6 minutes per blessing, with bot rounds, game audio recorded, plus one HUD-size session.

## Files (all in `files/game/playtest-oct22/`)
- `Chronos.mp4`, `Infinity.mp4`, `Kangaroo.mp4`, `Sloth.mp4`, `Tank.mp4`, `Swimmer.mp4`: one clip per blessing, about 19.6 s each, with game audio and labels. Each clip has a `<blessing>-sheet.jpg` contact sheet (16 frames).
- `mobile-hud.jpg`: the HUD with the game window at 844x390 (iPhone 14 points), 667x375 (iPhone SE) and 1280x592 (phone aspect).
- Full recordings: `work/realclient/runs/pt22_<blessing>/rec.mp4` (about 6 min each; game output in `sober.log` beside each). "rec" timestamps below point into these.
- Working files (driver logs, frame strips, source dump of v391, alt-data backups): `playtest-oct22/w/`.

## Top bugs, ranked

### 1. [P1, probable] Temporal Stasis cast late in sudden death wipes the round, and the kill goes to a frozen bot
- **Repro:** Chronos. Wait until sudden-death water is about 70% (round timer over, "WATER IS RISING"). Cast Q.
- **What happened:** At 70–74% water, the freeze started (rec 169.6 s). By 173–174 s, the caster got "KNOCKED OFF!" with the kill feed line *"SOP_Tester8 was knocked off by Saf4904"*, and Saf4904 was a frozen bot at that moment. Within the same second, three frozen bots "drowned". The round ended 0 alive, "DRAW / EVERYONE WENT OUT TOGETHER".
- **Expected:** Nobody dies while time is frozen. A frozen bot can't be credited with a knock-off.
- **Evidence:** `Chronos.mp4` 13.0–19.6 s (rec 168.5–175 s of `pt22_chronos`). Kill feed readable at rec 174 s.
- **Likely cause:** `ServerScriptService.TemporalStasisServer`, `holdFrozen()` (lines ~250–265). It lifts frozen bodies above `Arena.WaterController.KillPlane` only while they're frozen. RoundSystem (locked) keeps raising the water, so at the 4.5 s thaw the bodies are under the kill line and drown at once. The caster isn't held at all. I couldn't see him 6 studs up in that cast; he looked level with the pillar top as the water reached it. The credit comes from `KnockTag`: an earlier tag from Saf4904 was still inside its window when he drowned, and the freeze doesn't clear or pause tags.
- **Caveat:** The bot deaths are within about 0.5 s of the thaw. They may be the thaw moment rather than mid-freeze. Same root cause either way: the water rose 4.5 s worth during the freeze.
- **Fix verified:** no (report only).

### 2. [P2] "KNOCKED OFF!" shown for sudden-death drownings, plus a placement that contradicts the draw card
- **Repro:** Any blessing. Stay on a pillar until the sudden-death water covers it.
- **What happened:** Tank drowned in the rising water (rec 172 s of `pt22_tank`; no one hit him; his own belly flop landed in water at the pillar-top level). The popup said **"KNOCKED OFF!"** and "ELIMINATED **#4 OF 12**", while the same card said "EVERYONE WENT OUT TOGETHER". Chronos's death in bug 1 was also labelled a knock-off.
- **Expected:** A "drowned" label. No numbered placement when everyone goes out together (or the same placement on both cards).
- **Evidence:** `runs/pt22_tank/rec.mp4` 2:52–2:55; `Chronos.mp4` 18–19 s.
- **Likely cause:** The death popup takes its reason from the last KnockTag rather than the drown path in RoundSystem `drownCheck` (which fires "X drowned!"). The placement is computed before the draw result. This is the same family as the Oct 17 "#8 vs #9" report.
- **Fix verified:** no.

### 3. [P2] Round countdown shows "2" for 3 seconds; "3" and "1" never appear
- **Repro:** Join a round and watch the 3-2-1-GO over your pillar.
- **What happened:** A big "2" stayed on screen from about 1.5 s to 4.5 s, then "GO!" (checked at 4 fps).
- **Expected:** 3 → 2 → 1 → GO, one second each.
- **Evidence:** `runs/pt22_kangaroo/rec.mp4` 3:13–3:17 (rec 193–197 s). Also visible in the HUD-size session.
- **Likely cause:** Client side. The server sends "3", "2", "1" a second apart (`RoundSystem` lines ~515–527). The client popup path (`RoundUILocalScript` "Countdown" → `triggerCenterPopup`, or `CenterPopupV2` / `OwnPillarMarker`) keeps or re-shows "2". I didn't pin which script draws that label.
- **Caveat:** This client is slow (software rendering). Check once on a phone.
- **Fix verified:** no.

### 4. [P2, confirmed in source] Hotbar mesh preload is broken: 27 asset errors on every join
- **Repro:** Join with any blessing and read the client output.
- **What happened:** 27 lines saying `AssetDelivery403InvalidPermission … Asset type does not match requested type`, one per item mesh id (e.g. 80162651579625, the FireworkRocket mesh).
- **Expected:** Meshes preload quietly, so new items' 3D icons draw at once (the stated goal of v310).
- **Evidence:** `runs/pt22_*/sober.log` at about 10.7 s after join, in every session.
- **Likely cause:** `StarterPlayer.StarterCharacterScripts.BackpackUI`, the preload block. It builds `"rbxassetid://"..meshId` strings from `ITEM_MESHES` and passes them to `ContentProvider:PreloadAsync`. A bare string is fetched as an image, so mesh ids fail. Instances (e.g. a MeshPart with that MeshId) are needed instead. It's harmless apart from noise, and the mesh preload does nothing.
- **Fix verified:** no.

### 5. [P2, not reproduced] Infinity: one BLESSING-button hold showed cooldown "9", then went straight back to ready
- **Repro (seen once):** Infinity, about 2 s after the cooldown ends, hold the on-screen BLESSING button for 1.6 s.
- **What happened:** The hover glow started. Then the button read "9" for about 1 s and went back to ready. Q 3 s later cast normally (18 s cooldown).
- **Expected:** One full 18 s cooldown after a cast. If the cast was cancelled, no cooldown flash.
- **Evidence:** `runs/pt22_infinity/rec.mp4` 1:43–1:49 (rec 103–109 s).
- **Notes:** The second button hold (rec 147 s, in `Infinity.mp4` 12.5–19.6 s) behaved correctly. This looks like a client-side cooldown shown and then reverted by the server, possibly from the "getting hit cancels it" path.
- **Fix verified:** no.

### 6. [P2 cosmetic, weak] Kangaroo spawns white/untextured for about 1 s at round start
- **Evidence:** rec 190–191 s of `pt22_kangaroo`. It's orange from 192 s on.
- **Notes:** Probably client-side texture loading on this slow client. It only matters if seen on a phone.

## Observations (not clearly bugs; Nguyen's call)
- **Rounds mostly end in a draw.** 5 of the 6 round endings I reviewed were "DRAW / EVERYONE WENT OUT TOGETHER": all remaining players drown together at about 74% sudden-death water. One round had a bot winner (Swimmer session, about rec 175 s). RoundSystem is locked, so this is a rules question, not a fix.
- **Swimmer's 5-second water pool isn't visible as its own countdown.** The left gauge reads "WATER x%" and tracks the arena water level (it shows for every blessing). Swimmer swam about 11 s before drowning, jumping in and out of the water (`Swimmer.mp4` 6–19.6 s). That's consistent with `WaterImmune` draining only while submerged (METER_MAX = 5). I couldn't confirm the 5 s from the screen.
- **Already known, seen again:** the Chronos hourglass GUI hides Chronos on the caster's own screen (`Chronos.mp4` 8–12 s). The water keeps rising during the freeze (the root of bug 1).

## Test-setup issues (not game bugs)
- **PBR textures don't load on this client for ANY blessing.** Every SurfaceAppearance fails, e.g. "Failed to load …Skin_Head.MatteSkin. PBR textures may not be visible" for Kangaroo, Sloth, Tank and Swimmer too, not just Chronos. This is the software-rendered test client. It explains this morning's "Chronos face looks paler" note. The textures are valid: all 4 Chronos maps are Image assets, Active and Approved.
- **The Roblox People panel opens over the kill feed** at each join and round. That's Roblox's own menu, not the game's.
- **Hover tooltips on the BLESSING button** appear only because a mouse sits over it. A touch device won't show them.
- **The character often held a hotbar item** (my driver's unequip step misread the hotbar). The staff and hands were sometimes hidden behind items, as the game intends while an item is held.
- **The first Kangaroo launch was discarded.** I changed the alt's equipped blessing while the previous server still held the save lock, so the old server's leave-save put Infinity back. After that I waited for the lock to clear before each switch.

## What passed
- **Ability on Q and on the BLESSING button:** worked on every key/button cast I checked frame by frame, for all 5 active blessings: Infinity (hover + charge glow), Kangaroo (super jump, lands back on the pillar), Sloth (lies down with zZ for about 6 s), Tank (aim circle → belly flop → gas cloud), Chronos (hourglass banner, grey-out, freeze, shatter).
- **Cooldowns** match `KitAbilities`: Kangaroo 10 s (radial wipe 10→1), Infinity 18, Tank 16, Sloth 25, Chronos 25. A second Q 3–7 s after a cast was ignored in every cycle I checked.
- **Swimmer:** passive, as designed. Q does nothing, and no ability fires from the button.
- **Death, spectate, lobby, next round:** the blessing re-applies on the new spawn (Kangaroo, Sloth, Chronos sessions).
- **Morphs:** no floating or missing parts at clip scale. Walk, run and jump play. Textures are limited by this client (see above).
- **Script errors:** no game-script errors in the client output in any session. Only the asset lines above and Roblox's own HSR/PBR notices.
- **Water loop:** the round timer runs, then "SUDDEN DEATH / WATER IS RISING", the % gauge climbs, players drown, and the result card shows.
- **HUD at phone window sizes** (844x390, 667x375): hotbar, BLESSING button and alive/timer chips scale down with nothing clipped or overlapping (`mobile-hud.jpg`).

## Honest limits
- **Desktop-style input only.** This is the Roblox client in a window with mouse and keyboard, not a phone. Touch controls (thumbstick, jump button) weren't shown, so whether the Roblox jump button overlaps the BLESSING button on a real phone is **untested**. The HUD check is a window resize, not a device.
- **Short sessions.** About 6 minutes per blessing, 1–2 rounds each, alone with bots. No second human, so effects on other players' screens weren't seen. I didn't verify ability hits on bots (knockback, Infinity orb impact): the orb release wasn't visible with a 1.6 s hold.
- **Software rendering.** PBR textures fail and the frame rate is low, so visual polish (textures, VFX density) is underrated here.
- **Timing bugs (1, 3, 5) were seen once or twice.** They need a repro on a phone before anyone fixes them.

## Alt account (SOP_Tester8) bookkeeping
- Backup before testing: `w/alt-data-backup-start.json` (owned: Chronos, Default, Infinity, Kangaroo, Phantom, Seraph, Swimmer, Tank; equipped: Chronos). The older pre-grant backup is still at `chronos-tds/integrate/ingame/alt-data-backup-pregrant.json` (equipped Infinity then).
- During the test I switched its equipped blessing between sessions, and granted **Sloth** for the Sloth run only.
- **Restored at the end:** Sloth removed, equipped = **Chronos**, owned list identical to the start backup. Verified after the final session released its lock.
- Fields changed by playing: deaths, losses, battlePassXP, gameTime, roundsPlayed. No other player's data was touched, and gamepass 2027030302 wasn't touched.
