@echo off
rem Rebuilds surviveonpillars-TEST-pre-v499.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v499.rbxl.part001+surviveonpillars-TEST-pre-v499.rbxl.part002+surviveonpillars-TEST-pre-v499.rbxl.part003+surviveonpillars-TEST-pre-v499.rbxl.part004+surviveonpillars-TEST-pre-v499.rbxl.part005+surviveonpillars-TEST-pre-v499.rbxl.part006+surviveonpillars-TEST-pre-v499.rbxl.part007+surviveonpillars-TEST-pre-v499.rbxl.part008+surviveonpillars-TEST-pre-v499.rbxl.part009 surviveonpillars-TEST-pre-v499.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v499.rbxl SHA256
echo Expected: c5cfe6166b4514c5fd002b96ce3c4921df8b7618683a74fb6d8b3ce4625e66a9
pause
