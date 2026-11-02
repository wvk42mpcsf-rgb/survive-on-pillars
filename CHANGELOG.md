# Backup changelog (append-only)

## 1 - Oct 25, 2026, first backup
Approved by the owner at 7:27 PM ET, Oct 25, 2026 (set "A-lite").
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

## 2 - Oct 25, 2026, place files (as parts)
Approved by the owner at 7:57 PM ET, Oct 25, 2026.
Added the current place (place/surviveonpillars-TEST.rbxl, live v508) and the 20 newest saved versions
(place/versions/surviveonpillars-TEST-pre-v481.rbxl ... pre-v508.rbxl) that could not go up in backup 1.
The upload route takes about 3 MB per request, so each place file is stored as 3,000,000-byte parts
(<name>.rbxl.part001, ...): 21 files, 183 parts, 516,803,301 bytes. Original files on the backup machine are unchanged.
Each folder has SHA256SUMS (every part + every whole file), README-PARTS.md, and a join script per file
(join-<name>.sh for Mac/Linux, join-<name>.bat for Windows) that rebuilds the exact .rbxl.
Every place file was scanned for key/token/cookie patterns before upload (0 hits). Every part was read back
from GitHub and compared byte-for-byte, and each rejoined file's SHA-256 matches its original.

## 3 - Nov 1, 2026, docs for SOP Test v597 (text only)
Asked for by the owner at 7:52 PM ET, Nov 1, 2026 ("update and refine GitHub").
- docs/VERSIONS.md (new): the current version log. v597 (base v596, md5 de3038afbe54124fb57a7154ae2db180, avatar-only: 27 parts, 22 meshes, 24 textures; all 1,367 scripts byte-identical to v596; old parts kept in ServerStorage.SOPAvatarFix_Old as _pre597; not yet real-client tested) and the pending fix5 set.
- docs/AVATARS-REJECTED-TO-APPROVED.md (new): which avatar versions were rejected and which are live, and why.
- docs/AVATAR-RULES.md: marked superseded (keep the old designs, bug fixes only); tool details removed.
- README.md: current state section. The owner's name was replaced with "the owner" here and in this changelog.
No place files, meshes or images were added. Scanned for personal info, IDs, keys and tokens before the commit (0 hits).
