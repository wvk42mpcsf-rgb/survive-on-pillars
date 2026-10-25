@echo off
rem Rebuilds surviveonpillars-TEST.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST.rbxl.part001+surviveonpillars-TEST.rbxl.part002+surviveonpillars-TEST.rbxl.part003+surviveonpillars-TEST.rbxl.part004+surviveonpillars-TEST.rbxl.part005+surviveonpillars-TEST.rbxl.part006+surviveonpillars-TEST.rbxl.part007+surviveonpillars-TEST.rbxl.part008+surviveonpillars-TEST.rbxl.part009 surviveonpillars-TEST.rbxl
certutil -hashfile surviveonpillars-TEST.rbxl SHA256
echo Expected: 77b491dc17f1453e942b83d19b7fe8d3bdfc4389ddad0539cc70e21885bcfc9b
pause
