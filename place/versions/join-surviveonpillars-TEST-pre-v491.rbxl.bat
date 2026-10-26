@echo off
rem Rebuilds surviveonpillars-TEST-pre-v491.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v491.rbxl.part001+surviveonpillars-TEST-pre-v491.rbxl.part002+surviveonpillars-TEST-pre-v491.rbxl.part003+surviveonpillars-TEST-pre-v491.rbxl.part004+surviveonpillars-TEST-pre-v491.rbxl.part005+surviveonpillars-TEST-pre-v491.rbxl.part006+surviveonpillars-TEST-pre-v491.rbxl.part007+surviveonpillars-TEST-pre-v491.rbxl.part008+surviveonpillars-TEST-pre-v491.rbxl.part009 surviveonpillars-TEST-pre-v491.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v491.rbxl SHA256
echo Expected: 682e7cca236ae974537cc8c407a4038651b6307486335d2e1993fc17decb3cef
pause
