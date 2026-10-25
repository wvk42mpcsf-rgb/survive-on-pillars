# SOP Test: release-readiness audit (read-only)

Audited: SOP Test v221 (universe 10770059892, place 124238640493920), snapshot of files/game/surviveonpillars-TEST.rbxl
(md5 49a37970…, copied 23:23Z Oct 13 2026, while v222 scenery work was running). Nothing in the game or on Roblox was changed.
Web reads used Roblox's public APIs only (no login). Worker 47221d6a, Oct 13 2026.

Size key: S = under 30 min, M = 1-3 h, L = half a day or more.
Flags: [ECONOMY] touches coins, Robux or progression. [GAMEPLAY] touches how a round plays. Both need extra care and Nguyen's OK.
Hard rule from Nguyen (Oct 13, 7:22 PM): nothing goes public until he says so. Every store-page item below is prep only.

---------------------------------------------------------------------------------------------------
## P0: launch blockers (fix before the game goes public)

### P0-1  A 2,499 R$ gamepass is on sale and does nothing  [ECONOMY]
Evidence: apis.roblox.com/game-passes/v1/universes/10770059892/game-passes lists "Global 2x Luck" (id 2027030302),
isForSale true, price 2499, description "2x luck for EVERYONE in the server while you are in it!".
In the game, ReplicatedStorage.ShopConfig line 59 has GlobalLuck.LegacyPassGivesServerLuck = false, and
ServerScriptService.GlobalLuckService line 43 returns nil when that is false. So a buyer pays 2,499 R$ and gets no luck.
The shop sells the 1-hour product Global2xLuck1h (3717583297) instead, but the old pass can still be bought from the store page.
Fix: take pass 2027030302 off sale on the Creator Dashboard (Monetization > Passes). Keep the code that honours past owners.
Size: S.

### P0-2  The shop is still in "test owner" mode  [ECONOMY]
Evidence: ReplicatedStorage.ShopConfig line 66: ShopProducts.PreviewIgnoreOwnership = true. The file's own comment says
"THE REAL GAME MUST HAVE THIS false". With it true, players who already own VIP / 2x Luck / Auto Roll / Fast Roll still
see a buy pill instead of "Owned!".
Fix: set it to false. Check on the live test place with an owner account and a non-owner.
Size: S.

### P0-3  Server size vs 12 pillars  [GAMEPLAY]
Evidence: Workspace.Arena has exactly 12 pillar models (Outer1-12). Players.MaxPlayers in the place file is 60.
RoundSystem line ~433 picks each player's pillar with shuffledPlats[((i - 1) % #shuffledPlats) + 1], so the 13th
player gets stacked on an occupied pillar. The real server size is a web setting I could not read without logging in.
Fix: in Places > Server size, set max players to 12 (bots fill the rest, which the game already does). Optionally add a
guard: real players past 12 go to spectate for that round.
Size: S (setting). The guard is M.

### P0-4  Store page is still the test page
Evidence (develop.roblox.com/v1/universes/10770059892 and the thumbnails API):
- name "SOP test", description "sop test", privacy Private, isActive false;
- the icon and the only thumbnail are Roblox's grey placeholder art (checked the images);
- 0 badges, 0 upvotes, and there are no social links.
The drafts are ready in files/game/launch/: LAUNCH-DRAFTS.md (5 titles, a full description), icons A2-shove / B-king (512),
thumbnails A-knockoff / B-blackhole (1920x1080).
Fix: when Nguyen says go, pick the title, icon and 2-3 thumbnails, paste the description, set the genre (Fighting or
Party & Casual), and only then make it public. Upload the art while it's still private.
Size: S once he picks.

### P0-5  Maturity questionnaire and genre not verified
Evidence: the public games API returns isContentRestricted true and genre null for this universe. That's expected while it's
private, but I could not see whether the Experience Questionnaire is done without signing in.
Roblox restricts unrated experiences, so it has to be answered before launch. Expect a Mild or Minimal rating: cartoon
pushing and knockback, no blood, no gambling for real items.
Fix: Creator Dashboard > the experience > Audience / Experience Questionnaire. Answer it honestly, and also note the loot-box
style "Roll" (it uses only earned or bought in-game rolls).
Size: S.

