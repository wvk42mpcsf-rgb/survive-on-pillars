# SOP bug sweep #2, Oct 23 2026 (report only: nothing changed, nothing published)

Checked: live **v426, PRIVATE** (Open Cloud at 12:25Z: md5 eec9a774, byte-identical to the local copy; v427 doesn't exist, so nobody else had published). NEWSOP untouched. No player data written.
How: (1) diffed every script in v426 against v415 (pre-v416); only Chronos/Hot Potato/Berserker files changed. (2) Read the 3 new blessing scripts against Chronos, collapse, water and the ability UI. (3) Cloud runs on v426 that load the real HotPotatoServer/BerserkerRageServer code and test the logic. Physics doesn't run in those cloud runs, so they prove logic only. (4) Real client: alt SOP_Tester8 as Berserker for 13 min (12:36–12:49Z), 4 rounds, 34 Q presses, about 4 real leaps.

## Bugs, worst first

### 1. Berserker's leap can drop him down the side of the target's pillar, and he drowns. BAD (seen in the real client)
- What happens: he roars and leaps at a bot on the next pillar. The slam knocks the bot off ("YOU KNOCKED GALAXYUNDI OFF!"), but Berserker ends up beside the pillar instead of on top of it. He slides down its side into the sea and drowns about 3 s after pressing Q. That was 1 of about 4 leaps this session. The other leaps landed cleanly and knocked bots off.
- This is the known "edge-of-pillar landing is tight" flaw, but now it's confirmed to KILL the Berserker, not just look tight.
- Repro: v426, play Berserker in a normal round, Q with a bot standing near the edge of a pillar 60–90 studs away. Round 3 at about 0:52 on the round clock, 12 alive.
- Evidence: evidence/A-berserker-leap-slides-off-pillar-drowns.mp4 (8 s clip), evidence/A-berserker-leap-slides-off-pillar-drowns_strip.jpg (9 frames, 0.4 s apart). The driver's W tap came 1.5 s after he was already falling, so the tap didn't cause it.
- Likely cause (code read, not proven): `landingFor` takes the first ground the downward ray hits at the stop point 2 studs short of the target. It never checks that this ground is the target's own pillar top. And the landing snap only fires when he's more than 1 stud off.
- Proposed fix: only accept a landing point whose ground is within ~2 studs of the target's own ground height, else land 2–3 studs INWARD from the target (toward the pillar centre), not short of them.

### 2. Hot Potato can't throw back a bomb that comes back to him (Q/BLESSING does nothing). BAD (code read, high confidence)
- What happens: he throws his bomb, and his 16 s cooldown starts on the button. Someone runs the bomb back into him, which can happen after 1.5 s. The banner says "YOU HAVE THE BOMB! Press Q to throw it!", but Q, the controller button and the phone BLESSING button all do nothing until his own cooldown ends. The fuse is only 8 s, so in practice the "Hot Potato can throw it again" feature almost never works for him. He has to run into someone instead.
- Why: KitAbilityUI.tryUse and SOPActionHUD both refuse to send the press while the client cooldown runs (`if os.clock() < cooldownUntil then return end`). So HotPotatoServer's "holding a bomb: throw it" branch is never reached.
- Repro: needs a 2nd player or a bot to pass the bomb back. Not run in the client: the alt isn't Hot Potato, and this sweep doesn't write player data.
- Evidence: KitAbilityUI line ~377, SOPActionHUD line 642, HotPotatoServer press() "mine" branch, and HotPotatoClient hintText.
- Fix without touching the locked UI scripts: when a bomb lands on a Hot Potato player, the server sends `sendCooldown(player, 0.05, true)` so his button is live. After he throws it, it sends his real remaining cooldown back.

### 3. Berserker leaps at people standing on a pillar that's already collapsing. BAD (logic confirmed in cloud; physics not run)
- What happens: the orange flash warning lasts 1.0 s (Pacing.WARN_TIME) and a leap takes about 1 s. Berserker's target picker never checks `SOPCollapsing`. So he can leap onto a flashing pillar right as its collision turns off, and fall with it, plus he loses his leap. Late rounds, when collapses are frequent, are exactly when he'd use it.
- Evidence: cloud run on v426 (w/cloud2.out, test T4): a target on a pillar marked SOPCollapsing is still chosen (`leapTarget ... true`). Not reproduced in the client (the rounds where the alt survived to collapse time had no leap target).
- Fix: in `leapTarget`, skip a target when the ground under them belongs to a pillar model with `SOPCollapsing` or `SOPCollapsed`. That's one line (hit.Instance:FindFirstAncestorWhichIsA("Model")).

### 4. A Chronos freeze during a Berserker leap cancels the leap. Possible stuck controls. RISK (code read only, needs 2 players)
- What the code does: the freeze anchors him mid-air. The leap loop sees "frozen" and quits: the flight mover is removed, and the rage starts anyway, so the 4 s rage and fist flames burn away while he's frozen. When time resumes he falls on his saved velocity, with no landing slam. The leap also tries to hand his body back to his client with `SetNetworkOwner(player)` while he's anchored. Roblox refuses that, and it's swallowed by a pcall. So the server may still own his character after the thaw, which would make his movement laggy or stuck until he dies. NOT verified, but it's the same pattern as the Tank's Belly Flop.
- Fix: in doLeap's frozen branch, wait until he's unfrozen, then hand ownership back (or resume the leap). Don't start the rage until then.

### 5. "YOU HAVE THE BOMB!" countdown keeps ticking during a Chronos freeze. MINOR (confirmed in cloud)
- What happens: the bomb's real fuse correctly pauses in the freeze, but the banner counts from a fixed end time. After a 7 s freeze it shows 0 (red, flashing) while the bomb still has up to 7 s left. The number on the bomb itself is right.
- Evidence: w/cloud2.out T6. After a 4 s world stop, the banner said 3.55 s left while the real fuse had 7.57 s.
- Fix: HotPotatoServer re-sets `HPBombUntil` on the holder when time resumes (or every 0.5 s while stopped).

### 6. The bomb still passes by touch during a Chronos freeze. MINOR / design call
- What happens: during the freeze only Chronos moves. If he walks up to the frozen bomb holder, the bomb jumps to him, and he can then walk it onto any frozen player. Bots and everyone else can't react.
- Evidence: w/cloud2.out T7 (`during stop, holder now C_t7`, the walker).
- Fix if unwanted: `if stopped() then return end` before the touch-pass loop. If it's a fun interaction, keep it.

### 7. Throwing someone else's bomb resets Hot Potato's button to "ready" while his cooldown is still running. MINOR (code read)
- HotPotatoServer press(): `sendCooldown(player, 0.05, true)`. The next press shows the real time left, so it only looks wrong.
- Fix: send `math.max(0.05, readyAt - now)`.

### 8. Berserker doesn't get his own cast "feel" (drum hit + camera kick). MINOR (code read)
- Every cooldown message BerserkerRageServer sends is flagged as silent (3rd arg `true`). SOPKitSoundFeel skips any flagged message, so the Berserker's tier-3 activate sound and camera kick never play for the Berserker himself. Other players get them, and he still hears the roar boom.
- Fix: send the first "RAGE" message with `nil` instead of `true`.

### 9. Berserker's leap and Hot Potato's throw both home in on an invisible (Phased) Phantom. MINOR / design call
- Bots deliberately ignore a Phased Phantom (BotAI line 414). Neither new blessing checks `Phased`, so Phantom's invisibility doesn't protect her from them. Judas has the same behaviour, so this is consistent with older kits.
- Fix: skip targets with `model:GetAttribute("Phased")`.

## Count
- Game-breaking: 0 confirmed. #4 could be if the stuck-control risk is real.
- Bad: 3 (#1 seen in the client, #2 and #3 from code + cloud logic).
- Minor: 6 (#4 as written, #5–#9).

## Still open from the last sweep (not new; those scripts didn't change)
- "DROWNED!" hidden under "ELIMINATED!" when your drowning ends the round. The Free Rolls menu is still white. "Temporal Stasi" is cut off on a phone-size screen.
- Fixed since: the Chronos mesh preload errors (fixed in v416). The 5 dead Chronos textures are gone too.

## Known / already told (not re-raised)
Hot Potato: the 15-stud range rarely fires, the bomb floats over his head with an item out, and his feet slide. Berserker: reads dark/muddy, the leap may be strong, the edge-of-pillar landing is tight (#1 shows this can kill him). Chronos: hair too bright, eye glow, emblem.

## Checked and OK
- Real client, v426, 13 min: lobby → 3-2-1 → round → winner card → podium → next round, 4 times. Q = roar ring + RAGE on the button, then the cooldown counts down (13, 10, 9 …). Q during the cooldown is ignored. Leaps landed cleanly and knocked bots off ("YOU KNOCKED RYANTAP OFF!", "…MARRA OFF!"). No target in range = roar + rage in place. Knock-off / drown feed and placements made sense.
- Client log (w/client_sw23b_bz.log): **0 game-script errors or warnings**. The only lines are this test client's own (shaders, a bot accessory's PBR texture, wrap-deformer).
- Cloud, v426: both new server scripts load clean ("Ready", 0 errors). Target dies mid-leap: he still finishes at the planned landing spot (logic). Leaping at a bomb holder: the bomb jumps to Berserker on landing and then gets passed around normally (a fun interaction, works).
- Code read, OK: Berserker cleanup on round end / morph back / respawn / leaving (fist flames, flight mover, attributes and speed mods all removed, cooldown reset at round end). Hot Potato's bomb is removed when its holder dies, leaves the round or respawns, and when its owner morphs back or the round ends. No leftover connections per cast. A bomb still flying when the round ends pops in the empty arena (harmless).
- Regressions: v416–v426 touched no other blessing or core-round script (verified by a script-by-script diff vs v415). KitAbilityHandler correctly ignores the new "rage" / "hotpotato" kinds.

## Couldn't test
- Anything needing 2 real players: Chronos freezing a real Berserker or bomb holder (#4), and Hot Potato in the client (#2). The alt is Berserker, and switching it needs a player-data write.
- Physics in cloud runs (Roblox's cloud script runner doesn't step physics, so positions there are logic only).
- Real touch controls; a round ending mid-fuse in the client; a Berserker leap during an actual collapse in the client (no leap target came up late in the rounds where the alt survived).

Files: w/STATE.md (log), w/cloud1-3.luau + .out (cloud harness; it inlines the real v426 server scripts), w/drv_sweep.py + drv_sweep.log + shots/ (client driver), w/client_sw23b_bz.log.
