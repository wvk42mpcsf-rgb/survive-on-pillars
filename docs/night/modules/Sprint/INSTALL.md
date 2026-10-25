# SPRINT SYSTEM — install (lane C, Oct 14 2026)
Server-validated sprint: Shift (PC), L3 (controller), SPRINT button (mobile action HUD). Stamina bar for PC/console.
Numbers follow night/GUI-SYSTEM.md 6.13: walk 16 -> **22** while sprinting, bar drains in ~5.5 s of running (18/s),
refills 25/s after 0.8 s, runs dry -> sprint switches OFF (tap again once the bar is back to 20). Standing still never drains.
Sprint never stacks on an item speed boost (Energy Drink etc.): while one runs, sprint adds nothing; it comes back after.

## Files -> where they go (all NEW, nothing replaced)
| File | Instance | Class |
|---|---|---|
| SOPSprint.lua | ReplicatedStorage.SOPSprint | ModuleScript (config + pure stamina rules, shared) |
| SprintServer.lua | ServerScriptService.SprintServer | Script |
| SprintClient.lua | StarterPlayer.StarterPlayerScripts.SprintClient | LocalScript |
| ../Shared/SOPIcons.lua | ReplicatedStorage.SOPIcons | ModuleScript (shared icon ids; also used by the HUD/BP) |

The server creates `ReplicatedStorage.SOPSprintRequest` (RemoteEvent) itself.

## Depends on (unchanged game code)
- ServerScriptService.CombatUtil (the ONE speed system): sprint is the modifier id `"sprint"` (`setMod(hum,"sprint",{mult=1.375})`).
- ServerScriptService.AntiCheat (`isSane`, `rateLimit`), ReplicatedStorage.DeviceProfile (HudScale for the bar, optional).
- Player attributes it reads: `RoundFrozen` (no sprint before GO!), `InRound`. SSS.RoundStateEvent "Intermission".

## Blocked by other systems
Sprint refuses (and switches off) while the player or character has attribute `SprintBlocked` (the raised Shield sets it).

## What the client may send
Only `true`/`false` on SOPSprintRequest (12 per 2 s). Stamina/speed are server-only. Player attributes published by the
server: `SprintOn`, `Sprinting`, `SprintStamina` (0-100 int), `SprintWinded`. The client API for other GUIs:
`_G.SOPSprint.toggle() / set(bool) / isOn() / isActive() / stamina() (0..1) / winded()`, events `.Changed`, `.Exhausted("empty"|"winded")`.

## Shift-lock
StarterPlayer.EnableMouseLockOption is true, so Shift was Roblox shift-lock. SprintClient moves shift-lock to **Ctrl**
(the DevForum-standard runtime change of PlayerModule.CameraModule.MouseLockController.BoundKeys) and sinks Shift.
If Nguyen prefers shift-lock on Shift, set `Config.ShiftLockKeys = nil` and `Config.Keys = {"LeftControl"}`.

## Why the stop is "careful" (read before touching)
CombatUtil restores the WalkSpeed it saw when the first modifier began. RoundSystem (countdown freeze, GO!) and
KitManager.applyKit set WalkSpeed directly. SprintServer.safeStop ends sprint normally only if WalkSpeed is still what sprint
produced; otherwise it drops sprint's bookkeeping without writing a stale speed. The tests replay those exact races.

## Tests (Lune, use the game's real v229 CombatUtil + AntiCheat)
```
cd /home/user/tab/files/game/night/modules
/home/user/tab/work/rbx/lune run Sprint/tests/test_sprint.luau          # 45 checks: rules, server, round-flow races
/home/user/tab/work/rbx/lune run Sprint/tests/test_sprint_client.luau   # 18 checks: keys, shift-lock, FOV, bar, HUD hand-off
```
(they read the v229 dump at /home/user/tab/work/rbx/laneC/src/; re-dump with work/rbx/laneC/dump.luau if the rbxl changes)

## Not play-tested
Network feel (server speed reaches the client after ping, ~0.1 s) and the FOV kick were checked by code + emulator only.
Bots don't sprint (unchanged). Undo: delete the 3 instances.
