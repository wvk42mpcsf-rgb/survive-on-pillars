# Infinity "Hollow Singularity": v388 + v389 published, filmed, completed (task f074acb3), Oct 21 2026

## Published (SOP Test place 124238640493920, PRIVATE the whole time)
| Roblox version | internal | when (UTC) | what | md5 (downloaded back == candidate) |
|---|---|---|---|---|
| 388 | v388fix | 16:01 | look fixes: textured violet ribbon trail, see-through pop ring, bigger orbs + corona/rim, violet dome | 5b3c45b8aaabc930802beafdf1676a37 |
| 389 | v389c | 16:18 | own sounds; arm jitter only at max charge; ItemSystem.ProjectileFX:79 fix + Swap Blaster / Freeze Ray bolt glow | a36b1daf61c51d68ddf9399be4d37235 |
Before 388, live was exactly v387 (byte-identical to the local copy). files/game/surviveonpillars-TEST.rbxl == v389 now.
Rollback: surviveonpillars-TEST-pre-v389c.rbxl (= v388), surviveonpillars-TEST-pre-v388.rbxl (= v387), older ones as before.
Backups of new lives: surviveonpillars-TEST-v388backup.rbxl, -v389backup.rbxl. Changelog: files/game/SOP-TEST-CHANGELOG.md.

## v389c changes (3 Sources only vs v388; 11560 = 11560 instances; builder w4/apply_v389c.luau)
1. Sounds (StarterPlayerScripts.InfinitySingularity): made on the box with numpy (synthesized, no outside source), uploaded as Audio, all Approved,
   and granted Use to universe 10770059892 (needed: new audio is private; before the grant the client said "User is not authorized"):
   hum + crackle loop 118305543508361 (vol 0.4, pitch 0.85 -> 1.2 with the charge), merge POP 117128159017374 (0.75), fire whoosh 139513537951840
   (0.85 full / 0.6 tap), impact boom 78001878819830 (0.6 -> 1.0 with charge). Placeholder hum/blast/pow removed; the 2.5 s chord (quieter) and the
   interrupt shatter keep their old ids. Source files: w4/snd/*.wav|ogg.
2. Arm jitter only at max charge (ServerStorage.KitRigs.Infinity.Animate): the ChargeMerge track runs at speed 0 (steady first-frame pose) from
   2.5 s to 4.0 s and at speed 1 (its tremble loop) from the 4.0 s pop. No new animation upload.
3. ReplicatedStorage.ItemSystem.ProjectileFX: line 79 guarded (`d.proj.visual and ...`), so Swap Blaster / Freeze Ray no longer throw
   "Argument 1 missing or nil"; their ball bolts are now Neon with a glow light, sparkles and a coloured trail (REV3 entries).

## Tests (v389c)
smoke_v389c 1428/0 vs v381 (71 locked scripts byte-identical: RoundSystem, WaterDeath, WaterImmune, WaterFX, Shop, DataSaveCore, DataManager,
Battle Pass, purchase/data code); diff vs v388 = exactly the 3 scripts; config 118/0; server mock 46/0; compile OK (client, Animate, ProjectileFX);
VFX props 124/0.

## Real client (Sober, alt SOP_Tester8 only)
- v388: ingame-fixed.mp4 (26 s, silent): full charge -> pop -> fire -> HIT (bot launched), slow-mo, closer merged orb, ribbon trail across the
  pillars, a bot's Black Hole Bomb pulled him mid-charge -> "Interrupted!" + 4 s cooldown, tap shot (18 s cooldown shows). Stills ingame/still-v388-*.jpg.
- v389: ingame-final.mp4 (9.7 s, WITH game audio recorded live from the client): full charge with the hum, pop, whoosh, hit on a bot.
  Still ingame/still-v389-final.jpg. The pop is the strongest match for the pop file in the whole recording (cross-correlation), A/V in sync.
- F9 console on a fresh v389 session after a full charge + hit + Swap Blaster shot: 0 errors, 0 warnings (v387 had 12 ProjectileFX:79 errors).
- The purple vertical line above his head in some frames is the equipped item's aim indicator (gone when the item is unequipped), not Infinity.

## Checked at code level only
- Gamepad: Y hold begins/ends the charge (ignored while a GUI is selected). Phones: SOPActionHUD BlessingButton + KitAbilityUI Q square are hooked
  (touch hold = charge, tap = quick shot through _G.SOPInfinitySingularity.fromButton). Not tested on a real controller or phone.
- The arm-jitter change isn't visible enough at this camera distance to confirm by eye. It compiles and the smoke test checks the logic.

## Honest gaps
- I can't hear: the sounds are checked by levels, by matching the recorded audio against the files, and by 0 load errors, not by a listener. Nguyen should say if any is too loud or quiet (one number each).
- From straight behind (the normal camera) the purple orb sits in front of his chest, so his body mostly hides it. It shows from the side.
- Not tested: controller or phone hardware, other players seeing the sounds (they use the same client code).
