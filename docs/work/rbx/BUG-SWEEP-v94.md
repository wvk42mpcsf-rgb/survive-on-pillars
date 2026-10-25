# BUG SWEEP v94 (task 6bc11f95, Oct 11 2026 ~21:27-21:50Z)
Live: v94 on SOP Test (versionNumber 94, published ~21:47Z). Rollback: republish TEST-v93backup.rbxl. Backups: TEST-pre-v94 (=v93), TEST-v94backup (md5 8ac62d2e).
Live smoke live-tests/v94_smoke.luau: all v94 + v93 marks present, 20 server modules require, Flight modules require, 0 log errors.

## 1. The 12 "Flight" compile failures = OUR CHECKER, not the game
They use Luau's `const` keyword (Roblox supports it; lune's bundled Luau is older). Proof: a live execution script with
`const probe = 41` ran fine, and all 10 Flight modules require OK on the real engine. Replacing const->local makes all 59
Flight files compile in lune. Flight is live code (Seraph's Q flight). Nothing to fix. (Tip: compile checks can do the
const->local swap before luau.compile.)

## 2. Performance / pile-ups (nothing found)
- Server per-frame loops: AirWalk + PassiveKits Heartbeat (cheap per-player checks), WaterDeath 0.1 s loop. No heavy work.
- Everything spawned has a timer or round-end cleanup: item FX, bombs, pads, Black Hole orb, centre-loot orb, skeletons, bots
  (cleared each round), dropped tools (v59 clear), ItemCap overflow drops, sounds (Debris / Ended), winner crown.
- Every per-player table is cleared on PlayerRemoving (AntiCheat, items, kits, quests, codes...).
- Soak: bugfix/harness_v94_soak.luau runs the REAL RoundSystem for 15 rounds: workspace/instance/connection counts flat, 15/15 winners.
- Caveat: Roblox's execution servers don't run physics or scripts, so no live multi-round soak with real bodies.

## 3. UI layout: not re-rendered this pass. Static check: every big panel is fit-to-screen (UIScale / DeviceLayout / PlayerCard
   own fit), HUD handled by DeviceLayout (harnesses v50-v55). Found the FloatingText overlap (fixed, below).

## 4. Kit morphs: only Kangaroo, Tank, Seraph morph. All R6, HipHeight 0, root-to-feet 3.0 = same as the standard R6 template
   (no float / sink). All meshes + textures set (Seraph wings use SurfaceAppearance). Morph replaces the whole body, so no
   avatar hats left over. Missing rig -> equip returns false, player keeps normal avatar.

## 5. Map: pillars don't overlap (12 outer at radius 170, 88 studs apart, capitals 49 wide). Arena walls 454 tall all round.
   Spawn (8x8 on the lobby platform) is clear. Water/kill = coordinate check (y < 1), so any fall ends in the water.
   LOBBY HAS NO WALLS: 120x120 platform, walk off the edge = fall into the arena water and drown (needs OK, below).

## 6. Bots: chat limited (1 line per bot per 25-60 s, max 2 per 8 s), cleared every round, never in the lobby, stuck detection present.

## 7. Sounds: 377 asset ids (scripts + instances) checked live with GetProductInfo: all exist. Only 2 dead icons in the disabled
   legacy CandyTheme (not shown). The 3 ServerStorage sounds (CountdownBeep / WaterSplash / WinnerFanfare) have NO sound id, so they
   are silent; the client already plays beep/splash/victory, so filling them would double the sound. Harmless dead objects.

## FIXED in v94 (5 scripts, harness bugfix/harness_v94.luau old 3 fail / new 0; harness_v94_client.luau old 4 fail / new 0)
1. DailyQuestManager: at the daily reset (00:00 UTC = 8 PM ET) the quests panel kept yesterday's numbers and a Claim button that
   did nothing until the next KO/roll/win. Now the server pushes fresh quests within 20 s of the reset, and re-sends on a refused claim.
2. BattlePassView: at Level 25 (last tier) the bar said "x / 3,000 XP" toward a Level 26 that doesn't exist. Now MAX!.
3. CelebrationParticles: confetti fired for YOU when anyone whose name contains yours won ("Sam_Gamer2" vs "Sam"). Exact match now.
4. DeathMarker: the red death puff could land on a LIVING player whose name is inside the eliminated one's. Exact match now.
5. FloatingText: several eliminations at once drew their labels on top of each other above your head. They stack now.

## Needs Nguyen's OK (not touched)
- Lobby has no edge walls: walking off drops you into the arena water, you drown and "X drowned!" shows in everyone's feed (even mid-round). Add invisible walls?
- Seraph can fly any time, so a lobby Seraph can fly down into a running round they're not in and bump players. Only allow flight in a round?
- FloatingText shows EVERY elimination ("Bot7 was eliminated!") above your own head, on top of the kill feed. Drop those?
- 3 different "Level" numbers: Battle Pass (capped 25), Index profile (same XP, not capped, can say 31), Player Card (playtime, 1000 XP/level). Pick one?
