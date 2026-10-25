# Overnight real-client playtest — bugs & checks (alt SOP_Tester8, real Roblox client)
Format: session · time (UTC / clip time) · what · evidence frame · verdict

## s01 (v332 live; joined 02:09Z)
- s01 · 02:11Z · CHECK OK: Sword held by the HILT (blade up, guard at the fist) in the real client · frames/s01-sword-grip-hilt.jpg · grip fix confirmed
- s01 · 02:11Z · "Backpack full! (6 items)" toast while the bar shows 7 items · frames/s01-bagfull-toast-6items.jpg · NOT A BUG: cap is 6 items + the starter Sword (ItemCap.MAX=6, Sword not counted); toast is rate-limited to once per 15 s (ItemCap.TOAST_GAP) and fires only when an item is actually refused. Wording could say "6 items + sword" — cosmetic, maybe-intended.
- s01 · clip 1:43, 2:03, 2:33, 8:07 · "Backpack full! (6 items)" toast count: 4 in 12.8 min; 3 of them in ONE round 20-30 s apart while the bag stayed full (then 1 more in a later round) · frames/s01-bagfull-toast-6items.jpg · maybe-intended: ItemCap.toast is rate-limited to 15 s and fires each time a ground item is refused; it does repeat mid-round while full. If Nguyen finds it spammy: show once per round. Not a code bug.
- s01 · 02:12Z, 02:18Z, 02:21Z · Round end with two "#1" pedestals (+ "#3") — every round in s01 ended as a DRAW and v332 shows the podium for a draw · frames/s01-draw-podium-two-1st-v332.jpg · REAL on v332 — exactly what the v333 DRAW screen replaces (check on v333 in s02)
- s01 · 02:18Z · Kill feed (right side, 5 "drowned!/knocked off" lines) draws over the podium's right pedestal; the People list (top right) covers the top of the podium/"ROUND STARTING" card · frames/s01-podium-killfeed-overlap.jpg · REAL (layout overlap, cosmetic); People list is the player's own open panel (can be closed)
- s01 · 02:21Z · "ROUND STARTING" card sits on top of the #1 pedestal avatar's head while the podium is still up · frames/s01-roundstarting-over-podium.jpg · REAL-ish cosmetic overlap (podium and next-round card share the screen for a few s); maybe-intended timing
- s01 · lobby vs round · my avatar looks different in the lobby (orange hair, black suit) vs in rounds (black bun) · no frame yet · UNSURE — check if the game applies a round outfit (likely intended); People/Esc player list shows only SOP_Tester8, so the other 11 fighters are bots
- s01 · CHECK OK: Fireball thrown with click (explodes, "FIREBALL used up" toast, hotbar shifts); Banana Peel thrown (x2 -> x1).
- s01 · note: died fast (driver walked off pillars): #12 of 12 at 0:17 in one round. Rounds ~2 min.

## s02 (v333 live — fresh server joined 02:24Z; DRAW screen seen = v333 confirmed)
- s02 · 02:32Z (clip 8:27) · CHECK OK: I WON a round — VICTORY card (SOP_Tester8, headshot) then normal podium with me #1, "#1 of 12, survived 2:23" · frames/s02-victory-card-v333.jpg, frames/s02-victory-podium-me-1st.jpg · normal rounds keep the podium on v333
- s02 · clip 2:56, 11:15 and 02:38Z (3 of 5 rounds) · NEW v333 DRAW screen shows "DRAW! / NO VICTORY / EVERYONE WENT OUT TOGETHER" · frames/s02-0256-DRAW-everyone-out-together.jpg, frames/s01..., frames/s02-DRAW-screen-v333-everyone-out.jpg · screen itself CORRECT: the server sent "Draw / No Winner" (0 alive). One frame before, 6 (clip 2:52) / 8 (clip 11:14) fighters were alive at ~73-74% water and the kill feed shows them ALL "drowned!" in the same second · frames/s02-0252-six-alive-73pct-before-massdrown.jpg, frames/s02-1115-DRAW-after-8-drowned.jpg · UNSURE (gameplay, locked RoundSystem/WaterDeath): mass-drown of every survivor at once ends many rounds with nobody winning; v332 rounds in s01 instead ended as "too many survivors" draws. Not a v333 UI bug. Worth asking Nguyen if the flood at the end is meant to kill everyone at once.
- s02 · whole session · Backpack-full toast 12x in 13.8 min, every 20-30 s while the bag stays full (clip 1:41, 2:11, 2:51 / 4:17, 4:47 / 7:24, 7:45, 8:04, 8:26 / 12:48, 13:08, 13:38) · same toast as frames/s01-bagfull-toast-6items.jpg · REAL-ish UX (by design rate-limited to 15 s, but repeats all round long while full: ~4 per round). Suggest: once per round, or only when the player actually walks over an item.
- s02 · 02:25Z · light-blue/cyan pillar top is the same colour as the water; from above my fighter looked like it stood ON the water · frames/s02-lightblue-pillar-vs-water.jpg · maybe-intended (pillar palette), readability only
- s02 · note: lobby buttons don't take clicks while the Roblox chat window is open (known harness issue, chat window eats clicks) — not a game bug.

