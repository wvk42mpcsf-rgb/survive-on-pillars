@echo off
rem Rebuilds surviveonpillars-TEST-pre-v497.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v497.rbxl.part001+surviveonpillars-TEST-pre-v497.rbxl.part002+surviveonpillars-TEST-pre-v497.rbxl.part003+surviveonpillars-TEST-pre-v497.rbxl.part004+surviveonpillars-TEST-pre-v497.rbxl.part005+surviveonpillars-TEST-pre-v497.rbxl.part006+surviveonpillars-TEST-pre-v497.rbxl.part007+surviveonpillars-TEST-pre-v497.rbxl.part008+surviveonpillars-TEST-pre-v497.rbxl.part009 surviveonpillars-TEST-pre-v497.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v497.rbxl SHA256
echo Expected: a8192b22b6bd924b107209cd329473973f4a0ef7e9f641957b8e1dfaa7d2ca51
pause
