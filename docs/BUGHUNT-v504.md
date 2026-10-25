# BUGHUNT v504 → tested on v507 (Oct 25 2026, task 5539cc0d, real client, alt SOP_Tester8 11820914401)

## Probe (Part 1): NOT DONE — blocked
- I claimed the job at 17:24:55Z. By then v505 (17:21:11Z) and v506 (17:22:16Z, probe removed) were already live, and I had never joined a v504 server.
- At 17:26Z the public server list for the place was empty, so no v504 or v505 server was running.
- v507 (md5 7766d45f436adaaa8b0851e9fcb7cf0b, 17:27:51Z) = v506 + the RollView shadow-label fix (setPair writes OddsPct/OddsRowPct and their "...Drop" copies). It has no probe.
- Both of my sessions booted v507. F9 at join showed 0 errors and 0 warnings, and no [probe] lines.
- No probe lines were captured. Running it now needs Genii to republish the probe (it can be gated to userId 11820914401).

## Sessions
- S1 sw507a: 17:29:47Z, 12 min, fresh server.
- S2 sw507b: 17:44:57Z, 12 min, fresh server. This was the leave + rejoin.
- Version on both servers: v507. The universe stayed PRIVATE. Nothing was published or changed.

## Clips (video only, labelled)
- A = phantom_phasewalk_v507_send.mp4 (https://gofile.io/d/8MFuHWOo)
- B = phantom_boo_and_roundreset_v507_send.mp4 (https://gofile.io/d/fmIhvdIs)
- C = blessings_count_and_roll_odds_v507_send.mp4 (https://gofile.io/d/7xOG7RKN)
- Stills: v507_blessings_found_17of19.jpg, v507_roll_odds.jpg, v507_after_rejoin_cash7200_rolls3.jpg

## 1. Phantom Phase Walk cancel cases: PASS (except round end: not reproduced)
- **Die mid-walk: PASS** (A 0–24 s). I reset 1.5 s into the phase.
  - No BOO and no leftover ring or cloud.
  - The next round, the button was ready right away (no stale countdown) and Q worked.
- **Normal walk: PASS** (A 24–52 s).
  - The BOO ring shows for about 0.5 s and is gone 1 s later.
  - The countdown read 12 right after the 4 s phase, then ticked down to 0, so 16 s in total. The button matched the real cooldown.
- **Early BOO: PASS** (B 0–13 s, A 52–70 s).
  - A second Q at 1.0 s and at 2.0 s gave the BOO, with 15 / 14 s left (16 s in total).
  - One press at 1.0 s in S1 didn't BOO. I was near the gap edge then, and the code only allows an early BOO with ground under you, so this is by design.
- **Over the sea: works, one cosmetic note** (B 13–32 s).
  - The phase ran its full extra time (about 6.5 s).
  - Phantom hung against the side of the taller purple pillar for 2–3 s, then got pulled onto the top and BOO'd. The bot lia_verblox was knocked into the air.
  - The countdown read 9 afterwards, which matches.
  - Minor look issue: he hangs at the wall instead of floating up it (the climb-up only works up to 26 studs).
- **Morph / blessing change mid-walk: not testable by a player.** The Blessings panel only opens in the lobby or while spectating, not while you're alive in a round. The code handles it anyway (stop "morph").
- **Round end mid-walk: not reproduced.**
  - I pressed Q every ~17 s through the end of two rounds. Both times I drowned about 1 s before the round ended.
  - Code read: a round end calls stop("round"), which removes everything with no BOO, then clears the server cooldown.
  - The client is still sent the seconds that were left, so the button counts them down in the lobby. Intermission is longer than 16 s, so no desync can show up next round. Harmless.

## 2. Dying during round reset + leave/rejoin: PASS
- Before (S1): Cash 7,200, Rolls 3, Found 17/19, Phantom equipped.
- After leaving and joining S2: the same 7,200 / 3 / Phantom (still: v507_after_rejoin_cash7200_rolls3.jpg).
- I drowned about 1 s before a round ended (B 32–50 s). The lobby after still showed 7,200 / 3.
- Nothing was duplicated and nothing was lost. Round items are cleared, as designed.
- Note (not a bug): 0 coins for surviving 2 min. Coins come only from a win (+100) or a KO.

## 3. Blessing counter: shows **Found 17/19**
- Clip C 0–17 s; still v507_blessings_found_17of19.jpg.
- The 2 extra entries are both CELESTIAL, both show locked in the panel, and both are counted in the total:
  - "Genii Test" (catalog text: "no kit logic behind it yet")
  - "Group Chat Genii"
- So nobody can reach 19/19 until those 2 test cards can be owned. **Design call for Nguyen / Genii:** remove them or leave them out of the total.

## 4. Two-player cases: not testable solo (code read only)
- What I could test:
  - Bots knock each other (it shows in the kill feed).
  - I can hit bots: my BOO lifted lia_verblox (B ~20 s). He landed, so no KO credit was captured.
- Not testable solo:
  - Blocked hits giving kill credit.
  - Yawn (Sloth) or Belly Flop (Tank) going through shields.
  - These need a shielded target plus a Sloth or Tank attacker on cue. Bots don't use those blessings on demand, and aiming items at bots with the driver was unreliable.
- Code read (v507):
  - Sloth Yawn (KitAbilityHandler slothYawn, about lines 260–266) skips shielded targets when the wave starts and again when it arrives, before it tags a knock.
  - Belly Flop (flopImpact, about line 576) only hits unshielded targets.
  - Item pushes (ItemHandler push) stop on a Shield block before tagging.
  - So by code: no pass-through and no credit for blocked hits.
  - Pointer for Genii: ItemHandler has about 17 knock-tag calls with no shield check inside the same function (for example lines 677, 954, 3617, 6285, 8132, 13194). The ones I followed are checked by their callers. I did not audit the rest.

## 5. Roll odds (v507, steer): PASS for the no-luck state
- Clip C 17–27 s; still v507_roll_odds.jpg.
- Chips read: Common 60%, Rare 24%, Epic 12%, Legendary 3%, Mythic 0.9%, Celestial 0.1%.
- The digits are clean, with no ghost or old number behind them.
- I did NOT test a luck change: the alt has no potions, /givepotion is owner-only, and I bought nothing.
- I did not open the odds popup.

## Bugs found
- No new bugs.
- Design call: the 17/19 counter includes 2 Genii test cards.
- Cosmetic: Phantom hangs against a tall pillar wall during an over-sea phase.
