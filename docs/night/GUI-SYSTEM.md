# SOP GUI SYSTEM — "one hand, many signatures"
Lane B design doc, Oct 14 2026 (overnight). Source of truth for every GUI worker tonight. Shop stays UNTOUCHED: it is the reference, not a target.
Read with: NIGHT-OCT13-BRIEF.md (Nguyen's words), BATTLE-PASS-SPEC.md, ICON-IDS.json (every custom icon id), ITEMS-REBUILD.md.

## 0. What Nguyen asked for (the bar)
- Every GUI except the Shop fully revamped, big AND small. Same family as the Shop ("made by the same person"): white background, black outlines, Shop fonts. NOT a copy: no clovers outside the Shop. Each GUI gets ITS OWN creative touch.
- Fully custom art: NO Roblox emoji, NO Roblox default icons/textures, NO text-only orange buttons. Every glyph is one of our uploaded PNGs (ICON-IDS.json).
- Perfectly centred on every device (phone, tablet, PC, console, every aspect ratio, notches).
- Detail level of his battle-pass paragraph, for every GUI.

## 1. What the Shop actually is (measured from ShopView v15 + work/shopmock/v4/v4m_anim.html + ReplicatedStorage.SopUI)
All numbers are design units (the mockup's CSS px at 1x); one UIScale per panel fits them to the device.
| Token | Value |
|---|---|
| Font | Enum.Font.FredokaOne everywhere (titles, numbers, buttons, body). Nothing else. (GothamBold/Arcade/Cartoon still appear in ItemClient/BackpackUI/AirWalk: replace.) |
| INK (outlines, text strokes, drop shadows) | #15131F (21,19,31) |
| NAVY (numbers on white) | #1B1F3B |
| Section text on white | #24233A, with a moving shine (#8F8CC4 band, 400% gradient sweep) |
| Panel | white #FFFFFF + faint tiled pattern (ART.pattern, tile 150), corner 34 outer / 29 inner, UIStroke 5 INK, hard drop 7 px rgba(10,10,25,.55) (a dark copy offset Y+7 at 0.45 transparency) |
| Backdrop dim | rgb(15,20,40) at 0.58 transparency (CSS .42 alpha) |
| Card | corner 22, stroke 4 INK, drop 5 px .35, inner top lip 3 px white .45, top-45 % gloss white .22→0, bottom inner shade 5 px black .12, shine sweep (105° white band, translate -140 %→+140 %) |
| Card fill | 3-stop vertical gradient (top, 55 %, bottom) from SopUI.PAL: gold FFD43B/FFAE1F/FF8A0A, green A8F04A/5FD23A/2FB53A, red FF8A78/F2423C/C8172E, purple D98CFF/A95CF5/8240E8, blue 8FD3FF/4FAAF8/3386D3, pink FFA3D2/FF6FB5/E2408F, teal 7FF0E0/2FD4C0/16A99A, orange FFC56B/FF9A2E/F0700F, lime D8FF6A/8EE83A/4DC22B, grey F4F6FB/DCE1EC/B9C0D0, dark 6E6A8F/4B4770/34305A |
| CTA pill | lime gradient 9CF04A→62D424 (55 %)→3FB514, corner 20, stroke 4, inner top 4 px .45, inner bottom 5 px .18, drop 5 px .4 |
| Big title | 90 px, white, text stroke 7.5 visible (CSS 15), hard drop copy +6 px INK, ends in "!" , hangs half above the panel's top edge at x≈128 |
| Title icon | glossy chunky icon hanging off the top-left corner, rotated -10°, bobbing (SopUI shrinks to 68 %) |
| Close | red-pink round X (ART.close_x) 86 px, off the top-right corner (W-70, -30), drop 5 px |
| Card title / desc | 30-34 px stroke 8 drop 3 / 20-22 px stroke 5 drop 2, white on colour |
| Balance boxes | white→#F3F5FA, corner 14, stroke 4, icon overhanging the left edge, NAVY number, no text stroke |
| Rays | repeating conic white .26 (8° on / 10° off), radial-masked, slow spin |
| Glow | radial white .75→.35→0 behind icons |
| Hover | scale 1.04 + gold (#FFE23A) UIStroke ring; press: squish 0.94 → 1, tap ripple ring + 6-sparkle burst |
| Open | pop 0.86→1.0 (Back out) + card cascade (40 ms stagger). v225: all panel tweens 0.10-0.15 s (keep that; he likes snappy) |
| Signature | falling, swaying, spinning, "flailing" clovers in the hero card (CLOVER-ANIM-NOTES.md) — SHOP ONLY |
| Layout rule | laid out ONCE on open (and on viewport change), centred below the top bar, 16 pt margins, never re-fit per frame; every other GUI hidden while a panel is open (ReplicatedStorage.PanelHud) |

The kit to build with already exists: ReplicatedStorage.SopUI (panel, card, otext, ptext, gloss, shade, pill, bar, rays, FX). The system below EXTENDS SopUI; it does not replace it.

## 2. The family rules (what makes everything look made by one person)
1. **Three surfaces only.** (a) White pattern panel (menus). (b) Saturated gradient card (content blocks, buttons). (c) "Ink glass" chip: INK at 0.25 transparency, corner 14, stroke 3 INK, white text — ONLY for in-round HUD over the 3D world (timer, alive, kill feed) where a white plate would be too loud. No other surface types (no dark-tech panels, no plain grey frames, no default Roblox buttons).
2. **Ink everywhere.** Every shape and every text has an INK outline. Stroke tiers: panel 5 · card/button 4 · chip/badge 3 · tiny (≤28 px) 2.5. Text strokes: title 7.5 · heading 4 · body 2.5 · tiny 2 (UIStroke Contextual on the TextLabel, plus the hard INK drop copy for anything ≥ 24 px).
3. **Corner tiers.** 34 panel · 22 card · 20 pill · 14 chip · 10 badge · full-round (0.5 scale) for circular buttons. Never mix other radii.
4. **Hard drops, never blur.** Drop = INK/rgb(10,10,25) copy offset straight down: 7 panel, 5 card, 3 chip, 2 tiny. No soft shadows (the legacy Settings "ShadowImage" PNG is out).
5. **Colour means something.** gold = reward/currency/claim-ready, lime = do-it CTA, red = close/danger/time running out, blue = info/water, purple = progress/XP/battle pass, teal = celestial, pink = mythical, grey = locked/empty. Rarity colours = SopUI.RARITY (COMMON grey, RARE blue, EPIC purple, LEGENDARY gold, MYTHICAL pink, CELESTIAL teal) — identical in every GUI (roll, blessings, index, kill feed, kill cam, battle pass).
6. **Type scale** (design px): 90 panel title · 44 hero number · 32 heading · 26 button · 20 body · 16 small · 13 micro (never smaller on phone after scaling; min rendered 11 pt).
7. **Motion grammar.** Open 0.12 s pop (0.86→1, Back) + 40 ms cascade · close 0.10 s (1→0.9 + fade) · hover 0.08 s · press 0.06 s down / 0.10 s up · value change: number pop 1→1.15→1 0.18 s · reward fly-to-counter (ShopRewardFX) for anything that adds currency · idle loops ≤ 1 RenderStepped per open panel, OFF when closed, halved on phones (DeviceProfile.IsPhone or quality ≤ 3), OFF with ReducedMotion except open/close/press.
8. **One sound set.** SoundManager: open "ui_open", close "ui_close", hover tick, press pop, claim "reward", error "deny" (the Shop's). Every button makes the press pop.
9. **Icons.** Every glyph is ours (ICON-IDS.json): flat 2D, white or flat colour fill, bold INK outline (≈ 7 % of the icon size), a single white highlight stroke, hard INK drop. Big menu icons keep the Shop's glossy style (the existing ic_* set) — glyph icons (HUD, action buttons, rewards, settings rows) use the new flat set.
10. **Signature touch per GUI.** Exactly one idle motif per GUI, subtle (≤ 12 % of the panel area moving at once, ≤ 0.35 opacity on white), themed to what the GUI is. Listed per GUI below. Never clovers.

## 3. Centring and devices (applies to every GUI)
- Panels: ScreenGui ScreenInsets = CoreUISafeInsets (below the Roblox top bar and outside notches), IgnoreGuiInset false. Main frame AnchorPoint (0.5,0.5), Position (0.5,0,0.5,0), fixed design Size, ONE UIScale = min((viewW-32)/W, (viewH-32)/H, maxScale) computed on open and on ViewportSize change (DeviceProfile.fit). Title and X overhang the panel, so W/H used for the fit include the overhang (title +58 px top, X +30 px top/+26 px right) — check each panel: if its fit centres only the panel body, the title overhang makes the whole thing read as sitting low/high. Rule: centre the BOUNDING BOX (title top to panel drop bottom), i.e. shift Main down by (58-7)/2 ≈ 25 design px.
- Phones (min viewport dim ≤ 500): use each panel's phone layout (SopUI phoneH) so the scale never drops below 0.62; scroll inside the panel instead of shrinking text.
- HUD: ScreenInsets = DeviceSafeInsets (notch-safe but allowed under the top bar row). Edge-anchored with AnchorPoint matching the corner (top-centre (0.5,0), bottom-right (1,1)...), offsets in design px × the HUD UIScale (DeviceProfile.HudScale: phone 0.8, tablet 1.0, PC 1.0, console 1.15 with 10 % TV-safe margin).
- Mobile action cluster: anchored to Roblox's own JumpButton (PlayerGui.TouchGui.TouchControlFrame.JumpButton) read at runtime (AbsolutePosition/AbsoluteSize, re-laid on its changes). Fallback when TouchGui is missing: small screen (min dim ≤ 500) jump = 70 px at (1,-95, 1,-90); large = 120 px at (1,-170, 1,-210) (Roblox's TouchJumpModule presets; DevForum "The Correct Way to Design Mobile Buttons"). Never place buttons in the left thumbstick half.
- Console: every button Selectable, GuiService.SelectedObject on open = the main CTA, B closes (existing DP_Close hook).
- Test matrix every GUI must pass (screenshot in the harness emulator, overlay a centre cross): iPhone SE 667×375, iPhone 15 852×393 (notch), Android 800×360, iPad 1024×768, iPad Pro 1366×1024, PC 1920×1080, ultrawide 2560×1080, console 1920×1080 TV-safe. Pass = bounding box centre within 2 px of the safe-area centre, nothing clipped, no text under 11 pt.

## 4. New shared pieces to add to SopUI (one place, used by all)
- `K.chip(parent, opts)` — the ink-glass HUD chip (surface c).
- `K.iconBtn(parent, opts)` — circular action button (see §6.13): white disc, stroke 4, glyph, drop 4, press squash, radial cooldown, optional count badge and keybind cap.
- `K.meter(parent, opts)` — pill meter: track INK .25, fill gradient by colour, stroke 3, glyph chip on the left, % text right, low-state pulse red under 20 %.
- `K.radial(button)` — cooldown wipe: 2 half-disc ImageLabels with UIGradient transparency, rotation driven by remaining/total, plus a centred seconds number (stroke 2.5).
- `K.toast(text, icon, colour)` — top-centre notification pill (§6.20).
- `K.motif(panel, name)` — starts/stops the per-GUI signature motif from a table (stars, feathers, bubbles, gears, film, scroll, foil, sun, dice, ribbon); one RenderStepped, pooled ImageLabels, lite/reduced aware.
- `K.Icon[name]` — the ICON-IDS.json table baked into SopUI as a Lua table (worker copies the JSON in).

## 5. Inventory (everything on screen today) — v229
Legend: SopUI = already in the shop family (Oct 10 restyle). "LEGACY" = disabled old builder kept for rollback (do not touch). Emoji found = Roblox emoji in current source.
| # | GUI (where) | Today | Emoji / default icons | Verdict |
|---|---|---|---|---|
| 1 | Shop (ShopGui.ShopView) | gold standard | none | UNTOUCHED |
| 2 | Battle Pass (BattlePassUI.BattlePassView) | SopUI restyle of a vertical-ish list; level card + claim all + 2 rows | none (legacy had ⭐🎁🎲💰🔒🧪) | FULL REBUILD to BATTLE-PASS-SPEC.md |
| 3 | Roll machine (RollUI.RollView v37, full screen) | SopUI, full-screen reel, fast/auto toggles | legacy 🔒 | REDESIGN (signature + reveal tiers) |
| 4 | Blessings (BlessingsGUI.BlessingsView) | SopUI grid of kit cards | legacy had many | REDESIGN |
| 5 | Items / Potions (InventoryGUI.ItemsView + PotionsClient) | SopUI potion cards | legacy ⚡🍀👑💎💰 | REDESIGN |
| 6 | Settings (SettingsGUI.SettingsView; legacy Holder hidden) | SopUI rows/toggles | none | REDESIGN |
| 7 | Daily Rewards (DailyRewardsGUI.DailyView) | SopUI 7-day calendar | none | REDESIGN |
| 8 | Index / Profile book (IndexGUI.IndexView) | SopUI profile + collection + milestones | legacy ✓🔒 | REDESIGN |
| 9 | Daily Quests drawer (QuestsGUI.QuestsView) | SopUI right-edge drawer | none | REDESIGN |
| 10 | Free Rolls (BrainrotUI.RewardsView) | SopUI invite/like/fav/group + claim 10 | none | REDESIGN |
| 11 | Player card / profile popup (PlayerCard.PlayerCardUi_DarkTech) | third-party "Dark Tech" style, dark panels | ★⚔✅🎯🎲🏆💀🔁🪙 | REBUILD in family (worst offender) |
| 12 | Lobby HUD menu grid (HUD.Icons, HudSkin) | 6 glossy icon buttons + Spectate pill, left side | none | REFINE (signature + labels + badges) |
| 13 | Cash box (HUD.CurrencyContainer) + HudFeel +N | white balance box | none | REFINE |
| 14 | Top-row buttons (Daily "31", Index, extra Icon) | small image buttons beside the top bar | none | REFINE |
| 15 | Round banner (RoundUI Header/TitleText) "🔥 ROUND STARTING 🔥", "✨ INTERMISSION ✨" | RoundUISkin restyle | 🔥✨ in strings | REBUILD |
| 16 | Round timer (TimerCard "⏱️ 60s") | white card | ⏱️ | REBUILD |
| 17 | Players alive (AliveCard "👥 12 ALIVE") | white card | 👥 | REBUILD |
| 18 | Water level bar (WaterLevelBar "🌊 0%") | bar | 🌊 | REBUILD |
| 19 | Intermission bar + SKIP vote ("⚡ SKIP (0/1)") | bar + button | ⚡ | REBUILD |
| 20 | Centre popups (CenterPopup: item received, eliminated, etc.) | RoundPopupSkin | 🎁🌊👑 | REBUILD |
| 21 | Kill feed (KillFeedContainer / KillToast) | skinned toasts, now names killer | 💀 partly replaced | REBUILD |
| 22 | Win screen (WinnerModal, "👑 ROUND VICTORY! 👑", AWESOME!) | sunburst modal | 👑 | REBUILD |
| 23 | Kill cam banner (KillCam "KNOCKED OFF BY", "YOU FELL!") | Shop-style card | none | REFINE (signature) |
| 24 | KNOCKED OFF! pop (KnockoffFX) + final-kill flash | billboard pop | none | REFINE |
| 25 | Hotbar / backpack (BackpackUI: slots, INVENTORY toggle, NEW ITEM!, NEXT ITEM IN) | dark slots, GothamMedium | none | REBUILD (items rebuild changes it anyway) |
| 26 | Item use button (ControlSystem "USE ITEM" orange text button) | the button Nguyen hates | ✦ | DELETE → mobile action cluster |
| 27 | Mobile controls (SOPClientScripts.MobileControls) | extra text buttons | none | DELETE → action cluster |
| 28 | Blessing ability button (KitAbilityUI + KitAbilitySkin, "Q" cap, meters AirMeter/WaterMeter) | skinned round button | AbilityFX 💤, AbilityFeel 👻 | REBUILD into action cluster |
| 29 | Sprint button | DOES NOT EXIST (no sprint system) | — | NEW |
| 30 | Item meters (shield %, charges) | none | — | NEW (K.meter) |
| 31 | First item tip (FirstItemTip) | gold card pointing at USE ITEM | none | REBUILD (points at the new button) |
| 32 | Loading screen (ReplicatedFirst.LoadingScreen, sun rays, tips) | custom | none | REFINE |
| 33 | Spectate bar (SpectateGUI + SpectateSkin) | skinned bottom bar | none | REDESIGN |
| 34 | Crosshair (CrosshairUI) | removed by Nguyen v85 | — | keep hidden; aim reticle only while aiming (§6.13) |
| 35 | Quick emotes (QuickEmotes 1-4) | emoji over head | 👋💀🔥😄 | REBUILD with custom emote chips |
| 36 | Floating text / hit marker / damage numbers (SOPClientScripts) | default-ish | none | REFINE (damage numbers stay disabled) |
| 37 | Barrier alert (BarrierAlert, SurfaceGui) | red flash | none | keep (3D) |
| 38 | Ability fail toast (KitAbilityUI AbilityFailToast) | small text | none | → K.toast |
| 39 | Item-specific GUIs inside ItemClient (meters, charges, ♥♪♫⚡📡🕰🦀 glyphs, Arcade/Cartoon/Gotham fonts) | many one-offs | many | DELETED with the item rebuild; new items use K.meter/K.iconBtn |
| 40 | Overhead billboards (AbilityFX server billboards with 💤 etc.) | emoji | 💤 | custom glyph billboards |
| 41 | UITextScaler, CandyTheme, ThemeModule, GameUI, Vide | infrastructure/legacy | — | no visual change |

## 6. Per-GUI redesign plans
Format: layout · signature touch · details · icons used (names in ICON-IDS.json).

### 6.1 Battle Pass — signature: **rising star motes + celestial rays**
Full spec in BATTLE-PASS-SPEC.md. Family: white panel 1180×700 design, title "Battle Pass!" with the ic_pass icon. Signature: small 4-point star motes (icon fx_star4, 10-22 px, white with gold tint, 0.25-0.6 opacity) drift UP slowly behind the track (speed 18-40 px/s, gentle sine sway, twinkle scale 0.8↔1.1), denser (×2) and teal-tinted inside the Seraph panel where slow-spinning rays (rays_hero, 4°/s) sit behind the morph. Phone: 14 motes, no ray spin.

### 6.2 Roll machine (full screen) — signature: **reel light-chase + rarity shockwave**
- Keep v37 behaviour (full screen, FAST/AUTO toggles red=off green=on, which Nguyen approved). Restyle the frame around the reel as a "machine" made of our panel: white pattern, stroke 5, a row of 14 round bulbs (icon fx_bulb) along the top and bottom edges that chase left→right while spinning (one bulb lit every 0.05 s, gold), all blink twice on stop.
- Reveal: the result card slams (scale 1.25→1, 0.12 s) and fires a flat ring shockwave (fx_ring, rarity colour, scale 0.2→2.4, fade 0.45 s); LEGENDARY+: screen-edge vignette in the rarity colour for 0.6 s + rays; MYTHICAL: + pink star burst; CELESTIAL: + 1 s gold-teal flash and the CELESTIAL! title letter-by-letter (40 ms each). Sound tiers by rarity (existing roll sounds).
- Buttons: ROLL = big lime pill with the dice glyph (cur_roll); FAST / AUTO = toggle pills with icon set_fast / set_auto; counters use cur_roll/cur_cash chips. Pity counters as small purple chips "EPIC in 3".
- Remove any 🔒 (legacy) → icon ui_lock.

### 6.3 Blessings — signature: **slow drifting feathers**
- Layout 1004×660: left 2/3 grid of blessing cards (rarity gradient, kit portrait art from BlessingsView ICON table, name 26 px, rarity chip), right 1/3 "Equipped" showcase: the equipped kit's portrait large on rays, ability name + one-line description + cooldown chip (icon hud_timer), EQUIP button (lime) / EQUIPPED (grey with ui_check).
- Filter chips row on top: ALL · COMMON · RARE · EPIC · LEGENDARY · MYTHICAL · CELESTIAL (colour dots, active = filled). Count "Found 12/17" with ui_book glyph.
- Locked kits: silhouette (portrait with ImageColor3 INK at 0.15), ui_lock badge, "Roll to find!" text, tap opens the Roll machine.
- Signature: 6-9 white feathers (fx_feather, 18-34 px, 0.3-0.5 opacity) fall slowly (12-20 px/s) with wide pendulum sway ±40 px and rocking rotation ±25°, only over the panel background (behind cards). CELESTIAL cards get a soft halo ring above the portrait that bobs.

### 6.4 Items / Potions — signature: **rising bubbles + liquid shimmer**
- Potions grid (2 rows × 3): each card = potion art (pot_cash, pot_xp, pot_luck, pot_legendary, pot_mythic, pot_celestial), name, effect line, owned "×3" badge (gold chip), USE pill (lime) or "NONE" grey; "ACTIVE: next roll Mythical+" banner (pink) when a luck potion waits (v35 rule: one luck potion at a time → others show "1 luck potion already waiting").
- Where to get more: a small line under each card ("Battle Pass tier 13", "Daily reward day 7") from the existing v34 hints.
- Signature: round bubbles (fx_bubble: white ring with a highlight, 8-20 px, 0.25-0.45 opacity) rise from the bottom of the panel and pop (scale 1→1.3, fade 0.12 s) at random heights. Each potion's liquid has a slow UIGradient offset shimmer (0.6 cycles/s). Using a potion: the bottle tilts -30°, glugs (3 scale bumps), a coloured splash ring + sparkles, then ShopRewardFX for cash/xp.

### 6.5 Settings — signature: **gear-tooth edge + slow watermark gear**
- Panel 760×620. The panel border is a gear-tooth edge: a 9-slice image (ui_gear_edge) of small rounded teeth (6 px deep, 22 px pitch) INK-outlined around the white panel instead of a plain stroke line. A big gear watermark (set_gear, 260 px, INK at 0.94 transparency) peeks from the bottom-right corner, rotating 6°/s (off with ReducedMotion).
- Rows (each a white row card, corner 14, stroke 3, 64 px tall, icon chip left, label 22 px, control right): Game volume (set_sound, slider), Music volume (set_music, slider), Camera shake (set_shake, toggle), Visual effects (set_fx, toggle), Low detail (set_lowgfx, toggle), Reduced motion (set_motion, toggle), Global messages (set_chat, toggle), AFK mode (set_afk, toggle), Trade requests (set_trade, 3-way segmented All / Friends / None).
- Toggle = pill 72×36, OFF grey track + white knob with INK stroke, ON lime track; knob slides 0.1 s with a tiny gear-click sound; the row's icon chip turns from grey to its colour when ON. Slider = INK .2 track, gold fill, white knob 28 px; mute = tap the icon (icon swaps to set_sound_off).
- Sections: "Sound", "Graphics", "Gameplay" headers with the Shop section shine.

### 6.6 Daily Rewards — signature: **tear-off calendar + sunbeam on today**
- 7 day cards in a row (phone: 4 + 3), Day 7 double width. Each card's top edge is a torn calendar strip (ui_calendar_top: two ring holes + perforation), day number big 40 px, reward art (cur_cash stacks, cur_roll dice, pot_* potions), amount.
- States: claimed = grey + ui_check stamp rotated -12°; today = gold card lifted 8 px, sunbeam rays slowly rotating behind it, CLAIM pill; future = white card with soft INK .1 overlay; Day 7 = purple with rays.
- Signature: on claim the card's top sheet "tears off" (rotates 25°, falls 120 px, fades in 0.35 s) revealing the stamped claimed state underneath; streak flame meter on top ("STREAK 4") using hud_streak.
- Timer "Next reward in 05:12:33" in a chip with hud_timer (UTC clock kept, v46).

### 6.7 Index (collection book) — signature: **book binding + page-corner curl**
- Panel drawn as an open book: a centre spine (INK line + 5 binding rings ui_ring along it), left page = profile (avatar headshot via Players:GetUserThumbnailAsync, name, stats with icons hud_ko knock-offs, hud_trophy wins, cur_roll rolls, hud_timer playtime), right page = collection grid by rarity rows with progress "COMMON 3/3 ✓" using ui_check.
- Milestones strip at the bottom: reward chips that unlock at 5/10/15/17 found (existing milestones).
- Signature: the bottom-right page corner curls (a triangle image ui_page_curl) and gently lifts every 6 s; tapping it flips to the next page (milestones) with a 0.18 s horizontal squash flip. Locked entries: silhouettes with a slow diagonal shine sweep.

### 6.8 Daily Quests drawer — signature: **paper scroll with ruler ticks + stamp**
- Right-edge drawer (keeps behaviour: tab slides it in/out, ToggleQuests attribute). Drawer is a parchment-white scroll: top and bottom rolled ends (ui_scroll_end, a cylinder roll with INK outline), body white with faint horizontal ruled lines; a column of ruler ticks (small INK dashes every 12 px, longer every 60 px) along the left edge.
- Each quest row: icon (hud_ko Knock Out, cur_roll Roll Master, hud_trophy Champion), name, desc, progress bar (ink-drawn bar, purple fill) "2/3", rewards chips (cur_cash, cur_roll, cur_xp). Complete → CLAIM lime pill; claimed → a red ink "DONE!" stamp (ui_stamp) thumps in (scale 1.6→1, rotate -14°, 0.12 s, tiny screen shake 2 px) and the row greys.
- Drawer tab: a scroll tab with the ic_quests icon and a red count badge of claimable quests.
- Signature: the drawer unrolls (top roll stays, body height tweens 0→full 0.18 s) instead of sliding.

### 6.9 Free Rolls — signature: **gift ribbon + bouncing dice**
- Hero card INVITE FRIENDS (gold, ribbon bow ui_bow on its top-right corner), then 3 task cards LIKE / FAVORITE / JOIN GROUP (icons ui_like, ui_star_fav, ui_group), each with a status chip (DONE ✓ / GO); bottom CLAIM 10 ROLLS lime pill with the 24 h timer chip.
- Signature: 3 dice (cur_roll small) idle-bounce on the hero card in turn (hop 10 px, squash on land, every 3 s); claim = dice burst (12 dice fly to the roll counter via ShopRewardFX).

### 6.10 Player card / profile (replace Dark Tech) — signature: **holo foil trading card**
- A trading card 420×600 (portrait), white frame stroke 5, inner art window = avatar bust on a rarity-gradient background of their equipped blessing, name plate, level badge (purple circle), stats grid (hud_ko, hud_trophy, cur_roll, hud_timer, hud_streak) with numbers, equipped blessing chip with its portrait.
- Signature: a diagonal rainbow foil sheen (UIGradient pastel rainbow at 0.75 transparency) sweeps across the card every 4 s and follows tilt (mouse/touch drag rotates the card ±6° with a parallax shift of the art).
- All emoji (★⚔✅🎯🎲🏆💀🔁🪙) → icons. Open from the HUD profile button and from clicking a player in the lobby (existing behaviour).

### 6.11 Lobby HUD menu (left grid) — signature: **icon hop wave + notification pips**
- Keep the 2×3 glossy icon grid (Shop, Roll, Blessings, Battle Pass, Items, Settings) + Spectate pill; each button = white rounded square 76 px, stroke 4, corner 20, glossy icon, a label chip under it (14 px, INK text on white, "SHOP", "ROLL"...), hover 1.06 + gold ring.
- Notification pips: red circle 22 px with white count when something is claimable (BP tiers ready, daily ready, quests done, free rolls ready).
- Signature: every 9 s the icons hop one after another (8 px up, 60 ms stagger), and the Roll icon's dice tumbles once.

### 6.12 Cash + roll counters (top-left) — signature: **coin glint**
- White balance boxes (Shop .bx style): cur_cash icon overhanging the left, NAVY number, + button (lime mini pill, opens Shop cash tab). Add a second box for rolls (cur_roll) so players always see roll count.
- Signature: a sparkle glint crosses the coin every 5 s; gains pop the number and float "+N" (HudFeel kept).

### 6.13 MOBILE ACTION CLUSTER (new; replaces ControlSystem USE ITEM + MobileControls) — like BedWars mobile
Built by one LocalScript "ActionCluster" in StarterPlayerScripts using K.iconBtn. Shown on touch; on PC/console the same buttons show smaller (0.7) bottom-right with key caps (no taps needed).
- Geometry (relative to the jump button J, size j): PRIMARY item button = 1.0 j, centred at J + (-1.15 j, -0.15 j) (left of jump); BLESSING button = 0.8 j at J + (-0.55 j, -1.05 j) (above-left of jump); SPRINT toggle = 0.62 j at J + (-2.05 j, +0.25 j) (further left, low); SECONDARY (item alt action, e.g. bow cancel / shield bash) = 0.62 j at J + (+0.05 j, -1.25 j) (above jump), only when the item has one. All inside the right 45 % of the screen, min 8 px gaps, never off-screen (clamp to the safe area).
- Button look: white disc, stroke 4 INK, hard drop 4, glyph 62 % of the disc, press = scale 0.9 + disc tints #FFF3B0; disabled = glyph INK .55 + grey disc. Cooldown = K.radial dark wipe + seconds. Charges = gold count badge top-right. Keybind cap (PC) = small INK rounded square bottom-right with the key (E / Q / Shift).
- Context glyph on the PRIMARY button follows the held item's `action` field (ItemDefs.ui.action): sword → act_sword, bow/slingshot → act_aim (crosshair), shield → act_shield, throwable → act_throw, placeable → act_place, drink → act_drink, dash → act_dash, grapple → act_grapple, blower → act_wind, hammer/slam → act_slam, generic → act_use. No item held → button hidden (not an empty circle).
- BLESSING button: the equipped kit's portrait (BlessingsView art) inside a rarity-coloured ring (stroke 4 + 3 px rarity ring), with the act_blessing glyph badge; ready = a soft ring ping every 4 s; cooldown = radial; meters (AirMeter / WaterMeter) become thin arcs around the ring.
- SPRINT: act_sprint_off (white runner) ↔ act_sprint_on (runner + speed lines, mint #16D48A disc); tap toggles; on PC Shift toggles/holds (setting). Sprint system spec: WalkSpeed 16 → 22 while on and moving; stamina 0-100 drains 18/s while sprinting, refills 25/s after 0.8 s not sprinting; at 0 sprint turns off and the button shakes; thin stamina arc around the sprint button; FOV +4 eased 0.2 s; never stacks with Flash/speed items beyond their own caps (sprint multiplies base only).
- Aiming (bow etc.): while drawing, a custom reticle (ui_reticle, 44 px, white with INK outline, gaps close as charge grows) appears at screen centre; hidden otherwise (respects Nguyen's v85 "no permanent crosshair").

### 6.14 Item meters (new, per ITEMS-REBUILD.md)
- K.meter pill 220×34 above the hotbar centre: glyph chip (the item's action icon) + fill + "72%" right. Shield: blue fill, drains while held up, flashes white on each blocked hit, red pulse < 20 %, "RECHARGING" stripes (UIGradient moving diagonal stripes) while refilling. Other items: charges as pips (3 gold dots), fuel as a bar. Shows only while the item is equipped; slides up 0.1 s.

### 6.15 Hotbar — signature: **lifted selection + ink number caps**
- Bottom-centre row of square slots 72 px (phone 60), white, stroke 4, corner 16, item icon (the item's 2D icon) big, count badge, keybind number cap top-left (INK square 20 px). Selected slot lifts 8 px, gold ring stroke, name chip above it ("SHIELD") for 1.2 s after equipping. Empty slots: INK at 0.82 (ghost).
- "NEW ITEM!" = gold chip that pops above the new slot + slot shine. "NEXT ITEM IN 10" = a round clock chip at the hotbar's right end: gift icon (hud_gift) with a gold ring draining around it and the seconds in the middle.
- INVENTORY toggle and overflow scroll kept, restyled to the same slots. Fonts → FredokaOne (GothamMedium removed).

### 6.16 Round banner — signature: **folded ribbon slam**
- One top-centre ribbon banner 560×74: gold (ROUND STARTING), blue (INTERMISSION), red (FINAL 3 / WATER RISING), purple (SUDDEN DEATH, if used). Ribbon has folded tails (ui_ribbon_tail images left/right, darker shade). Text white 40 px stroke 4 + drop.
- Entrance: slides down from -90 px, the text slams in letter-by-letter (scale 1.6→1, 25 ms stagger), then a small shine sweep. Strings lose all emoji: "ROUND STARTING!", "INTERMISSION", "Starting in 15".

### 6.17 Timer, alive count, water level (in-round HUD, ink-glass chips) — signature: **live micro-animations**
- Top-centre under the banner, in one row: TIMER chip (hud_timer stopwatch; hand ticks each second; last 10 s the chip turns red, number pops each second, tick sound), ALIVE chip (hud_alive person; number pops down with a tiny "-1" float when someone is knocked off), WATER chip/bar (hud_water; fill is a turquoise bar whose top edge is a scrolling wave image ui_wave; % on the right; pulses when rising).
- Intermission bar: same chip row, a gold progress bar "Next round in 12" + SKIP vote button (lime pill, act-free glyph ui_skip, "SKIP 1/3").

### 6.18 Kill feed — signature: **killer-colour slash**
- Top-right stack, max 4, newest on top, each a ink-glass pill 300×36: [killer name in their rarity colour] [hud_ko glyph = a boot-kick impact icon] [victim name white]; self-falls: [hud_splash] "<name> fell". Your own involvement gets a gold outline. Slide in from the right 0.12 s, live 5 s, fade.
- Signature: a short diagonal colour slash (killer's rarity colour) wipes across behind the glyph on entry.

### 6.19 Centre popups / round messages
- "You got: SHIELD!" (item received) = white card with the item icon popping out of a burst (fx_burst), 1.4 s. "ELIMINATED" = red card with hud_splash. Uses K.toast-like center variant; emoji 🎁🌊👑 removed.

### 6.20 Notifications / toasts (system-wide)
- Top-centre stack under the round row, white pill, stroke 3, icon chip left (colour by type: gold reward, red error, blue info), 20 px text, 2.5 s. Signature: an ink underline draws itself under the text (Size.X 0→1, 0.2 s). Used for ability fail, quest done, daily ready, potion used, server messages.

### 6.21 Win screen — signature: **crown drop + pillar confetti**
- Full-screen dim, a white panel card "ROUND VICTORY!" (no 👑 emoji) with the winner's avatar headshot in a gold ring, name 48 px, reward chips (cur_cash +100, cur_xp +250), AWESOME! lime pill. Crown (hud_crown) drops onto the headshot with a bounce; rays spin behind; confetti made of small rounded squares in the 6 pillar colours (coral, yellow, mint, blue, purple, pink) falls.

### 6.22 Kill cam banner — signature: **comic impact burst + speed lines**
- Keep the v226 card text ("KNOCKED OFF BY <name>", kit • rarity). Behind it a jagged white impact burst (fx_burst) outlined INK, rarity-coloured inner star; thin white speed lines streak horizontally across the bottom third for the 3 s follow. "YOU FELL!" = blue card with hud_splash and a downward wobble.

### 6.23 KNOCKED OFF! pop
- Billboard: same comic burst, white text with INK stroke, "YOU KNOCKED <NAME> OFF!" gets gold fill. Final-kill white flash + gold edge glow kept.

### 6.24 Spectate bar — signature: **film strip**
- Bottom-centre bar 460×80 drawn as a film strip: perforation squares along top and bottom edges (ui_film image 9-slice), centre "SPECTATING" micro label + target name 30 px with their rarity chip, PREV/NEXT round buttons (ui_arrow_l/ui_arrow_r), EXIT small red X. Signature: perforations scroll 20 px/s while the camera moves between targets.

### 6.25 Tips (loading screen + FirstItemTip) — signature: **sticky note with a pin**
- A pale-yellow note card (#FFF6C8), stroke 3, tilted -2°, a red push-pin (ui_pin) at the top centre, 20 px text, small "TIP" chip. FirstItemTip points at the PRIMARY action button with a hand-drawn INK arrow (ui_arrow_curve) instead of the old USE ITEM label; text "Tap [act glyph] to use it!" / PC "Press E or click".

### 6.26 Loading screen
- Keep the centred sun rays (V25). Logo card + a progress bar (gold fill, stroke 3) + tip sticky note. Fonts all Fredoka.

### 6.27 Quick emotes
- 1-4 keys show a speech-bubble BillboardGui (white bubble, stroke 3, tail) with our glyphs: emo_wave, emo_skull, emo_fire, emo_smile (replacing 👋💀🔥😄). Pop 1→1.2→1, float up, 2 s.

### 6.28 Overhead/ability billboards
- AbilityFX "💤" (Sloth) → emo_zzz glyph; AbilityFeel "👻" (Phantom) → emo_ghost glyph. Same bubble/burst styles.

### 6.29 Settings of motion
- Reduced motion (existing attribute) turns off every signature motif and leaves open/close/press only.

## 7. Implementation order for the GUI worker (one version each, rollback = previous backup)
1. SopUI additions (§4) + Icon table. 2. Battle Pass (spec). 3. Action cluster + sprint + meters + hotbar (needed by the item rebuild). 4. In-round HUD (banner, timer/alive/water, kill feed, popups, win, kill cam polish). 5. Panels: Blessings, Items, Settings, Daily, Index, Quests, Free Rolls, Player card, Spectate, Roll restyle. 6. Lobby HUD refine + tips + loading + emotes. 7. Centring pass with the §3 test matrix on every GUI. Each step: shop md5 unchanged (ShopGui scripts byte-identical), no emoji left (grep for the code-point ranges U+1F300-1FAFF, U+2600-27BF in client scripts that build UI), no rbxasset://textures in UI.
