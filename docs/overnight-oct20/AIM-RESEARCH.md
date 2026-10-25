# AIM-RESEARCH — aim assist + touch feel for Survive On Pillars (Oct 20, 2026, Part A)

Nguyen's ask (10:46 PM): aiming is **too fidgety on mobile**; **no lock-on**; he wants aim assist that **slows the crosshair near a player**, "not too much but not too little", like **Fortnite, Rivals and BedWars**; and the whole aim system should look great.

## 1. What our game does today (read from src358, live v358)
- `ItemSystem.AimController` (v96/v194/v196): hold to draw → camera eases over the right shoulder, a thin white arc + landing ring show the true flight path; release fires. **No screen crosshair** (v194, Nguyen: "there shouldn't be a crosshair especially on mobile and Xbox").
- **Hidden snap**: `ASSIST_DEG 2.5°, ASSIST_PERP 1.4, ASSIST_RANGE 260` — on touch / gamepad / shift-lock, if the centre ray passes within 2.5° of a body, the **aim point snaps to the middle of the body**. Mouse = off. This is a small aimbot on the shot, not a slowdown: it is the "lock-on" feel he doesn't want, and it can't be felt or learned.
- **Target items pick for you**: Swap Blaster (cone 9°, range 120) and Freeze Ray (cone 12°, range 45) choose whoever is inside a cone; Shadow Knife auto-picks the nearest enemy in a ~57° cone (coneDot 0.55, 24 studs). Same lock-on problem.
- **Touch (`AimInput`, v196)**: tap = fire at the tapped world spot; hold a finger still 0.16 s = aim mode; then the arc follows the **absolute finger position** while the **camera is frozen**; a move > 18 px before 0.16 s = camera drag. Why it feels fidgety: the aim point is the raw finger pixel. At 60 studs one finger pixel is ~0.1–0.2 studs, natural finger tremor and lift-off slide (3–10 px) move the landing ring visibly and shift the shot at release; nothing smooths it, and the frozen camera means you can't turn while aiming.
- Gamepad: R2 = draw from screen centre; camera turning is Roblox's default stick curve (no deadzone/curve of ours, no aim slowdown).

## 2. How the reference games do it
**Roblox's own Aim Assist (official, FPS + Laser Tag templates)** — devforum, "Get Aim Assist in Studio Templates, or Add It to Your Experience" (https://devforum.roblox.com/t/get-aim-assist-in-studio-templates-or-add-it-to-your-experience/4082644): turns on automatically for **gamepad and touch** when a weapon is equipped; applies **only while the camera is moving**; three methods with separate 0–1 strengths: **Friction** ("makes it harder to move the camera off a target" = slowdown), **Tracking** (camera follows a moving target), **Centering** (snaps aim to the target centre). Per-weapon **range** (studs) and **field of view** (degrees), target sorting by **smallest angle** or nearest distance, line-of-sight check, and an **easing function by distance** (their example: 0 assist under a minimum range, full beyond). Their per-weapon number table is an image in the post — I could not read the values (unverified).

