# Survive On Pillars (SOP) - private backup

Private backup of the owner's Survive On Pillars files. Storage and version history only.
Nothing in this repo is connected to Roblox, and nothing here is published.

## Current state (2026-11-01)
- The live test place is **SOP Test v597** (PRIVATE), published 2026-11-01 7:23 PM ET on top of v596: avatar-only fixes, all scripts byte-identical to v596. See `docs/VERSIONS.md`.
- **v597 is the base now.** The place files in `place/` here are old (v508 and earlier): never publish them; re-publishing an older version wipes the avatar fixes.
- The v597 place file is not in this repo (place files and meshes stay off GitHub for now).

## Layout
- place/ - the current place file (surviveonpillars-TEST.rbxl = live v508)
- place/versions/ - saved place versions, original file names kept
- scripts/ - Lua sources
- tools/ - build, port and test scripts (.py/.sh/.luau/.mjs)
- blender/ - Blender Python scripts
- cutscenes/ - cutscene sources and notes (from cutscenes-all/ and cutscene/)
- ui/ - UI notes and scripts (from ui-oct22/)
- docs/ - design notes, specs, prompts, changelogs
- models/, audio/ - not uploaded yet

Every file keeps its original relative path under its folder (paths under files/game/ drop that prefix;
files from work/rbx/ keep work/rbx/). Every file is byte-for-byte identical to the original.

## What is not here
- Anything that could hold a credential (login files, client memory dumps, auth logs) and any doc that names one.
- Temp/work folders, render frames, caches, numpy data, images, videos, and models.
- See CHANGELOG.md for what each upload added and what was left out.

## Restore
This is a backup, not a tested restore. Rebuilding a working place from these files has not been tested.