### P0-6  Developer-only code still in the live build
Evidence:
- ServerScriptService.DevKitGrant: every 3 s it gives user 681077373 (KryptonationYT) all 17 kits and tops Rolls up to 1000.
- DataManager chat commands /resetdata and /givepotion (up to 1000 of any potion), also owner-locked to 681077373.
These are safe from other players (both are UserId-locked), but they skew the owner's own stats on the public boards
(Most Rolls is a public leaderboard) and they're risky to forget.
Fix: set DevKitGrant.Disabled = true for launch. Keep the chat commands if he wants them, since they're owner-locked.
Size: S.

---------------------------------------------------------------------------------------------------
## P1: big wins (high impact on retention, money or trust)

### P1-1  Purchase receipts are only de-duplicated in server memory  [ECONOMY]
Evidence: LeaderboardManager.ProcessReceipt (line ~63) keeps grantedReceipts in a local table. It returns PurchaseGranted
even when the synchronous save (DataSaveSync) did not confirm within 10 s; it then falls back to a fire-and-forget save.
If that server dies before the save lands, the player paid but loses the cash or rolls. And if a retry lands on another
server, there's no cross-server record.
Fix: store recent PurchaseIds in the player's own save record (the same UpdateAsync that DataSaveCore already does), skip
ones already present, and return NotProcessedYet unless the save confirmed. This is Roblox's documented pattern.
Size: M. Test it with harness + one real 49 R$ purchase only with Nguyen's OK. (Never spend Robux without his word.)

### P1-2  Premium Battle Pass can't be bought ("Soon!")  [ECONOMY]
Evidence: ReplicatedStorage.BattlePassData line 12 PremiumGamePassId = 0. BattlePassView lines 205/261 then show "Soon!" and the
toast "The Battle Pass unlocks soon!". The 25-tier premium track exists but can't be unlocked.
Fix: create a "Premium Pass" gamepass (Nguyen sets the price; 199-399 R$ is typical) and paste its id. All of the code is there.
Size: S once the pass exists.

### P1-3  No badges at all
Evidence: badges.roblox.com/v1/universes/10770059892/badges returns an empty list. ServerScriptService.BadgeManager CONFIG has
one slot (CelestialBlessing = 0) and nothing else wired.
Why it matters: badges are a free retention + discovery signal and kids collect them. Front-page games launch with 5-10.
Fix: create Welcome, First Win, First Elimination, 10 Wins, Win 100, Roll a Mythic, Roll a Celestial, Full Index and Phoenix
Revive. Wire them to the existing hooks: RoundWon, PlayerEliminated, InventoryManager's Celestial milestone,
IndexMilestoneHandler. Roblox lets you create a few free badges a day; past that each one costs Robux, so it's his call.
Size: M.

### P1-4  "Coming soon" in the Free Rolls panel (no group)
Evidence: ShopConfig line 215 GroupId = 0. BrainrotUI.RewardsView line 132/307 shows a greyed-out "COMING SOON" ribbon, and
InviteRewards line 5 says the group step doesn't count.
Fix: make a Roblox group (free) and paste its id. A group also gives a shout channel for update pings.
Or hide the step until there is a group, because a "coming soon" on launch day reads unfinished.
Size: S.

### P1-5  "Like for reward" trusts the client and may break Roblox rules  [ECONOMY]
Evidence: ServerScriptService.LikeForRewardServer line 103-128 gives 500 coins once per account whenever the client sends
true (line 120 comment: Roblox has no server-side check). Any exploiter claims it. Separately, paying in-game rewards for
likes or favourites is something Roblox has cracked down on, so check the current Community Standards before launch.
Fix: switch it to the group join (server-verifiable with IsInGroupAsync), or drop the reward and keep a plain
"Like the game!" nudge.
Size: S.

