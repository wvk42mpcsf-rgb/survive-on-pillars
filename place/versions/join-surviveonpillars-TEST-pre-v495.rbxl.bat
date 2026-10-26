@echo off
rem Rebuilds surviveonpillars-TEST-pre-v495.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v495.rbxl.part001+surviveonpillars-TEST-pre-v495.rbxl.part002+surviveonpillars-TEST-pre-v495.rbxl.part003+surviveonpillars-TEST-pre-v495.rbxl.part004+surviveonpillars-TEST-pre-v495.rbxl.part005+surviveonpillars-TEST-pre-v495.rbxl.part006+surviveonpillars-TEST-pre-v495.rbxl.part007+surviveonpillars-TEST-pre-v495.rbxl.part008+surviveonpillars-TEST-pre-v495.rbxl.part009 surviveonpillars-TEST-pre-v495.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v495.rbxl SHA256
echo Expected: cdb82dd0d7205c304cfa9899d8c6b7679234015bfb41ce2a837591c182212757
pause