**RIVALS (Roblox)** — official update notes as copied on the Rivals wiki (https://robloxrivals.fandom.com/wiki/Updates, read via the wiki API tonight):
- Aim assist **FOV reduced 180° → 15°** and **strength doubled** (a narrow, stronger bubble instead of a wide weak one).
- Later: "Auto Shoot & Aim Assist have been frustrating to play against" → **aim assist strength −25%**, no assist while blinded or through smoke clouds.
- Aim assist "reworked to have a more **springy** feel".
- **Ranked: Aim Assist Strength capped at 50%** for mobile/controller, 3rd person off, Auto Shoot forced to "Dynamic".
- Players set **Aim Assist Strength** themselves (a slider; a Reddit player mentions "pull strength 50%"). Fixed bug: assist used to lock onto Satchels (assist must only consider real enemies).
- Mobile has **Auto Shoot** (fires when the crosshair is on an enemy) — the most-complained-about part of Rivals (Reddit/Rivals wiki threads). We should NOT copy auto-shoot.

**Fortnite** — Epic's help page (https://www.epicgames.com/help/c-34254770/c-33726977/how-to-adjust-your-aim-assist-settings-in-fortnite-a13648291): controller **Aim Assist strength slider** under advanced sensitivity options. Behaviour as described by players/creators (not official numbers, unverified): a **slowdown bubble** around the target + "rotation help" that follows a strafing target while you are moving the stick; it disappears when you let go of the stick (it is input shaping, not an aimbot). Community-reported internal strengths: **console 0.6, PC-controller 0.4** (r/FortniteBR, unverified). Controllers also get look/ADS sensitivity, **Linear vs Exponential** curves, and deadzone settings; typical ADS look speed is far lower than hip (guides: ADS 8–12 % on the in-game scale).

**Apex Legends** (the best-documented numbers): controller aim assist **0.6 on console, 0.4 on PC**, later cut to **0.3 / 0.4** in crossplay — ResetEra thread on Respawn's announcement (https://www.resetera.com/threads/apex-legends-is-nerfing-controller-aim-assist-in-crossplay-lobbies-after-respawn-admits-its-too-strong.942336/). Community breakdown (r/CompetitiveApex "Comprehensive Breakdown of Aim Assist"): it (1) **slows the reticle** while you move the stick over the target's bubble and (2) adds a little **rotation that follows** a moving target. The number is roughly the share of the slowdown/follow, i.e. 0.4 → your turn speed drops to ~60 % on the target.

**Roblox BedWars** — the BedWars wiki Settings page (https://robloxbedwars.fandom.com/wiki/Settings) lists **no aim-assist setting** (FOV 70–100, mobile shift lock, sprint toggle). BedWars is melee-first: swords hit whoever is in a forgiving reach in front of you, bows show no trajectory line. The "BedWars feel" Nguyen likes is: **generous hitboxes, simple controls, no lock-on, nothing fighting your camera** (from playing knowledge; unverified tonight).

**Brawl Stars** (for the look): drag the attack stick = a ground indicator in the attack's true shape; tap = auto-aim at the nearest. We keep the drag-to-aim indicator idea, not the tap auto-aim (that is lock-on).

Takeaway: everyone who avoids "lock-on" uses **friction (slowdown) inside a small bubble + a little tracking only while you are actively aiming, never centering/snapping**, and keeps it **weaker on PC/mouse (0) than on controller/touch**. Rivals' narrow 15° bubble and 50 % ranked cap are the best Roblox-native calibration we have.

## 3. Recommended system for SOP (numbers to ship; tune after a phone playtest)
**Principles:** no lock-on, no snap, no auto-shoot; assist only bends YOUR input; it fades out when you stop moving the camera; same rules for players and bots as targets; never through pillars (line of sight raycast); never on yourself, on invisible Phantom (Phase), or on anyone not InRound.

### 3.1 Friction (the "slower crosshair near a player")
| | Gamepad | Touch | PC mouse |
|---|---|---|---|
| Slowdown strength S (turn speed × (1 − S) inside the inner bubble) | **0.40** | **0.35** | **0** (off) |
| Optional player slider (Settings) | 0–100 %, default 100 % = the value above, **max 1.25×** | same | — |
- **Bubble size (angular, from the camera):** inner radius = the target's own angular half-width (HumanoidRootPart + 1.5 studs body radius) **+ 2.5°**; outer radius = inner **+ 4.5°** (≈ 7° total margin, so the whole window is ~15° wide at mid range like Rivals). Friction is full inside the inner radius and fades to 0 at the outer radius (smoothstep).
- **Range:** the item's own range (Longbow ≈ 140, Fireball ≈ 80, Hookshot 108, Swap 110…), full strength up to **80 %** of it, fading to 0 at 100 %. **Off under 6 studs** (point-blank: friction makes close fights feel sticky).
- **Ramp:** in over **0.12 s**, out over **0.20 s** (no on/off flicker when the bubble edge crosses your reticle).
- **Target choice:** smallest angle to the reticle; a new target only takes over when it is **≥ 1.5° closer** for **0.15 s** (sticky, no flipping between two people).
- Applies only while the player is **turning the camera** (stick past the deadzone, finger dragging); a resting reticle is never pulled.

### 3.2 Tracking (helps follow a strafing target; small)
- Adds a share of the target's **angular velocity** to the camera while you're turning in the same direction: **gamepad 0.15, touch 0.10, mouse 0**; capped at **25°/s** extra; only inside the inner bubble; zero if the target is shielded? (no — shield is still a valid target; zero only if invisible/out of LOS).
- **Centering = 0 everywhere** (that is lock-on). Remove the v194 `ASSIST_DEG 2.5` snap.

### 3.3 Projectile help (instead of snapping the shot)
- Keep Ballistics' drop correction (bow/fireball fly where the arc says).
- Swap Blaster / Freeze Ray / Shadow Knife stop auto-picking from a cone; they become **aimed shots** (see DESIGN-PLAN) that get the same friction.
- Hit forgiveness on touch: projectile hit radius **+0.25 studs** for touch shooters only (server reads the shooter's device attribute) — optional, test first (unverified that it's needed).

### 3.4 Mobile touch feel (the "fidgety" fix)
- **Smooth the aim point:** exponential smoothing of the finger aim point, time constant **50 ms** (alpha = 1 − e^(−dt/0.05)); at release, fire at the **smoothed point from 60 ms before lift-off** (kills the lift-off slide).
- **Relative drag, not absolute:** while aiming, the finger moves the aim **relative** to where it started, at **0.65×** the normal camera sensitivity (like ADS), and the camera turns with it (no frozen camera). The aim indicator stays on the ground where you'd expect.
- **Deadzones:** ignore finger movement under **2 px/frame** while held (tremor); tap/drag threshold **8 px** (today 18 px is large and makes small drags count as taps); **reject spikes** > **120 px in one frame** (finger re-touch/palm).
- **Acceleration curve:** slow drags precise, fast flicks still turn: multiplier **0.8× under 300 px/s → 1.15× above 1500 px/s** (linear in between).
- Hold-to-aim delay **0.12 s** (today 0.16 s).
- A **cancel zone**: drag the finger back onto the item button (or a small ✕ that appears top-centre) to cancel without firing (Brawl Stars style).

### 3.5 Gamepad feel
- Right stick radial **deadzone 0.12** (inner), **0.95** outer; response curve **exponent 2.0** (exponential: fine control near the centre).
- Max turn **280°/s** normally, **180°/s while drawing/aiming** (ADS-style); full speed reached after **0.25 s** at full deflection (turn ramp).
- R2 hold/release unchanged; Y = blessing (v355).

### 3.6 PC
- Raw mouse, **no assist**, aim sensitivity while drawing **0.85×**.

### 3.7 Look of the aim (with DESIGN-PLAN's per-item indicators)
- The ground indicator (Brawl Stars style) is the main aim: soft white with an item-colour edge, **gold at full charge**, **red when it can't reach / blocked**.
- A small **friction feedback**: when friction is active the indicator's edge brightens slightly (no sound, no lock icon) so players feel "it's helping" without a lock-on look.

## 4. Top 5 numbers
1. **Slowdown 0.40 gamepad / 0.35 touch / 0 mouse** (turn speed × 0.60 / × 0.65 near a target) — between Apex PC 0.4 and console 0.6, under Rivals' ranked 50 % cap.
2. **Bubble = target width + 2.5° (full) fading to +7° (zero)**, ~15° window like Rivals; off under 6 studs, fades from 80 % → 100 % of the item's range.
3. **Ramp in 0.12 s / out 0.20 s, only while the camera is being turned; tracking 0.15 / 0.10 capped 25°/s; centering 0** (no lock-on; remove the 2.5° snap and the cone auto-picks).
4. **Touch: 50 ms aim smoothing + fire from the point 60 ms before lift-off, 0.65× aim sensitivity, 8 px tap threshold, 2 px tremor deadzone, 120 px spike reject.**
5. **Gamepad: deadzone 0.12, exponent 2.0, 280°/s (180°/s aiming), 0.25 s turn ramp.**

## 5. Sources
- Roblox devforum, Aim Assist in Studio templates (official): https://devforum.roblox.com/t/get-aim-assist-in-studio-templates-or-add-it-to-your-experience/4082644 — methods/APIs read; numbers in its image not read (unverified).
- Rivals wiki, Updates page (official patch notes copied by the wiki): https://robloxrivals.fandom.com/wiki/Updates — FOV 180→15, strength ×2, −25 %, springy rework, ranked cap 50 %, no assist when blinded/through smoke.
- Rivals Reddit threads (search snippets only; Reddit blocks this box): https://www.reddit.com/r/RivalsRoblox/comments/1roanu1/ , https://www.reddit.com/r/RivalsRoblox/comments/1sa2ao1/
- Epic help page, aim assist settings: https://www.epicgames.com/help/c-34254770/c-33726977/how-to-adjust-your-aim-assist-settings-in-fortnite-a13648291
- Fortnite console 0.6 / PC 0.4 (community claim, unverified): https://www.reddit.com/r/FortniteBR/comments/tuwcbr/
- Apex 0.6 console / 0.4 PC / 0.3 change: https://www.resetera.com/threads/apex-legends-is-nerfing-controller-aim-assist-in-crossplay-lobbies-after-respawn-admits-its-too-strong.942336/ ; breakdown https://www.reddit.com/r/CompetitiveApex/comments/s8d0bp/
- BedWars settings (no aim assist listed): https://robloxbedwars.fandom.com/wiki/Settings
- Touch smoothing / deadzone / acceleration values: my design numbers (no single public source; tune on a phone).
