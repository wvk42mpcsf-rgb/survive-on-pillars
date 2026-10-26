@echo off
rem Rebuilds surviveonpillars-TEST-pre-v492.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v492.rbxl.part001+surviveonpillars-TEST-pre-v492.rbxl.part002+surviveonpillars-TEST-pre-v492.rbxl.part003+surviveonpillars-TEST-pre-v492.rbxl.part004+surviveonpillars-TEST-pre-v492.rbxl.part005+surviveonpillars-TEST-pre-v492.rbxl.part006+surviveonpillars-TEST-pre-v492.rbxl.part007+surviveonpillars-TEST-pre-v492.rbxl.part008+surviveonpillars-TEST-pre-v492.rbxl.part009 surviveonpillars-TEST-pre-v492.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v492.rbxl SHA256
echo Expected: 4a687899be4a001f221aa1515691c4bc065afcb3e792108600ab47ffe105c0be
pause
