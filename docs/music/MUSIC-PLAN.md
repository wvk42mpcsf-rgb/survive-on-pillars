# Survive On Pillars: in-game music plan (draft, round 4)

Nothing here is in the game yet. RoundSystem is locked, so everything below is a **client-side LocalScript** that only *reads* existing round state (remotes / attributes / the player's position). Nothing changes on the server.

## What ASTD and similar games do
- Lobby and menu music loops while players wait. It fades out (instead of cutting) when the match starts.
- The match either has its own track or quiet ambience. The lobby song never plays over gameplay, so it stays special.
- A short sting (2 to 4 s) plays on win or loss, then the lobby track fades back in.
- Settings always have a Music on/off switch and a volume slider (lots of players mute game music; respect that).

## Flow
1. **Loading screen**: the theme starts at bar 1 (soft music-box intro, ~9 s) as the loading UI appears. Start it from ReplicatedFirst so it plays during loading. Fade in over 1 s.
2. **Lobby**: the same Sound keeps looping (Looped = true; the files are cut to loop seamlessly). There is no restart between loading and lobby.
3. **Round countdown starts** (the countdown text/attribute the client already sees): tween Volume to 0 over **1.5 s**, then Pause (not Stop).
4. **During the round**: no theme. Optional later: a quiet ambient bed (wind + water lapping, ~0.15 volume) or a separate round track.
5. **Player falls, round ends, or player is back in the lobby / spectating**: Resume and fade in over 2 s.
   - **Resume vs restart:** resume where it paused if the pause was under ~60 s. Otherwise restart at the start of the verse (TimePosition ≈ 9.2 s for r4-1 / 10.4 s for r4-2) so it doesn't come back mid-climax.
6. **Victory sting**: about 3 s, made from the hook's first bar (bells + strings) and played when *you* win. Duck the lobby theme for 3 s, then fade it back.
7. **Settings**: a Music toggle and a volume slider (0–100%, default 50%). Save locally with an attribute on the player, plus DataStore later if wanted. The default theme volume is ~0.35 because it's heard constantly.

## Roblox setup
- `SoundService` has a `SoundGroup` "Music" (Volume = settings value) and a `SoundGroup` "SFX". Theme, sting and ambience go in Music. The settings slider only changes `Music.Volume`.
- Sounds are created by the client (e.g. in a `MusicController` LocalScript under StarterPlayerScripts, plus a tiny ReplicatedFirst starter for the loading screen). Use `TweenService` for fades.
- **Hooking round state client-side only**: listen to the existing round-state remote/attribute (whatever the HUD already uses for countdown / round start / round end). As a fallback, poll whether the local character is on a pillar vs. in the lobby area. Never edit RoundSystem.

## Upload / cost (0 Robux)
- Upload the audio through Creator Hub → Creations → Audio (or Studio Asset Manager). **OGG is preferred** for in-game looping (MP3 adds a tiny gap at the loop point). Both files are well under the 7 min / 20 MB limits.
- Audio uploads are free within the monthly upload allowance for ID-verified accounts. They go through moderation (minutes to a few hours).
- Privacy: new audio is private to the uploader/group. Upload it from the **same account or group that owns the game**, or grant the game permission in the asset's Permissions tab, or it will be silent in-game.
- Because we composed it ourselves, there are no copyright issues; keep the .mid files as proof of authorship.
