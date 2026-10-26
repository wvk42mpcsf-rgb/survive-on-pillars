# Place files in parts

GitHub's upload route here takes about 3 MB per request, so each place file is stored as byte-for-byte parts of 3,000,000 bytes
(`<file>.part001`, `.part002`, ...). Joining the parts in order gives back the exact original file.
After rebuilding, the SHA-256 of the rebuilt file must equal its line in `SHA256SUMS` (which also lists every part's SHA-256).

## Rebuild surviveonpillars-TEST-pre-v508.rbxl (saved copy from before live v508)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v508.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v508.rbxl.part* > surviveonpillars-TEST-pre-v508.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v508.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v508.rbxl.part001+surviveonpillars-TEST-pre-v508.rbxl.part002+surviveonpillars-TEST-pre-v508.rbxl.part003+surviveonpillars-TEST-pre-v508.rbxl.part004+surviveonpillars-TEST-pre-v508.rbxl.part005+surviveonpillars-TEST-pre-v508.rbxl.part006+surviveonpillars-TEST-pre-v508.rbxl.part007+surviveonpillars-TEST-pre-v508.rbxl.part008+surviveonpillars-TEST-pre-v508.rbxl.part009 surviveonpillars-TEST-pre-v508.rbxl`)

Expected SHA-256: `8fd80f4199ac215fb0a71ab394e515071ca2333cb100cbf96128209fc237d951`  (26,229,307 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v499.rbxl (saved copy from before live v499)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v499.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v499.rbxl.part* > surviveonpillars-TEST-pre-v499.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v499.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v499.rbxl.part001+surviveonpillars-TEST-pre-v499.rbxl.part002+surviveonpillars-TEST-pre-v499.rbxl.part003+surviveonpillars-TEST-pre-v499.rbxl.part004+surviveonpillars-TEST-pre-v499.rbxl.part005+surviveonpillars-TEST-pre-v499.rbxl.part006+surviveonpillars-TEST-pre-v499.rbxl.part007+surviveonpillars-TEST-pre-v499.rbxl.part008+surviveonpillars-TEST-pre-v499.rbxl.part009 surviveonpillars-TEST-pre-v499.rbxl`)

Expected SHA-256: `c5cfe6166b4514c5fd002b96ce3c4921df8b7618683a74fb6d8b3ce4625e66a9`  (26,205,979 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v498.rbxl (saved copy from before live v498)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v498.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v498.rbxl.part* > surviveonpillars-TEST-pre-v498.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v498.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v498.rbxl.part001+surviveonpillars-TEST-pre-v498.rbxl.part002+surviveonpillars-TEST-pre-v498.rbxl.part003+surviveonpillars-TEST-pre-v498.rbxl.part004+surviveonpillars-TEST-pre-v498.rbxl.part005+surviveonpillars-TEST-pre-v498.rbxl.part006+surviveonpillars-TEST-pre-v498.rbxl.part007+surviveonpillars-TEST-pre-v498.rbxl.part008+surviveonpillars-TEST-pre-v498.rbxl.part009 surviveonpillars-TEST-pre-v498.rbxl`)

Expected SHA-256: `58e78a0948dad61994b4a3370e6bb1be0a99af165170fc7ca1a9207e44da2c61`  (25,939,874 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v497.rbxl (saved copy from before live v497)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v497.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v497.rbxl.part* > surviveonpillars-TEST-pre-v497.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v497.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v497.rbxl.part001+surviveonpillars-TEST-pre-v497.rbxl.part002+surviveonpillars-TEST-pre-v497.rbxl.part003+surviveonpillars-TEST-pre-v497.rbxl.part004+surviveonpillars-TEST-pre-v497.rbxl.part005+surviveonpillars-TEST-pre-v497.rbxl.part006+surviveonpillars-TEST-pre-v497.rbxl.part007+surviveonpillars-TEST-pre-v497.rbxl.part008+surviveonpillars-TEST-pre-v497.rbxl.part009 surviveonpillars-TEST-pre-v497.rbxl`)

Expected SHA-256: `a8192b22b6bd924b107209cd329473973f4a0ef7e9f641957b8e1dfaa7d2ca51`  (25,121,781 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v496.rbxl (saved copy from before live v496)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v496.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v496.rbxl.part* > surviveonpillars-TEST-pre-v496.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v496.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v496.rbxl.part001+surviveonpillars-TEST-pre-v496.rbxl.part002+surviveonpillars-TEST-pre-v496.rbxl.part003+surviveonpillars-TEST-pre-v496.rbxl.part004+surviveonpillars-TEST-pre-v496.rbxl.part005+surviveonpillars-TEST-pre-v496.rbxl.part006+surviveonpillars-TEST-pre-v496.rbxl.part007+surviveonpillars-TEST-pre-v496.rbxl.part008+surviveonpillars-TEST-pre-v496.rbxl.part009 surviveonpillars-TEST-pre-v496.rbxl`)

Expected SHA-256: `f2d87a7959fe50cdb531744a7f0771fc8837e357a602c36a90d963113bd79816`  (25,121,299 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v495.rbxl (saved copy from before live v495)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v495.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v495.rbxl.part* > surviveonpillars-TEST-pre-v495.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v495.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v495.rbxl.part001+surviveonpillars-TEST-pre-v495.rbxl.part002+surviveonpillars-TEST-pre-v495.rbxl.part003+surviveonpillars-TEST-pre-v495.rbxl.part004+surviveonpillars-TEST-pre-v495.rbxl.part005+surviveonpillars-TEST-pre-v495.rbxl.part006+surviveonpillars-TEST-pre-v495.rbxl.part007+surviveonpillars-TEST-pre-v495.rbxl.part008+surviveonpillars-TEST-pre-v495.rbxl.part009 surviveonpillars-TEST-pre-v495.rbxl`)

Expected SHA-256: `cdb82dd0d7205c304cfa9899d8c6b7679234015bfb41ce2a837591c182212757`  (25,120,978 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v494.rbxl (saved copy from before live v494)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v494.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v494.rbxl.part* > surviveonpillars-TEST-pre-v494.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v494.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v494.rbxl.part001+surviveonpillars-TEST-pre-v494.rbxl.part002+surviveonpillars-TEST-pre-v494.rbxl.part003+surviveonpillars-TEST-pre-v494.rbxl.part004+surviveonpillars-TEST-pre-v494.rbxl.part005+surviveonpillars-TEST-pre-v494.rbxl.part006+surviveonpillars-TEST-pre-v494.rbxl.part007+surviveonpillars-TEST-pre-v494.rbxl.part008+surviveonpillars-TEST-pre-v494.rbxl.part009 surviveonpillars-TEST-pre-v494.rbxl`)

Expected SHA-256: `f5c214b2b282ed93eac20c4cfd2f1d75ae16c9e48611304effab5617cf73cfce`  (25,118,685 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v493.rbxl (saved copy from before live v493)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v493.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v493.rbxl.part* > surviveonpillars-TEST-pre-v493.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v493.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v493.rbxl.part001+surviveonpillars-TEST-pre-v493.rbxl.part002+surviveonpillars-TEST-pre-v493.rbxl.part003+surviveonpillars-TEST-pre-v493.rbxl.part004+surviveonpillars-TEST-pre-v493.rbxl.part005+surviveonpillars-TEST-pre-v493.rbxl.part006+surviveonpillars-TEST-pre-v493.rbxl.part007+surviveonpillars-TEST-pre-v493.rbxl.part008+surviveonpillars-TEST-pre-v493.rbxl.part009 surviveonpillars-TEST-pre-v493.rbxl`)

Expected SHA-256: `7613d2f359b8741a40885de4d77d14201b522ea951a893c10853442a794ef584`  (25,106,115 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v492.rbxl (saved copy from before live v492)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v492.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v492.rbxl.part* > surviveonpillars-TEST-pre-v492.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v492.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v492.rbxl.part001+surviveonpillars-TEST-pre-v492.rbxl.part002+surviveonpillars-TEST-pre-v492.rbxl.part003+surviveonpillars-TEST-pre-v492.rbxl.part004+surviveonpillars-TEST-pre-v492.rbxl.part005+surviveonpillars-TEST-pre-v492.rbxl.part006+surviveonpillars-TEST-pre-v492.rbxl.part007+surviveonpillars-TEST-pre-v492.rbxl.part008+surviveonpillars-TEST-pre-v492.rbxl.part009 surviveonpillars-TEST-pre-v492.rbxl`)

Expected SHA-256: `4a687899be4a001f221aa1515691c4bc065afcb3e792108600ab47ffe105c0be`  (24,817,224 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v491.rbxl (saved copy from before live v491)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v491.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v491.rbxl.part* > surviveonpillars-TEST-pre-v491.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v491.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v491.rbxl.part001+surviveonpillars-TEST-pre-v491.rbxl.part002+surviveonpillars-TEST-pre-v491.rbxl.part003+surviveonpillars-TEST-pre-v491.rbxl.part004+surviveonpillars-TEST-pre-v491.rbxl.part005+surviveonpillars-TEST-pre-v491.rbxl.part006+surviveonpillars-TEST-pre-v491.rbxl.part007+surviveonpillars-TEST-pre-v491.rbxl.part008+surviveonpillars-TEST-pre-v491.rbxl.part009 surviveonpillars-TEST-pre-v491.rbxl`)

Expected SHA-256: `682e7cca236ae974537cc8c407a4038651b6307486335d2e1993fc17decb3cef`  (24,801,878 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v490.rbxl (saved copy from before live v490)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v490.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v490.rbxl.part* > surviveonpillars-TEST-pre-v490.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v490.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v490.rbxl.part001+surviveonpillars-TEST-pre-v490.rbxl.part002+surviveonpillars-TEST-pre-v490.rbxl.part003+surviveonpillars-TEST-pre-v490.rbxl.part004+surviveonpillars-TEST-pre-v490.rbxl.part005+surviveonpillars-TEST-pre-v490.rbxl.part006+surviveonpillars-TEST-pre-v490.rbxl.part007+surviveonpillars-TEST-pre-v490.rbxl.part008+surviveonpillars-TEST-pre-v490.rbxl.part009 surviveonpillars-TEST-pre-v490.rbxl`)

Expected SHA-256: `46f75dfe91ed02270f9b8bcf3e49afa15ec42400e5ca8ee542257e45055c9e5f`  (24,789,788 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v489.rbxl (saved copy from before live v489)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v489.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v489.rbxl.part* > surviveonpillars-TEST-pre-v489.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v489.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v489.rbxl.part001+surviveonpillars-TEST-pre-v489.rbxl.part002+surviveonpillars-TEST-pre-v489.rbxl.part003+surviveonpillars-TEST-pre-v489.rbxl.part004+surviveonpillars-TEST-pre-v489.rbxl.part005+surviveonpillars-TEST-pre-v489.rbxl.part006+surviveonpillars-TEST-pre-v489.rbxl.part007+surviveonpillars-TEST-pre-v489.rbxl.part008+surviveonpillars-TEST-pre-v489.rbxl.part009 surviveonpillars-TEST-pre-v489.rbxl`)

Expected SHA-256: `01015e7e4f61222678c0a6812ba3f2dc527eb3452aa42445cfd70f721edc5492`  (24,788,828 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v488.rbxl (saved copy from before live v488)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v488.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v488.rbxl.part* > surviveonpillars-TEST-pre-v488.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v488.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v488.rbxl.part001+surviveonpillars-TEST-pre-v488.rbxl.part002+surviveonpillars-TEST-pre-v488.rbxl.part003+surviveonpillars-TEST-pre-v488.rbxl.part004+surviveonpillars-TEST-pre-v488.rbxl.part005+surviveonpillars-TEST-pre-v488.rbxl.part006+surviveonpillars-TEST-pre-v488.rbxl.part007+surviveonpillars-TEST-pre-v488.rbxl.part008+surviveonpillars-TEST-pre-v488.rbxl.part009 surviveonpillars-TEST-pre-v488.rbxl`)

Expected SHA-256: `5057c28d4ad3748092c9b9db09cd97609cfb1096e62c8895fdb80ce2f6045d3f`  (24,782,994 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v487.rbxl (saved copy from before live v487)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v487.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v487.rbxl.part* > surviveonpillars-TEST-pre-v487.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v487.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v487.rbxl.part001+surviveonpillars-TEST-pre-v487.rbxl.part002+surviveonpillars-TEST-pre-v487.rbxl.part003+surviveonpillars-TEST-pre-v487.rbxl.part004+surviveonpillars-TEST-pre-v487.rbxl.part005+surviveonpillars-TEST-pre-v487.rbxl.part006+surviveonpillars-TEST-pre-v487.rbxl.part007+surviveonpillars-TEST-pre-v487.rbxl.part008+surviveonpillars-TEST-pre-v487.rbxl.part009 surviveonpillars-TEST-pre-v487.rbxl`)

Expected SHA-256: `53ed79ab3769db72238c73694caa206197c59bdfe11833cfd6f2145e2284ae0f`  (24,757,496 bytes, 9 parts)

## Rebuild surviveonpillars-TEST-pre-v486.rbxl (saved copy from before live v486)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v486.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v486.rbxl.part* > surviveonpillars-TEST-pre-v486.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v486.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v486.rbxl.part001+surviveonpillars-TEST-pre-v486.rbxl.part002+surviveonpillars-TEST-pre-v486.rbxl.part003+surviveonpillars-TEST-pre-v486.rbxl.part004+surviveonpillars-TEST-pre-v486.rbxl.part005+surviveonpillars-TEST-pre-v486.rbxl.part006+surviveonpillars-TEST-pre-v486.rbxl.part007+surviveonpillars-TEST-pre-v486.rbxl.part008 surviveonpillars-TEST-pre-v486.rbxl`)

Expected SHA-256: `00c21703913e24a837245987514dd8146c15ee79a4b89117d383a2949a026e09`  (23,859,241 bytes, 8 parts)

## Rebuild surviveonpillars-TEST-pre-v485.rbxl (saved copy from before live v485)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v485.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v485.rbxl.part* > surviveonpillars-TEST-pre-v485.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v485.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v485.rbxl.part001+surviveonpillars-TEST-pre-v485.rbxl.part002+surviveonpillars-TEST-pre-v485.rbxl.part003+surviveonpillars-TEST-pre-v485.rbxl.part004+surviveonpillars-TEST-pre-v485.rbxl.part005+surviveonpillars-TEST-pre-v485.rbxl.part006+surviveonpillars-TEST-pre-v485.rbxl.part007+surviveonpillars-TEST-pre-v485.rbxl.part008 surviveonpillars-TEST-pre-v485.rbxl`)

Expected SHA-256: `f661716804e6b745a51ca8acb4d4277671cd6ea30ba7307ab0e00d87c94b4467`  (22,876,207 bytes, 8 parts)

## Rebuild surviveonpillars-TEST-pre-v484.rbxl (saved copy from before live v484)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v484.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v484.rbxl.part* > surviveonpillars-TEST-pre-v484.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v484.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v484.rbxl.part001+surviveonpillars-TEST-pre-v484.rbxl.part002+surviveonpillars-TEST-pre-v484.rbxl.part003+surviveonpillars-TEST-pre-v484.rbxl.part004+surviveonpillars-TEST-pre-v484.rbxl.part005+surviveonpillars-TEST-pre-v484.rbxl.part006+surviveonpillars-TEST-pre-v484.rbxl.part007+surviveonpillars-TEST-pre-v484.rbxl.part008 surviveonpillars-TEST-pre-v484.rbxl`)

Expected SHA-256: `65756e68d686b2e16b8747058fd08e84faf1ed28a02bbb38f8a8e3cac25be98d`  (22,872,266 bytes, 8 parts)

## Rebuild surviveonpillars-TEST-pre-v483.rbxl (saved copy from before live v483)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v483.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v483.rbxl.part* > surviveonpillars-TEST-pre-v483.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v483.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v483.rbxl.part001+surviveonpillars-TEST-pre-v483.rbxl.part002+surviveonpillars-TEST-pre-v483.rbxl.part003+surviveonpillars-TEST-pre-v483.rbxl.part004+surviveonpillars-TEST-pre-v483.rbxl.part005+surviveonpillars-TEST-pre-v483.rbxl.part006+surviveonpillars-TEST-pre-v483.rbxl.part007+surviveonpillars-TEST-pre-v483.rbxl.part008 surviveonpillars-TEST-pre-v483.rbxl`)

Expected SHA-256: `efa89fdfe69f49b1440217df44b9bff1f2bd98395865fc3a41501d8fba20bb46`  (22,742,218 bytes, 8 parts)

## Rebuild surviveonpillars-TEST-pre-v482.rbxl (saved copy from before live v482)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v482.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v482.rbxl.part* > surviveonpillars-TEST-pre-v482.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v482.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v482.rbxl.part001+surviveonpillars-TEST-pre-v482.rbxl.part002+surviveonpillars-TEST-pre-v482.rbxl.part003+surviveonpillars-TEST-pre-v482.rbxl.part004+surviveonpillars-TEST-pre-v482.rbxl.part005+surviveonpillars-TEST-pre-v482.rbxl.part006+surviveonpillars-TEST-pre-v482.rbxl.part007+surviveonpillars-TEST-pre-v482.rbxl.part008 surviveonpillars-TEST-pre-v482.rbxl`)

Expected SHA-256: `4bb03b661ab9a28a479700e3a545a9b9ef582d9a186843642fbc183c58debf52`  (22,736,768 bytes, 8 parts)

## Rebuild surviveonpillars-TEST-pre-v481.rbxl (saved copy from before live v481)

- Mac / Linux: `sh join-surviveonpillars-TEST-pre-v481.rbxl.sh`  (or `cat surviveonpillars-TEST-pre-v481.rbxl.part* > surviveonpillars-TEST-pre-v481.rbxl`)
- Windows: double-click `join-surviveonpillars-TEST-pre-v481.rbxl.bat`  (or `copy /b surviveonpillars-TEST-pre-v481.rbxl.part001+surviveonpillars-TEST-pre-v481.rbxl.part002+surviveonpillars-TEST-pre-v481.rbxl.part003+surviveonpillars-TEST-pre-v481.rbxl.part004+surviveonpillars-TEST-pre-v481.rbxl.part005+surviveonpillars-TEST-pre-v481.rbxl.part006+surviveonpillars-TEST-pre-v481.rbxl.part007+surviveonpillars-TEST-pre-v481.rbxl.part008 surviveonpillars-TEST-pre-v481.rbxl`)

Expected SHA-256: `754b94f17aef1d88ed5aeb3d2cf4f1f9519a0185a9fd074881ff8ee309c2a21e`  (22,624,176 bytes, 8 parts)
