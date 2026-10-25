# SOP bug sweep + playtest — Oct 25, 2026 (live v497 PRIVATE)

**What was tested:** live v497 (md5 5361c2a276112bfc429c7f42f8f03a43, the same file as files/game/surviveonpillars-TEST.rbxl). Real Roblox client on the test alt SOP_Tester8, lowest graphics, 5 sessions of 10–15 min (12:35–13:50 UTC), about 16 real rounds with bots. Plus offline reads of the 370 running scripts. **Read only: nothing was changed or published, no DataStore writes, nothing bought.**
The alt owns all 17 blessings ("Found 17/17"), so each one was equipped in the Blessings panel and used in a real round.

**Headline:** nothing game-breaking. All 7 new/changed cutscenes play in the real client with no black or white gaps (Infinity's is byte-identical to v491; I didn't catch it playing this pass), Tap to continue brings the HUD back every time, and 14 of 17 abilities fully work in real rounds (the other 3 need a nearby target or risen water, which I couldn't set up). The F9 console showed **0 script errors and 0 warnings** in every session. The only errors were the "SurfaceAppearance / PBR textures may not be visible" lines, which come from this box's software renderer, not the game. The real issues are about **round timing around cutscenes** and a few **UI** things.

Counts: blocker 0 · major 1 · minor 6 · plus Oct-24 items still there.

---

## BUGS

### 1. (MAJOR, still there = Oct-24 G2, now seen 3×) A cutscene gets cut off by the next round, and the old ROUND OVER panel pops up over the new round
- **What:** if a cutscene is playing, or sitting on its reveal waiting for Tap to continue, when the next round starts, it snaps off and you're on a pillar. While it plays it covers the whole screen, so you never see the round end, the intermission countdown or the SKIP button. After it's cut, the **previous round's ROUND OVER podium panel shows up on top of the new round's 3-2-1 countdown** for about 3–4 s, because it was waiting under the cutscene. That part is new.
- **Seen:** Judas (cut right as "Tap to continue" faded in, ~21 s), Berserker (cut ~6 s in), Phoenix (cut while holding on the reveal ~45 s after it ended). On these test servers the intermission is 15 s, and the scenes are 18–31 s long plus the hold.
- **Repro:** die early in a round, type /cutscene judas (or roll a Legendary+ in the lobby near the end of a round), and don't tap. When the next round starts, the scene vanishes and ROUND OVER appears over "3, 2, 1".
- **Evidence:** bughunt-oct25/judas_cut_by_next_round.mp4, berserker_cut_by_next_round.mp4, stale_roundover_after_cutscene_cut.mp4, stale_roundover_on_new_round.jpg
- **Fix (one line):** hold a player who's in a cutscene out of the next round until they tap (or block Roll in the last ~30 s / during the countdown), and close the queued ROUND OVER panel when the round starts.

### 2. (MINOR) 7 blessings show a word instead of seconds for the whole cooldown
- **What:** after using the ability, the button shows **CAPS / DIVE / BOUND / DASH / STAB / WEB / BUILD** with a full grey overlay for the whole cooldown (12–16 s), so you can't tell when it's ready. Berserker, Chronos, Infinity, Necromancer, Tank, Sloth and Phantom count down in seconds.
- **Where:** KeyboardWarriorServer 326, PhoenixServer 624, KangarooServer 538, FlashServer 688, JudasServer 295, WebShooterServer 531, BuildermanServer 299: each passes its label for the full COOLDOWN, and KitAbilityUI shows a label instead of the number ("a label keeps the overlay full").
- **Repro:** equip Keyboard Warrior, press Q in a round, and watch the button: "CAPS" for 14 s, no number.
- **Evidence:** bughunt-oct25/kw_cooldown_shows_CAPS_no_seconds.mp4, kw_cooldown_CAPS.jpg
- **Fix:** send the label only for the first ~0.6 s (or only while the move is active, like Berserker's RAGE), then a normal cooldown with the number. Swimmer isn't on this list on purpose (you decided no countdown for Swimmer). If that's meant to be the style for all of these, ignore this one.

### 3. (MINOR) Mouse cursor sits over every cutscene
- **What:** on PC the arrow or hand cursor stays in the middle of the screen for the whole cutscene, often right on the dummy's face (Necromancer, Phoenix, Chronos P1).
- **Where:** SOPBlessingCutscenes never sets UserInputService.MouseIconEnabled. The earlier port called this engine-level, but Roblox can hide it.
- **Evidence:** bughunt-oct25/cursor_over_cutscene_necro.jpg
- **Fix:** set MouseIconEnabled = false while a scene plays and put it back on Tap. ItemClient and CrosshairUI also set it, so re-apply it each frame while the scene is up.

### 4. (MINOR, seen once) The roll counter in the top-left showed blank
- **What:** in session 2 the dice pill showed no number in the lobby (twice, 24 s apart). It read 4 before and 3/4 in the other sessions.
- **Repro:** not reliable. It happened after 4 cutscenes and 3 rounds in one session.
- **Evidence:** bughunt-oct25/roll_counter_blank_s2.jpg
- **Fix:** make the pill re-read the Rolls value on CharacterAdded and after a cutscene restore, instead of only on change.

### 5. (MINOR) Intermission banner and Spectate overlap the ROUND OVER panel
- **What:** during a normal intermission, the "ROUND STARTING! Starting in 7… SKIP" banner sits over the top of the ROUND OVER podium panel, and the Spectate button peeks out from under it. Pressing Tab for the player list also covers its right side.
- **Fix:** move the ROUND OVER panel down by the banner's height, or hide it when the countdown banner shows.

### 6. (MINOR, unconfirmed) Builderman bridged to the pillar on the right instead of the one ahead
- **What:** I was looking straight at a purple pillar and the bridge went to a closer yellow pillar to the right. It may just be range picking the nearest pillar. One try only.
- **Evidence:** bughunt-oct25/builderman_bridge_target.mp4
- **Fix:** if it's range, prefer the pillar nearest the camera's centre line within range, and show "too far" otherwise.

### 7. (MINOR, polish) Blessings panel rarity tabs are hard to read
- **What:** the tab labels (Common, Rare, Epic…) are tiny, low-contrast grey on dark. On a phone they're close to unreadable.
- **Fix:** bigger text and the rarity colour on each tab.

---

## STILL THERE from BUGHUNT-oct24 (not new)
- **G1** dying cuts a cutscene.
- **G2** a round start cuts a cutscene (bug 1 above).
- **G3** TEST_MODE = true (RoundSystem 38).
- **G4** DevKitGrant still gives KryptonationYT 1000 rolls. You can see it: KryptonationYT is #1 on the lobby MOST ROLLS board.
- **E1** InviteRewards still trusts the client for invite/favorite. **E2** the grapple still checks distance only (KitAbilityHandler 692-698).
- **C1–C5** unchanged (ItemsV2Client 320/386, TemporalStasis 153/1555, ShopService 108/114, CandyTheme dup keys, WaterSurfaceFX 83).

---

## WHAT WORKED (real client)
**Cutscenes (real client, typed /cutscene … as the alt; each recorded and luma-checked frame by frame):**
- **Chronos Part 1** (first real-client check): plays, and its timing matches the v7 video (flashes land within 0.05 s). There's about 1 s of black before the first image, which is the video's own black plus loading. The white flash is 1 frame. It ends on black with the small cyan dot, the same as the v7 video (no name card, unlike the other 6). Tap restores the HUD.
- **Judas, Keyboard Warrior, Berserker, Necromancer, Phoenix, Seraph:** all play to the reveal. There are no black gaps apart from 0.1–0.85 s of black at the very start while textures load, and Judas's intended candle-out dark beat. There are no white-outs. All freeze on the reveal with Tap to continue, and the tap brings the HUD, chat and hotbar back with nothing left on screen. No visible hitches at 20 fps capture.
- **Infinity:** the cutscene code is byte-identical to v491 (SOPRollCutscene + server, md5 checked). Both of my real-client tries were refused because a round was starting, so I didn't see it play this pass. Its ability works (below).
- The client's memory went from 1.36 GB to 1.95 GB over sessions with several cutscenes (desktop, software rendering). No slowdowns were seen. Worth a look on a real low-end phone.

**Abilities in real rounds (17):** 14 fully work, with the morph showing where the blessing has one:
- Berserker: roar, leap, slam and RAGE, with knockoffs, cooldown 13 s.
- Chronos: Temporal Stasis grey freeze, ACTIVE label, then cooldown.
- Keyboard Warrior: CAPS LOCK key, knocked a bot off.
- Phoenix: DIVE to the next pillar, knocked a bot off; REBIRTH saved me once on a fall ("REBORN"), the second fall eliminated me.
- Necromancer: summons a skeleton, x3 charges, countdown.
- Infinity: charge orbs, shot, cooldown 18.
- Seraph: Q flight with light beams.
- Tank: belly-flop aim and slam, countdown.
- Kangaroo: BOUND to the next pillar with ground pound ("No pillar to jump" when facing open sea).
- Flash: lightning dash to the next pillar.
- Phantom: invisible air-walk, then countdown.
- Web Shooter: web zip to a pillar.
- Builderman: bridge (see bug 6).
- Sloth: hibernate + Zzz, countdown.

Partly checked:
- **Judas:** morph and target check work ("needs someone on the next pillar"). The stab didn't trigger because no bot was on the next pillar.
- **Hot Potato:** bomb-head morph and range check work. The throw didn't trigger because nobody was within 15 studs.
- **Swimmer:** morph and the "Only in the water" check work. The dash didn't trigger because I fell before the water had risen.

**General:**
- Lobby, Blessings panel (Found 17/17, rarity tabs, equip toast), Roll panel and one real roll (Tank, Common, pity 6→7, rolls 4→3).
- Shop opens and closes (nothing bought).
- Round start, end, VICTORY / ROUND OVER panel, respawn to the lobby, Spectate button, leaderboards (MOST WINS / ROLLS / ROBUX), Roblox player list.
- F9 console: 0 script errors and 0 warnings in all 5 sessions.

---

## IMPROVEMENT IDEAS (game feel)
1. **Cutscene-safe rolling:** when you roll a Legendary+ near round end, show "Your cutscene will play after this round" and play it in the lobby. You get the hype moment without the cut-off (pairs with bug 1).
2. **Ability "ready" pop:** a short ring flash + click sound on the ability button when the cooldown ends, so you don't stare at the button.
3. **Knock-off hit-stop:** a 60–80 ms freeze plus a small camera punch when your ability knocks someone off (Phoenix dive, KW caps key). It's the cheapest way to make hits feel strong.
4. **Kill-feed blessing icons:** show the blessing icon in "X was knocked off by Y" (e.g. ⌨️ for a CAPS LOCK kill), so players see what other blessings can do and want them.
5. **Pillar landing dust:** a puff and thud when anyone lands on a pillar after a dash, dive, bound or web zip. It sells weight and helps you read where people landed.
6. **Lobby blessing "try-on" mirror:** in the Blessings panel, show your own avatar in the selected morph (Tank, Seraph, Infinity, Sloth…) turning slowly before you equip.
7. **Spectate follows the action:** when you die, auto-spectate whoever is about to fall or the last player who knocked someone off, not a random alive player.
8. **"Last 3 alive" moment:** at 3 players left, a short slow-mo whoosh, music sting and vignette pulse, so the end of a round feels like a climax.
