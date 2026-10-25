
## 06:13Z state
- Live SOP Test = v426 (md5 eec9a774), PRIVATE. v422 first publish; v423 leap; v424 grounded targets; v425 landing hold/snap + lip; v426 water-line (y>=3.5) + not Drowning + arc height for lower targets.
- Rollbacks in files/game: surviveonpillars-TEST-pre-v422 (=v421 no Berserker), pre-v423..pre-v426. v426backup = current. Changelog appended through v426. BERSERKER-PUBLISHED.txt = 426.
- Real client runs: bz422a (rage carried him off, pillars ~88 apart -> redesign), bz423a (leapt at water bot), bz424a (leap reached bot on next pillar, KNOCKED OFF!, but dropped at lip), bz425a (target = bot in water standing on submerged base), bz426a running (14 min, started 06:13Z).
- Alt SOP_Tester8 granted Berserker; backup w/alt_backup.json (restore: altgrant_bz.py alt_backup.json restore?) -- check altgrant script usage before restore.
- tests: test_bz_server 73/0, smoke 2255/0, extras unchanged.

## 06:33Z DONE
- Live v426 PRIVATE md5 eec9a774. Real-client bz426a verified: leap from yellow pillar to bot 'Blue' on green pillar + landing slam; no-target roar+rage stays on pillar. Clip ingame.mp4 (29.5 s, 1.2 MB, from bz426a 64-93.5 s), ingame-front.png (+crop), ingame-back.png (+crop), ingame-slam.png, ingame-leap-sheet.jpg.
- Raw bz426a rec kept at work/realclient/runs/bz426a/rec.mp4; other run recordings deleted. /tmp cleaned.
