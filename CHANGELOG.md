# Backup changelog (append-only)

## 1 - Oct 25, 2026, first backup
Approved by Nguyen at 7:27 PM ET, Oct 25, 2026 (set "A-lite").
Added 6530 files:
- blender/: 34 files
- cutscenes/: 61 files
- docs/: 274 files
- place/: 1 files
- scripts/: 5458 files
- tools/: 699 files
- ui/: 3 files

Place files: only the Oct 9 original (place/versions/surviveonpillars-ORIGINAL-oct9.rbxl) is in this upload.
The current place (v508) and the 20 saved versions pre-v481 to pre-v508 (22-26 MB each) did not go up:
the upload route refused files that large. They are still on the backup machine, unchanged.

Left out on purpose: files that may hold credentials, docs that mention one, temp/work folders, render frames,
caches, numpy data, images, videos, models, audio, and the Roblox client tooling folder.
Every uploaded file was scanned for key/token/cookie patterns before the commit (0 hits) and read back after it.
