#!/bin/bash
flatpak kill org.vinegarhq.Vinegar; sleep 4
cd /home/user/tab
DISPLAY=:98 XDG_SESSION_TYPE=x11 setsid dbus-run-session -- flatpak run --env=XDG_SESSION_TYPE=x11 org.vinegarhq.Vinegar run "roblox-studio:1+launchmode:edit+task:EditPlace+placeId:124238640493920+universeId:10770059892" > /home/user/tab/files/game/studio-live/vinegar-run-root1.log 2>&1 &
for i in $(seq 1 300); do
  pkill -f msedgewebview2.exe
  if [ $((i % 5)) -eq 0 ]; then echo "$(date +%T) studio=$(pgrep -fc RobloxStudioBeta.exe) $(free -m | awk '/Mem/{print "avail="$7} /Swap/{print "swapused="$3}')" >> /home/user/tab/files/game/studio-live/root-watch.log; fi
  sleep 2
done
