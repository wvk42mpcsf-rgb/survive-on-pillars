@echo off
rem Rebuilds surviveonpillars-TEST-pre-v490.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v490.rbxl.part001+surviveonpillars-TEST-pre-v490.rbxl.part002+surviveonpillars-TEST-pre-v490.rbxl.part003+surviveonpillars-TEST-pre-v490.rbxl.part004+surviveonpillars-TEST-pre-v490.rbxl.part005+surviveonpillars-TEST-pre-v490.rbxl.part006+surviveonpillars-TEST-pre-v490.rbxl.part007+surviveonpillars-TEST-pre-v490.rbxl.part008+surviveonpillars-TEST-pre-v490.rbxl.part009 surviveonpillars-TEST-pre-v490.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v490.rbxl SHA256
echo Expected: 46f75dfe91ed02270f9b8bcf3e49afa15ec42400e5ca8ee542257e45055c9e5f
pause
