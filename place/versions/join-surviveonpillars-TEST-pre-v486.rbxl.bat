@echo off
rem Rebuilds surviveonpillars-TEST-pre-v486.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v486.rbxl.part001+surviveonpillars-TEST-pre-v486.rbxl.part002+surviveonpillars-TEST-pre-v486.rbxl.part003+surviveonpillars-TEST-pre-v486.rbxl.part004+surviveonpillars-TEST-pre-v486.rbxl.part005+surviveonpillars-TEST-pre-v486.rbxl.part006+surviveonpillars-TEST-pre-v486.rbxl.part007+surviveonpillars-TEST-pre-v486.rbxl.part008 surviveonpillars-TEST-pre-v486.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v486.rbxl SHA256
echo Expected: 00c21703913e24a837245987514dd8146c15ee79a4b89117d383a2949a026e09
pause
