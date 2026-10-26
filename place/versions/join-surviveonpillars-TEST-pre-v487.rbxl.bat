@echo off
rem Rebuilds surviveonpillars-TEST-pre-v487.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v487.rbxl.part001+surviveonpillars-TEST-pre-v487.rbxl.part002+surviveonpillars-TEST-pre-v487.rbxl.part003+surviveonpillars-TEST-pre-v487.rbxl.part004+surviveonpillars-TEST-pre-v487.rbxl.part005+surviveonpillars-TEST-pre-v487.rbxl.part006+surviveonpillars-TEST-pre-v487.rbxl.part007+surviveonpillars-TEST-pre-v487.rbxl.part008+surviveonpillars-TEST-pre-v487.rbxl.part009 surviveonpillars-TEST-pre-v487.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v487.rbxl SHA256
echo Expected: 53ed79ab3769db72238c73694caa206197c59bdfe11833cfd6f2145e2284ae0f
pause
