# BATTLE PASS SPEC — Season 1 (SOP Test)
Lane B, Oct 14 2026. Nguyen's layout (10:53 PM brief) + BedWars Season 8 ref (ref/bp-bedwars.jpg). Family rules: GUI-SYSTEM.md. Icon ids: ICON-IDS.json.
Replaces BattlePassUI.BattlePassView (keep it + BuilderV5Legacy disabled for rollback). Shop untouched.

## 1. What exists in the game today (checked in the v229 rbxl)
- Data: ReplicatedStorage.BattlePassData (TIERS 25, XP_PER_LEVEL 3000 flat, PremiumGamePassId = 0 → purchase disabled, Free/Premium reward tables).
- Server: ServerScriptService.BattlePassClaimServer (validates track/tier/level/premium/double-claim, grants cash/rolls/potion/kit; BattlePassPurchase remote prompts the gamepass only if the id > 0; PlayerAdded re-checks ownership).
- Saving: DataManager saves BattlePassXP and every BP_* attribute (BP_<Free|Premium>Claimed_<tier>) already (lines 192/217/297/344). Nothing new to save except what §7 adds.
- XP today: win +250 (RoundSystem), daily quests +300/+200/+500 (DailyQuestManager), XP Potion +300 (PotionManager). Nothing for playing, surviving or knock-offs.
- **No battle pass gamepass or dev product exists** (ShopConfig.GamePasses has none; PremiumGamePassId = 0). Never spend Robux. Nguyen creates the pass later and pastes its id into `BattlePassData.PremiumGamePassId`.
- Rewardable things that exist: Cash (ServerUtil:addCoins), Rolls (attribute Rolls), potions (PotionManager.AddPotion: CashPotion +$500, XPPotion +300 BP XP, LuckPotion next roll EPIC+, LegendaryLuckPotion LEGENDARY+, MythicLuckPotion MYTHICAL+, CelestialPotion guaranteed CELESTIAL), kits/blessings (InventoryManager:addKit; 17 kits: COMMON Kangaroo/Flash/Tank, RARE Swimmer/Hot Potato/Sloth, EPIC Phantom/Web Shooter/Builderman, LEGENDARY Keyboard Warrior/Phoenix/Judas, MYTHICAL Berserker/Infinity/Necromancer, CELESTIAL Seraph/Chronos). No cosmetics system exists (no trails/titles), so none are used.
- Seraph R6 morph: **ServerStorage.KitRigs.Seraph** (R6 parts + Skin_* MeshParts, WingL/WingR + roots, Humanoid, Animate). Kit ability: Glide, 15 s cooldown, "Slow your fall for a while." Kit portrait art: rbxassetid://102557917513927 (BlessingsView).

