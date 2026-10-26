@echo off
rem Rebuilds surviveonpillars-TEST-pre-v484.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v484.rbxl.part001+surviveonpillars-TEST-pre-v484.rbxl.part002+surviveonpillars-TEST-pre-v484.rbxl.part003+surviveonpillars-TEST-pre-v484.rbxl.part004+surviveonpillars-TEST-pre-v484.rbxl.part005+surviveonpillars-TEST-pre-v484.rbxl.part006+surviveonpillars-TEST-pre-v484.rbxl.part007+surviveonpillars-TEST-pre-v484.rbxl.part008 surviveonpillars-TEST-pre-v484.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v484.rbxl SHA256
echo Expected: 65756e68d686b2e16b8747058fd08e84faf1ed28a02bbb38f8a8e3cac25be98d
pause
