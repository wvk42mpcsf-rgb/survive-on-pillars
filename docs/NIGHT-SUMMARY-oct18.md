# SOP Test — night of Oct 17 → 18, 2026 (overnight lanes, Tab)

Game: "Survive On Pillars", SOP Test only (universe 10770059892, place 124238640493920). Every version below is PRIVATE (Open Cloud GET after the last publish: visibility PRIVATE). Live now: Roblox version 320. Nothing was released or made public; no gameplay numbers, knock/hit/cooldown, server cap, purchases, gamepass or DataStore changed; RoundSystem / WaterDeath / WaterImmune stayed byte-identical in every gate (rise SAME, killplane SAME).

NOT checked in the real Roblox app: the test account (SOP_Tester8) could not sign in on the new machine (wrong-password answer in the app, then a captcha on web; one careful retry only). Everything below was checked in the emulator test harness + the live cloud server (which runs no client scripts) only.

Every version also has its own backup file: files/game/surviveonpillars-TEST-v<N>backup.rbxl. To undo one version, publish the backup of the version before it.

## v313 — calmer water (his "water is too much")
- Player sees: the sea is a softer, deeper teal instead of neon cyan; the light webs and foam are much fainter; smaller, rarer pillar ripples; fewer sprays and smaller splashes; quieter splash/rumble; while the water rises the screen barely blurs and the red warning is a soft glow at the edges (no full-screen red flashing).
- Gate GATECHECK OK; live smoke 0 errors. Switch: SOP_CalmWater (off = the exact old water). Undo: publish -v312backup.

## v314 — seagulls + leaping fish
- Player sees: 3 seagulls circling high over the arena; now and then a fish (sometimes 2-3) leaps out of the calm sea with a small silent splash. No fish while the water rises. Nothing can be hit or clicked.
- Gate GATECHECK OK; live smoke 0 errors. Switch: SOP_SeaLife. Undo: publish -v313backup.

## v315 — rainbow after a flood
- Player sees: after a round where the water rose, a soft rainbow fades in over the sea for ~25 s, then fades out; hidden when the next round starts.
- Gate GATECHECK OK; live smoke 0 errors. Switch: SOP_AfterFlood. Undo: publish -v314backup.
- (v320 below fixes where it stands: in v315 it was behind and under the lobby, so nobody would have seen it.)

## v316 — BAG FULL fix (7-slot hotbar)
- Player sees: with the Sword + a full bag of 6 items, all 7 show on the hotbar (keys 1-7); before, the 6th item hid behind the "^" button next to "BAG FULL".
- Gate GATECHECK OK; live smoke 0 errors. No switch (bug fix). Undo: publish -v315backup.

## v317 — one on/off switch per new look
- Player sees: nothing new. For Nguyen: in Studio, click ReplicatedStorage and untick SOP_CalmWater / SOP_SeaLife / SOP_AfterFlood, publish; applies from the next server.
- Gate GATECHECK OK; live smoke 0 errors. Undo: publish -v316backup.

## v318 — phone buttons keep clear of the 7-slot hotbar
- Player sees (phones): the ITEM / BLESSING / SPRINT buttons no longer sit where the new 7th slot appears and no longer jump when the bag fills. On the smallest phones (iPhone SE size) the ITEM button is a bit smaller (50 px) to fit.
- Gate GATECHECK OK; live smoke 0 errors. No switch. Undo: publish -v317backup.

## v319 — controller hint box keeps clear of the 7-slot hotbar
- Player sees (only with a game controller): the dark "X Use <item>" box bottom-left no longer runs under the first hotbar slots on a small PC window (800x600) or on console at 720p with Big hotbar; it gets narrower, or sits just above the bar. Big screens unchanged.
- Gate GATECHECK OK (new test, 19 screen/size combos); live smoke 0 errors. No switch. Undo: publish -v318backup.

## v320 — the rainbow stands where players can see it
- Player sees: after a round where the water rose, the rainbow now appears right in front of them in the lobby (where everyone is sent at round end): a big soft arch over the sea, its top above the leaderboards, its feet at the screen edges. In v315 it stood behind the lobby and below its floor, so in the default view nobody saw it (emulator: 0 of 111 points on screen; now 111 of 111 on screen, 73 not hidden).
- Gate GATECHECK OK; live smoke 0 errors. Switch: SOP_AfterFlood (same as v315). Undo: publish -v319backup.

## Pictures (all clearly labelled; none is a real screenshot of the new versions)
- files/game/mockups/night-oct18/water-before-real-after-simulated.jpg — water BEFORE = real Roblox app screenshot (Oct 17); AFTER = the same frame recoloured from the v313 water settings (simulated, not a real screenshot).
- files/game/mockups/night-oct18/rainbow-and-sealife-mockup.jpg — rainbow as seen from the lobby (v320 placement) + seagulls/fish during a round, drawn on real game frames from the scripts' numbers; the gull/fish zooms are emulator renders of the scripts' real parts.
- files/game/mockups/v319/controller-hints-vs-7-slots-emulator.png — v319 diagram from emulator positions.
- Earlier tonight: files/game/mockups/v316/bagfull-before-real-after-mock.png (v316), files/game/mockups/v318/phone-buttons-vs-7-slots-emulator.png (v318), files/game/mockups/v315-rainbow-mock.png (v315, old placement), files/game/mockups/v314/sealife-fish-preview-emulator.png (v314).

## Not done / open
- Real-app check of everything tonight (sign-in blocked on the new machine).
- Audit leftovers are clutter only (old Removed folders, unused ReplicatedFirst.HUD icons, old AI-note scripts) or need Nguyen's OK (kill streaks/bounty, locked Shop/Battle Pass copies); no more evidenced bugs found, so the lane stopped instead of inventing changes.