## 2. Rewards (only things the game has; better as tiers rise; nothing crazy on free)
### FREE row — odd tiers only (1,3,...,23) + tier 25
| Tier | Reward | Data |
|---|---|---|
| 1 | 150 Cash | {type="cash", amt=150} |
| 3 | 1 Roll | {type="rolls", amt=1} |
| 5 | Cash Potion (+$500) | {type="potion", id="CashPotion", amount=1} |
| 7 | 2 Rolls | rolls 2 |
| 9 | 400 Cash | cash 400 |
| 11 | XP Potion (+300 XP) | potion XPPotion 1 |
| 13 | 3 Rolls | rolls 3 |
| 15 | Luck Potion (next roll EPIC+) | potion LuckPotion 1 |
| 17 | 750 Cash | cash 750 |
| 19 | 4 Rolls | rolls 4 |
| 21 | Legendary Potion (next roll LEGENDARY+) | potion LegendaryLuckPotion 1 |
| 23 | 5 Rolls | rolls 5 |
| **25** | **MYTHIC POTION** — your next roll is guaranteed MYTHICAL or better ("grants you mythical stuff") | potion MythicLuckPotion 1 |
Free total ≈ 1,300 Cash + 15 Rolls + 5 potions. Feeds the roll machine (the game's core loop) instead of handing out kits players may already own.

### PREMIUM row — every tier 1-25
| Tier | Reward | Data |
|---|---|---|
| 1 | 500 Cash | cash 500 |
| 2 | 2 Rolls | rolls 2 |
| 3 | XP Potion | potion XPPotion 1 |
| 4 | 750 Cash | cash 750 |
| **5** | Luck Potion (EPIC+) | potion LuckPotion 1 |
| 6 | 4 Rolls | rolls 4 |
| 7 | 1,000 Cash | cash 1000 |
| 8 | 2 Cash Potions | potion CashPotion 2 |
| 9 | 5 Rolls | rolls 5 |
| **10** | **PHANTOM** blessing (EPIC) | {type="kit", kit="Phantom", rarity="EPIC"} |
| 11 | 1,250 Cash | cash 1250 |
| 12 | Legendary Potion | potion LegendaryLuckPotion 1 |
| 13 | 6 Rolls | rolls 6 |
| 14 | 2 XP Potions | potion XPPotion 2 |
| **15** | **JUDAS** blessing (LEGENDARY) | kit Judas LEGENDARY |
| 16 | 1,750 Cash | cash 1750 |
| 17 | 8 Rolls | rolls 8 |
| 18 | Mythic Potion | potion MythicLuckPotion 1 |
| 19 | 2,000 Cash | cash 2000 |
| **20** | **NECROMANCER** blessing (MYTHICAL) | kit Necromancer MYTHICAL |
| 21 | 10 Rolls | rolls 10 |
| 22 | 2 Legendary Potions | potion LegendaryLuckPotion 2 |
| 23 | 2,500 Cash | cash 2500 |
| 24 | 15 Rolls | rolls 15 |
| **25** | **SERAPH — the CELESTIAL blessing** | {type="kit", kit="Seraph", rarity="CELESTIAL", featured=true} |
No Celestial Potion anywhere: Seraph stays the one celestial in the pass. Milestones every 5 tiers (5 luck, 10 EPIC, 15 LEGENDARY, 20 MYTHICAL, 25 CELESTIAL) climb the rarity ladder visibly.
**Duplicate blessing rule:** if the player already owns the kit, the claim grants cash instead and the card says so before claiming ("Owned → +1,000 Cash"): EPIC 1,000 · LEGENDARY 2,500 · MYTHICAL 5,000 · CELESTIAL 10,000 (`BattlePassData.DupeCash`).

## 3. XP — sources and curve (regular player finishes in ~2.5 weeks)
### Curve (replaces flat 3000)
XP to go from tier t to t+1 = 1100 + 90·(t-1) (1,100 → 3,170). Tier 1 is reached at 0 XP (tier-1 rewards claimable on day one).
Cumulative XP to REACH tier: 2: 1,100 · 3: 2,290 · 4: 3,570 · 5: 4,940 · 6: 6,400 · 7: 7,950 · 8: 9,590 · 9: 11,320 · 10: 13,140 · 11: 15,050 · 12: 17,050 · 13: 19,140 · 14: 21,320 · 15: 23,590 · 16: 25,950 · 17: 28,400 · 18: 30,940 · 19: 33,570 · 20: 36,290 · 21: 39,100 · 22: 42,000 · 23: 44,990 · 24: 48,070 · **25: 51,240**.
`BattlePassData:levelFromXP(xp)` and `:progress(xp) -> tier, xpIntoTier, xpNeeded` are the ONLY level math; BattlePassClaimServer.playerLevel, BattlePassView, IndexView (line ~173) and PlayerCard (line ~760) must call them (today each divides by XP_PER_LEVEL itself).

### Sources (server only, new ServerScriptService.BattlePassXP; RoundSystem/WaterDeath untouched)
| Source | XP | Rule |
|---|---|---|
| Round played | 60 | when the player's InRound attribute goes true→false and they were in the round ≥ 30 s AND moved ≥ 25 studs or used an item/ability (anti-AFK; AFKMode players get 0) |
| Survival time | 1 per 5 s alive in the round | cap 60 per round (300 s) |
| Knock-off (credited, v229 last-hitter) | 30 | from the PlayerEliminated bindable (knocker = Player); bots count as victims; cap 5 per round (150) |
| Win | 250 | already granted by RoundSystem — do NOT add a second grant |
| First win of the day | +250 | UTC day, attribute BP_FirstWinDay |
| Daily quests | 300 / 200 / 500 | existing DailyQuestManager |
| XP Potion | 300 | existing |
Average round for a regular player (≈1 knock-off, survives ~2 min, wins 1 in 8 vs bots): 60 + 24 + 30 + 31 ≈ 145 XP. Regular player = ~40 min/day ≈ 13 rounds ≈ 1,900 XP + quests ~700 + first win ~200 ≈ **2,800 XP/day → tier 25 in ≈ 18 days (2.6 weeks)**; a grinder (2 h/day + all quests) ≈ 7 days; a casual (15 min/day) reaches ~tier 14 in 3 weeks (free row still pays out the Luck Potion). The worker should re-check the average round length with the rise harness and tune only the "round played" number if rounds are much shorter/longer than ~3 min including intermission.
- Per-round XP tally: attribute `BP_RoundXP` set at round end → the client shows "+145 XP" floating from the HUD Battle Pass button and fills the bar.
- Tier-up: server sets nothing new; client detects level change and shows toast "BATTLE PASS TIER 7!" + red pip on the HUD button (count = claimable rewards).

## 4. Layout (design units; one UIScale fit; centred bounding box — GUI-SYSTEM §3)
Panel 1180 × 640 (white pattern panel, stroke 5, corner 34, drop 7). Title "Battle Pass!" 82 px with the glossy ic_pass icon hanging top-left (SopUI.panel header). Red X top-right.
```
+--------------------------------------------------------------------------------------------+
| [ic_pass] Battle Pass!                                                               (X)   |
| +--SEASON CARD (purple)--------------------+ +-CLAIM ALL-+  +====== SERAPH PANEL ======+   |
| | SEASON 1 · SKY ISLES   [timer] 18d 4h   | | [gift] 5  |  ||   ~~ TIER 25 ribbon ~~    ||   |
| | (TIER 7 badge)  [=====>------] 1,240/1,640| |CLAIM ALL! |  ||  rays + star motes        ||   |
| +------------------------------------------+ +-----------+  ||   [ ViewportFrame:       ||   |
| <  (1)--(2)--(3)--(4)--(5*)--(6)--(7)--(8) ... (25)    >    ||     Seraph morph,        ||   |
| FREE    [card]  .   [card]  .   [card]  .   [card]          ||     turntable ]          ||   |
| PREMIUM [card][card][card][card][card][card][card][card]    ||  SERAPH                  ||   |
|  <====================== horizontal scroll ==============>  ||  [CELESTIAL] chip         ||   |
|                                                             ||  "The best blessing in   ||   |
|                                                             ||   the game."  GLIDE       ||   |
|                                                             ||  [ UNLOCK PREMIUM  R$ ]  ||   |
+--------------------------------------------------------------------------------------------+
```
- **Season card** x22 y18 w560 h104, purple gradient: "SEASON 1" chip (white, 16 px) + season name 30 px "SKY ISLES"; timer chip (icon hud_timer) "18d 4h left" (from `SeasonEndsUtc`; hidden if nil); TIER badge = bp_tier_badge (shield shape) 84 px with the current tier number 40 px; XP bar 400×30 (track INK .25, fill purple→pink gradient with a moving shine, stroke 3) + "1,240 / 1,640 XP" inside; small info button (ui_info) opens the XP sheet (the §3 table as icon rows).
- **CLAIM ALL** x594 y18 w210 h104: gold gradient card, bp_claim_all icon (gift bursting) 64 px, "CLAIM ALL!" 26 px, red count pip top-right. 0 ready → grey card, ui_check, "ALL CLAIMED". Pulses (scale 1↔1.04, 1.2 s) while > 0.
- **Track** x22 y136 w782 h488: fixed row labels (w96): FREE label (white card, bp_free icon, "FREE" 20 px) at y 70 of the track, PREMIUM label (purple→gold gradient card, bp_premium crown icon, "PREMIUM" 18 px) at y 262. Horizontal ScrollingFrame x96 w686 (ScrollingDirection X, ElasticBehavior WhenScrollable, custom bar: INK .2 track, purple thumb, 8 px, at the bottom).
  - Column pitch 124, card 112 wide. Tier row y0 h56: badge 52 px circle per column on a progress rail (rail 10 px, INK .2; filled purple up to current tier + fraction of xpIntoTier/xpNeeded into the next gap).
    - Badge colours: normal = white + INK number; reached = purple fill + white number; current = purple + pulsing white ring (scale 1→1.35 fade, 1.4 s); milestone 5/10/15/20 = gold (bp_tier_gold) with a small star; 25 = celestial teal badge (bp_tier_celestial) with wings motif.
  - Free row y64 h176, Premium row y256 h176. Cards 112×176, corner 22, stroke 4, drop 5, gloss + shade (SopUI card).
    - Card fill by reward kind: cash = gold, rolls = blue, Cash Potion = gold, XP Potion = purple, Luck = blue-green (mint), Legendary Potion = gold/orange, Mythic Potion = pink, kit = its rarity palette, tier 25 = teal celestial.
    - Content: reward icon 80 px centred at y 58 on a soft glow; amount text 26 px ("500", "×2"); micro name 14 px ("Cash", "Luck Potion", "PHANTOM"); kits show the kit portrait art (BlessingsView table) + rarity chip.
    - Empty free slot (even tiers): no card; a faint dotted ring (INK .9) so the grid keeps rhythm.
    - States: LOCKED (tier not reached) = INK .45 overlay + ui_lock badge (36 px, bottom-right) · CLAIMABLE = gold UIStroke ring pulse + bob 4 px + "CLAIM!" lime chip at the bottom; tap = claim · CLAIMED = grey desaturate (overlay white .45) + ui_check stamp rotated -12° · PREMIUM NOT OWNED = bp_lock_premium (gold lock with crown) + purple overlay .5; tap = preview + "Unlock Premium" button.
    - Milestone columns (5,10,15,20,25): a full-height pale gold strip behind both cards (gold .9) + slightly larger glow.
  - Arrow buttons: white round 48 px at the track's left/right edges (ui_arrow_l / ui_arrow_r), scroll by 4 columns, hidden at the ends. Mouse wheel scrolls X. Console: D-pad moves a selection ring card by card.
  - Opens scrolled so the current tier sits one-third from the left (tween 0.25 s from tier 1 on first open of the session = a nice "sweep" showing what's ahead).
- **Seraph panel** x820 y18 w338 h606: tall card, celestial teal gradient (7FF0E0 → 2FD4C0 → 16A99A) with a big white radial glow behind the model, stroke 4 INK + an inner 3 px gold UIStroke whose UIGradient rotates 30°/s (moving gold edge).
  - "TIER 25" gold ribbon banner (ui_ribbon with folded tails) across the top, 30 px text; small "PREMIUM" micro chip above it.
  - Rays (rays_hero image, white .27) slowly spinning 4°/s behind the ViewportFrame; star motes ×2 density with teal tint.
  - ViewportFrame 320×320 at y70: the real Seraph R6 morph (see §6), turntable 18°/s, gentle bob (±0.15 studs, 2.4 s), wings flap ±6° every 3 s if the wing joints exist. Ambient (190,205,225), LightColor white, LightDirection (-1,-1.2,-0.6).
  - Preview eye (ui_eye) round white 44 px top-right of the viewport → full preview modal (§5).
  - "SERAPH" 56 px white stroke 4 + drop; "CELESTIAL" chip (teal→white→gold shimmer gradient, 20 px, letter spacing via spaces); tagline "The best blessing in the game." 20 px; ability row: act_blessing glyph + "GLIDE · slow your fall · 15 s".
  - Bottom button (h 70): not premium → "UNLOCK PREMIUM" lime pill + price chip (robux_dark art from ShopConfig.Art + real price from MarketplaceService:GetProductInfo(id, Enum.InfoType.GamePass).PriceInRobux; if id = 0 the pill is grey "COMING SOON"); premium & tier < 25 → progress "TIER 12 / 25" mini bar; claimable → "CLAIM SERAPH!" gold, pulsing, sparkles; claimed → "EQUIP SERAPH" (fires the existing equip remote) / "EQUIPPED" grey with ui_check.
- **Phone (min dim ≤ 500)**: panel 1000 × 560 design; Seraph panel w 250 (viewport 220, tagline hidden, name 40 px); season card w 440; track pitch 112 / card 104×160; scale floor 0.6.
- **Signature** (GUI-SYSTEM §6.1): rising star motes (fx_star4) behind the track + double density in the Seraph panel. Phone 14 motes, ReducedMotion off.

## 5. Interactions and feedback
- Tap a card → small preview popover anchored above it: big icon, name, one-line effect (potions use PotionManager desc; kits use KitAbilities desc), "Tier 18 · Premium", button CLAIM / LOCKED (reach tier 18) / UNLOCK PREMIUM.
- Claim one: card squish 0.94→1, icon flies to the HUD counter (ShopRewardFX.fly) for cash/rolls; potions fly to the Items button; sparkle burst; sound "reward"; card flips to CLAIMED (scaleX 1→0→1, 0.16 s).
- Kit claim (10/15/20): mini reveal over the panel: dim, rays in the rarity colour, portrait scales 0.3→1.1→1, "<NAME> UNLOCKED!", EQUIP / LATER buttons.
- **Seraph claim**: full-screen celestial reveal: white flash 0.15 s, teal-gold rays, the viewport Seraph scales in and flaps its wings, "SERAPH UNLOCKED!" letter by letter, golden motes burst, heavy choir-ish "reward_big" sound; EQUIP NOW / LATER.
- CLAIM ALL: one server call; client plays the claims as a cascade (40 ms per card, left→right), then one summary toast: "Claimed 6 rewards · +1,450 Cash · +3 Rolls · Luck Potion".
- Premium purchase: tap UNLOCK PREMIUM → BattlePassPurchase:FireServer() (existing) → Roblox prompt. On ownership: premium row's purple locks shatter left→right (each lock scales 1.2 → 0 with 4 shards, 30 ms stagger), then claimable premium cards pulse.
- Error/edge: offline/rate-limited claim → card shakes + toast "Try again". Level computed on the client only for display; the server decides.

## 6. The Seraph model in a ViewportFrame
ServerStorage is invisible to clients. Server (BattlePassClaimServer or a tiny BPPreviewSetup script) on start: clone ServerStorage.KitRigs.Seraph → ReplicatedStorage.BPPreview.Seraph; delete its Animate LocalScript and any Scripts; keep the Humanoid (needed for the R6 body to assemble) with DisplayDistanceType None, HealthDisplayType AlwaysOff; anchor HumanoidRootPart.
Client: ViewportFrame > WorldModel > clone; Camera FieldOfView 30, CFrame looking at the torso from (0, 1.2, -11) relative, framing head-to-feet + wings (fit with the model's GetBoundingBox). Turntable by PivotTo each RenderStepped (only while the panel is open). If BPPreview.Seraph is missing → fall back to the portrait art 102557917513927 on rays (never an empty box).

## 7. Server/data changes (for the rbxl worker)
1. BattlePassData: new Free/Premium tables (§2), curve + `levelFromXP`, `progress`, `xpToReach(tier)`, `DupeCash`, `SeasonNumber = 1`, `SeasonName = "Sky Isles"`, `SeasonEndsUtc = nil` (unix seconds; nil hides the countdown), `PremiumGamePassId = 0` (Nguyen pastes the pass id; keep this comment: "create a Game Pass named 'Battle Pass Premium', suggested 399 R$, paste its id here"). Keep `XP_PER_LEVEL` for any legacy reader but nothing should use it.
2. BattlePassClaimServer: level via `levelFromXP`; duplicate-kit → DupeCash; new RemoteEvent **BattlePassClaimAll** (rate limit 1 per 2 s) that claims every eligible tier server-side in one go; new RemoteEvent **BattlePassClaimed** (server → client: track, tier, resolved reward incl. dupe conversion) so the client plays the right FX.
3. New ServerScriptService.BattlePassXP (§3) — listens to PlayerEliminated (signatures in RoundSystem: Fire(victimPlayer, knocker) and Fire(nil, knocker, botModel)), RoundWon, and each player's InRound attribute. RoundSystem/WaterDeath/WaterImmune/KillPlane unchanged.
4. Saving: new keys only through DataManager's existing BP_* attribute sweep (BP_FirstWinDay is a BP_ attribute so it rides the same save path). Harness: existing saves load unchanged.
5. Migration (private test game): saved XP is kept; with the new curve the same XP maps to a higher tier (generous). Old BP_*Claimed_<n> flags stay (a tier claimed under the old table stays claimed). If Nguyen wants a clean Season 1 start, bump a `BP_Schema` value later — not tonight.
6. HUD: the Battle Pass menu button gets a red pip with the claimable count; toast on tier-up.

## 8. Icons this GUI uses (all in ICON-IDS.json)
bp_tier_badge, bp_tier_gold, bp_tier_celestial, bp_claim_all, bp_free, bp_premium, bp_lock_premium, ui_lock, ui_check, ui_eye, ui_info, ui_arrow_l, ui_arrow_r, ui_ribbon, hud_timer, cur_cash, cur_cash_stack, cur_cash_pile, cur_roll, cur_roll2, cur_roll3, cur_xp, pot_cash, pot_xp, pot_luck, pot_legendary, pot_mythic, pot_celestial, act_blessing, fx_star4, plus the existing kit portraits and ic_pass.
Amount → icon: cash ≤ 500 cur_cash · ≤ 1,250 cur_cash_stack · more cur_cash_pile; rolls 1 cur_roll · 2-5 cur_roll2 · 6+ cur_roll3.

## 9. Acceptance
- 25 tiers; free rewards exactly on 1,3,...,23 + 25 (Mythic Potion); premium on all 25; tier 25 premium = Seraph; Seraph featured on the right with TIER 25 / CELESTIAL / best-blessing text and the real morph (or the portrait fallback).
- Claim all works in one call; claimed state survives rejoin (BP_* flags saved).
- No emoji, no default icons, Fredoka only; centred on the §3 device matrix; Shop scripts byte-identical.
- A harness proves: XP curve values, dupe conversion, claim-all grants each reward once, premium gate with id 0 (purchase disabled, prompt never fires), and existing saves load unchanged.
