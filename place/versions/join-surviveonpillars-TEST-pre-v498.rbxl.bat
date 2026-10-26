@echo off
rem Rebuilds surviveonpillars-TEST-pre-v498.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v498.rbxl.part001+surviveonpillars-TEST-pre-v498.rbxl.part002+surviveonpillars-TEST-pre-v498.rbxl.part003+surviveonpillars-TEST-pre-v498.rbxl.part004+surviveonpillars-TEST-pre-v498.rbxl.part005+surviveonpillars-TEST-pre-v498.rbxl.part006+surviveonpillars-TEST-pre-v498.rbxl.part007+surviveonpillars-TEST-pre-v498.rbxl.part008+surviveonpillars-TEST-pre-v498.rbxl.part009 surviveonpillars-TEST-pre-v498.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v498.rbxl SHA256
echo Expected: 58e78a0948dad61994b4a3370e6bb1be0a99af165170fc7ca1a9207e44da2c61
pause
