# Tooling research — Oct 20, 2026 (worker cf9a2b41)
Goal: make Tab's Roblox dev/testing for "Survive On Pillars" (SOP Test) faster and better on a GPU-less Linux box (4 CPU, 8 GB, ~3.4 GB disk free).
Tags: [VERIFIED] = checked by me today on this box/web; [UNVERIFIED] = read, not tried.

## PART A — browser cloud Roblox, live test (22:51–23:00Z, $0, nothing bought)
- now.gg Roblox: https://now.gg/apps/roblox-corporation/5349/roblox.html REDIRECTS to now.gg home (twice, fresh sessions; also via the site's own link with its ng_ tracking params). Roblox-hosted "mini game" pages (e.g. https://now.gg/apps/mini-games-rb/19905/Brookhaven.html) show "An unexpected error has occurred — try these top-performing games instead" and route to non-Roblox H5 games. No Roblox login screen was ever reached → the SOP_Tester8 password was never fetched or typed. [VERIFIED]
  Possibly an IP/region gate against our browser's exit (not proven); the TikTok clips Nguyen sees are this site on home networks. [UNVERIFIED]
- CloudMoon (web.cloudmoonapp.com/game/com.roblox.client/): page loads, Play opens a CloudMoon account wall (Google / Apple / email sign-up) before any Roblox app. Free tier is 30 min/day with ads (store reviews). Not pursued: would need a Tab-owned account and would mean typing the alt's Roblox password into a third party's remote Android phone. [VERIFIED to the account wall; limits UNVERIFIED]
- easyfun.gg: 403 to a plain fetch; not tried in the browser.
- Verdict: no browser cloud route to our private place today. Time-to-in-game: n/a (never in game).
- Note for next time: now.gg pages are so ad-heavy that re-attaching a browser step to a session with it loaded times out (context.active_page); do the whole flow in one step on a fresh session, goto with domcontentloaded.

## PART B — ranked (top 8)
1. BUILD A "KIT VIEWER" PLACE (our own, no new tool) — biggest win.
   What: a second PRIVATE place in universe 10770059892 (or a new private universe) that contains only: the kit rigs from ServerStorage on a slow turntable, fixed front/side/3-4 cameras, a label, and a loop idle→walk→hop→super jump; gray sky; no RoundSystem, no water, no streaming, no items. Join with the deep link as the alt → the shot is there.
   Why it fixes the 10 min: NOTES.md says a deep-link cookie join reaches the game in ~35–45 s; the time goes to the 1-in-3 Sober start-up death, waiting for the round (15–30 s), the pillar teleport + streaming pause, rolling/equipping the right kit, the ~110 s usable window after join, and camera fiddling. A viewer place removes all of that: same ~40 s join, then a clean deterministic frame every time; a 30-fps clip is just the recorder running.
   Also: Nguyen can open it on his phone and look at any kit from any angle himself (ties into "I'll test it myself").
   Runs here: yes (Lune builds the .rbxl, Open Cloud publishes to the 2nd placeId; same pipeline). Effort ~1–2 h once. Needs: a placeId — Nguyen creates "SOP Viewer" under the experience on create.roblox.com (Places → Create place, ~1 min) or we make a new universe from the alt (Creator Hub) [creating a place purely via Open Cloud: UNVERIFIED]. Keep it PRIVATE; it's dev-only, not shipped in the game.
2. SOBER FASTFLAGS (allowlisted since Sep 2025) — 5-minute change in ~/.var/app/org.vinegarhq.Sober/config/sober/config.json "fflags" (ours still only has FFlagExample):
   DFIntDebugFRMQualityLevelOverride=1 (force lowest quality), DFFlagDebugPauseVoxelizer=true (no voxel lighting), FIntFRMMaxGrassDistance=0, FFlagDebugSkyGray=true (flat gray sky = cleaner crops), DFFlagTextureQualityOverrideEnabled=true + DFIntTextureQualityOverride=1 or 2 (keep fur texture readable; 0 for pure shape checks).
   Sources: https://vinegarhq.org/Sober/Configuration/TipsAndTricks.html and https://github.com/dyokism/sober-fastflags (allowlist tables). Payoff: more llvmpipe FPS (smoother 30 fps clips, less CPU beside Blender), cleaner frames. [UNVERIFIED on our box; flags are documented as on the allowlist] Caveat: quality 1 may flatten the matte SurfaceAppearance — pick per shot.
