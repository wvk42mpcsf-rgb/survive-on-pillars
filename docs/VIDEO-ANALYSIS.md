# VIDEO-ANALYSIS.md — the 9 videos Nguyen sent (Oct 13, 2026)

Watched in full: every word transcribed (faster-whisper, base.en) and the frames pulled into contact sheets and looked at. Transcripts and frame sheets are in files/vids/ (v1.txt … v9.txt, v*_sheet_*.jpg, NOTES.md).

## The honest headline first
None of the 9 videos is about lighting, water, sky, Atmosphere, Future lighting or colour grading, and none of them shows an Obsidian/AI-notes vault. Not one Studio setting or lighting number appears on screen. They're about **why Roblox games get players and keep them**: the algorithm's signals, the idea and core loop, the first minute, retention, UX, monetization, and (in two of them) how to use AI without getting slop.
So these videos don't change *how* we fix the pillar/water/sky look. They change *what to prioritise around it*: the click (icon/thumbnail), the first minute, and making the game easy to read. Contrast and clear readability show up again as the core rule, this time for icons.

| # | Video | Creator | Length | Type |
|---|---|---|---|---|
| 1 | The Most Valuable Roblox Algorithm Video You'll Ever Watch | rasdev (YouTube) | 12:14 | Slide deck on Roblox's discovery docs |
| 2 | Roblox Game Design Explained Like You're 5 Yrs Old | Tizzy RBLX (YouTube) | 17:30 | Whiteboard: game "building blocks" |
| 3 | My Roblox Game Makes $119,300/mo (38K CCU, here's how) | Tizzy RBLX (YouTube) | 23:03 | Whiteboard: idea, talent, UX, data |
| 4 | 10 tips for making a hit Roblox game in 60 seconds | @machv10 (TikTok) | 1:58 | Talking head |
| 5 | #1 tip for making Roblox games with AI | @dontrunsamurairoblox (TikTok) | 1:01 | Talking head |
| 6 | How to build a Roblox game from scratch (3 steps) | @dontrunsamurairoblox (TikTok) | 0:41 | Talking head |
| 7 | 5 Things You Need To Do Before You Publish | @duomillionz (TikTok) | 2:22 | Talking head + list overlays |
| 8 | Do's and don'ts of Roblox dev | @jakeinatx (TikTok) | 0:29 | Talking head |
| 9 | Things I wish I knew as a beginner in Roblox Studio pt 1 | @fishystudiosrbx (TikTok) | 0:28 | Code tip |

---

## 1. rasdev — "The Most Valuable Roblox Algorithm Video" (12:14)
**Summary.** He walks through Roblox's own published discovery and Ads Manager docs. Roblox finds a "spark" (ads, search, friends, TikTok), tests the game on a small group on the home page, and widens it to similar players only if the per-player signals are good. The whole video boils down to: **Click → Stay → Come back.** It's a plug for his site (front-page test tool, "Game Doctor").

**Techniques and claims (with timestamps):**
- 00:54 The pipeline: spark → small home-page test → expand to lookalike players.
- 01:15 What the test measures. Slide "MOST IMPORTANT": **play-through rate, first-play bounce rate, play days per user, playtime per user**. "ALSO COUNTS": days played with friends, qualified play sessions, spend days per user, Robux spent per user. All of these are **per player, not totals**, so a small game competes on equal terms.
- 01:48 Roblox now looks back **28 days (it used to be 7)**, so games that pop and die do worse. 01:59 Roblox quote: "no penalty for games that did not perform well at first."
- 02:09 Ideas: "**Copy = no push. Original = no proof.**" Steal the *reason* people play (the core loop), not the game. Examples: Doors ← Rooms, TDS ← Tower Battles/Bloons, Fisch ← Fishing Sim, Jailbreak ← Redwood Prison. Remixes: Pet Sim 2 → PSX went 123K → 1.47M; BGS → BGS Infinity went 79K → 381K CCU.
- 03:52 Two questions to answer: what's the proven reason to play (already in other games)? What's uniquely yours? If you can't answer both, change something.
- 04:18 **The click.** Play-through rate is the #1 signal, and a player judges only the icon and the name. Icon rules from his slides: "**One idea. Readable tiny. Two colors. One clash. Nothing else.**" (Rivals: red on white). "**Show the verb.**" "**A big character, close up, face filling the frame.**" "**Say it's fresh:** UPDATE tags in the title, seasonal icons."
- 05:41 Sponsored ads: "**+40% play-through when switched to wide 16:9 thumbnails** (up to)". You get 10 thumbnails per campaign.
- 06:18 **First-play bounce** is the top signal and "directly plays against you." Slide: "IF POSSIBLE: Loading. Menu. Rules. Gone." Huss Valley is "understood in one second": you join already running, get caught, become a chaser, and never sit out. The first thing a player does should be the fun thing. Teach while they play; customization can come later.
- 07:36 **Come back:** play days and playtime (he says playtime counts up to 60 min per player). Grow a Garden: crops grow while you're gone (22.3M peak). "Better with friends: intentional co-play days is its own signal." Levers: progress that saves, something growing while they're gone, daily rewards, weekly updates and events, friends inside.
- 08:42 Aside: AI users forget the most important thing, which is quality.
- 08:57 **Money:** spend days and Robux per user. "**Small, repeatable buys beat one big pass**" (boosts, spins, cosmetics). No paywalled basics or pay-to-win that gets in the way of play.
- 09:34 **Ads** don't buy ranking. They "buy the test": real players plus data. Total players can go up while home impressions go down. Roblox's numbers: 21 of 21 campaigns brought players who wouldn't have come, with +14% play sessions and +10% day-7 retention (medians). Engaging games pay less per play. A real small-dev funnel: $60 → 2M impressions → 6.6K clicks → 1,211 plays → then nothing, which means a game problem. "If players leave fast, ads pay for them to leave faster."
- 10:58 Roblox Kids & Select threshold: 500 → 250 highly engaged players.
- 11:15 Ad data takes up to 48 h; a play can still be credited 30 days later. Don't judge an update in one afternoon. Find what caused a spike and do more of it.

**Hype vs real.** Real: the signal list, the per-player framing, the 28-day window, bounce and click as the gates, and the ads-amplify-a-leaky-game logic all match how Roblox describes discovery publicly. The numbers he credits to Roblox (+40%, 21/21, +14%, +10%) are on-screen with sources, but I haven't checked them against Roblox's own pages. Treat "60-min cap" and "250 players" as his paraphrase. Hype: the site plug.

## 2. Tizzy RBLX — "Roblox Game Design Explained Like You're 5" (17:30)
**Summary.** Hit games in a niche are the same machine under the hood. He breaks each one into "building blocks" on a whiteboard grid (rows = blocks, columns = games) and shows that winners change only a few blocks, the ones that matter. Recipe: **pick a reference game and change ~20% of it** for 1–10K CCU; stack about 40% of meaningful changes for 100K.

**Building blocks (rows):** Fantasy (the primary verb) and Unique mechanic are the *foundation*. Then Core loop, RNG (where the roll happens: spawn table → roll → pre- or post-acquisition), Level design (linear vs radial/open), Tension, Progression (get faster vs get stronger), Collection.
- Ride a Pet: exploration fantasy; radial/open level design; tension = time pressure (egg cracks in X s) with no monster.
- Steal an Egg: Grow a Garden's 5-minute stock refresh moved out of a UI shop and into the world (eggs restock every 5 min); linear level design; tension = PvPvE (monster chases you, players steal) stacked with restock scarcity/FOMO.
- Escape Tsunami for Brainrots: "pressure-valve level design". Run out, duck into a safe trough when the wave comes, run again: tension and release compressed into a loop. Roll is pre-acquisition (you see what you grab).
- Kick a Lucky Block: adds a **skill check** (tap as the bar fills); progression = get stronger; strong LiveOps team.
- Dig n Clean: the cleaning mechanic carried it; little tension (nothing chases you).
- Surf and Rescue (his pick to blow up): same machine, "save animals" fantasy reaches a different (likely female) audience, adds clear PvE tension (shark, stingray chase).
- His game "Raise an Animal!" = Steal an Egg plus a raising fantasy and a feeding mechanic. It pulled in girls who'd never played Steal an Egg.
- 17:00 Not covered here but it matters: how fast a player progresses in the first 5 minutes, retention, collection fantasy, mutations.

**Hype vs real.** The block table is a genuinely useful tool. "20% = money" is overconfident, and it's about simulator/collector games, not round-based PvP. Nothing visual.

## 3. Tizzy RBLX — "My Roblox Game Makes $119,300/mo" (23:03)
**Summary.** He's a non-coding "producer" who co-owns Build a Base and Steal (peak 38K CCU, ~3.4M Robux per 72 h, top-100). After expensive flops he concludes **80% = idea + execution (talent), 20% = data optimization**, and that the most overlooked thing is **UX: simple to consume, with depth**.
- 00:13 Proof: dashboard and charts (#44 trending, #9 up-and-coming). Also Hack a Business, ~1M Robux per 72 h.
- 05:36 Flops: a reskin of Steal Cookies ("Steal the Sigma's Rizz", paid an Upwork dev $4K per the on-screen text; the audio sounded like $1K). A $600 bought template ("buying templates = cooked"). "Farmer Die": $12K, 2 hires at $1,500/mo, 3.7M visits, peak 1.8K CCU, unprofitable. **An AI-made trend game "with no polish" flopped.**
- 07:17 "The business behind the business" on Roblox is finding talent. He got talent through a personal brand.
- 09:06 Execution checklist: simplicity (how consumable it is), depth, replayability, **works on console and mobile**, mass-market appeal, demand for the fantasy.
- 11:42 **UX is what most people miss.** Copies of his game failed because the devs never played their own game (broken proximity prompts, unpolished UI). "The difference between 1K CCU and top-100 is a relentless obsession with UX." Every feature needs clear **cause and effect**: press a button and immediately see what happened. "Majority of the platform is ~9-year-olds." "Simple scales, fancy fails."
- 15:08 "**PLAY YOUR GAME ON CONSOLE AND MOBILE.**" 30% of BABS players are on console; fixing console onboarding raised D1 retention.
- 16:06 Needs: a curiosity hook plus a reason to come back tomorrow; a **social flex** element (in 9 of 10 top games); strong monetization; a strong fantasy (the sandwich world is "beautifully built": tiny character, giant kitchen, cute).
- 17:07 **"OP hack: make your game clippable."** Watch Roblox YouTubers and note which moments they react to. Steal a Brainrot: they upgraded "hit the thief" into the thief getting **flung into the void, ragdolling** (funny, free YouTuber content).
- 17:42 Loop: competitor research → idea → ship → check stats → repeat. "VOLUME VOLUME VOLUME": about 9 different tutorials shipped for BABS, daily patches (sometimes 2× a day), big weekly updates. Spin a Brainrot's dev studied top games 12 h a day.
- 18:54 Hack a Business added an **intro cutscene** (copied from top games): **bounce rate went from 22% to 15–16%**.

**Hype vs real.** Revenue and CCU are shown on his dashboard, so plausible, but unverified. There's a promo for his Discord "featured talent". Real gold: the UX obsession, testing on mobile and console, cause and effect, clippable moments, measuring bounce, shipping volume.

## 4. machv10 — "10 tips for a hit game in 60 s" (1:58)
Fantasy before features · explainable in one sentence/15 s · core loop: do → reward → stronger · MVP: release before it's finished, expand only if players like it · give players something to want immediately ("I want to be like that guy") · **progression should change everything, not just numbers** · watch new players play without helping them · no reskins (players go back to the original) · don't chase pennies · move fast. Real, generic advice.

## 5. dontrunsamurairoblox — "#1 AI tip: make it ask you questions" (1:01)
Describe the feature (his example: a /globalmessage system), then end the prompt with: "**Do you have any questions for me to implement this in an easier fashion and with little error?**" Answer, then ask again: "**What questions can you ask me to make this follow through with the prompt easier?**" Broad prompts make the AI guess ("a toddler who knows English but can't read your mind"). Real, and directly usable.

## 6. dontrunsamurairoblox — "3 steps from scratch" (0:41)
Pick a topic → pick a repetitive core loop → build a tiny version, test whether it's replayable, then build out around the loop. Real, basic.

## 7. duomillionz — "5 things before you publish" (2:22)
1) **Test the first 5 minutes**: does the player know what to do, why to keep going, and what they're working toward? 2) **Test on all platforms**: on his first game, mobile players couldn't press buttons that ran a tween/animation on press. 3) **"What you see before you play"**: icon, thumbnail, title and description must look great; get a trailer if you can. 4) Progression loop on screen: **Play → Earn → Upgrade → Unlock → Flex → Repeat**. 5) **Break your game before players do** (cash, item and fly exploits): 5–10 testers, a written report, then feed it to your AI or programmer. Real.

