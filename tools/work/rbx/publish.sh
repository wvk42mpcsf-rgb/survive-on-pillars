#!/bin/bash
# usage: TASK=<current task id> PLACE=<placeId> UNIVERSE=<universeId> FILE=<rbxl> bash publish.sh
W=/home/user/tab/.wallet-capability.json
KEYJSON="$(curl -s -m 30 -H "authorization: Bearer $(jq -r .token $W)" -H 'content-type: application/json' -d '{"action":"vault.value","task_id":"'$TASK'","arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"publish SOP Test place via Open Cloud"}}' "$(jq -r .base_url $W)/capabilities/wallet" | jq -c .result.value)"
KEY="$(echo "$KEYJSON" | jq -r '.password // .value // empty')"
[ -z "$KEY" ] && { echo "no key: $(echo "$KEYJSON" | head -c 200 | sed 's/[A-Za-z0-9_-]\{30,\}/<redacted>/g')"; exit 1; }
curl -s -m 120 -X POST "https://apis.roblox.com/universes/v1/$UNIVERSE/places/$PLACE/versions?versionType=Published" -H "x-api-key: $KEY" -H "Content-Type: application/octet-stream" --data-binary @"$FILE"
echo
