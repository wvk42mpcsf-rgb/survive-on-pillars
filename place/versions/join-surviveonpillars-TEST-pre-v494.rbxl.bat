@echo off
rem Rebuilds surviveonpillars-TEST-pre-v494.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v494.rbxl.part001+surviveonpillars-TEST-pre-v494.rbxl.part002+surviveonpillars-TEST-pre-v494.rbxl.part003+surviveonpillars-TEST-pre-v494.rbxl.part004+surviveonpillars-TEST-pre-v494.rbxl.part005+surviveonpillars-TEST-pre-v494.rbxl.part006+surviveonpillars-TEST-pre-v494.rbxl.part007+surviveonpillars-TEST-pre-v494.rbxl.part008+surviveonpillars-TEST-pre-v494.rbxl.part009 surviveonpillars-TEST-pre-v494.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v494.rbxl SHA256
echo Expected: f5c214b2b282ed93eac20c4cfd2f1d75ae16c9e48611304effab5617cf73cfce
pause
