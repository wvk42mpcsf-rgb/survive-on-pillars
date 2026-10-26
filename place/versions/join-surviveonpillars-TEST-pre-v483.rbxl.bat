@echo off
rem Rebuilds surviveonpillars-TEST-pre-v483.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v483.rbxl.part001+surviveonpillars-TEST-pre-v483.rbxl.part002+surviveonpillars-TEST-pre-v483.rbxl.part003+surviveonpillars-TEST-pre-v483.rbxl.part004+surviveonpillars-TEST-pre-v483.rbxl.part005+surviveonpillars-TEST-pre-v483.rbxl.part006+surviveonpillars-TEST-pre-v483.rbxl.part007+surviveonpillars-TEST-pre-v483.rbxl.part008 surviveonpillars-TEST-pre-v483.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v483.rbxl SHA256
echo Expected: efa89fdfe69f49b1440217df44b9bff1f2bd98395865fc3a41501d8fba20bb46
pause
