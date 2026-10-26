@echo off
rem Rebuilds surviveonpillars-TEST-pre-v482.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v482.rbxl.part001+surviveonpillars-TEST-pre-v482.rbxl.part002+surviveonpillars-TEST-pre-v482.rbxl.part003+surviveonpillars-TEST-pre-v482.rbxl.part004+surviveonpillars-TEST-pre-v482.rbxl.part005+surviveonpillars-TEST-pre-v482.rbxl.part006+surviveonpillars-TEST-pre-v482.rbxl.part007+surviveonpillars-TEST-pre-v482.rbxl.part008 surviveonpillars-TEST-pre-v482.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v482.rbxl SHA256
echo Expected: 4bb03b661ab9a28a479700e3a545a9b9ef582d9a186843642fbc183c58debf52
pause
