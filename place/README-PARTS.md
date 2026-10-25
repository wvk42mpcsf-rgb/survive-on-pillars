# Place files in parts

GitHub's upload route here takes about 3 MB per request, so each place file is stored as byte-for-byte parts of 3,000,000 bytes
(`<file>.part001`, `.part002`, ...). Joining the parts in order gives back the exact original file.

## Rebuild surviveonpillars-TEST.rbxl (current game, live v508)

- Mac / Linux: `sh join-surviveonpillars-TEST.rbxl.sh`  (or `cat surviveonpillars-TEST.rbxl.part* > surviveonpillars-TEST.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST.rbxl.bat`  (or `copy /b surviveonpillars-TEST.rbxl.part001+surviveonpillars-TEST.rbxl.part002+surviveonpillars-TEST.rbxl.part003+surviveonpillars-TEST.rbxl.part004+surviveonpillars-TEST.rbxl.part005+surviveonpillars-TEST.rbxl.part006+surviveonpillars-TEST.rbxl.part007+surviveonpillars-TEST.rbxl.part008+surviveonpillars-TEST.rbxl.part009 surviveonpillars-TEST.rbxl`)

Then check: the SHA-256 of the rebuilt file must equal the line for `surviveonpillars-TEST.rbxl` in `SHA256SUMS`:
`77b491dc17f1453e942b83d19b7fe8d3bdfc4389ddad0539cc70e21885bcfc9b`  (26,390,199 bytes)

SHA256SUMS also lists every part's SHA-256.
