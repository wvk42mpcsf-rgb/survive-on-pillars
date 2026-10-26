@echo off
rem Rebuilds surviveonpillars-TEST-pre-v489.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v489.rbxl.part001+surviveonpillars-TEST-pre-v489.rbxl.part002+surviveonpillars-TEST-pre-v489.rbxl.part003+surviveonpillars-TEST-pre-v489.rbxl.part004+surviveonpillars-TEST-pre-v489.rbxl.part005+surviveonpillars-TEST-pre-v489.rbxl.part006+surviveonpillars-TEST-pre-v489.rbxl.part007+surviveonpillars-TEST-pre-v489.rbxl.part008+surviveonpillars-TEST-pre-v489.rbxl.part009 surviveonpillars-TEST-pre-v489.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v489.rbxl SHA256
echo Expected: 01015e7e4f61222678c0a6812ba3f2dc527eb3452aa42445cfd70f721edc5492
pause
