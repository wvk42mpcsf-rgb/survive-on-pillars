#!/bin/bash
# usage: TASK=<task> MODE=list|create bash devprod.sh   (Open Cloud developer products, SOP Test universe only)
UNIVERSE=10770059892
W=/home/user/tab/.wallet-capability.json
KEYJSON="$(curl -s -m 30 -H "authorization: Bearer $(jq -r .token $W)" -H 'content-type: application/json' -d '{"action":"vault.value","task_id":"'$TASK'","arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"create the Global 2x Luck (1 Hour) developer product on SOP Test"}}' "$(jq -r .base_url $W)/capabilities/wallet" | jq -c .result.value)"
KEY="$(echo "$KEYJSON" | jq -r '.password // .value // empty')"
[ -z "$KEY" ] && { echo "no key: $(echo "$KEYJSON" | head -c 200 | sed 's/[A-Za-z0-9_-]\{30,\}/<redacted>/g')"; exit 1; }
if [ "$MODE" = "list" ]; then
  curl -s -m 60 -w '\nHTTP %{http_code}\n' "https://apis.roblox.com/developer-products/v2/universes/$UNIVERSE/developer-products/creator?pageSize=50" -H "x-api-key: $KEY"
elif [ "$MODE" = "create" ]; then
  curl -s -m 60 -w '\nHTTP %{http_code}\n' -X POST "https://apis.roblox.com/developer-products/v2/universes/$UNIVERSE/developer-products" -H "x-api-key: $KEY" \
    -F "name=Global 2x Luck (1 Hour)" -F "description=2x luck for EVERYONE in the World for 1 hour! Buying again adds another hour." -F "price=2499" -F "isForSale=true" ${IMG:+-F "imageFile=@$IMG;type=image/png"}
fi
