@echo off
rem Rebuilds surviveonpillars-TEST-pre-v508.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v508.rbxl.part001+surviveonpillars-TEST-pre-v508.rbxl.part002+surviveonpillars-TEST-pre-v508.rbxl.part003+surviveonpillars-TEST-pre-v508.rbxl.part004+surviveonpillars-TEST-pre-v508.rbxl.part005+surviveonpillars-TEST-pre-v508.rbxl.part006+surviveonpillars-TEST-pre-v508.rbxl.part007+surviveonpillars-TEST-pre-v508.rbxl.part008+surviveonpillars-TEST-pre-v508.rbxl.part009 surviveonpillars-TEST-pre-v508.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v508.rbxl SHA256
echo Expected: 8fd80f4199ac215fb0a71ab394e515071ca2333cb100cbf96128209fc237d951
pause
