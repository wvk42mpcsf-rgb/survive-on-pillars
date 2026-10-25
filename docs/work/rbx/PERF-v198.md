# PERF v198 (worker b466771e, Oct 12 2026; Nguyen 4:15 PM "make it load + run smoother on ipad/phones")

## Audit (v197 file)
- Already fine: StreamingEnabled ON (min 64 / target 1024, PauseOutsideLoadedArea); Lighting GlobalShadows OFF (ShadowMap tech) so
  CastShadow costs nothing; 26 PointLights, none cast shadows; 13 particle emitters (pillar sparkles, 32.5 particles/s total);
  0 unanchored parts in Workspace; remote traffic already trimmed in v74 (water % sent on change); no per-frame server remotes.
- REAL COST 1 (load): replicated-to-client content was 3,529 KB, and 2,463 KB of it was ReplicatedStorage.ItemSystem.Assets:
  479 item visual meshes each carrying a ~12 KB collision hull (PhysicalConfigData) although they never collide, raycast or touch.
  The same hulls rode every held item tool (1,938 meshes in ServerStorage.Items), re-sent to every client each time an item is
  handed out (every 10 s per player/bot) or equipped.
- REAL COST 2 (load): 10 huge arena-barrier SurfaceGuis (BarrierSigns/BarrierFlash) held 654 tiled ImageLabels that every client
  downloaded and then switched OFF at runtime (BarrierProximity draws its own small patch since v42).
- Per-frame client work: ItemClient walked every player's + bot's children every frame looking for bows/slingshots (~13 chars x
  ~25 children); BackpackUI re-wrote every hotbar slot every frame; UnderwaterEffect re-wrote blur + colour-correction
  properties every frame even when nothing changed.

## Changes (no gameplay change; same look)
1. Item meshes: CollisionFidelity Box + no hull data (apply_v198_perf.luau; apply_items.luau now does it for future builds).
2. Barrier SurfaceGuis shipped disabled and empty (shells kept).
3. ItemClient bow/slingshot holder search 60/s -> 5/s (own character still every frame); only holders updated per frame.
4. BackpackUI slot overlays 60/s -> 30/s.
5. UnderwaterEffect: every frame -> 10/s, and the effects are only written when the state changes (off/under/drowning).
6. (v197 follow-up) Lunchbox tint colour blue -> red to match the model.

## Numbers (before v197 -> after v198, measured on the files with Lune)
- Replicated to each client at join (Workspace + ReplicatedStorage + ReplicatedFirst + StarterGui + StarterPlayer + Lighting,
  terrain excluded): 3,529 KB -> 1,118 KB (-68%). ReplicatedStorage 2,698 KB -> 291 KB.
- Workspace instances: 1,143 -> 489. ImageLabels in Workspace: 644 -> ~0 from the barrier signs (leaderboard boards unchanged).
- Place file: 12.2 MB -> 3.2 MB. Hull data removed: 479 asset meshes (5.4 MB raw) + 1,938 tool meshes (19.1 MB raw).
- Per-frame: bow-holder child checks ~330/frame -> ~27/frame (own char) + a full scan 5x/s; slot refresh 60 -> 30 per second;
  underwater property writes ~8/frame (~480/s) -> only on change (checks 10/s).
- Client scripts: 208 scripts, 2.3 MB source, compile ~147 ms on this box (desktop CPU; unchanged by design).

## Not changed (documented, riskier)
- ~22 loose LocalScripts directly in StarterGui (FontEnforcer, DamageNumbers, RoundUILocalScript, ControlSystem...) are re-cloned
  and re-run on EVERY respawn (deaths are constant in this game) -> a hitch per respawn on slow devices. Moving them into a
  ScreenGui with ResetOnSpawn=false needs each script checked for character assumptions.
- The rising water fills a 724 x 724 stud terrain slab per 4-stud step (RoundSystem fillWaterTo): ~32k voxels re-meshed on every
  client per step. Shrinking it changes how far out the water reaches (a look change), so left as is.
- Bloom + SunRays + ColorCorrection + Atmosphere post effects kept (the look); Roblox already scales them down on low graphics.
- Needs a real iPad check: join time, respawn hitch, and the water rise.
