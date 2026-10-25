# V48 PLAN (worker be460ab1) — Free Rewards -> Invite Friends / 10 rolls per 24h
Start: TEST.rbxl md5 ef50602105f3f9a9d79f15689fc78c4f == v47backup. pre-v48 saved.
Steps: [x] apply (TEST.rbxl = v48 sources, re-applied from pre-v48) [x] compile [x] harness UI 4 sizes x GroupId 0/4242 (bugfix/harness_v48_rewards.luau) [x] daily harness_v48_daily [x] server harness_v48_server 22/22 [x] render files/game/rewards/v48 [x] publish v48 [x] smoke [x] backup [x] plan entry [x] report sent to root. DONE.
DESIGN (decided t+3min):
- Sources in bugfix/v48/. Current v47 dump at /tmp/v47src (regenerate: ./lune run bugfix/dump.luau <rbxl> /tmp/v47src).
- NEW SSS.InviteRewards (Script): RS.InviteRewards RemoteEvent. client->("step","invite"|"like"|"favorite"), ("group"), ("claim").
  attrs: InviteStep_Invite/Like/Favorite (saved), InviteStep_Group (live IsInGroup), InviteRollsLastClaim (saved, os.time).
  server->client ("claimed",10) ("wait",secs) ("steps") ("error"). GroupId = ShopConfig.GroupId (0 = coming soon, not required).
- DataManager: new keys inviteRollsLastClaim (0), inviteSteps ({}) in defaultData/applyData/collect.
- KitHandler: ClaimDailyRoll handler disabled (DAILY_ROLL_ENABLED=false early return).
- DailyView: v42src bar layout + v46 UTC hunks (no Free Roll pill).
- RewardsView v48: title "Free Rolls!"; rows: InviteCard (hero) / Step1 Like, Step2 Favorite, Step3 Group (3 across) / ClaimBar (status text + lime ClaimRolls pill).
  HUD.Icon gets "RewardsDot" when the 24h window is open. No 500-cash claim in UI (LikeForReward server untouched, legacy frame hidden).
- Invite done = GameInvitePromptClosed with recipients; fallback: empty list but prompt open >=4s counts (recipientIds may be empty on some platforms).
