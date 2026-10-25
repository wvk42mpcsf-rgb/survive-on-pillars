# KITS REVIEW v55 — Survive On Pillars (READ-ONLY review of v53/v54 build)
Task 0362486a (helper of sweep f61c99ba), Oct 10 2026. Source: /tmp/sweep/src53 (v53 dump, kit code unchanged in v54) + a Lune read of TEST-v54backup.rbxl (ServerStorage.KitRigs / KitAvatarMeshes).
No Roblox client here: everything below is from reading code. "C" = confirmed in code, "S" = suspected (needs an in-game check).
Line numbers = /tmp/sweep/src53/<file>.lua.

## HEADLINE FACTS
- **Only 2 of 17 kits have an R6 morph** (ServerStorage.KitRigs = Kangaroo, Tank). The other 15 keep the player's own R15 avatar: `KitMorph.equip` returns false when no rig exists (KitMorph.lua ~L39). ServerStorage.KitAvatarMeshes holds meshes for Seraph (4 duplicate `Seraph_Mesh` models) and Berserker (`Berserker_Mesh`) that have no rig yet, so they're the next ones to rig (pipeline: memory/roblox-r6-kit-pipeline.md). The 3 extra Seraph_Mesh copies are dead weight.
- **No ability plays any sound, and almost none have VFX.** There's no Sound, ParticleEmitter or Trail anywhere in KitAbilityHandler/KitAbilityUI. Visible feedback today: Builderman gets a ForceField (Sloth gets nothing), Necromancer's skeleton appears, Keyboard Warrior's keycaps, Web Shooter's rope, Seraph's flight package (own VFX/SFX), and Phoenix gets a 0.6 s PointLight. Kangaroo, Flash, Tank, Hot Potato, Phantom (except vanishing), Judas, Berserker, Infinity and Chronos fire with **zero** VFX/SFX.
- **The ability button on mobile is broken for Web Shooter** and **Judas never gets an aimed target** (the client sends no args), see bugs 1 and 2.
- **Kit "mass" (Tank's "hard to knock off") does nothing against knockback**: every knockback is a BodyVelocity with MaxForce 1e5 (KitAbilityHandler L46-53 `impulse`, BotAI L224/373/386, Necromancer L106-111). A velocity controller with that force cap hits the target speed in milliseconds whatever the mass is. → balance proposal P1.
- Catalog text vs code: 6 kits' descriptions promise something the code doesn't do (table at the end).

## TOP 10 SAFE FIXES (bugs + look-only, ordered by player impact)
1. **Web Shooter can't swing on phones/tablets (C).** KitAbilityUI L329 `btn.MouseButton1Click:Connect(tryUse)` → `tryUse` L303 fires `remote:FireServer()` with no targetPos → server L262 `if typeof(targetPos) ~= "Vector3" then return end` silently drops it (no toast, no cooldown). Touch taps on the world aren't handled either (L340 only handles MouseButton1).
   FIX (KitAbilityUI only): in `tryUse` (L300) add at the top
   `if KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then local vs = cam.ViewportSize; if not tryGrappleAtScreen(vs.X/2, vs.Y*0.42) then showFail("Aim at a surface!") end return end`
   (move the `local cam`/`tryGrappleAtScreen` definitions above `tryUse`, and move `showFail` above too, or forward-declare it). Also in `UIS.InputBegan` add `elseif input.UserInputType == Enum.UserInputType.Touch and not processed and kind == "grapple" then tryGrappleAtScreen(input.Position.X, input.Position.Y)`. And make `tryGrappleAtScreen` call `showFail("Too far!")` when the raycast misses (today a miss just does nothing).
2. **Judas always teleports to the NEAREST target, never the one you aim at (C).** KitAbilityUI L303 `remote:FireServer()` sends no targetUserId; server doJudas L197-218 then falls back to nearest. The catalog says "the enemy you're aiming at".
   FIX (KitAbilityUI `tryUse`): when `KitAbilities[currentKit].kind == "judas"`, raycast from the camera (PC: `UIS:GetMouseLocation()`; touch/console: the screen centre), with `cam:ViewportPointToRay` + `workspace:Raycast(origin, dir*60*1.5, params)` excluding your own character; then `local m = hit and hit.Instance:FindFirstAncestorOfClass("Model"); local p = m and Players:GetPlayerFromCharacter(m)` → `remote:FireServer(p and p.UserId or nil)`. The server already validates range/protection and falls back to nearest (bots aren't Players, so aiming at a bot still uses the fallback: fine).
   LOOK-ONLY add-on: while Judas is equipped and in a round, put a client-side red `Highlight` (OutlineOnly, DepthMode Occluded) on whatever target Judas would pick (aimed, else nearest within 60), refreshed on RenderStepped at ~10 Hz. That's the "target indicator".
3. **Phantom's Phase leaves the face floating and breaks see-through parts (C).** doInvis L81-93 only touches BaseParts: the face Decal, accessories' textures and the overhead name/BillboardGui stay visible, so a floating face gives the Phantom away. And the restore at L90 sets **every** part to Transparency 0, so parts that were meant to be invisible come back as solid blocks. For R15 avatars that's accessory parts with partial transparency; for the Kangaroo/Tank rigs it would be the 6 hidden canonical R6 parts (the rigs have 6 Transparency=1 parts each). That's a real double-body if Phantom ever gets a rig.
   FIX: `local saved = {}` then for each descendant: BasePart (not HRP) → `saved[d] = d.Transparency; d.Transparency = 1`; Decal/Texture → `saved[d] = d.Transparency; d.Transparency = 1`; BillboardGui → `saved[d] = d.Enabled; d.Enabled = false`. Restore from `saved` (`if d.Parent then ...`). Also `char:SetAttribute("Phased", true)` / `nil` at the end (used by fix 4 and the VFX).
4. **Bots still hunt an invisible Phantom (C).** BotAI `getPreferredTarget` L64-94 ignores invisibility. FIX: in the loop at L70, `if fighter.model:GetAttribute("Phased") then continue end`. That's the ability's own description ("phase through danger"), and it only affects bots.
   LOOK-ONLY: so the Phantom player can still see themself, KitAbilityUI (client) watches `Phased` on its own character: on true, set its own parts' `Transparency = 0.7` locally (a client Transparency change doesn't replicate, so others still see nothing); on nil, the server's restore wins. (LocalTransparencyModifier can't help here: it only makes parts MORE transparent.) Plus a purple ghost puff (ParticleEmitter burst, 25 particles, 0.5 s) at the HRP for everyone on start/end (server, fix 6).
