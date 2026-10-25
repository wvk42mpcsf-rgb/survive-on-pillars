#!/bin/bash
L=/home/user/tab/files/game/studio-live
flatpak kill org.vinegarhq.Vinegar 2>/dev/null; sleep 3
cd /home/user/tab
DISPLAY=:98 XDG_SESSION_TYPE=x11 setsid dbus-run-session -- flatpak run --env=XDG_SESSION_TYPE=x11 org.vinegarhq.Vinegar run "roblox-studio:1+launchmode:edit+task:EditPlace+placeId:124238640493920+universeId:10770059892" > $L/vinegar-run-worker2.log 2>&1 < /dev/null &
for i in $(seq 1 3600); do
  pkill -f msedgewebview2.exe
  if [ $((i % 5)) -eq 0 ]; then echo "$(date +%T) studio=$(pgrep -fc RobloxStudioBeta.exe) $(free -m | awk '/Mem/{print "avail="$7} /Swap/{print "swapused="$3}') rss_studio_kb=$(for p in $(pgrep -f RobloxStudioBeta.exe); do ps -o rss= -p $p; done | awk '{s+=$1}END{print s+0}')" >> $L/worker-watch.log; fi
  sleep 2
done
