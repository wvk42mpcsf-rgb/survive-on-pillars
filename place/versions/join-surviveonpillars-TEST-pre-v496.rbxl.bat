@echo off
rem Rebuilds surviveonpillars-TEST-pre-v496.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v496.rbxl.part001+surviveonpillars-TEST-pre-v496.rbxl.part002+surviveonpillars-TEST-pre-v496.rbxl.part003+surviveonpillars-TEST-pre-v496.rbxl.part004+surviveonpillars-TEST-pre-v496.rbxl.part005+surviveonpillars-TEST-pre-v496.rbxl.part006+surviveonpillars-TEST-pre-v496.rbxl.part007+surviveonpillars-TEST-pre-v496.rbxl.part008+surviveonpillars-TEST-pre-v496.rbxl.part009 surviveonpillars-TEST-pre-v496.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v496.rbxl SHA256
echo Expected: f2d87a7959fe50cdb531744a7f0771fc8837e357a602c36a90d963113bd79816
pause
