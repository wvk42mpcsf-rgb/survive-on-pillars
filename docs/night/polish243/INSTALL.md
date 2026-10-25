# SOP Test polish (bots + hit VFX + sea glints + lighting contrast) — install for lane A

Prepared by the polish author lane on Oct 14 2026 (written as "polish243", tested on **v244backup**). Lane A ships it under
whatever number is next (v245 if nothing else lands first). Not play-tested.

## What changes (in plain words)
1. **Bots feel more human, a bit less pushy** — `ServerScriptService.BotAI` source swap.
   - Reaction floor back to 0.40 s for every bot. v231 let aggressive bots react in 0.27 s, which the reviewer flagged.
   - The v231 "quick shot" after a bot reaches the rim now happens half the time, and it waits reaction + 0.8–1.4 s
     (min 1.2 s). Before, it waited only the reaction time (0.27–1.3 s).
   - Now and then a slower beat: fumbling for the slot, or a distracted reaction. Never a faster one.
   - Item variety: each bot has a favourite kind of item (counts double when it fits) and is less likely to use the same
     item twice in a row.
   - Safety: a "wasted" random throw never goes at someone inside the item's minimum range. v243 did that 128 times in
     40k test picks. The feather, launch pad and hookshot are never thrown away as a waste (v243: 470 times).
   - Stuck: after 1.6 s of walking into something, a bot side-steps round it (a little hop only if it's more than 8 studs
     from the rim). After 3 stucks in 10 s it walks back to the middle of its pillar instead of grinding against the
     obstacle. A `BotUnsticks` attribute counts these for a live check.
   - No force, aim error, cooldown, item table or item-use path changed (the test proves this line by line).
2. **Hit sparks and landing puffs** — NEW `StarterPlayer.StarterPlayerScripts.ImpactFX` (LocalScript, client only).
   - On every hit KnockTag records (LastHitTime), a short burst of 11 white-gold sparks flies out of the body that got
     hit, away from the hitter, with a quick star flash.
   - Landing on a pillar after a big drop or launch (faster than 70 studs/s, so plain jumps don't count) kicks up a dust
     puff tinted with that pillar's colour.
   - Low Detail / Disable Visual Effects turn it off. Reduced Motion keeps the sparks and drops the flash. It draws
     nothing past 260 studs from the camera and does at most one burst per body per 0.12 s.
   - It fires no remotes and touches no physics.
3. **Sea glints outside the barriers** — NEW `Workspace.SOPAmbience` (Model, streaming Persistent): 12 invisible 100×100
   pads at sea level, 430 studs out on each side. Their nearest edge is 380 studs from the centre, outside the ±355
   barrier walls. Each pad twinkles a few soft white sparkles (4/s) on the water using Roblox's built-in sparkle art, so
   there are no uploads. The pads are anchored with no collision, query, touch or shadow. Settings Low Detail already
   turns every Workspace ParticleEmitter off.
4. **Lighting: more contrast, not more brightness** (see `lighting.json`)
   - `OutdoorAmbient` goes from 180,188,204 to 156,166,186 and `EnvironmentDiffuseScale` from .4 to .3. The shaded sides
     of the pillars get darker and slightly cooler. Sun-lit tops stay the same. This is the "tops bright, sides clearly
     darker" fix from SOP-ART-STYLE.md #1.
   - `ShadowSoftness` goes from .2 to .3, slightly softer shadow edges that are still crisp.
   - In `Lighting.MainColor`, Contrast goes from .15 to .18 and Saturation from .30 to .34, so the pillars read
     saturated, not pastel. That's still below v210's .38.
   - **Unchanged:** Brightness 2, Exposure -0.2, ColorCorrection brightness 0, Bloom, SunRays, Sky, time of day, the
     no-Atmosphere setup, and every Terrain water value. Pillar colours and materials, the lobby, the leaderboards and the
     barriers are byte-identical.
   - Note: the colour grade applies to the whole screen, so water and sky get the same small contrast/saturation nudge.
     Their own settings are untouched.

## Install (one command, Lune, ≤180 s)
```
cd /home/user/tab/files/game/night/polish243
timeout 175 /home/user/tab/work/rbx/lune run apply_polish.luau <work.rbxl> src <N>
```
- `<N>` = the version you publish (e.g. 245). Originals go to `ServerStorage.SOPv<N>_Removed` (created if missing, reused
  if your own apply already made it):
  - `LightingBefore_polish` (Configuration with the old Lighting values as attributes)
  - `MainColor_before_polish` (disabled copy of the old ColorCorrection)
  - `BotAI_before_polish` (old module, byte-identical)
- It refuses to run twice.
- It asserts that `StarterPlayerScripts.ImpactFX` and `Workspace.SOPAmbience` don't exist yet.
- If you also run your own `apply_vN.luau` in the same version, run yours first. Your asserts usually require the folder
  not to exist.

## Tests (run from `tests/`, one Lune at a time)
- `lune run test_polish_bots.luau`: **37 PASS, ALL PASS** (`tests/out_bots.log`). Covers:
  - reaction floor and averages vs v243, the quick shot (50% / ≥1.2 s)
  - every usable ItemsV2 item still picked (counts in the log); no min-range shot at own feet; no feather/pad/hook waste
  - last-item and favourite weighting
  - unstickPoint geometry (inside the rim, 6–10 studs, side-ways)
  - static diff: no new or changed line touches force, velocity, speed, knock, cooldowns, aim, the item table or
    item-use calls; aimError and the item table are identical
  - ImpactFX on a mock client: burst on hit, spark direction away from the hitter, 0.12 s throttle, Reduced Motion,
    Disable FX, Low Detail, no puff on a plain jump, a puff tinted with the pillar colour on a big landing, holders
    non-colliding and auto-removed
- `lune run test_polish_place.luau ../../../surviveonpillars-TEST-v244backup.rbxl 245`: **21 PASS, ALL PASS**
  (`tests/out_place.log`). Works in memory on the real backup. Covers:
  - exact lighting values, with every other Lighting value, Bloom/SunRays/Sky and the water unchanged
  - originals saved
  - **only BotAI's source changed + ImpactFX added**: RoundSystem, ItemHandler, ItemsV2, ItemDefs, CombatUtil, KnockTag,
    DataStore, Shop and water scripts are byte-identical (22 guarded scripts)
  - Arena, lobby and leaderboards byte-identical; the ambience is fully outside the barriers; a second apply is refused;
    the place serializes
- Your usual suite still applies (rise SAME, RoundSystem/water md5, h-harness counts incl. harness_v200_selfaffect and
  the ItemsV2 owner-immunity tests: the item code is unchanged, so their counts must match v244).

## Undo
Republish the previous backup. By hand:
- copy the attributes from `LightingBefore_polish` back onto Lighting, and Contrast/Saturation from
  `MainColor_before_polish`
- put `BotAI_before_polish`'s Source back
- delete `StarterPlayerScripts.ImpactFX` and `Workspace.SOPAmbience`

## Not play-tested / risks
- The bot brain loop itself (stuck side-step, fumble beat) only ran as code review plus pure-function tests. The mock
  can't walk a real Humanoid. Watch one bot round: bots shouldn't freeze or shuffle oddly after bumping into each other.
- The lighting is judged only with a crude lighting-model mockup (`mockup-lighting-before-after.png`, simple shapes, NOT
  a Roblox screenshot). The change is deliberately small. His real in-game screenshot is the judge (SOP-ART-STYLE).
- Sparks, puffs and glints have never been seen in a real client. Sizes and rates may need a tweak after a look.
