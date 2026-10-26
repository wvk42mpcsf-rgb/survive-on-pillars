@echo off
rem Rebuilds surviveonpillars-TEST-pre-v488.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v488.rbxl.part001+surviveonpillars-TEST-pre-v488.rbxl.part002+surviveonpillars-TEST-pre-v488.rbxl.part003+surviveonpillars-TEST-pre-v488.rbxl.part004+surviveonpillars-TEST-pre-v488.rbxl.part005+surviveonpillars-TEST-pre-v488.rbxl.part006+surviveonpillars-TEST-pre-v488.rbxl.part007+surviveonpillars-TEST-pre-v488.rbxl.part008+surviveonpillars-TEST-pre-v488.rbxl.part009 surviveonpillars-TEST-pre-v488.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v488.rbxl SHA256
echo Expected: 5057c28d4ad3748092c9b9db09cd97609cfb1096e62c8895fdb80ce2f6045d3f
pause