## 8. jakeinatx — "do's and don'ts" (0:29)
Release fast and learn from data · play your own game a ton · don't burn ad credits brute-forcing the front page · **use funnels to see exactly when players leave in their first session** · **don't one-shot your whole game with AI** · use **Roblox Events** to announce updates (boosts DAU and retention). Real.

## 9. fishystudiosrbx — "wait() vs task.wait()" (0:28)
Legacy `wait()` throttles under load and is imprecise. Use `task.wait()` (task scheduler, accurate; with no argument it resumes next frame). Real (he says a 0.3 s minimum; the legacy minimum is about 0.03 s). Worth a quick grep of SOP scripts.

---

## Synthesis: what all 9 agree on
1. **The click is the first gate.** Icon and thumbnail: one idea, two colours, one clash, show the verb, big character, readable tiny. (V1, V7)
2. **The first minute decides everything.** No menus/loading/rule walls; the first thing you do is the fun thing; teach while playing; measure where people leave (funnels, bounce). (V1, V3, V7, V8)
3. **Simple to read, with depth.** Clear cause and effect, mass-market (kids), one mechanic with lots of replay. (V3, V4, V6)
4. **Reasons to come back:** progress that saves, something to chase, daily/weekly beats, friends, a flex. (V1, V3, V4, V7)
5. **Make it clippable/social:** funny, dramatic moments YouTubers react to; play with friends. (V3, V1)
6. **Test on mobile and console, and break your own game.** (V3, V7)
7. **Ship, measure, iterate fast; one change at a time; judge with data, not one afternoon.** (V1, V3, V4, V8)
8. **AI is a tool, not the game:** don't one-shot it; give it context and make it ask questions; "crappy AI game with no polish" = flop. (V3, V5, V8; matches our v221/v222 lesson)
9. **Readability = contrast.** The icon rule ("two colours, one clash, readable tiny") is the same thing our style guide says about the round: values must separate. The videos back the contrast plan for pillars/water/sky; they don't argue for more brightness or more detail.