5. **Seraph's ability button = "Glide", which probably does nothing; Q = unlimited Flight (S + C).** KitAbilityUI L334: for Seraph, Q goes to the Flight package, but the on-screen button (L329) still fires `glide`. doGlide L95-108 writes `root.AssemblyLinearVelocity` from the server on a client-owned character; Roblox ignores or overwrites server velocity writes on assemblies the client owns (the same reason jump uses a BodyVelocity instance). So on phones the Seraph button does nothing visible (S).
   FIX (minimal, server): replace the loop in doGlide with an instance the owner simulates:
   `local bv = Instance.new("BodyVelocity"); bv.Name = "SeraphGlide"; bv.MaxForce = Vector3.new(0, 4e4, 0); bv.Velocity = Vector3.new(0, -4, 0); bv.P = 2500; bv.Parent = root; Debris:AddItem(bv, def.duration or 4)`.
   CLARITY: set the tooltip for Seraph (KitAbilityUI `refreshKit` L294) to "<b>Fly</b>\nPress Q (hold Jump on mobile) to fly. Button = glide." so the shown name matches what Q does.
6. **One server hook gives every ability a visible cast effect for everybody (look-only).** In KitAbilityHandler, success branch L293 (`if ok and res ~= false then`), add `task.spawn(castFX, kitName, player.Character)` before the FireClient. `castFX` (new local function, ~60 lines, server-side so it replicates) by `def.kind`:
   - jump (Kangaroo): white dust ring at the feet (a Neon cylinder part 1x8x8 → tween to 1x18x18, Transparency 1, 0.35 s) + a short white Trail on the HRP for 0.8 s.
   - speed (Flash yellow 255,220,60 / Berserker red 235,45,45): a Trail between two Attachments on the HRP (±1 stud Y), Lifetime 0.25, for `def.duration` s; Berserker also gets a red `Highlight` (FillTransparency 0.7) for the duration.
   - knock (Tank brown shockwave / Hot Potato orange 255,120,30): a flat Neon ring at the feet tweening to `radius*2` wide in 0.3 s + a fire ParticleEmitter burst (Hot Potato).
   - pull (Infinity): a purple sphere (Neon, 160,80,255) starting at `radius*2` and shrinking to 2 in 0.35 s (implosion) + a swirl ParticleEmitter burst.
   - slow (Chronos): a pale-gold translucent sphere (ForceField material, 255,230,140) growing to `radius*2`, holding 0.3 s, fading; each slowed target gets a pale-blue `Highlight` for `def.duration` (hook in doSlow L160, `Debris:AddItem(hl, dur)`).
   - invis (Phantom): purple puff (see 4). shield (Builderman): already has the ForceField; add a blue `Highlight` OutlineOnly for the duration.
   - judas: a dark-red puff at the departure AND the arrival spot (do it inside doJudas before/after the CFrame set, L215).
   - sloth: see fix 8. raise (Necromancer): a green-black smoke burst where the skeleton spawns (Necromancer L66, after `sk.Parent = workspace`).
   All parts: Anchored, CanCollide/CanTouch/CanQuery false, parented to a `workspace.AbilityFX` folder, `Debris:AddItem(part, 1)`. Particle bursts: `pe.Enabled=false; pe:Emit(n)`. Use only built-in textures (rbxasset://textures/particles/sparkles_main.dds, smoke_main.dds, fire_main.dds), so there's no upload and no new art.
7. **Ability sounds + a button pop (look-only, client).** KitAbilityUI `remote.OnClientEvent` L380: when `duration > 0` (success) → `SoundManager:playSFX("Whoosh")` for jump/speed/judas/grapple/invis/glide, `"Hit"` for knock/pull, `"Rare"` for slow/raise/shield/sloth; then a squish tween on `btn` (UIScale 1 → 0.88 → 1, 0.12 s + 0.18 s Back). On a fail (`failMsg`) → `"Beep"`. SoundManager is already required by other client scripts (ItemUsedEffects); require it with `pcall`. Owner-only sound; others see fix 6's VFX. (For everyone-heard sounds, castFX can parent a `Sound` with the same ids to the HRP and `Debris` it, PlayOnRemove style.)
8. **Sloth's "Hibernate" has no visual at all, and its descriptions say 10 s while it lasts 6 s (C).** doSloth L169-195 only anchors + PlatformStand; the player just freezes upright, so nobody can tell they're immune. Catalog text "can't move for 10s" / "frozen in place for 10s": BlessingCatalog L29, BlessingsView L53, RollView L52 (+ the legacy/V36-38 copies), vs KitAbilities Sloth `duration = 6` (and the fallback `def.duration or 10` at L174).
   FIX text: change the three live descriptions to "... can't move for 6s." (text only; the 6 s duration stays).
   LOOK-ONLY: in doSloth, add a BillboardGui "💤" over the head (Size 3x3 studs, StudsOffset 0,3,0, a slow bob tween) + a soft blue `Highlight` (FillTransparency 0.6), both destroyed in `release()`. Don't tilt the body (changing the anchored CFrame changes the hitbox: ask first).
9. **Necromancer: charges are invisible and skeletons outlive their owner (C).** The `SkeletonCharges` attribute (Necromancer L139-150) is never shown, so "Can't raise right now!" is a mystery. FIX (look-only): in KitAbilityUI add a small badge TextLabel on `btn` (bottom-left, FredokaOne 14, white with ink stroke) bound to `pl:GetAttributeChangedSignal("SkeletonCharges")`, visible only when `currentKit == "Necromancer"`, text "x"..n, greyed at 0.
   BUG: the skeleton loop L85 keeps running after the Necromancer is eliminated (only the 60 s life or Intermission ends it), so skeletons keep shoving people for a dead owner. FIX: at the top of the loop add `if not player.Parent or not player:GetAttribute("InRound") then break end`.
10. **Phoenix revive is nearly invisible (look-only), and its fling probably doesn't apply (S).** PassiveKits `revive` L32-55: a 0.6 s PointLight is the only feedback, and `hrp.AssemblyLinearVelocity = (0,130,0)` (L47) is a server velocity write on a client-owned character (S: no fling; the teleport at L41/45 still works, so the revive itself works).
    FIX: replace L47 with the same pattern as Kangaroo: `local bv = Instance.new("BodyVelocity"); bv.MaxForce = Vector3.new(0,1e5,0); bv.Velocity = Vector3.new(0, 60, 0); bv.Parent = hrp; Debris:AddItem(bv, 0.25)` (a short, gentle pop up; the target height is unchanged). LOOK-ONLY: a fire ParticleEmitter burst (orange→red ColorSequence, 40 particles, speed 12-20, upward) + an orange Trail on the HRP for 1.5 s + the PointLight extended to 1.2 s with a brightness tween; also `player:SetAttribute("PhoenixUsed", true)` there (cleared in the RoundStart handler L77-79) so the HUD can show a "🔥 Revive ready / used" chip for Phoenix players (KitAbilityUI, same style as the air bar).

Also safe, smaller:
- Passive kits have no on-screen hint (Swimmer, Keyboard Warrior, Phoenix have no button: `refreshKit` L297 hides it). Add a small non-clickable chip in the button's spot: "🌊 Water meter", "⌨️ Air walk: auto when falling", "🔥 Revive ready".
- Dead code worth noting, not urgent: KitAbilityUI L252-262 recolours the button for Keyboard Warrior's toggle, but KW has no KitAbilities entry, so the button is hidden and the code never runs. KitAbilityHandler `doBuff`/`doBlink` and the `def.toggle`/`airwalk` branch (L265-275) are unused.

## PROPOSALS NEEDING HIS OK (kid-readable, one line each)
P1. Make Tank actually heavy: knockback pushes Tank about 35% less (today being heavy does nothing). Code: in `impulse`, scale the velocity by `1/sqrt(targetMass)` for mass > 1 only.
P2. Swimmer's water time: 4 s per round → 8 s (4 s barely saves you once; it's a RARE kit).
P3. Berserker's Rage = the same as Flash's Dash (+70 vs +60 speed, 3 s). Make it match "stronger when close to defeat": +40 speed plus "can't be knocked back" for 3 s, or more speed the lower your health.
P4. Chronos (CELESTIAL) is weaker than Seraph: Time Warp slows to 40% for 4 s. Make it a real freeze for 1 s, then slow for 3 s (its description already says "freeze").
P5. Necromancer: bots dying should also give a skeleton charge (today only real players' deaths count, so in bot rounds you barely get any). Code: hook `Humanoid.Died` on Workspace.Bots children too.
P6. Judas: if "behind them" is empty air, land on top of them instead of falling off the pillar (raycast down at the landing spot; else `troot.CFrame * CFrame.new(0, 4, 0)`).
P7. Seraph's flight has no time limit (fly for the whole round). Give it a flight meter like Keyboard Warrior's (e.g. 6 s, refills on the ground) so other kits can still win.
P8. Make the descriptions match what the kits really do (text only, but it's his game's voice): Hot Potato = "Heat Wave: blast everyone nearby back", Infinity = "Void Pull: yank nearby players toward you", Builderman = "Fortify: 4 s shield", Sloth "6s", Tank (after P1). Or, bigger: give Hot Potato a real "pass the bomb" mechanic and Builderman a "build a block under you" ability.

## PER-KIT TABLE (what the code does today)
Base stats: walk 16 + bonus, jump 50 + bonus (KitManager L22-52). Mass = root density (ignored by knockback, see P1). All abilities: Q / button, server-checked cooldown, refunded on fail (v44).

| Kit (rarity) | Morph | Stats (walk/jump/mass) | Ability (KitAbilities) | Numbers | VFX/SFX today |
|---|---|---|---|---|---|
| Kangaroo (C) | R6 rig ✅ | +2 / +25 / 0.7 | Super Jump (jump) | BodyVelocity Y 175 for 0.4 s, cd 10 | none |
| Flash (C) | none | +9 / 0 / 0.55 | Dash (speed) | +60 walk for 3 s, cd 9 | none |
| Tank (C) | R6 rig ✅ | -3 / -4 / 2.2 | Ground Pound (knock) | r 18, 70 out + 35 up, cd 16 | none |
| Swimmer (R) | none | +3 / +6 / 0.9 | passive water meter | 4 s/round, swim 3x (WaterDeath L36), no refill | meter bar, underwater FX |
| Hot Potato (R) | none | +1 / +4 / 1.3 | Heat Wave (knock) | r 22, 60 out + 35 up, cd 14 | none |
| Sloth (R) | none | +2 / +5 / 0.9 | Hibernate (sloth) | anchored + immune 6 s, cd 25 | none |
| Phantom (E) | none | +5 / +8 / 0.6 | Phase (invis) | parts invisible 3 s, cd 18 | vanish only (face stays, bug 3) |
| Web Shooter (E) | none | +4 / +16 / 0.7 | Web Swing (grapple) | range 160 (min 4), cd 4, client swing | rope (grappleMain) |
| Builderman (E) | none | +1 / +7 / 0.95 | Fortify (shield) | SOPShield ForceField 4 s, cd 20 | ForceField |
| Keyboard Warrior (L) | none | +3 / +8 / 0.85 | passive Air Walk | meter 4 s, drain 1/s, regen 0.6/s, auto when vy < -2 | keycap field + meter |
| Phoenix (L) | none | +4 / +10 / 0.8 | passive revive | once/round: teleport to last ground +10 (or +20 up), velocity 130 (S) | PointLight 0.6 s |
| Judas (L) | none | +4 / +8 / 0.7 | Betrayal (judas) | tp 3.5 behind target within 60, cd 14 (aim not sent, bug 2) | none |
| Berserker (M) | none (mesh exists) | +3 / +6 / 1.15 | Rage (speed) | +70 walk for 3 s, cd 14 | none |
| Infinity (M) | none | +2 / +12 / 0.7 | Void Pull (pull) | r 26, 55 toward you (no lift), cd 15 | none |
| Necromancer (M) | none | +2 / +8 / 0.85 | Raise Dead (raise) | 2 charges/round, +1 per player death (max 8), max 10 alive, 60 s life, aggro 35, hit 38+14 up every 1.5 s, walk 10, cd 20 | skeleton itself |
| Seraph (Cel) | none (mesh x4 exists) | +7 / +26 / 0.5 | Q = Flight (unlimited); button = Glide (Y vel clamp -2, 4 s, cd 15, S: no effect) | | flight package VFX/SFX |
| Chronos (Cel) | none | +6 / +18 / 0.55 | Time Warp (slow) | r 26, others at 40% speed (min 6) for 4 s, cd 18 | none |

Roll weights (KitHandler L55-76, unchanged, for reference): Common 20 each, Rare 10, Epic 5, Legendary 2, Mythical 0.5, Celestial 0.3 (total 113.1 → each Celestial ≈ 0.27% before luck). Client RollView copies match (0.3 for Chronos).

## PER-KIT NOTES (beyond the top 10)
- **Kangaroo**: fine mechanically. Polish: dust ring + whoosh (fix 6/7); Animate script exists in the rig.
- **Flash**: identical mechanic to Berserker (P3). Polish: yellow speed trail + a client FOV punch (cam.FieldOfView 70→80 over the dash, tween back), done in KitAbilityUI on success.
- **Tank**: "nearly impossible to knock off" is false today (P1). Polish: shockwave ring + camera shake for the caster only.
- **Swimmer**: works (WaterImmune + WaterDeath). P2. Polish: bubble trail while the meter drains.
- **Hot Potato**: the description talks about passing heat; the code is a knockback blast (P8). Polish: orange ring + fire burst.
- **Sloth**: also drowns in water although KitAbilities says "immune to everything" (WaterDeath never checks SlothImmune). Fix the text to "immune to knockback & freezes" (text) rather than the code.
- **Phantom**: bugs 3 and 4. The ability doesn't make you pass through things ("phase"); it's invisibility only.
- **Web Shooter**: bug 1. Polish: a "thwip" (Whoosh) on attach; a crosshair dot at the aim point on mobile while equipped.
- **Builderman**: works (v44 shield). Text mismatch (P8).
- **Keyboard Warrior**: works. The keycaps are server parts animated on the server Heartbeat (S: they may look laggy at high ping; moving them client-side is a bigger job). Polish: a quiet key-click on each press (owner only).
- **Phoenix**: fix 10. Phoenix has no button, so the "revive ready" chip matters.
- **Judas**: bug 2, P6.
- **Berserker**: P3. A mesh exists in KitAvatarMeshes → next rig candidate.
- **Infinity**: no upward lift, so pulled players slide along the pillar top; that's fine. Polish: implosion sphere.
- **Necromancer**: fix 9; P5. Skeletons are parented to workspace (L66), not Workspace.Bots, so no ability or item can target them; only water/the 60 s timer removes them (by design? note it).
- **Seraph**: fix 5, P7. Flight works in the lobby too (Flight.lua L589-595 checks only CurrentKit, not InRound). Harmless, but fine to gate with `and _LocalPlayer:GetAttribute("InRound")` if he wants (gameplay → ask). The Flight scripts fail our offline compile only because of the newer `const` keyword (Roblox accepts it).
- **Chronos**: P4. Polish: gold time bubble + blue highlight on slowed targets + a client ColorCorrection tint (Saturation -0.4) for whoever is slowed (client listens to its own Humanoid `SOP_SpeedMods` attribute change + WalkSpeed drop, or the server sets `hum:SetAttribute("Slowed", true)` in doSlow).

## CLIENT/SERVER + CATALOG MISMATCHES
- Cooldown shown vs real: same source (server sends `def.cooldown` on success, 0 on fail) ✅. One gap: an invalid Web Shooter tap returns before dispatch (L262), so no fail toast (bug 1).
- Judas aim: the client never sends a target (bug 2).
- Seraph: button = Glide, Q = Flight, tooltip says Glide (fix 5).
- Descriptions that don't match the code: Sloth 10s vs 6s (C, 3 live files); Tank "nearly impossible to knock off" (mass ignored); Hot Potato "pass the heat" (it's a knockback); Builderman "builds" (it's a shield); Infinity "power never runs out" (it's a pull); Berserker "stronger the closer to defeat" (flat speed); Chronos "freeze" (40% slow); Sloth "immune to everything" (still drowns). BlessingCatalog L24-40, BlessingsView L47-63, RollView L45-63 carry the same texts (keep all 3 in sync).
- Necromancer desc "one more rises for every death": bots' deaths don't count (P5).