### P1-6  Bots look like real players
Evidence: ServerScriptService.BotNames (58 KB of realistic usernames) and BotAvatars give bots real-looking names and outfits.
The round HUD shows "12 ALIVE" with 1 real player (his v217 screenshot). The launch draft's description already flags this
as an open question.
Why it matters: players who notice feel tricked ("this game is fake"), and that shows up in dislikes.
Fix: keep the bots (Nguyen wants them: TEST_MODE = true is intended) but label them honestly: a small "BOT" tag on the
nameplate and kill feed, and say "bots fill small servers" in the description.
[GAMEPLAY-adjacent: changes no behaviour, only labels.]
Size: S-M.

### P1-7  First-time onboarding is passive
Evidence: StarterPlayerScripts.FirstTimeHint shows a "HOW TO PLAY" card ("Knock everyone off their pillars! / Last one standing
wins!" + controls) in the lobby for players with fewer than 3 rounds. There is nothing inside the first round itself. A brand-new
player gets dropped onto a pillar with a random item and no prompt about what the item does or how to throw it. With 300+
items, an unknown item is confusing.
Fix (no gameplay change): in round 1-3 only, an arrow/pulse on the hotbar slot + "TAP to use your item!" when the first item
lands, and a one-time "Water is rising, stay high!" banner at the rise. 30-second clarity is the #1 retention lever.
Size: M.

### P1-8  Lobby has nothing to do  (LOBBY IS OFF-LIMITS: suggestion only)
Evidence: ingame-lobby-v217.png is an empty see-through box. The only activity is the 15 s intermission + menus.
Front-page round games give the lobby something to do (a practice dummy, leaderboard podium, AFK zone, emote pad). Nguyen has
said "never touch the lobby", so this is a proposal for him, not a task.
Size: M.

---------------------------------------------------------------------------------------------------
## P2: polish and hygiene

### P2-1  Intermission music asset is gone
Evidence: ReplicatedStorage.SoundManager Tracks.Intermission = rbxassetid://132319769870114. economy.roblox.com asset details
returns an error for it (deleted or private). SoundSystem doesn't currently play "Intermission" (only Lobby/Battle/Victory),
so nothing breaks, but it's a dead id.
Also, Victory uses the same track as Lobby (15689444712 "Generic - Lobby Theme"), so a win has no distinct victory music.
The ServerStorage.WinnerFanfare sound still plays.
The Battle track is "PIBBY TOILET FIGHT (HARD MODE BATTLE)" (licensed DistroKid upload, plays fine). The name might not fit
the sunny ruins vibe; it's his call.
Fix: remove the dead id. Pick a short upbeat victory sting from the licensed library.
Size: S.

### P2-2  ServerStorage and scripts are full of old copies
Evidence: ServerStorage holds 6,151 instances, including SOPv207-221_* rollback folders (SOPv221_OldScenery alone is 461),
KangarooV6 / KangarooR6v5 / KangarooNew / TankV1, RollUI_Builder_Backup_*, RollButton_Backup, SuperSword (free-model
sword), and ZeroScript / RobloxScript "Memory" notes (AI-assistant notes as ModuleScripts).
Disabled scripts still shipped: RollUI.RollViewV36/V37/V38, BuilderLegacy (x3), BattlePassUI.BuilderV5Legacy,
IndexBuilderLegacy, ShopViewLegacy, ServerScriptService.PurchaseHandler / SpectatorHandler / VisualPolish.
ServerStorage doesn't replicate, so players don't download it, but it makes the place file bigger, which slows publishes and
Studio, and it's confusing.
Fix: one cleanup pass after launch is settled: move the rollbacks into a single offline backup .rbxl and delete them from the
live place.
Size: M.

### P2-3  ItemHandler is a 700 KB, 15,120-line single script
Evidence: ServerScriptService.ItemHandler (702,643 chars) and StarterPlayerScripts.ItemClient (529,477 chars), plus 25 / 44
Heartbeat/RenderStepped hooks respectively. It works (smoke 0 errors), but one bad edit anywhere can stop every item, and
Studio struggles with files this big.
Fix: later, split per item family into ModuleScripts behind the same remotes. Not a launch item.
Size: L.

### P2-4  Round start is placed one player at a time
Evidence: RoundSystem lines ~432-455: for each player, it waits up to 5 s (task.wait(1) loop) for a character before moving
to the next one. With 12 real players and a few slow loaders, GO can be held back by several seconds and the countdown
feels stuck.
Fix: spawn the waits in parallel (task.spawn per player, then wait for all with a 5 s cap).
[GAMEPLAY timing: rise must stay identical; harness_v207_rise.]
Size: S-M.

### P2-5  "Most Robux Spent" public leaderboard
Evidence: LeaderboardManager tracks LB_RobuxSpent_v1 and shows it in Workspace.LeaderboardHub.
It's common on Roblox, but on a kids' game it can read as pressure to spend, and it shows other players' spending.
Consider swapping it for "Most Eliminations" or "Longest Win Streak".
Size: S.

### P2-6  Mobile performance (mostly in good shape)
Evidence: Workspace has 114 parts / 53 MeshParts / 0 unanchored, 26 lights, 13 particle emitters. StreamingEnabled on,
radius 1024 (min 64). Lighting is ShadowMap with GlobalShadows on, and Bloom + ColorCorrection + SunRays.
PERF-v198/v199 already fixed respawn script re-runs and the terrain-water rise cost.
The v221 scenery ring was the biggest new cost: 14 meshes ≈ 132k triangles. v222 (running now) is cutting it to 5-6 meshes at
2-4k each.
Remaining suggestion: Roblox already scales graphics quality per device, so there's no code change needed. Test one 12-player
round on an older phone (iPhone XR class) after v222, and if it dips, turn CastShadow off on small arena props first.
Size: S (test).

### P2-7  TEST_MODE naming
Evidence: RoundSystem line 38 TEST_MODE = true (intended: Nguyen wants bot fill in the real game, Oct 10 10:04 AM), and
MIN_PLAYERS = TEST_MODE and 1 or 2. Flipping it later would change the start rule and remove the solo-start.
Fix: rename to BOT_FILL = true with a comment, so a future editor (or DeepSeek) doesn't "fix" it before launch.
Size: S.

---------------------------------------------------------------------------------------------------
## Already solid (no action)
- Data saving: DataSaveCore uses UpdateAsync with a session lock, retries with backoff, never saves defaults over a failed
  load (kicks with a friendly message), releases on leave, and BindToClose waits up to 25 s. This is better than most
  front-page games.
- Round loop: xpcall-wrapped with recoverRound, a hard stop timer, early-leave/death tracking, and a "no opponents = no
  reward" rule.
- Remotes: every server handler I checked uses AntiCheat:isSane + rateLimit. Coin passes are never sold for coins
  (ShopPurchaseHandler line 20). Codes are server-side (ServerStorage.ShopCodes: RELEASE = 500 cash, ready for launch).
- Retention systems exist: daily rewards + streaks, daily quests, 25-tier battle pass (free track works), Index with
  milestones, Free Rolls panel (10 rolls / 24 h), 3 global leaderboards, codes, a how-to-play card, spectate, AFK toggle.
- Monetisation on sale: passes VIP 399, 2x Luck 249, Auto Roll 79, Fast Roll 49 (+ the broken Global pass, P0-1);
  dev products: Cash 500/2k/5k/15k (49/149/299/699 R$), Rolls 25/100/250/600 (49/149/299/699 R$), Global 2x Luck 1 h (2499 R$).
  All ids belong to this universe, so nothing needs re-creating if SOP Test becomes the real game (Nguyen confirmed Oct 10).

## Not checked / needs a login or a device
- Real server size, maturity questionnaire status, and social links (they need the creator login; I didn't sign in).
- Feel on a real phone after v222 (FPS, touch targets in a 12-player round).
- Whether Roblox's current rules allow the like-for-reward (P1-5). Read the Community Standards before launch.
