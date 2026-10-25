# Win screen v2 (gui2 lane, round 2) - install note for lane A
Source: night/gui2/WinScreen/WinScreenV2.lua (LocalScript source, ASCII only)

## Install (ADD, nothing replaced)
1. Create a LocalScript `StarterPlayer.StarterPlayerScripts.WinScreenV2` with Source = WinScreenV2.lua.
2. Nothing is removed and RoundUILocalScript is NOT edited: the new script keeps RoundUI's old `WinnerModal` + `WinnerBackdrop` hidden (Visible forced false) and draws its own `PlayerGui.WinScreenGUI` (ResetOnSpawn false, DisplayOrder 55).
   Nothing goes to ServerStorage.SOPvNNN_Removed (no original is replaced). Rollback = delete or disable WinScreenV2; the old modal works again on its own.
3. Untouched: RoundSystem (server, same "Winner" texts), RoundUILocalScript (still plays the Victory sound, banners, kill feed), RoundPopupSkin, SopUI, DeviceProfile, DataStore code.

## Same behaviour as RoundUI's WinnerModal (v55/v80)
Opens on RoundUIEvent "Winner" with the server's texts: "<name> won the round!" -> VICTORY!, "DRAW! ..." / "Draw / No Winner" -> DRAW!, "Round ended early" -> ROUND OVER!.
Closes on AWESOME!, the X, the backdrop, console B (DP_Close), or by itself after 7 s. Survives the lobby respawn (re-opened settled if SopUI's panel closed it on CharacterAdded inside the window). Writes shared.SOP_RoundMemo.winnerDismissedAt / evWinnerAt like RoundUI.
Rewards shown are the server's real numbers (RoundSystem: +1 win, +100 coins x2 DoubleCoins / x1.5 VIP, +250 Battle Pass XP); "YOUR REWARDS" only for the winner, "WINNER GETS" for everyone else; draws show "NO REWARDS THIS ROUND". Look only, nothing is granted here.
Headshot: rbxthumb AvatarHeadShot of the winning player (named "Headshot"); bots get our ic_profile art.

## Assets
SopUI art (rays_card, fx_softglow, ic_profile, pattern) + ICON-IDS.json: hud_trophy, hud_crown, cur_cash, cur_xp, hud_alive. No new uploads.

## Test (memory-only; the script is created in memory, the place is never written)
cd night/gui2/_test && TEST=test_winscreen.luau bash run_all.sh WinScreen ../WinScreen/WinScreenV2.lua
Result on v239backup: ALL PASS on 8/8 devices (36 checks each): builds closed, own ResetOnSpawn=false gui, Winner opens it, old WinnerModal+backdrop stay hidden, centring (bbox), safe screen, scale >= 0.6, min text, no emoji/default images, Fredoka only, name/title/crown/rewards/AWESOME, confetti running, still up after a respawn, AWESOME closes, draw (no rewards/crown/confetti), auto-close after 7 s, bot winner with our art, X closes, 0 script errors.

## Not play-tested
Emulator + mockups only (night/mockups/gui2-winscreen-pc.png, gui2-winscreen-phone.png, gui2-winscreen-draw-phone.png; the real headshot only loads in Roblox). The crown drop/bounce and the falling confetti are motion.