## QUICK WINS RANKED (effort → impact)
1. Bug 1 Web Shooter mobile (≈15 lines, client) 2. Bug 2 Judas aim (≈15 lines, client) 3. Fix 6 castFX hook (≈60 lines, server, one place) 4. Fix 7 sounds + button squish (≈15 lines) 5. Bugs 3+4 Phantom (≈20 lines) 6. Sloth text + 💤 (≈15 lines) 7. Necro charge badge + skeleton owner check (≈15 lines) 8. Phoenix VFX + ready chip (≈30 lines) 9. Seraph glide BodyVelocity + tooltip (≈8 lines) 10. Passive-kit chips (≈25 lines).
Verify with the offline harness: Lune-run KitAbilityHandler with srvmock to check castFX creates/destroys parts; the UI harness for the badge/chip positions at phone/notch/iPad/PC (badge must not overlap the Q keycap at the top-right).

## COMBINED PROPOSALS NEEDING NGUYEN'S OK (sweep worker f61c99ba, after v55–v59 shipped)
Kits (from above): P1 Tank really heavy (35% less knockback) · P2 Swimmer water time 4 s -> 8 s · P3 Berserker Rage different from Flash's dash
(e.g. +40 speed + no knockback 3 s) · P4 Chronos = 1 s freeze then 3 s slow · P5 Necromancer charge from bot deaths too · P6 Judas lands on top if
"behind" is empty air · P7 Seraph flight meter (6 s, refills on ground) · P8 descriptions that match the code (Hot Potato, Infinity, Builderman, Tank).
Server/economy (from BUG-SWEEP-v55.md): S1 close the coin route for the 4 Robux passes (exploit clients can buy VIP etc. for coins via the legacy
ShopPurchase remote) · S2 count bot knockouts for Eliminations / +50 coins / the "Knock 3" quest · S3 items single-use or capped (≈36 pile up per round)
· S4 items can't be dropped (CanBeDropped false).
Suspected, needs an in-game look: Phoenix revive fling (server velocity write likely ignored; the teleport-back works).
Also only Kangaroo + Tank have R6 morph rigs; the other 15 kits keep the player's own avatar (Seraph + Berserker meshes exist, next to rig).