## s03 (v333; joined 02:40Z)
- s03 · 02:42Z · CHECK OK (grips in the real app): Sword by the hilt, Shield on the forearm, Fireball in the palm, Longbow in the LEFT hand at the middle, Hookshot + Spring Glove by the pistol grip, Gust Fan by the handle · frames/s03-grips-sword-shield-fireball-longbow.jpg
- s03 · clip 2:53-2:56 (+ 02:46Z, 02:49Z — 3 of 3 flood rounds) · ROOT CAUSE of the "EVERYONE WENT OUT TOGETHER" rounds: at ~74% the rising water reaches the pillar tops (my fighter knee-deep at "7 ALIVE · 74%"), then all 6-8 left drown in the same server tick (RoundSystem drownCheck kills everyone whose root is below the surface+1) → 0 alive → server "Draw / No Winner" · frames/s03-0253-water-at-pillar-tops-74pct.jpg, frames/s03-0256-DRAW-killfeed-over-drawbox.jpg · UNSURE/design (locked RoundSystem): pillars all top out under the max water (195), so a round that reaches the flood can never have a survivor or the 30 s "too many survivors" draw; it always ends with nobody winning. Ask Nguyen if intended. Not a UI bug — v333's screen is right.
- s03 · clip 2:56 · Kill feed (right column, 8 lines) draws ON TOP of the right side of the DRAW box; the ROUND STARTING card overlaps the "DRAW!" pill; the People list overlaps the ROUND STARTING card · frames/s03-0256-DRAW-killfeed-over-drawbox.jpg · REAL (cosmetic). Matters more in a draw WITH survivors: the right-hand survivor cards would sit under the kill feed. Fix idea: hide/fade the kill feed while the DRAW screen or podium is up (client only).
- s03 · clip 2:55 · I drowned (water over the pillar top) but the death popup + kill feed say "KNOCKED OFF BY Emaangguel_t" (he froze me ~20 s earlier) · frames/s03-0255-drowned-but-popup-says-knocked-off-by.jpg · maybe-intended (last-hit credit window, KnockTag); the same burst credits 6 of 8 flood deaths as knock-offs, which reads oddly when the water killed everyone.
- s03 · whole session · Backpack-full toast 7x in 13.8 min at clip 1:51, 2:13, 2:33, 2:52, 12:48, 13:08, 13:48 · same pattern as s02 (every 20-30 s while full)
- s03 · UI (view only, nothing bought): Battle Pass, Blessings, Shop (scrolled) open and close fine · frames/s03-ui-battlepass.jpg, s03-ui-blessings.jpg, s03-ui-shop-top.jpg, s03-ui-shop-scrolled.jpg · no bug seen; BP reward track slides under the FREE/PREMIUM labels on the left (scroll track, likely intended)
- s03 · different avatar per round (sumo/tank, black bun, orange hair) = the equipped blessing/kit morph (Blessings shows "Tank" equipped) · NOT A BUG

