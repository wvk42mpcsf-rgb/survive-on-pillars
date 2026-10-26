@echo off
rem Rebuilds surviveonpillars-TEST-pre-v493.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v493.rbxl.part001+surviveonpillars-TEST-pre-v493.rbxl.part002+surviveonpillars-TEST-pre-v493.rbxl.part003+surviveonpillars-TEST-pre-v493.rbxl.part004+surviveonpillars-TEST-pre-v493.rbxl.part005+surviveonpillars-TEST-pre-v493.rbxl.part006+surviveonpillars-TEST-pre-v493.rbxl.part007+surviveonpillars-TEST-pre-v493.rbxl.part008+surviveonpillars-TEST-pre-v493.rbxl.part009 surviveonpillars-TEST-pre-v493.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v493.rbxl SHA256
echo Expected: 7613d2f359b8741a40885de4d77d14201b522ea951a893c10853442a794ef584
pause
