# SURPRISE — KNOCK STREAKS & BOUNTIES (lane C, Oct 14 2026)
Nguyen didn't ask for this. Built as a drop-in module: night/modules/Streaks/ (INSTALL.md, tests).

## The pitch (2 lines he can read)
Knock people off back-to-back and the whole server sees it: DOUBLE KNOCK, TRIPLE KNOCK, RAMPAGE, UNSTOPPABLE.
Hit 3 in one life and you become the BOUNTY: a gold tag floats over your head, and whoever knocks YOU off steals the payout.

## Why it fits SOP
- It makes the v229 "last hitter gets the kill" change pay off: aggression is rewarded and visible, which is what Nguyen
  said he wants ("makes them more aggressive and in tune with the game").
- It's built for clips: a big slam banner on your screen at 2/3/5/7 knocks, a server-wide callout at 3+, and a
  "BOUNTY CLAIMED" moment when the hunter becomes the hunted. One clip = "I took his 200 bounty off the top pillar".
- It gives a losing player a target and a comeback: everyone knows who to go after.
- Cheap: event-driven (only runs when someone is knocked off), one BillboardGui per bounty holder, no loops, no physics.
- Untouched: knockback force, hit detection, cooldowns, kill credit, RoundSystem/WaterDeath. It only LISTENS to the
  PlayerEliminated event the game already fires (credited to the last hitter).

## Rules
- Streak = credited knock-offs in ONE life (players and bots both count as victims). Resets when you fall, respawn,
  go back to the lobby or a new round starts.
- 2 DOUBLE KNOCK! · 3 TRIPLE KNOCK! + BOUNTY · 5 RAMPAGE! · 7 UNSTOPPABLE! · 10 GODLIKE! (your screen: big slam banner;
  everyone else from 3 up: a callout "<name> is on a RAMPAGE!").
- Bounty value = 50 Cash at 3 knocks, +25 per extra knock, max 250. Shown over the holder's head (gold tag, ink outline,
  visible through walls up to 250 studs, so people hunt them).
- Knock the bounty holder off = BOUNTY CLAIMED: you get the cash (through the game's own ServerUtil:addCoins, with the
  existing Double Coins / VIP multipliers like KO coins), everyone sees "<you> claimed <them>'s 125 bounty!".
- Bounty holder falls with nobody to credit = "<name>'s bounty washed away". Bots can't hold or claim bounties (only be
  knocked) so they never farm or pay out.
- Numbers live in ReplicatedStorage.SOPStreaks.Config (one table) so Nguyen can tune or zero the cash.

## Look (GUI-SYSTEM family)
Banner: FredokaOne, white letters with a 7.5 INK text stroke + hard INK drop copy, slams in 0.86 -> 1.08 -> 1 (Back) and
leaves after 1.6 s, colour by tier (gold 2, orange 3, red 5, purple 7, teal 10). Callouts and bounty news ride an
ink-glass chip under the timer. Bounty tag: gold pill, 3 px INK stroke, "BOUNTY" + the number. No emoji, no default icons.