---

## Apply to SOP (prioritised)
Rules kept: pillars stay smooth flat colour in the Shop palette (no textures/materials); lobby untouched (see-through); no AI-generated meshes; the game stays private until Nguyen says.

What I saw in his v217 round shot: tops and sides of the pillars are almost the same brightness, so they read pastel and flat; haze washes out the far pillars; sky, water and pillars are all light cyan/pastel; players are tiny next to the pillars. BedWars: bright tops, clearly darker sides, clear air, sky/ground/objects all different values, character big in frame.

**1. Finish the round's readability fix (it fits the videos).** Kill the haze, give pillars clearly darker sides (still flat colour), and make the sky a clearly different value from the water at the horizon. Judge it in Nguyen's own in-game screenshot. New check from V1/V3: **at phone size, the player character, the items and the "NEXT ITEM" pickup must pop against pillars and water** ("readable tiny, one clash").
**2. Icon + 16:9 thumbnails before launch (the #1 signal).** One idea: a character getting knocked off a bright pillar into turquoise water ("show the verb"), two dominant colours with one clash (e.g. coral pillar against turquoise water), a big close-up character, readable at 64 px. Make 3–5 variants for the 10 ad-thumbnail slots, plus "UPDATE" in the title when we ship one. (Needs his OK on the look; he rejected generated meshes, not art.)
**3. Win the first 60 seconds.** Measure join → first round → first item → first use → first knock-off with Roblox funnel events (AnalyticsService:LogOnboardingFunnelStepEvent), so we can see where new players leave. Cut dead time for first-timers (spawn them into the action or the intermission fast, no long reading). The v224 first-item tip fits this; consider a 3–5 s intro camera sweep of the arena on first join (V3: a cutscene cut bounce from 22% to 15%), skippable.
**4. Make knock-offs clippable.** A big ragdoll fling, a huge splash, a short slow-mo or kill-cam on the final elimination, and a "#1" crown/flex moment. This is SOP's "fling the thief into the void" (V3). Pure feel and VFX; no pillar/lobby change.
**5. Test like a 9-year-old on mobile and console.** Hand it to someone who's never played and say nothing (V4/V7). Check every button with a press animation still works on touch (V7's bug), and controller navigation for the shop and USE ITEM (V3: 30% console).
**6. Come back tomorrow + friends.** SOP already has daily rewards, quests, a battle pass and invite rewards. Make "play with friends" visible (party or join-friend prompt, friend bonus), add one thing that progresses while you're away (e.g. a free roll that recharges), and announce each weekly update with a Roblox Event (V8).
**7. Monetization: small repeatable buys, never pay-to-win.** Rolls, luck boosts and cosmetics over one big pass; nothing that blocks basic play (V1). The like-for-reward exploit fix is the "break your game first" lesson (V7) and is already in v224.
**8. Ship small, measure, repeat.** One change per version with a one-click rollback (already our process). Wait 48 h before judging stats. When a version spikes, find out why and do more of it.

