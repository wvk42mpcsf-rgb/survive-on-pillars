@echo off
rem Rebuilds surviveonpillars-TEST-pre-v481.rbxl byte-for-byte from its parts (Windows). Double-click or run in this folder.
cd /d "%~dp0"
copy /b surviveonpillars-TEST-pre-v481.rbxl.part001+surviveonpillars-TEST-pre-v481.rbxl.part002+surviveonpillars-TEST-pre-v481.rbxl.part003+surviveonpillars-TEST-pre-v481.rbxl.part004+surviveonpillars-TEST-pre-v481.rbxl.part005+surviveonpillars-TEST-pre-v481.rbxl.part006+surviveonpillars-TEST-pre-v481.rbxl.part007+surviveonpillars-TEST-pre-v481.rbxl.part008 surviveonpillars-TEST-pre-v481.rbxl
certutil -hashfile surviveonpillars-TEST-pre-v481.rbxl SHA256
echo Expected: 754b94f17aef1d88ed5aeb3d2cf4f1f9519a0185a9fd074881ff8ee309c2a21e
pause
