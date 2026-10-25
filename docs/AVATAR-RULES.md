AVATAR STYLE RULES (Nguyen, Oct 22-23) — apply to every blessing avatar
- Target: Roblox BedWars kit renders. Read bedwars-refs/set2/ANALYSIS.txt and LOOK at bedwars-refs/set2/* and ref1-4.
- Classic R6 body; oversized blocky fists/forearms and boots; low-poly faceted, bevelled; FLAT clean colors (no noisy blotchy texture = 'clay look', FAILS); detail via separate pieces (trim, plates, straps).
- Palette: 1 dark + 1 light + 1 metal + ONE emissive glow color (eyes + 1-2 spots).
- Small simple face (glowing eyes / mask / hood); big chunky low-poly hair clumps.
- One identity head piece + one signature prop; some asymmetry.
- Skin PEACH, never yellow. No collar/neck piece. No busy all-over prints. Not plain/basic solid outfit either. No black outlines.
- Render: 3/4 view, action pose, soft studio + rim light, white bg.
- Must be realistically buildable in 3D.
- Say 'blessing' never 'power'; never 'kit' in player-facing text.
PIPELINE per avatar: (1) concept pic (image model) -> LOOK, redo if off-style; (2) back+side views from the concept (image edit) for multi-view; (3) image-to-3D (multi-view if available) via vendor proxy (VENDOR_CAPABILITY.md; prior worker got fal image-to-3D working via vendor proxy, giving the model a URL from a 1-hour public host litterbox.catbox.moe since direct upload was refused); (4) Blender cleanup toward flat colors (quantize base color to palette, emissive glow parts, rim light), render front-3/4 still 1024x1024; (5) turntable video: 6 s, 360 spin, 720x720, h264 mp4 under 3 MB (Blender eevee, ffmpeg -crf 28). LOOK at every output; if it reads as clay/blob, retry once with other settings.
Blender: /home/user/opt/blender-4.2.3-linux-x64/blender, ALWAYS under `flock /tmp/blender.lock` (other workers share it). Use `timeout -k 10 900` on every Blender/ffmpeg call.
DISK IS ~1-2 GB FREE: delete every temp/intermediate immediately; keep only concept png, final still png, mp4, and glb (<15 MB, decimate if bigger). Check `df -h /home/user` before each avatar; if under 600 MB, stop and report.