3. STATIC CHECKS: luau-lsp analyze + selene, headless on Linux.
   What: JohnnyMorganz/luau-lsp (https://github.com/JohnnyMorganz/luau-lsp) has a standalone `luau-lsp analyze` CLI (type + lint with Roblox API definitions, ~20 MB single binary); Kampfkarren/selene (https://github.com/Kampfkarren/selene) is the Roblox-aware linter. Lune can dump every Script/ModuleScript source from the .rbxl into a folder → run both → fail the gate on new errors.
   Payoff: catches nil-index/typo/unknown-member bugs before publish without a client; today the gate only sees what the Lune tests exercise. Effort ~30–45 min; disk small; runs here: yes (Rust/C++ static binaries). [UNVERIFIED install on this box]
4. SEAM-FREE MULTIPART KITS: Blender Data Transfer (custom normals) as a standard pipeline step.
   What: the v376 hip fix by hand = the textbook "Data Transfer modifier → Face Corner Data → Custom Normals from a joined smooth proxy of torso+legs" (Blender manual: https://docs.blender.org/manual/en/latest/modeling/modifiers/modify/data_transfer.html ; walkthrough https://80.lv/articles/using-data-transfer-in-blender-to-smooth-seams-between-separate-mes). Script it (bpy, headless) for every kit's torso/leg/arm boundaries + bake with the same colour at the rim.
   Payoff: no more "line at the hip" rounds (the whole afternoon). Effort ~1 h to script, reused by every kit. Runs here: yes (Blender 4.2 is installed). [VERIFIED technique; our script UNWRITTEN]
5. ROBLOX-BLENDER AGENT SKILL + OFFICIAL ADD-ON (reference, not install).
   WildCake/roblox-blender-modelling (https://github.com/WildCake/roblox-blender-modelling): a written skill for AI agents making Blender→Roblox assets — UV scale/distortion rules, tri budgets, exporting only meaningful groups; their A/B showed 3.5x fewer tris and fewer stray parts. Roblox/roblox-blender-plugin (https://github.com/Roblox/roblox-blender-plugin) documents the exact FBX/Open Cloud upload settings Roblox expects. Payoff: fewer UV/texture surprises on image-to-3D legs; effort 20 min to read and fold into PIPELINE.md. [UNVERIFIED quality]
6. STUDIO ON LINUX / run-in-roblox / Jest-Roblox — NO for this box.
   rojo-rbx/run-in-roblox and Roblox/jest-roblox need Roblox Studio running; Studio on Linux = Vinegar (Wine; https://github.com/vinegarhq/vinegar) — ~2–3 GB of Wine runtime + Studio, GUI-only, on llvmpipe it is slow/crashy, and Vinegar's Studio support has been on/off. Our Lune tests + Open Cloud Luau execution already cover what jest-roblox would. Verdict: note, don't install (3.4 GB free). [UNVERIFIED current Vinegar status]
   Same for Corecii/roblox-screenshot (Studio plugin + Node server, Windows/Mac) and toastering/rbxsilent (Windows headless client, no rendering): not usable here; roblox-screenshot IS usable on Nguyen's PC if he has one.
7. KEEP ONE SOBER SESSION ALIVE between tests (process change, no tool).
   NOTES.md already found: continuing a session avoids the frequent start-up death, but a publish needs a FRESH server. With the viewer place (#1) the server is tiny and re-joining is the same ~40 s; without it, kill only ffmpeg between shots and reuse the client. Effort 0. [VERIFIED in NOTES]
8. FRAMEWORKS / UI KITS — don't adopt mid-project.
   Knit (Sleitnick, maintenance mode), Fusion (Elttob), React-lua, Flamework (roblox-ts) are good for a new game; SOP has locked byte-identical systems (RoundSystem, Shop, DataSave…) and a Lune test gate built around the current structure, so a framework migration is risk with no visible payoff for Nguyen. Revisit only for a brand-new game.

Also looked at, lower value for us: Den_S Blender rig exporter/animation importer (visual R6 rig in Blender; our FK/KeyframeSequence pipeline already does the math; needs Studio to import); rokit/wally/rojo (a filesystem project migration — not worth it while we edit the .rbxl with Lune); Open Cloud Luau execution binary payloads (https://github.com/Roblox/open-cloud-execution-binary-payloads-example) — handy if we ever need files out of a cloud run; cloud servers still don't render or step LocalScripts.

## What Nguyen can do (short)
- Create the viewer place: create.roblox.com → Creations → SOP Test → Places → "Create place", name it "SOP Viewer", keep it private. That's the one unlock for #1 (1 minute).
- When he tests: iPhone screen-record 10–15 s of the kit (front/side/hop) and send it — a phone clip beats our 800x600 software render for look checks.
- Say which device he plays on (phone / PC / Xbox) so we test what he sees.
- If he has a PC with Studio: a 10-s Studio screenshot/clip of a kit is the fastest "is this right" check; Team Test lets him join with his real phone too; roblox-screenshot (#6) gives automated shots from his Studio.
- Quick Login: if the alt ever gets logged out, approving its 6-char code from his phone is faster than the captcha.
- Don't create a second alt or share his own login; the alt SOP_Tester8 is enough.

## Not useful / dead ends today
- Browser cloud Roblox (now.gg, CloudMoon): see Part A.
- "Get a GPU": this box can't; a GPU worker box would be a Tab-side change, not something to install.