### What the videos change or add to SOP-ART-STYLE.md
- **Add a "Readability at phone size" rule:** characters, items and hazards must have the strongest contrast in the frame ("one clash"). Pillars and water are the stage, not the star.
- **Add an "Icon & thumbnail" section:** one idea, show the verb (knock-off into water), two colours with one clash, big close-up character, readable at 64 px, 16:9 thumbnail variants, UPDATE tag.
- **Add "Clippable moments":** splash, fling and win moments should look and sound big; that's where VFX budget goes, not into pillar detail.
- **Confirm (no change):** contrast over brightness, clear air, separated sky/water values, no textures, no AI meshes ("crappy AI game with no polish" is V3's own flop story).
- Nothing in the videos supports textured pillars, darker/realistic water, or lighting-number micro-tweaks.

---

## The SOP "vault" (AI-context workflow)
None of these 9 videos shows the Obsidian vault (that was the earlier TikTok). What they do add about AI: give it full context, make it ask you questions before it builds (V5), never one-shot the game (V8), feed it real reports and data (V1, V7), and quality comes from you (V1, V3). So the vault is worth setting up, as plain notes I keep and check before every change. Proposed folder files/game/vault/:
- **00-README.md**: what SOP is in one sentence ("survive on your pillar while the water rises; knock everyone else off"), the hard rules (flat-colour pillars, lobby untouched/see-through, no AI meshes, private until Nguyen says), and the change process (one change per version, rollback, judge in his in-game screenshot).
- **01-ART-STYLE.md**: the current SOP-ART-STYLE.md plus the additions above.
- **02-REFERENCES/**: each image beside a 2-line caption saying what to copy from it: bedwars-1.jpg ("bright tops, dark sides, clear air"), bedwars-2.png, the Shop GUI ("our gold standard: bold, saturated, strong contrast"), plus any "damn this looks good" screenshots he sends.
- **03-REJECTED.md**: every rejection with version and why (v209 desaturated, v210 neon water, v211/v212 plain/oddly bright, v217 extra brightness, v219 solid lobby, v221/v222 AI scenery, toon water, deep-blue/dark-teal water, pillar textures).
- **04-PALETTE.md**: exact RGBs (coral 242,66,60; yellow 255,190,30; mint 22,212,138; blue 33,150,243; purple 172,84,240; pink 255,72,178; white middle; turquoise water family), plus the target side-vs-top darkness.
- **05-VFX.md**: splash, knock-off fling, item-use and win-moment specs (sizes, colours from the palette, duration), the "clippable" list.
- **06-GAME-DESIGN.md**: SOP's building-block table (V2 method): Fantasy = last one standing on rising-water pillars; Unique mechanic = items that drop to every pillar on a timer; Core loop = round → get items → knock others off → survive → coins → rolls/kits → next round; RNG = item drops plus rolls; Level design = ring of pillars in water; Tension = rising water + PvP; Progression = kits/rolls/battle pass; Collection = index/kits. Fill the same rows for 2–3 reference games so we can see which 20% SOP changes.
- **07-FIRST-MINUTE.md**: the funnel steps and target times, plus findings from watching new players.
- **08-METRICS.md**: play-through rate, first-play bounce, D1/D7, play days, playtime, spend days, Robux per user, per version, once the game is public.
- **09-PROMPTS.md**: the "ask me questions first" prompt from V5, plus a checklist I run against 01–04 before any visual change.
- **CHANGELOG link**: SOP-TEST-CHANGELOG.md stays the version history.
If Nguyen writes his own notes in Obsidian, he can send the .md files and they drop into this folder unchanged.


## Videos 10-11 (root, Oct 13 8:35 PM)
- v10 jakeinatx (1:17): remove (1) read-only how-to-play walls of text (make tutorials playable), (2) a cinematic menu on join, (4) GUI tweens over 0.2 s (aim for about 0.1 s), (5) tutorials that show every feature at once (breadcrumb them). (3) is a self-plug.
- v11 machv10/Meta Heights (1:08): can you explain the fantasy in one sentence; does a new player immediately see something they want (a rare item/pet); why play yours over the biggest game in the genre.
