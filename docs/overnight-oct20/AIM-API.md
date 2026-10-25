# AIM-API.md — the v359 aim system (for the item batches / Part C)
Written by the aim-rework worker (c9b200f2), Oct 20 2026. Live from v359 (after its publish). Source of truth: the scripts below.

## Where things live (all client-side, ReplicatedStorage.ItemSystem unless noted)
- **AimCore** (ModuleScript): `AimCore.CONFIG` = every aim/assist number in ONE table; pure maths; `AimCore.INDICATORS` (per item id) and
  `AimCore.indicatorFor(id, def)` -> spec `{type, width, core, radius, length, angle, color, fullColor}`.
- **AimCamera** (ModuleScript): slowdown-only aim assist + smooth look. ItemClient binds it at `RenderPriority.Camera + 1` ("SOPAimAssist").
  Active only while a charge/throw item is being DRAWN, on touch / controller / PC shift lock (free PC mouse = off), camera Custom, not in a Belly Flop.
- **AimIndicators** (ModuleScript): draws an indicator from a spec: `AimIndicators.draw(spec, d)` / `AimIndicators.hide()`. Local only (under the camera).
- **AimController**: per-item draw (`AimController.new(def, getOrigin, id)`, `:begin()`, `:update()`, `:release()` -> origin, dir, charge, `:cancel()`).
  No snap any more (`assistTarget` removed). `AimController.screenPoint()` = centre on touch/pad/shift lock, mouse cursor on PC. `castParams()` kept.
- **AimInput**: touch/pad input. Touch: hold ITEM button = draw + drag that thumb to aim; hold a finger on the world 0.12 s = draw; tap = quick shot at the crosshair; drag = camera only. R2 = draw/fire.
- **StarterPlayerScripts.ItemClient**: wiring (creates AimInput + AimCamera, crosshair dot+ticks only while drawing from the centre; tint = assist weight).

## Adding / changing an item's aim indicator (data only)
Either add an entry to `AimCore.INDICATORS[ItemId]` or put `aim = { type = ..., ... }` on the item's def in ItemDefs.
Types: `line` (long thin), `thickline`, `shortfat` (short wide bar on the ground, `length`), `arc` (band + hit circle), `lob` (lob arc + landing circle),
`cone` (`angle` full degrees, `length` studs), `ring` (circle around you, `radius`), `dash` (bar to `d.dashLen` + landing circle), `path` (Boomerang segments, AimController),
`target` (no world shape; ItemClient's Highlight).
Params can name the item's own numbers so the shape is always the real size: `radius = "blastRadius"` / `"pullRadius"` (proj fields), `"place.radius"`, `length = "range"`, `angle = "coneDeg2"` (2 x coneDeg). Numbers work too.
Charge/throw items get their indicator drawn automatically while drawing (curve types use the real Ballistics flight). For non-charge items (lab melee, target items),
call `AimIndicators.draw(AimCore.indicatorFor(id, def), { ground = feetPos, look = flatUnitLook, dashLen = n })` each frame from that item's client while it should show, and `AimIndicators.hide()` after.
Look: see-through white band + brighter core, soft white circle with bright rim (the Tank Belly Flop look Nguyen approved), gold at full charge.

## Aim assist numbers (AimCore.CONFIG, from AIM-RESEARCH.md)
| | controller | touch | PC mouse |
|---|---|---|---|
| slowdown at the target (turn speed x (1 - s)) | 0.40 | 0.35 | 0 |
| window: full within body edge + 2.5 deg, fades to 0 at + 7 deg | same | same | - |
| aim speed while drawing | 0.70 | 0.65 | 0.85 (shift lock only) |
| touch smoothing | - | 50 ms low-pass | - |
Ramp in 0.12 s / out 0.20 s; turning AWAY gets half the slowdown; never below 50% speed; range 170 (fades from 130); none under 6 studs; body radius 1.5, chest = root + 0.6.
Ignored: yourself, teammates (Team), dead, not InRound, behind walls (raycast LOS, cached 0.1 s). Bots count.
It only ever SCALES the player's own turn: no input = no movement (tested). No tracking/magnetism/centering.
ITEM-button drag: 0.30 / 0.24 deg per px, 1.5 px dead zone, 120 px spike reject, 0.8x slow (<300 px/s) to 1.15x fast (>1500 px/s).

## Tests
`/home/user/tab/tasks/c9b200f2-eee9-4334-b60e-280c63b39282/w/test_v359_aim.luau <srcdir>/` (runs in the gate suite as V359AIM, replacing the old v196 finger-aim harness).
If you add an indicator type, add it to `AimCore.TYPES` and AimIndicators.draw; the test draws every type.
