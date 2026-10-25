# SWIMMER WATER DASH STATE (task 08451e8e)
- 14:17Z start. Live v427 (md5 f106fe8d = local surviveonpillars-TEST.rbxl). Script dump /tmp/sd_dump.
- Facts: WaterDeath (LOCKED) pins a Swimmer with meter at y -6.5..-3.5 every 0.1 s (CFrame.new, wipes rotation) while root.Y<1 -> can't jump out.
  Meter 5 s/round (WaterImmune). Pillar tops y~143.4 (outer, capital box 48.5, centre y128), middle 163; sea surface ~0. Rising water: KillPlane.Y = waterY+1 (RoundSystem pins swimmer at waterY+2).
  Swimmer Animate (KitRigs.Swimmer.Animate, NOT locked) holds her root in band/level each PostSimulation on her client -> must skip while dashing.
  Swimmer has no KitAbilities entry (passive). Adding one = locked KitAbilityUI/SOPActionHUD show the button automatically; hook UseKitAbility like BerserkerRageServer (send failMsg=true to skip SOPKitSoundFeel cast).
- Plan: KitAbilities.Swimmer kind waterdash cd 14; SSS.SwimmerDashServer (AlignPosition server-owned flight, swirl 0.5 s underwater + corkscrew roll + spiral trail, breach + geyser launch onto pillar in aim cone);
  StarterPlayerScripts.SwimmerDashClient (aim vector, jump-in-water -> hop, FOV kick); Animate patch; 3 new anims (anim pipeline from berserker/w/anim).
- Real client / publish: WAIT for /home/user/tab/files/game/fixpass-oct23/DONE.txt.
- 14:40Z DONE.txt seen; live = v428 (md5 f195ed27). Anims uploaded+Approved: anim/anim_ids.json (Swirl 81938794010048, Rise 139700679521805, Flip 138891659481862, Hop 119089965285804).
- src/SwimmerDashServer.lua + SwimmerDashClient.lua; apply_swimmerdash.luau <base> <out> src (string patches KitAbilities + Swimmer Animate; rollback folder ServerStorage.SOPswimmerdash_Removed).
- tests: test_sd_server.luau src -> 118/0 (mock); cl_plan.luau (cloud v428, real arena) 909/909 targeted landings on top + block-swept paths clear, 0 wrong target.
- 14:43Z v429 published (md5 1e031ace, PRIVATE, back identical); rollback pre-v429. alt -> Swimmer (alt_backup.json). real client run sd429a (16 min) started
- 15:00Z v430 published (SwimmerDashServer polish + nearest-pillar fallback), md5 bca1f9bb; rollback pre-v430 (=v429). mock 124/0, cloud 1248/1248.
- 15:09Z v431 published (diagnostic line per dash in the client log: [SwimmerDash] result=...). rollback pre-v431 (=v430)
- 15:26Z v432 published (hop: 3 input doors + refusal reasons in client log). rollback pre-v432 (=v431). sd431b real client: 10/10 dashes landed
- 15:38Z sd432a: 5/5 dashes landed, 3/3 hops ok. Alt restored to Berserker. Changelog v429-v432 appended. DONE pending report.
