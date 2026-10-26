@echo off
rem Rebuilds surviveonpillars-TEST-pre-v485.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v485.rbxl.part001+surviveonpillars-TEST-pre-v485.rbxl.part002+surviveonpillars-TEST-pre-v485.rbxl.part003+surviveonpillars-TEST-pre-v485.rbxl.part004+surviveonpillars-TEST-pre-v485.rbxl.part005+surviveonpillars-TEST-pre-v485.rbxl.part006+surviveonpillars-TEST-pre-v485.rbxl.part007+surviveonpillars-TEST-pre-v485.rbxl.part008 surviveonpillars-TEST-pre-v485.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v485.rbxl SHA256
echo Expected: f661716804e6b745a51ca8acb4d4277671cd6ea30ba7307ab0e00d87c94b4467
pause
