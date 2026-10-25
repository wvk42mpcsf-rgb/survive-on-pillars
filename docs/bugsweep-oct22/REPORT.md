# SOP bug sweep, Oct 22 2026 (find + report only, nothing changed)
Checked: live v408 (local copy md5 587bf79a). v409 (task 4126a650: Infinity "9" + Kangaroo white) went live during the sweep; not re-checked here.

1. Chronos hourglass goes off the top of the screen. NOTICEABLE.
   Player sees: at default zoom only the bottom tip of the sky hourglass shows once Chronos lands, so you barely see the sand drain.
   Where: ReplicatedStorage.TemporalStasisConfig lines 46-47 (SKY_RISE = 18, SKY_FORWARD = 10). StarterPlayerScripts.TemporalStasis startSky() lines 1175-1183 pins the apex in the world at cast time.
   Verified: v407 real-client still (chronos-v3/still-5-drain-after-landing-default-zoom.jpg). TemporalStasis is byte-identical in v408.
   Fix: SKY_RISE 18 -> about 11 (changes Poke's +18 number, so needs Nguyen's OK). Not locked.
2. Kangaroo spawns white for a moment. NOTICEABLE.
   Cause: all 8 visible Kangaroo MeshParts in ServerStorage.KitRigs.Kangaroo have a pure white base Color and get their look only from a SurfaceAppearance texture. KitRigs sits in ServerStorage, so a phone can't fetch the texture until KitMorph.equip (lines 60-77) clones the rig into workspace and makes it the character. Until then the base white shows. Tank, Sloth, Swimmer and Chronos skin parts are built the same way.
   Verified: rig data read from the place file, plus the v391 real-client sighting.
   Fix: being done in v409 by task 4126a650 (Kangaroo only). Not locked.
3. Battle Pass text too small on phones. NOTICEABLE. LOCKED (Battle Pass).
   Where: StarterGui.BattlePassUI.BattlePassView lines 53-56 (1000x460 phone layout) plus SopUI computeFit, which scales the whole panel to about 0.60 on an iPhone SE / 14. The smallest labels are 13-16 px in the design (e.g. SEASON chip line 152 = 14, timer line 159 = 15, XP bar line 161 = 16), so they draw at about 8-10 px.
   Index and Blessings panels have some 13 px labels with the same math.
   Verified: computed from the code.
   Fix: raise the phone text sizes (PHONE and N values) by about 40%.
4. Spectate wheel zoom: the v408 fix WORKS. Side effect: the wheel also zooms your own camera. MINOR.
   Player sees: scroll in while spectating, and the next round you spawn in first person.
   Where: StarterGui.SpectateGUI.SpectateController lines 69/109 (CameraType stays Custom, so Roblox's own camera keeps running underneath and also eats the wheel) and lines 146-148.
   Verified: real client, alt SOP_Tester8, 20:58Z. Normal -> zoomed out -> zoomed in (evidence/spectate-wheel-normal-out-in.jpg). After spectating, the next round started in first person (evidence/after-spectate-scroll-firstperson.jpg).
   Fix: catch the wheel with ContextActionService (Sink) only while spectating, or restore the zoom on exit. Not locked.
5. The centre-loot orb is grey, not gold. MINOR.
   Where: ServerScriptService.CenterLootSpawner lines 42 and 113: BrickColor.new("Bright gold"). That isn't a real BrickColor name, so Roblox falls back to a default colour, and the loot item's handle gets repainted that colour too.
   Verified: by reading the code and checking the BrickColor name list. Not seen in a client.
   Fix: BrickColor.new("Gold") or Color3.fromRGB(255,200,0). Not locked.
6. Infinity cooldown "9": NOT reproduced, no cause found. Infinity's server only ever sends 18 (shot) or 4 ("Interrupted!") (InfinitySingularityServer lines 153 and 294). The only sighting is the v391 playtest, seen once. v409 claims a fix.
7. Swimmer "no countdown on its button": not a code bug. Swimmer is passive, so it has no button by design (no KitAbilities entry). Its 5-second pool is the blue bar above the hotbar (KitAbilityUI lines 179-245). It's a bar with no seconds number.

Tests on v408: config 61/0, client mock 120/0, server mock 110/0, collapse 40/0, label 7/0.
Compile: 327 of 339 compile. The other 12 are Seraph Flight scripts that use Luau `const`, which Roblox supports (known).
Type/lint pass over all 339 scripts: nothing else that errors at runtime (the flagged items checked are false positives).
Real client, about 5 min, 2 rounds: 0 game-script errors in the client log. The 3-2-1-GO countdown showed each number.
Not run: smoke/pacing-sim suites (they compare a candidate against live, and there is no candidate). Mobile check limited to the code math above plus the Oct 22 HUD window-size check.
