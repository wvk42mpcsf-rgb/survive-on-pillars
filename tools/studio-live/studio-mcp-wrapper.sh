#!/bin/sh
# Stdio wrapper: runs Roblox's StudioMCP.exe inside the running Vinegar sandbox (same wineserver as Studio)
INST=$(flatpak ps --columns=instance,application | awk '/org.vinegarhq.Vinegar/{print $1; exit}')
V=/home/user/.var/app/org.vinegarhq.Vinegar/data/vinegar
EXE=$(ls -d $V/versions/version-*/StudioMCP.exe | tail -1)
exec flatpak enter "$INST" env WINEPREFIX=$V/prefixes/studio XDG_SESSION_TYPE=x11 WINEDEBUG=-all DISPLAY=:98 $V/kombucha/bin/wine "$EXE" "$@"
