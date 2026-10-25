#!/bin/bash
# studio_login_main.sh — types KryptonationYT's saved login (vault) into Studio's login dialog on :98. Prints only ok/lengths.
W=/home/user/tab/.wallet-capability.json
V="$(curl -s -m 30 -H "authorization: Bearer $(jq -r .token $W)" -H 'content-type: application/json' -d '{"action":"vault.value","task_id":"'$TAB_TASK_ID'","arguments":{"handle":"credential:5a074774-e6c6-4d82-90a4-a87175e56ae3","site":"https://www.roblox.com","purpose":"sign Nguyen main account into Roblox Studio on Tab box for live MCP editing of SOP Test (Nguyen asked)"}}' "$(jq -r .base_url $W)/capabilities/wallet")"
PW="$(printf '%s' "$V" | jq -r '.result.value.password // empty')"
UN="$(printf '%s' "$V" | jq -r '.result.value.username // .result.value.login // empty')"
if [ -z "$PW" ]; then echo "no password; ok=$(printf '%s' "$V" | jq -r '.ok') keys=$(printf '%s' "$V" | jq -c '.result.value|keys? // empty') why=$(printf '%s' "$V" | jq -r '.result.why // .error // empty' | head -c 300)"; exit 1; fi
[ -z "$UN" ] && UN="KryptonationYT"
export DISPLAY=:98
xdotool mousemove 775 325 click 1; sleep 0.5
xdotool key ctrl+a BackSpace; sleep 0.2
printf '%s' "$UN" | xdotool type --delay 50 --file -
sleep 0.4
xdotool mousemove 775 381 click 1; sleep 0.5
xdotool key ctrl+a BackSpace; sleep 0.2
printf '%s' "$PW" | xdotool type --delay 50 --file -
sleep 0.5
xdotool key Return
echo "typed ok userlen=${#UN} pwlen=${#PW}"