## s04 (v333; joined 02:56Z after one start-up retry; clip trimmed to start at the join)
- s04 · 3 of 4 rounds again end "EVERYONE WENT OUT TOGETHER" (flood at ~74% drowns all survivors at once); the 4th was won by a bot who outlived me (1 alive at 74%) · frames/s04-DRAW-chat-and-killfeed-overlap.jpg · same UNSURE/design item as s03
- s04 · DRAW screen: Roblox chat window (bottom-left, expanded) covers the lower-left of the DRAW box; kill feed covers its right edge; my in-world "YOU" tag draws over the DRAW pill · frames/s04-DRAW-chat-and-killfeed-overlap.jpg, frames/s04-DRAW-closes-settings-YOU-tag-over-box.jpg · REAL cosmetic (chat = Roblox core UI, player can hide it; kill feed + YOU tag are the game's)
- s04 · a round result closes the open Settings panel (DRAW screen pops over it) · frames/s04-DRAW-closes-settings-YOU-tag-over-box.jpg · maybe-intended
- s04 · lobby after the round: a Freeze Ray tile "x3" and the Q ability button sit at the bottom-right while no hotbar is shown · frames/s04-DRAW-closes-settings-YOU-tag-over-box.jpg · UNSURE (could be the kit ability button by design; check next session)
- s04 · UI (view only): Roll panel (pity counters, Roll! not pressed), Settings: Sound / Graphics / Controls tabs all open fine · frames/s04-ui-roll.jpg, s04-ui-settings-sound.jpg, s04-ui-settings-graphics.jpg, s04-ui-settings-controls.jpg · no bug
- s04 · CHECK OK: Sword by the hilt from behind (frames/s04-sword-hilt-from-behind.jpg); Bubble Wand used (x3 -> x2); Gust Fan charge meter shows (56%)
- s04 · Backpack-full toast 5x (clip times before trim: 2:38, 2:58, 3:18, 7:54, 8:13)

## s05 (v333; joined 03:11Z)
- s05 · UI (view only, nothing bought, no invites sent): Items (opens "Potions!" panel), Daily Rewards (calendar icon) — claimed the free Day 1 reward: Cash 350 -> 600, "Next in 20:46" (resets at 00:00 UTC), Index/stats (book icon), Free Rolls (face+ icon), Spectate (1/9 -> next 2/8 works; shows the fighter, not empty ocean) · frames/s05-ui-items.jpg, s05-ui-top-calendar.jpg, s05-ui-daily-after-claim.jpg, s05-ui-top-book.jpg, s05-ui-top-faceplus.jpg, s05-spectate.jpg, s05-spectate-next.jpg · all work, no bug
- s05 · Index stats: Wins 1, Losses 116, Rounds 118 (1+116 = 117) · frames/s05-ui-top-book.jpg · UNSURE: off by one — probably a draw/no-winner round counts as a round but not a loss (or the current round). Minor.
- s05 · "Items" lobby button opens a panel titled "Potions!" · frames/s05-ui-items.jpg · maybe-intended naming
- s05 · 03:16Z · best single frame of the DRAW overlaps: kill feed over the DRAW box's right side, ROUND STARTING card on top of the DRAW pill, People list over ROUND STARTING, Spectate button peeking under the box · frames/s05-DRAW-best-overlap-killfeed-roundstarting-people.jpg · REAL cosmetic (same as s03/s04)
- s05 · 03:22Z · bot VICTORY card while I spectate: confetti draws over the winner's name text · frames/s05-roundend-while-spectating.jpg · cosmetic, maybe-intended
- s05 · spectate: a bot (2/8) holds the Slam Hammer by the shaft — grips right on bots too · frames/s05-spectate-next.jpg
- s05 · Backpack-full toast 9x
- s05 · rounds: draws again at the flood; 1 bot win (I_SOCOOL_GINHTY)

## s06 (v333; stay-on-pillar mode: no walking, only jumps/items; joined 03:29Z after 3 failed start-ups on the first launch — box/Sober, not game)
- s06 · all 4 rounds ended "EVERYONE WENT OUT TOGETHER": even standing still on a pillar to the end, I drowned with everyone at the flood (~74%) · frames/s06-roundend-033454.jpg · confirms the s03 design question: nobody can survive the flood, so a round that reaches it never has a winner
- s06 · harness note (not game): a click on the Roblox "Ready to playtest?" popup hit "Learn more", which opened a desktop "Open With…" dialog over the left of the screen for ~7 min of the clip (from ~5:40). Fixed the click spot for later sessions.

## s07 (v334 LIVE 03:43:44Z — fresh server joined 03:48Z; KANGAROO session)
- s07 · Kangaroo equipped in Blessings (frames/s07-blessings-before-equip.jpg); rounds as Kangaroo at clip ~2:55, ~6:00, ~8:45: idle, walk, sprint (Shift) fwd/back, jumps + landings, Super Jump (Q) x3 — jumps high, lands back on the pillar, 10 s cooldown · frames/s07-v334-kangaroo-idle-superjump-walk-sprint-jump.jpg, frames/s07-v334-kangaroo-superjump-x2-cooldown.jpg · works
- s07 · ~6:00 · FIRST Super Jump of the session: a stray default "Label" text appears just left of the Q ability button (not on jumps 2 and 3, which show the "10" countdown) · frames/s07-v334-stray-Label-text-at-Q-button.jpg, frames/s07-v334-kangaroo-superjump-start-full.jpg · REAL (small): likely KitAbilityUI cdText (TextLabel with no initial Text = "Label") shown before the first RenderStepped sets it, or an AbilityFeel punch effect on first use. Fix = give cdText Text = "" at creation.
- s07 · clip ~8:25 / ~11:12 · v334 DRAW screen: kill feed hidden, no YOU tag over it, box sits below the ROUND STARTING card · frames/s07-v334-DRAW-no-killfeed-no-YOU-tag.jpg · overlap fix CONFIRMED in the real client (People list still overlaps ROUND STARTING on the right — that list is open by the player)
- s07 · bot win (YIGLE308, "LAST PILLAR STANDING") card fine · frames/s07-v334-bot-victory-card.jpg
- s07 · got pulled off my pillar by another fighter's Hookshot within seconds of the first Kangaroo round (gameplay, fine)
- s07 · Backpack-full toast 0x
- s07 · harness: Sober died at start-up twice before joining (3 on s06) — box, not game

## s08 (v334; joined 04:04Z; driver-only session)
- s08 · 5 of 5 rounds ended "EVERYONE WENT OUT TOGETHER" (flood) — v334 DRAW screen clean every time (no kill feed, no YOU tag) · overnight/s08-v334-real-client.mp4 · same design item
- s08 · Backpack-full toast 2x

## s09 (v334; joined 04:19Z; driver-only, Kangaroo kit)
- s09 · clip ~2:47 · I WON a round as the Kangaroo: VICTORY card + podium with me #1 ("#1 of 12, survived 2:23", Wins 2) · frames/s09-v334-VICTORY-me-as-kangaroo.jpg, frames/s09-v334-podium-me-1st-roundstarting-overlaps-YOU-tag.jpg · works
- s09 · clip ~2:55 · on the normal PODIUM (not the draw screen) the ROUND STARTING card still sits on top of the #1 pedestal's head/name: my "YOU" tag is cut off behind it · frames/s09-v334-podium-me-1st-roundstarting-overlaps-YOU-tag.jpg · REAL cosmetic (v334 fixed this for the DRAW screen only)
- s09 · other 3 rounds: everyone-drowns flood draws; 1 bot podium
- s09 · Backpack-full toast 6x

## s10 (v335 server, joined ~04:35Z; driver-only; previous playtester ended mid-session, recording salvaged whole, 13.8 min)
- s10 · overnight/s10-v335-real-client.mp4 + contact sheet · driver-only play

## s11 (v335; joined ~04:59Z; Kangaroo, manual Super Jumps then driver)
- 05:02Z s11 · v335 CHECK 1: Super Jump landing ring/dust now lies ON THE GROUND at the Kangaroo's feet (was at chest height in v334) · kangaroo-v334/v335-check-landing-ring-on-ground.jpg · FIX CONFIRMED in the real client
- 05:02Z s11 · v335 CHECK 2: first Super Jump that fired this client session, ability button at 6 fps through the press: icon -> "10" countdown, NO stray "Label" text · kangaroo-v334/v335-check-no-Label-text-first-superjump.jpg · FIX CONFIRMED
- 05:04Z s11 · round ended at 73% water "EVERYONE WENT OUT TOGETHER" again (7 alive at 73%) · same known design item
- s11 · Roblox's own People list (top right) overlaps the ROUND STARTING card when open · Roblox core UI, player can close it · not a game bug

## s12 (v335; joined ~05:15Z; driver-only, Kangaroo kit, with one manual Spectate)
- s12 · overnight/s12-v335-real-client.mp4 · bot VICTORY card ("LAST PILLAR STANDING") at clip ~2:45 fine; I was knocked off / drowned in most rounds; Spectate clicked at ~05:20 exactly as the round ended -> DRAW card, no problem
- s12 · rounds again ended in the ~63-73% flood draw · known design item
- s12 · Backpack-full toast ~1x

## s13 (joined ~05:27Z, right at the v336 publish, so the version is unclear; stopped after ~4 min to rejoin a fresh v336 server)
- s13 · overnight/s13-v335or336-real-client-partial.mp4 · short, driver-only

## s14 (v336, fresh join 05:36Z; Kangaroo; normal play; stopped at 05:42Z so the Seraph test grant could be made with the alt offline)
- 05:38Z s14 · Blessings panel: alt owns Found 4/17 (Kangaroo, Tank, Swimmer, Phantom). SERAPH LOCKED ("Roll to find!", Celestial), so the Seraph session was blocked. Finisher 1e71bc9b is making a test-only grant · frames: s14 clip ~1:15 · not a game bug, it's a test-account limit
- s14 · round ended in the flood draw again (EVERYONE WENT OUT TOGETHER) at clip ~5:15 · known design item
- s14 · Sober died at start-up 3x on the first launch attempt (run_sober gave up) and once on the second · box/harness, not the game

## s15 + s16 (v336, SERAPH equipped after the test grant; 05:45–06:13Z) -> files/game/playtest/seraph-v336/
- 05:49Z s15 · Seraph look in the real app: wings on her back, gold halo floating above the head, braided gold hair, white/gold armor dress. No T-pose, no floating or misplaced parts, no gaps seen, front/back/side · seraph-v336/z01-front-closeup.jpg, z06-back-wings-halo-closeup.jpg, z10-side-closeup-halo-wings-item.jpg · LOOKS RIGHT
- s15/s16 · idle (sway, halo bob), item held while idle/walking (sword, fire feather), jumps in place, fall when walking off the pillar · z04, z08 · works
- 06:05Z s16 · Q flight: take-off with light rays + wing spread, hover with wing strokes, fly forward, Space climbs, Q again ends it and she drops and lands on the pillar · z09, z11, z12, z15, z16 · works
- 06:06Z s16 · v336 PODIUM FIX CONFIRMED: I won as Seraph; the VICTORY podium shows #1 (WINNER ribbon, avatar, YOU tag) fully BELOW the ROUND STARTING card · seraph-v336/z13-v336-VICTORY-podium-me-1st-not-covered.jpg, z14-v336-VICTORY-card-as-seraph.jpg · FIXED
- 06:06Z s16 · DESIGN QUESTION (balance): Seraph can fly high above the flood and just wait. I won that round because everyone else drowned at ~73%. The bar above the hotbar stayed at 100% the whole flight, so I saw no time limit. Next round I hovered LOW and the water reached me, so I drowned · z14 · maybe intended (rarest blessing); for Nguyen to decide
- 05:49Z s15 · maybe-cosmetic: at the CLOSEST camera zoom, the first take-off wing spread puts the camera inside the wings for ~0.4 s (screen nearly black, halo visible at the top). At normal zoom it didn't happen · seraph-v336/z03-glide-start-close-zoom-dark-screen.jpg · MAYBE (camera ignores her own wings; minor)
- s16 · flying into the sky boundary shows a wall of red "no entry" signs · overnight/s16 clip · likely intended boundary visual
- s15 · the Blessings card calls her ability "Glide 15s", but in play Q is full flight (take-off/hover/fly/land) · Blessings panel at s15 clip ~2:10 · maybe a text mismatch; check the ability name
- s15/s16 · camera clips into her head when walking backwards at the closest zoom · z07 · Roblox camera, not a game bug
- s15 · Seraph is fast and spawn pillars are small: one second of walking takes her off the edge. That's gameplay, but it makes walk/sprint hard to film

## s17 (v336, continued the s16 Sober without a rejoin; driver-only as Seraph, 06:15–06:27Z) -> overnight/s17-v336-seraph-real-client.mp4

## s18 (06:29Z rejoin, landed on the OLD v336 server I had just left, so no Phantom avatar; not a bug) -> overnight/s18-v337-phantom-nomorph-real-client.mp4
- s18 · Phantom equipped but my default look all round. Cause: rejoined ~1 min after leaving, so Roblox put me back in the same still-running v336 server. Re-joined at 06:35Z and v337 Phantom was on · phantom-v337/p01-old-v336-server-*.jpg · NOT A BUG (harness lesson: wait for the old server to close before rejoining after a publish)

## s19 (v337, fresh server 06:35Z; PHANTOM) -> files/game/playtest/phantom-v337/
- 06:36Z s19 · Phantom look in the real app: navy hood up, pale face, swirl tunic, bracers with icy chains, armored boots, long torn cloak with glowing icy hem. Hair stays in the hood; no slabs, floating parts or T-pose at rest · phantom-v337/p03-back-hood-cloak-icy-hem.jpg, p04-side-cloak-bracer-chains.jpg, p05-front-face-hood-tunic.jpg · LOOKS RIGHT
- s19 · idle from behind 16 s (subtle sway, a look-around turn), holding items (ice staff, fan), walk/sprint taps (cloak trails), fall (cloak billows), jumps · phantom-v337 highlights · works
- 06:37Z s19 · Phase (Q) x3: she vanishes (~2-3 s), comes back with a grey fade-in, a quick curl, then the cloak unfurls · p07-phase-3-back-curl-unfurl.jpg · works
- 06:37Z s19 · MAYBE (cosmetic): from the FRONT, the reappear holds both arms straight out sideways for ~0.7 s, which reads like a T-pose before she settles. From behind it reads as a cloak unfurl and looks fine · phantom-v337/p06-phase-reappear-arms-straight-out-10fps.jpg · maybe soften the arms-out key
- s19 · while phased a thin vertical line stays where she stands (pink/white) · p07 frames 2-6 · probably my own local pillar marker (fine if other players can't see it; if they can, it gives her away)
- s19 · Blessings card: Phantom's "Phase" shows the same small wings/halo icon as Seraph's ability · phantom-v337/p00-blessings-phantom-card-ability-icon.jpg · maybe (icon reuse)
- s19 · knocked off twice by other fighters; one self-sprint into the water credited as 'knocked off by moming128' (known KnockTag window behaviour)
- (late add, s15) Seraph v336 · REAL: flat white/light-grey rectangular slabs stick out at BOTH shoulders (front close-up) and a flat white sheet shows at her lower back below the wings · seraph-v336/z01-front-closeup.jpg, z06-back-wings-halo-closeup.jpg · REAL. I missed it in my first pass and the root caught it; a v338 fix is being made by 2429b525

## 1eed96e8 (07:02Z–) 
- s21 07:07Z (rec 2:30/2:50, v337) · 'Backpack full! (6 items)' toast repeats in the kill feed EVERY 20 s while the bag is full (seen 2:30, 2:50; not 2:40). Code agrees: RoundSystem gives an item every 10 s (ITEM_INTERVAL=10) and ItemCap.toast is gated 15 s (TOAST_GAP), so every 2nd tick toasts for the whole round. Note the cap is 6 items, not 8 · frames/s21-v337-backpack-full-toast-every-20s.jpg · MAYBE-INTENDED (reminder) but noisy: suggest toast once per fill, or only on a real pickup attempt; the hotbar already shows BAG FULL
- s21 · test-rig note, not a game bug: after the driver's right-drag camera swings, Roblox (Sober) keeps its cursor locked at screen centre, so no UI click lands (Blessings, People X) until relaunch; keys still work. New driver sess_nocam.sh rotates the camera with arrow keys instead
- s23/s24 07:35–07:46Z (v338, Seraph) · v338 shoulder/lower-back seam fix CONFIRMED in the real app: no white shoulder slabs (front idle close-up), no white sheet at the lower back (back idle, walking, flight) · seraph-v338/seraph-v338-before-after-real-client.jpg, v338-check-01..08 · FIXED
- s24 · (not a bug) green flame-like puff on the character's torso for ~0.3 s at 'NEXT ITEM 0s' = the item-give VFX; on Seraph it shows between the wings and reads like a green patch in a still frame · seraph-v338/v338-check-07b-item-pickup-vfx-sequence-10fps.jpg · intended
- s24 · Seraph won again by flying above the flood (VICTORY, Wins 4) · known design question
- s22 · Tank keeps the player's own avatar in rounds (no morph), like Phantom did before v337 · observation (intended unless Tank gets a morph later)
- s22 · Blessings: Tank's 'Ground Pound' card shows the same wings/halo ability icon as Seraph and Phantom (Kangaroo's 'Super Jump' card has its own kangaroo icon, so Tank + Phantom just reuse Seraph's) · MAYBE (icon reuse)
- s22 07:24Z · the driver's random in-game click opened Roblox's own avatar-inspect panel on another player (item list + a 'Buy items' button). Closed with its back arrow, nothing bought. Driver now skips clicks + presses Esc when a dark panel covers the centre · test-rig note
- s25 07:58Z (rec 6:46–7:04, v338, Swimmer) · Swimmer 'survives 5 s in water' WORKS: walked off into the water at ~6:52, swam underwater ~6 s (swim pose, speed boost), then drowned + ELIMINATED at ~7:03 (kill feed 'SOP_Tester8 drowned') · frames/s25-v338-swimmer-5s-water-survival-1fps.jpg · OK (a blue breath bar above the hotbar drains while under water)
- s28 08:38–08:49Z (v339, NEW Swimmer) · look right in the real app front + back (rash guard, bun, goggles, clean face, no shoulder slabs); walk/sprint fine; dive + swim poses play · swimmer-v339/v339-01, -02, swimmer-v339-real-client-highlights.mp4 · OK
- s28 · MAYBE (v339): in SHALLOW water (standing on a submerged pillar top) the Swimmer toggles between an upright stand and a dive about once a second, each time with a big white splash burst · swimmer-v339/v339-03-water-entry-shallow-3fps-sheet.jpg (s28 rec ~7:58-8:10) · likely the Animate water test flipping; looks jittery
- s28 · DESIGN: Swimmer WON a round by outlasting the everyone-drowns flood (5 s water survival) · s28 rec ~5:40 · like Seraph's flight, a blessing decides the flood draw
- s28 · test-rig note: with the mouse parked at the top-right corner (1110,130) the game stopped taking keys (W/S/1/space) until one click in the 3D view (640,250); after that keys worked again

- 09:55Z v340 (b5e56787): Swimmer shallow-water stand<->dive flip + repeated splash (v339) — FIXED in real client: water shoes->waist over ~8 s on a submerging pillar, she stays upright, no flip/splash (swimmer-v340/v340-04-*.jpg, v340-05). Deep water: single entry splash then tread/crawl (v340-01). Not a bug now.
- 09:55Z maybe (b5e56787): clicking in the game view with an item in hand fires the item — twice a stray click used my Launch Pad and threw me into the water (s31 0:10, s32 lobby->round). Normal Roblox tool behaviour, noting only.
- 09:55Z maybe (b5e56787): 'Backpack full! (6 items)' toast while the hotbar shows 7 filled slots (s30 ~09:19Z, frames/s30-v340-backpack-full-6-items-toast-with-7-slots.jpg); earlier toasts said 8 items. Count may exclude a stacked/held item - check the number the toast uses.
- 09:59Z correction (b5e56787): the '(6 items)' toast with 7 slots is RIGHT - cap is 6 items + the Sword (builder note in REQUEST-backpack.txt). Not a bug.
- 10:10Z v341 (b5e56787): Backpack-full toast repeating every 20 s — FIXED in real client: one toast per fill, none for 60 s and 95 s of full bag in two rounds (backpack-v341/v341-01..06).
