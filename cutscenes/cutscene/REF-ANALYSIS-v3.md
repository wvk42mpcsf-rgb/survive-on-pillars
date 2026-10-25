# INFINITY ROLL CUTSCENE: REFERENCE ANALYSIS v3
Written Oct 24, 2026 (00:30Z). Analysis only: no game changes, nothing published.
Inputs measured on this box: crk-cotton-ref.webm (640x360, 30 fps, 39.2 s), Nguyen's CRK quote-card recording (the same YouTube clip played on his phone, 7.95 s), nguyen-ref.mov, his CRK reveal screenshot, tiktok-ref.mp4 (first 9 s, 1080x1920 at 60 fps; the picture is a 1080x608 band at y 652), nguyen-v466-test.mov, v466-REVIEW.md, and w2/src/SOPRollCutscene.lua.
Frame strips are in refs-v3/. Every timestamp below is measured from the file unless marked "est." or "unverified".

---------------------------------------------------------------------
## 0. THE BIG FINDINGS (read these first)

1. **The quote font was never Michroma. A game script forces every font to FredokaOne.** `StarterGui.FontEnforcer` (work/rbx/src/StarterGui.FontEnforcer.lua) runs `inst.Font = Enum.Font.FredokaOne` on every TextLabel/TextButton/TextBox in PlayerGui, and it does this on DescendantAdded. The cutscene's ScreenGuis live in PlayerGui, so the Michroma the code asks for (line 777) is overwritten the moment it is parented. The crop refs-v3/v466-quote-crop.png shows FredokaOne in Nguyen's recording. The banner, tags, ability card and speech box are hit the same way. That is most of the "font looks really bad" complaint: Nguyen has never seen the intended font.
   FIX (cutscene-side only): add `local function lockFont(lbl, face)`, which sets `lbl.FontFace = face`, stores it, then `lbl:GetPropertyChangedSignal("FontFace"):Connect(function() if lbl.FontFace ~= face then task.defer(function() lbl.FontFace = face end) end end)`. Call it on every text object after the ScreenGui is parented, plus one `task.defer` re-apply pass over all labels. (The alternative is a one-line exclusion in FontEnforcer, `if inst:FindFirstAncestor("SOPRollCutscene") or inst:FindFirstAncestor("SOPRollCutsceneUI") then return end`. That touches a non-cutscene script, so it needs Nguyen's OK.)
2. **CRK's quote card is VOICED, and the music drops out under it.** In the CRK clip the character speaks the quote ("You'd be surprised how one small light will light up so many roads!"). The voice starts at ~9.5 s, as the text appears, and runs to 13.4 s, past the end of the card and into the next shot. Under the voice the music has no bass at all (energy below 250 Hz is 0.6%, versus 76% in the gate fanfare), so the voice sits nearly alone. Right before it, at 8.25-8.5 s, there is a 0.25 s near-silence (-35 dB). That gap is a designed breath before the voice.
3. **CRK's reveal voice line plays AFTER the music has faded out.** The reveal swell hits at 21.75-22.0 s, the music decays from -14 to -40 dB by 24.75 s, and then the speech-box line plays dry over silence from 25.0 to 28.7 s ("I hope this light will reach all corners of this land."). After the line the clip is silent (28.86-34.18 s, measured). So the order is: music payoff, then the music clears, then the voice owns the moment.
4. **CRK's quote text is not typed.** The crown emblem flashes in large (~45% of screen height) and shrinks and dissolves into the centre over ~0.4 s. The whole text block fades in over about 2 frames (9.87-9.93 s) as the crown dissolves. It holds ~1.6 s and fades out over ~0.25 s while the crown re-forms small, then a white bloom ends the card. For a 64-character line, a soft light-sweep reveal synced to a voice reads far better than a letter-by-letter typewriter (spec in §1).
5. **The rock hit currently lasts about one frame at 8 fps** (refs-v3/v466-burst-crack-8fps-12-15.jpg). T.rockGo 13.25 → rockHit 13.8 → black 14.0 gives the crack 0.2 s, and the approach is never readable. A slow-mo rock plus a staged crack needs ~2.2 s (§5). That pushes the reveal to ~17.7 s, still inside 12-18 s. **This conflicts with the music timestamps in the brief (boom 12.8, heartbeat 14-16.5, reveal 16.5).** §3 gives the cue on the v3 timeline. If the builder keeps the v466 timing instead, shift every event after the boom by the same amount.
6. **The lavender armour comes straight from the light values.** LOOK.keyColor = (176,190,255) is a blue-lavender key, the rim is (255,70,228) at brightness 2.4, and the ambient is navy (20,22,38). White armour lit like that turns lavender. FIX: a neutral-warm white key (255,248,240) at brightness 1.6-1.8. Narrow the magenta rim (SpotLight behind and above, Angle 35, Range 10, brightness 1.2) so it only catches the silhouette edges. Ambient (34,36,44), OutdoorAmbient (26,28,36).
7. **CRK's reveal gets its "life" from the character's idle animation and drifting props, not from camera movement.** The camera between 23 and 33.5 s is near-locked (my registration test could not separate camera motion from the character's own motion). The cookie blinks, sways and breathes, the bells and orbs bob, and fireflies drift. Infinity's reveal needs a looping idle: a hover bob, breathing, a slow yaw sway, and a pulsing external rim light. His stance animation (ANIM.stance) should loop.
   The stiff "arms down" pose in v466 suggests the animations did not play on the copied rig. Unverified possible causes: animation asset ownership (an animation must be owned by the experience's creator), or the copy having no Animator under an AnimationController/Humanoid at play time. Add a debug print of `track.Length > 0` after load.
8. **The TikTok's energy follows dip → drop.** Its audio pulls back from -13 dB to -25 dB at 2.75-3.5 s while the orb builds, then slams to -3/-4 dB at 4.5 s, exactly on the burst and manga frame (a +20 dB jump). It uses TWO different black-and-white manga frames back to back, ~0.1 s each (4.7 s: a black sphere with a white starburst and speed lines; 4.8 s: a white field with black vertical speed streaks). Black foreground rock silhouettes then cross the lens during the beam.
9. **Remove the Skip button and also tap-to-skip during the cinematic.** The tap handler at line ~1613 currently calls goSkip() before T.tapOk. Nguyen asked for no skip. Keep the abort-and-restore paths (round start, death, leave) and the hardMax safety.
10. **Custom audio needs the right uploader.** Roblox only plays an uploaded audio or animation asset in experiences owned by the same creator (or with permission granted). The music cue and voice lines must therefore be uploaded by the account or group that owns SOP Test (universe 10770059892), through its Open Cloud key, or they will be silent in the live game. Upload as OGG or MP3. Uploads go through moderation, so allow a few minutes before testing.

---------------------------------------------------------------------
## 1. CRK QUOTE CARD, FRAME BY FRAME (crk-cotton-ref.webm)
Strips: refs-v3/crk-quote-8fps-9.0-12.5.jpg, crk-quote-in-15fps.jpg, crk-quote-in-30fps-crop.jpg, crk-quote-out-15fps.jpg, crk-quote-text-crop.png, crk-crown-9.55.png

| t (s) | what is on screen |
|---|---|
| 9.00-9.30 | end of the magenta swirl transition, going to grey/white |
| 9.37-9.43 | pure white (2 frames) |
| 9.50 | the crown emblem fades in LARGE: ~45% of screen height, white with a soft outer glow, centred, plus a 4-point star glint at its top-left. Background: pale periwinkle sky gradient #DCE5FE, a little brighter at the centre |
| 9.57-9.77 | the crown rises to ~90% opacity, then starts shrinking (45% → ~25% of height) and fading. Tiny 4-point sparkles appear and drift across the frame |
| 9.83-9.93 | the crown dissolves into the centre while the whole 3-line text block fades in over ~2 frames (0.07 s). Not typed, not per word |
| 9.93-11.50 | full hold, ~1.6 s. Only the sparkles move (slow fall and twinkle). A sparkle passing in front of a letter whites it out briefly |
| 11.50-11.75 | text fades out (~0.25 s); the crown re-forms small (~17% of height) at the centre |
| 11.80-12.10 | white bloom (light leak) to full white, then cut to the black spotlight teases at 12.67 |
Card on screen: ~2.3 s. Voice: ~9.5-13.4 s, so it starts as the text appears and ends ~1.6 s after the card is gone. Classic J/L-cut audio bridging.

Typography (measured on the 640x360 frame at 10.6 s):
- Font: rounded, bold, humanist sans (CRK's own "CookieRun" face). Single weight, no outline, no glow, no gradient.
- Colour: one flat indigo-slate, measured #4F5193 (79,81,147), on #DCE5FE. Dark text on a light sky: high contrast without any effects.
- Layout: 3 lines, centred, ~17 characters per line (51 characters total). The block spans x 175-464 px (45% of width) and y 139-216 px (21% of height), so the block centre sits at ~49% of height. Line pitch ~26 px = 7.2% of height; cap height ~4.5% of height.
- Behind: the crown, a themed emblem from the character's own design, faint by the time the text is up.

### Infinity equivalent: the spec to build
Layout (inside the letterbox band, centred both ways; block centre at 50% of the band):
- Line 1: "Throughout the Galaxies and Universe," / line 2: "I alone am the Infinite one". The text is locked, so render it as written. ALL CAPS is a display choice: `string.upper` for rendering only, keeping the locked string in code. If Nguyen wants the capitalisation exactly as typed, use title-case rendering. Default: caps, because tracked caps are what make it read cinematic.
- Hierarchy: line 1 is the setup (smaller, cooler white); line 2 is the punchline (1.45x bigger, brighter, with the gradient). CRK has no hierarchy because its quote is soft. Infinity's is a declaration, and the size jump makes "I ALONE AM THE INFINITE ONE" land.
- Sizes (TextSize in px; band = viewport height minus both bars):
  - Line 1: band x 0.055 (phone 390 pt tall, band ~320 → 18 px; iPad 768/820 tall, band ~630 → 35 px; PC 1080p → ~48 px, cap at 46)
  - Line 2: band x 0.080 (phone 26 px; iPad 50 px; PC cap at 66)
  - Gap between the lines: 0.55 x line-2 size. Max width 84% of viewport width: measure with TextService:GetTextSize(FontFace via GetTextBoundsAsync) and scale both lines down together if line 1 exceeds it. UITextSizeConstraint MinTextSize 15.
- Tracking: Roblox has no letter-spacing property. Insert U+200A (hair space) between letters of line 1 and U+2009 (thin space) for line 2. If the reveal uses MaxVisibleGraphemes, these count as graphemes; with the gradient sweep below they don't matter.

Font (all exist in Roblox; set via FontFace, then lockFont from §0):
- **Pick: Playfair Display Bold, caps**: `Font.fromId(12187374765, Enum.FontWeight.Bold)` (free Creator Store font, listed in Roblox's "81 New Fonts" announcement with that id). A high-contrast cinematic serif reads ancient, divine and "godlike", which is the Gojo declaration register. Preload it: create a hidden TextLabel with it in ReplicatedFirst at join, or `ContentProvider:PreloadAsync({label})` before the cutscene starts, so a fallback face never flashes.
- Alt A (Enum-safe serif): `Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)`.
- Alt B (Instinct's pick, sci-fi): `Font.new("rbxasset://fonts/families/Michroma.json")`. Michroma ships only one weight (Regular), so it can't be "heavy". In caps it reads NASA/Interstellar, good for UI and weaker for a god's line.
- Keep Michroma for the INFINITY banner and tags, and Sarpanch Bold for the ability title (both already chosen in v466; they just never rendered because of the enforcer).
- Do NOT use FredokaOne, GothamBold (now Montserrat) or BuilderSans for this card: rounded and neutral faces kill the tone.

Colour, stroke and glow (on the dark navy card):
- Line 1: TextColor3 (232,236,255) cool starlight white, TextTransparency 0.05. UIStroke (120,40,140), Thickness 1 (phone) / 1.5 (iPad+), Transparency 0.6, ApplyStrokeMode Contextual. The stroke is a dark edge that separates the text from the stars, not a glow.
- Line 2: TextColor3 white with a vertical UIGradient (Rotation 90): 0 = (255,255,255), 0.55 = (255,236,250), 1 = (255,170,235) (white → pale pink at the bottom, the model's own white-to-neon). UIStroke (255,63,216), Thickness 1.5/2, Transparency 0.55.
- Glow: NOT a fat second TextLabel with a thick stroke (that is what made v466 look cheap; a stroke reads as an outline, not light). Use ONE soft ImageLabel behind line 2: the shared glow texture stretched to 115% of the text width x 260% of its height, ImageColor3 (255,79,216), ImageTransparency 0.84, ZIndex below the text. Behind line 1 the same at 0.92.
- After the write-on finishes, one shimmer: a duplicate white label of line 2 at TextTransparency 0.3 with a UIGradient on Transparency {0:1, 0.44:1, 0.5:0, 0.56:1, 1:1} (a narrow bright window), Offset tweened from (-1,0) to (1,0) over 0.7 s, Quad InOut. Run it once, then destroy the duplicate.

How the letters appear (replaces the 17 cps typewriter):
- Light-sweep write-on per line: a UIGradient on Transparency, NumberSequence {0:0, 0.46:0, 0.54:1, 1:1}, Offset tweened from (-1,0) to (1,0). The 8% soft edge means letters fade in left to right like light passing over them.
- Line 1: 1.75 → 3.95 s (2.2 s, ≈17 chars/s, matching the voice). Line 2: 4.20 → 5.40 s (1.2 s) plus a 4 px rise (Position Y +4 → 0, Quint Out).
- Hold until 6.05 s (≥0.65 s of full read after line 2, plus line 1 has been readable for 2+ s).
- If Nguyen insists on typing: per-WORD fade (each word its own label, 0.22 s fade + 3 px rise, start-to-start 0.17 s) is the tasteful version. Never per-letter for this length.

Emblem (the ∞ crest, in CRK's crown role):
- 1.00 s: fades in at 40% of band height, ImageTransparency 1 → 0.45 over 0.25 s, nebula-filled, with a 4-point glint at its upper-left lobe that pops (scale 0 → 1 → 0.6 over 0.3 s).
- 1.25-1.75 s: shrinks 40% → 26% of band height and fades to transparency 0.86 (Quint Out, 0.5 s) as line 1 starts writing. From there it stays faint behind the text, with a slow ±1.5% breathing scale on a 3.5 s period.
- Exit, 6.05-6.50 s: the text dissolves upward (TextTransparency → 1, Position Y -6 px, 0.3 s) into 10-14 small white and pink sparkles spawned along the lines. The emblem flares (transparency 0.86 → 0.35, scale 1 → 1.12, 0.25 s), then the frame zooms into the emblem centre with a 3-frame white-magenta flash (transparency 0.35, never full white) and cuts to the charge at 6.50.
- Background: v466's 3-layer parallax starfield stays. Add faint drifting 4-point sparkles like CRK's (8-12 on screen, 6-14 px, falling at 6-12 px/s, twinkle 0.6-1.4 s). Navy #05071A to #0A0D22 radial, brightest behind the text.

---------------------------------------------------------------------
## 2. CRK CAMERA LANGUAGE, TRANSITIONS AND REVEAL (strips: crk-overview-4-40.jpg, crk-teases-3fps-12-21.5.jpg, crk-reveal-6fps-20.8-24.8.jpg, crk-reveal-24.5.png, crk-reveal-33.png)

Beat timing in the clip (absolute video seconds):
| t | beat | transition into it |
|---|---|---|
| 4.0-5.0 | dark open with a lens flare | from black |
| 5.0-7.0 | gate fills the frame; light bursts through the seam; doors open | white flash 6.0 |
| 7.0-9.0 | the silhouette fills with an iridescent shimmer and grows toward the camera (push-in) | white |
| 9.0-9.4 | dark-magenta swirl whip with sparkles | whip, then white |
| 9.4-12.1 | quote card (§1) | white bloom out |
| 12.67-15.3 | spotlight tease 1: black frame, feathered oval (~75% width) vignette peeking at a detail; slow lateral pan, dust sparkles; fades in 0.3 s and out 0.3 s | through black |
| 15.6-17.3 | tease 2 (lantern) | through black |
| 17.6-20.0 | tease 3 (face close-up); exposure ramps up 19.3 → 20.0 to near white | ramp to white |
| 20.3-20.8 | full white, then a cloud-shaped white bloom dissolves | light-leak dissolve |
| 20.8-22.0 | reveal exposes down from over-bright to normal over ~1.2 s; corner vignette eases in | |
| 22.5 | NAME slides in from the right ("Cotton C…" partial at 22.80, complete by ~22.95) | UI 1 |
| 22.97 | NEW stamp pops; at 23.3 it is at its overshoot size; settles | UI 2 (+0.45 s) |
| 23.6-25.0 | speech box fades and scales in (half-transparent at 24.5, solid by 25.0); its text fades WITH the box (not typed) | UI 3 (+1.1 s) |
| 25.0-28.7 | voice line (§3) | |
Lessons: (a) every transition goes THROUGH white or black; there are no plain cuts between beats. (b) The suspense section is ~8 s of mostly-dark teases, and the dark-then-light contrast is what makes the warm reveal pop. (c) The reveal begins over-exposed and settles, so the light "arrives". (d) UI enters in a fixed order, name → NEW → speech, staggered ~0.45 s, then ~0.6 s.

Reveal composition (Nguyen's screenshot + 24.5/33 s frames):
- The character fills the LEFT ~55% of the frame and is cropped at the bottom (~110% of screen height tall): very big and close. The subject is clearly brighter and more saturated than the background, which is dimmed and vignetted.
- Name banner: top-right, x 60-97%, y 17-30%. Big rounded bold white with a thick dark outline (~3 px at 360p) and a drop shadow; the name is ~10% of screen height. The rarity pill sits above it, right-aligned (pink "Epic" pill with white text and a bevel); role pills sit below it (dark pills with icons).
- NEW: top-left (x 5-15%, y 5-20%). Red scalloped seal with yellow "NEW", dark outline, rotated ~-15°.
- Speech box: lower centre-right, x 42-80%, y 55-85%. White rounded rectangle with a tail pointing up-left toward the mouth; dark navy text, centred, 3 lines, ~5.5% of height.
- Background: themed decorations (branches, bells, glowing orbs), god rays from the upper centre behind the character, soft bokeh, fireflies drifting up. Props bob gently.
- Camera: essentially static during the hold. Motion = character idle + props + particles.
- CRK also has a SKIP button top-right throughout. Nguyen wants ours removed.

Infinity reveal, concrete:
- 17.70 s (v3 timeline): from black, the frame fades up over-exposed (ColorCorrection Brightness +0.35, Contrast -0.1, TintColor (255,240,252)) and settles to the normal grade by 18.9 s (Quint Out, 1.2 s). The god rays (ImageLabel billboard behind him, additive look, ImageTransparency 0.55 → 0.7) and the sparkles start AT the fade, not after.
- Framing: Infinity on the left 50-55%, cropped at the knees or hip; his face at ~32% from the top, in the upper third. He is the brightest object; the background has a 25-35% darker vignette.
- Camera push-in: FOV 34 → 31 (or a dolly of 1.2 studs) over the first 6 s (Sine Out), then a 0.25-stud slow drift loop. The "life" comes from: a hover bob of 0.12 studs on a 2.6 s period, breathing via the looped stance animation, a ±2.5° yaw sway on a 7 s period, a rim PointLight pulse of brightness 1.0 ↔ 1.35 every 2.4 s, and the halo/infinity ring decoration rotating 6°/s.
- UI order (relative to 18.90 s = light settled): banner slides in from +14% x with transparency 1 → 0 (0.38 s, Quint Out) at +0.00; NEW pops at +0.40 (scale 0 → 1.28 → 1.0, 0.32 s, Back Out, rotation -14°, plus a small burst of 6 sparkles); BLESSING and MYTHICAL tags pop at +0.55 (scale 0.6 → 1, 0.22 s, Back Out, 0.08 s stagger); speech box at +1.00 (scale 0.92 → 1, transparency 1 → 0, 0.45 s, Quint Out; tail toward his face); the voice line starts at +1.20; the speech text writes with the same light sweep as the quote (25 chars over the ~2.0 s voice); the ability card slides up last at +3.4 (after the voice ends; it is extra info and shouldn't compete with the voice); "Tap to continue" pulses at +4.0.
- Tap: only after +1.5 s (so a tap meant for the roll UI doesn't instantly close it). Close = 0.35 s fade to black → restore.

---------------------------------------------------------------------
## 3. CRK AUDIO (refs-v3/crk-audio.wav; audio-proof inspect: integrated -16.9 LUFS, true peak +0.9 dBTP, LRA 7.6 LU; interior silence 28.86-34.18 s)

Measured envelope (0.25 s windows) and band balance:
| t | level | content (band share) | read |
|---|---|---|---|
| 0.25-4.0 | -9.7 to -12.7 dB | sub <60 Hz 44%, bass 32% | huge low boom plus fanfare: the gate opening |
| 4.0-8.2 | -11 to -19 dB | bass 39%, mids 38%, air >5 kHz 5% | bright orchestral swell with chimes/glitter (inferred from the high-band energy; not identified by ear) |
| 8.25-8.5 | -29 → -35.6 dB | almost nothing | designed breath before the voice |
| 9.5-13.0 | -13 to -20 dB | mids 94%, bass 0.6%, sub 0 | VOICE (quote) with the music essentially out |
| 13.5-18.5 | -17 to -22 dB | bass 54%, mids 43% | dark low pad under the teases (suspense), steady, no pulse |
| 18.75-19.0 | swell to -14 dB | hi 2-5 kHz rises to 12% | brightening riser into the reveal |
| 21.75-22.0 | -14 dB hit | bass 43%, hi 12% | the reveal chord |
| 22.0-24.75 | -14 → -40 dB decay | | music rings out and is GONE before the voice |
| 25.0-28.7 | -12 to -21 dB | mids 92%, bass 0 | VOICE (reveal line), dry, over silence |
Key/tempo (approximate, from a chroma estimate): the fanfare sits on A/E (A major-ish), the suspense on G#/E, the reveal resolves on a strong E. Tempo is not strongly pulsed (an autocorrelation peak near 99-100 BPM, half-time 66). Call it rubato orchestral.
Voice: female, F0 ~240 Hz on the quote (lower, calmer, ~3.3 words/s, 13 words in ~3.9 s) and ~380 Hz on the reveal line (brighter, warmer, ~2.9 words/s, 11 words in ~3.75 s). English, close-miked, very light room, high-passed (nothing below ~250 Hz). Both lines are sweet and sincere, and both sit ALONE in the mix.

TikTok audio (first 9 s): -10/-15 dB opening, a pull-back to -25 dB at 2.75-3.5 s during the orb build, a +20 dB slam at 4.5 s on the burst and manga frames, then loud and sustained (-4 to -7 dB) under the beam.

### Spec: Infinity music cue (v3 timeline; reveal at 17.7 s)
Deliver as 4 separate files so each starts exactly on its visual trigger (no drift if a frame drops). All are OGG, 48 kHz, stereo, mastered to -14 LUFS integrated with a -1 dBTP ceiling. Key: D minor. Tempo: free/rubato until the reveal; the reveal theme is at 72 BPM.
- **M1 "approach" (0.00-12.00 s, plays at t=0):**
  - 0.0-1.0: a sub rumble at 30-45 Hz fading in from silence to -24 LUFS short-term, with a faint high shimmer at 0.45 s (the "one star blinks on" ping: a soft glass tone, D6, 0.6 s tail).
  - 1.0-6.5: a drone pad: a low D (D2) cello/synth pad plus a slow airy choir "ooh" on D-A, very quiet, rising +6 dB across the 5.5 s. ALL energy below 250 Hz drops 12 dB while the voice speaks (1.6-6.0 s): the CRK move. A single soft bell on D5 at 4.2 s, where line 2 starts.
  - 6.5-12.0: the charge riser: Shepard-tone/orchestral riser D → A over 5.5 s, a pulsing 1/8 synth bass that speeds up from 70 to 140 BPM (stage 2 at 9.0, stage 3 at 11.5 adds a reverse cymbal and a high string tremolo), a "suck-in" reverse whoosh in the last 0.6 s.
  - HARD CUT to digital silence at exactly 12.00 s (no tail, no reverb).
- **12.00-12.30: 0.30 s of total silence** (the code mutes all ambience too).
- **SFX at 12.30, the detonation** (separate Roblox sounds, keep v466's): a sine/sub boom (30-50 Hz, 1.5 s decay) + a heavy blast + debris crackle; the manga frame lands on the same frame.
- **M2 "slow-mo + crack" (13.30-15.50, plays at the slow-mo start):** the blast tail time-stretched and low-passed (≈400 Hz), a deep slowed heartbeat-like thud at 13.3, a pitched-down whoosh of the rock approaching (rising), then silence at the moment of impact (14.30) so the glass SFX (§5) is the only thing heard. After the impact, a sustained high glass ring (A6, fading).
- **M3 "black" (15.50-17.70):** near silence. Two heartbeats ("lub-dub", 60 BPM, at 15.9 and 16.9, -22 LUFS short-term, low-passed 180 Hz), one fading ember-chime at 16.4 (very quiet), and a reversed choir swell in the last 0.5 s (17.2-17.7) that rises into the reveal.
- **M4 "reveal" (from 17.70, plays at the fade-up):** a reveal chord on D MAJOR (the minor-to-major lift is the payoff): choir "aah" + soft string pad + a harp glissando up + a sparkle celesta arpeggio (D-F#-A-D, 1/16 at 72 BPM) for 3.0 s, swelling to -14 LUFS short-term at 17.7-18.9. Then a decay to a quiet bed (-30 LUFS) by 19.9 s. THE MUSIC DUCKS TO -34 LUFS FOR THE VOICE (20.1-22.1 s). Then **M4-loop**: a seamless 16-bar loop at 72 BPM (= 53.3 s), or a 26.7 s 8-bar loop: soft pad, slow celesta motif, very quiet choir, -28 LUFS, looped until the tap. Crossfade M4 → loop with a 1.0 s tail overlap.
Instrumentation summary: cosmic-orchestral (choir, strings, harp, celesta/glass bells) + synth sub and pulses. Nothing cute, no drums except the riser pulse and the boom.
If the builder keeps the v466 timeline (reveal 16.5): M1 ends 12.5, silence 12.5-12.8, boom 12.8, M3 14.0-16.5, M4 16.5. The slow-mo crack then doesn't fit, which is why v3 moves it.

### Spec: Infinity voice lines
Character voice: young-adult male, relaxed baritone-tenor (F0 ~110-130 Hz), confident with a faint smile. Calm and unhurried, never shouting. Gojo Satoru energy: he isn't straining; he is stating a fact. English.
- **V1 quote** "Throughout the Galaxies and Universe, I alone am the Infinite one." Starts at 1.60 s; total ≈ 4.2 s (2.7 words/s). A 0.35 s pause after "Universe,"; slight emphasis and slowing on "I alone"; "Infinite one" lower and softer, almost intimate, ending at ~5.8 s. Lines up with the light-sweep (line 1 1.75-3.95, line 2 4.20-5.40).
- **V2 reveal** "The Universe is Infinite." Starts at reveal +1.20 (≈20.1 s on v3). ≈ 2.0 s. Lighter, warm, with a hint of amusement; a tiny breath before "Infinite".
- Processing (bake into the file): high-pass at 110 Hz; gentle de-ess; a small plate reverb (decay 1.6 s, pre-delay 35 ms, 14% wet); a "god layer" copy of the line pitched -12 semitones, low-passed at 1.2 kHz, mixed at -20 dB under the dry voice (V1 only, adds weight without sounding like a monster); a 1-tap echo on the last word only (320 ms, -18 dB, low-passed). V2 drier (reverb 9% wet, no god layer). Peak -3 dBFS, ~-16 LUFS.
- Mix in game: when V1/V2 play, duck every music sound to 25% volume over 0.15 s (tween Volume) and restore over 0.6 s after; no SFX under V2.
- Generation path: a TTS voice on the box's vendor proxy, rendered at least 3 takes per line and the best one picked by listening metrics (words timed with faster-whisper so the sweep can sync). Upload via the owner's Open Cloud key (finding 10). Roblox in-engine effects (ReverbSoundEffect/EchoSoundEffect/PitchShiftSoundEffect) can stand in, but baked is more consistent across devices.

---------------------------------------------------------------------
## 4. TIKTOK FIRST 9 S (strips: tiktok-band-2fps-0-9.jpg, tiktok-impact-10fps-4.2-5.4.jpg)
| t | shot |
|---|---|
| 0.0-0.9 | close-up of the character inside a swirl of cyan wind streaks (thin curved strokes, motion-blurred), camera tumbling slightly |
| 1.0-1.4 | sudden zoom-out: the character small at centre inside a thin circular ring outline, a 4-point star glint; near-black teal void |
| 1.5 | transition: dark streaked speed lines (whip) |
| 2.0-3.5 | wide: a glowing orb/planet with a Saturn-like accretion ring; the character a small silhouette in front; gold/orange flecks on the ring edge; black asteroid silhouettes in the foreground; slow push |
| 3.5-4.4 | the ring brightens, the orb flares white with a gold burst (4.2), a white star flare (4.3), a white sphere bloom (4.4) |
| 4.5-4.6 | a thick white crescent shock-ring expands around the orb (a stylised brush stroke, not a thin line) |
| 4.7 | manga frame A: a black sphere with a white starburst plus radial speed lines (inverted) |
| 4.8 | manga frame B: a white field with black vertical speed streaks (the beam's silhouette) |
| 4.9-6.9 | a huge vertical cyan energy pillar with dark streak strokes; rock chunks fly across the FOREGROUND as black silhouettes; smoke billows at the bottom |
| 7.0-7.5 | exposure ramps to white |
| 7.5-8.5 | full white → cut |
Environment layers: (1) a near-black teal void (#02080B-ish), (2) tiny stars, (3) the glowing hero orb + ring (single hero light), (4) mid asteroids lit only on the side facing the orb, (5) foreground black silhouettes crossing the lens. Colour language: ONE energy hue (cyan) + ONE accent (gold flecks) + black and white. For Infinity: white + neon magenta (255,63,216) energy, pale pink (255,190,240) highlights, and starlight (222,230,255) as the cool accent. No gold, no cyan, no saturated purple fills.
Camera: tight-wide-tight rhythm (close swirl → sudden pull to a wide → slow push into the event). Moves are either very slow pushes or 1-2 frame whips; nothing in between.
Energy language: thin curved strokes (never tubes), stylised thick crescent shock-rings, flat graphic B/W frames, sparkle glints. Lighting: only the orb lights the scene; everything else is silhouette with a rim.
Borrow for the charge: start CLOSE on the core in his hands, with magenta wisps as thin streak strokes spiralling in (0.0-1.5 s of the shot), then pull back to the 3/4-front hero orbit; foreground rock silhouettes crossing the lens at least twice; a crescent shock ring at the detonation; two different manga frames (A then B) instead of one.

---------------------------------------------------------------------
## 5. THE CRACK-THE-LENS SEQUENCE (slow and readable). Starts 13.30 s on the v3 timeline
References (I did not watch these frame by frame here; described from what they are known for):
- Super Smash Bros. Ultimate "Screen KO": the launched fighter flies toward the viewer, slams into the "screen", cracks it with radial lines from the impact point, and slides down the glass. All-characters compilation: https://www.youtube.com/watch?v=Vv6AsI68oV8 · https://www.ssbwiki.com/Screen_KO. Borrow: the object's approach is READABLE (slow, big in frame) before contact, and the crack is centred on the contact point, off the frame centre.
- Final Fantasy X battle transition: the screen shatters into glass shards that fall away, revealing the next scene. Recreation and explanation: https://github.com/cognoscola/screen_break_effect. Borrow: shards with light catching their edges; the option to drop the shards to reveal BLACK.

Timeline (60 fps frame counts in brackets):
1. **13.30-14.30, slow-mo approach (1.0 s, 60 f).** One rock (dark basalt, faceted, 8-14 visible faces; a low-poly MeshPart, never a sphere; colour (38,36,46) with a thin magenta rim from the blast behind it and 2-3 hairline glowing pink fissures) tumbles toward the camera from ~45 studs away, off-centre (aim at screen point x 0.58, y 0.44). Speed ramp: 13.30-13.55 at normal speed (it flies out of the blast), 13.55-14.15 slowed to 0.2x (everything slows: ParticleEmitter.TimeScale = 0.2 on all emitters, debris tween speeds x0.2, the blast flicker slows), 14.15-14.30 back to 1.0x for the snap into the lens. Camera: a tiny push toward the rock, FOV 70 → 58; DepthOfFieldEffect FocusDistance tracks the rock (FarIntensity 0.35) so the blast behind goes soft. The rock grows to fill ~40% of the frame by 14.25. Audio M2 (§3).
2. **14.30, impact (frame 0).** A 2-frame magenta-white flash (Frame overlay, BackgroundTransparency 0.35, colour (255,232,250)); camera kick 0.5 stud back + 4° roll, damped over 0.25 s; the rock instantly becomes a dark shape at the impact point and drops out of frame over 0.2 s (or is hidden behind the crack's crush spot). SFX: glass break (PlaybackSpeed 0.85) + a sub thump + v466's "clang" at 40%.
3. **Crack propagation in 4 stages (14.30-15.20, 0.9 s).** Four full-screen transparent PNG layers (1024x1024 max, Roblox's image limit; draw in white with a dark offset shadow line 1 px down-right for the refraction look; lines thicker (3-4 px) near the impact point and tapering to 1 px), each anchored on the impact point and revealed by tweening ImageTransparency 1 → 0 with a 0.96 → 1.0 scale:
   - S1 14.30-14.38 [5 f]: an opaque white "crush" spot (≈3% of the screen width) with tiny chips, plus 6-8 short radial cracks to radius 8%.
   - S2 14.38-14.58 [12 f]: radial cracks extend to radius ~35%, forking once each; the first concentric ring at radius ~6% connects them.
   - S3 14.58-14.88 [18 f]: the radials reach the screen edges; 2 more concentric rings at ~14% and ~26% join them into a spider web. A soft "creak-tick-tick" SFX on each ring.
   - S4 14.88-15.20 [19 f]: shards become visible. 5-7 wedge-shaped panels between cracks get a slight 2-4 px offset and a faint white tint (0.9 transparency) so they read as separate glass pieces. Specular glints: a narrow white highlight travels along 3-4 crack edges (a UIGradient sweep, 0.25 s each, staggered). 15-25 tiny glass-dust particles (2D) fall from the crush spot.
   During S2-S4, darken the scene behind by 20% and desaturate it by 30% (ColorCorrection), so the crack reads as the brightest thing.
4. **15.20-15.50, hold (0.3 s, 18 f).** Nothing moves except one late micro-crack that spurts from the outer ring at 15.35 (with a tiny "tick") and the dust. A high glass ring tone fades.
5. **15.50, cut to black.** Default: a HARD cut to true black (strongest). Option: an FFX-style drop, where the 5-7 shard panels fall and rotate away over 0.35 s, revealing black. All sound cuts with only a short reverb tail.
Then black 15.50-17.70 (2.2 s; M3 heartbeat), reveal at 17.70.

---------------------------------------------------------------------
## 6. NGUYEN'S DIRECT ASKS, FOLDED IN
- Skip button: REMOVE the button, SND.skip, goSkip and the pre-tapOk tap-to-skip. The cinematic always plays through (~17.7 s). Keep the abort+restore on round start/death/leave, hardMax, and tap-to-close on the reveal after +1.5 s.
- Quote font and colour: §0 finding 1 (the enforcer fix) + §1 (Playfair Display caps, starlight-white / white-to-pink gradient, thin dark/magenta strokes, a soft image glow instead of fat strokes, light-sweep write-on).
- Custom music + voice like CRK: §3. Voiced quote on the card with the music ducked under it; reveal voice AFTER the music settles.
- "Crack more slowed so you can see the process": §5 (a 1.0 s slow-mo approach, a 0.9 s 4-stage crack, a 0.3 s hold).

---------------------------------------------------------------------
## 7. RANKED IMPROVEMENTS vs v466 (most impact first), each with the exact fix
1. **Fonts never render (FredokaOne enforcer).** → lockFont() on every cutscene label (§0.1); preload Playfair/Michroma/Sarpanch before start; verify in client with `print(label.FontFace.Family)`.
2. **Armour reads lavender.** → key light (255,248,240) at 1.6-1.8 from front-left 35° above; magenta rim as a SpotLight behind and above (Angle 35, Range 10, brightness 1.2); ambient (34,36,44); bloom threshold stays 1.6; the core light max 2.2 at ≥2 studs from the chest. Also check the ColorCorrection TintColor isn't pink (keep (255,255,255) except for deliberate flashes).
3. **Stiff pose / no animation.** → Confirm the stance/hold/conjure tracks load and play on the rig copy (Animator under Humanoid, owner-uploaded anims, `track.Length > 0` after a short wait, Priority Action, Looped where needed). Charge = the "conjure/hold" pose with the core between his hands; reveal = the looped stance + hover bob (§2).
4. **Rock hit unreadable, crack = lightning lines.** → §5 in full (slow-mo approach, faceted basalt rock, 4 staged PNG crack layers with refraction shadows, shards + glints, hold, hard cut). New crack art required: v466's crack image (127405051694448) is the lightning-line one.
5. **No custom music or voice; the music doesn't follow CRK's structure.** → §3: 4 music files (M1-M4 + loop) + V1/V2 voice, the music ducked under the voice, the 0.3 s silence before the boom, the major-key lift on the reveal.
6. **Quote card typography and motion.** → §1: caps, a 2-line hierarchy (line 2 1.45x), the CRK-style emblem intro then recede, the light-sweep write-on synced to V1, the dissolve-to-sparkles exit with an emblem flare.
7. **Skip button.** → removed (§6).
8. **Charge camera shows his back.** → orbit arc only within ±70° of his facing: start low front-left (-55° yaw, 20° below eye line, 9 studs), arc to hero front-right (+25° yaw, 8° below eye line, 6.5 studs) over 5.8 s, Sine InOut. Open the shot with a 1.2 s close-up on the core and hands (TikTok tight → wide).
9. **Rings are plain ellipses.** → build ∞ (lemniscate) paths: Beam segments or a Trail on an attachment moving along x = a·cos t / (1+sin²t), y = a·sin t·cos t / (1+sin²t) (a = 3 studs), tilted 20°. Thin (Trail Width 0.06-0.12, LightEmission 1, WidthScale tapering to 0), lifetime 0.5 s; 2 rings at different tilts and speeds (0.35 and 0.5 rev/s), contracting to a = 1.6 in stage 3.
10. **Burst floods the frame with saturated purple; a sustained white frame after.** → the starburst core white with a magenta fringe ONLY at the outer 25% of the rays; the rays' ImageTransparency ≥0.3; two manga frames (A: black field + white starburst + speed lines; B: white field + black speed streaks), 3 frames each at 60 fps (≈0.05 s); then a thick crescent shock ring (TikTok style); flashes are never longer than 3 frames.
11. **Asteroids look like blurry purple cubes.** → low-poly rock MeshParts (or unions of 3-4 rotated WedgeParts) in 3 sizes (0.6, 1.4, 3 studs), basalt (38,36,46), Material Slate or Basalt, Reflectance 0; lit by the core (one side) + rim; foreground silhouettes crossing the lens twice during the charge.
12. **Reveal backdrop seam on the right + aliased planet limb.** → make the backdrop one continuous wrap: a big sphere/cylinder inside facing in (or 3 billboards that overlap by 15%), never a flat panel edge in view at the widest FOV; the planet as a high-segment MeshPart sphere (or a 1024 px image with a soft atmospheric edge gradient), not a low-poly part. Replace the black slab and blob with the floating obsidian rock lit by a magenta under-glow.
13. **Reveal feels static.** → §2: exposure settle, push-in FOV 34 → 31 over 6 s, idle bob/sway/breath, rim pulse, sparkles rising (12-20 at a time, 0.6-1.6 studs/s), god-ray shimmer (rotate 2°/s, transparency flicker ±0.05).
14. **Roblox top-bar buttons visible; letterbox barely reads on iPad.** → `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)` for the cutscene and restore to the previous state on close (store each type's previous value); bars pure black (0,0,0), height 11% (9.5% on 20:9+), with a 2 px dark-navy inner edge so they separate from the black space on iPad. The Roblox menu button itself can't be hidden; place nothing important under it.
15. **UI entrance order and style.** → §2 timings: name slides from the right, then NEW pops with overshoot, then tags, then the speech box with the voice, then the ability card last.
16. **Rarity tag colour.** v466 is correct (SopUI Mythical pink, via mythicColors()). Keep it.

---------------------------------------------------------------------
## 8. THE v3 TIMELINE IN ONE TABLE (seconds)
| 0.00 | true black; bars in by 0.50; M1 sub rumble starts; star ping 0.45 |
| 1.00 | quote card fades up; emblem crest 1.00-1.75 |
| 1.60 | V1 voice starts (music below 250 Hz ducked) |
| 1.75-3.95 | line 1 light-sweep |
| 4.20-5.40 | line 2 light-sweep + rise; bell on D5 at 4.2 |
| 6.05-6.50 | text → sparkles, emblem flare, zoom flash |
| 6.50 | CHARGE: close on the core (6.5-7.7), pull to the orbit; stage 2 9.0; stage 3 11.5 |
| 12.00 | M1 hard cut; total silence |
| 12.30 | DETONATION: manga A (3 f), manga B (3 f), starburst, crescent shock ring, boom SFX |
| 13.30 | slow-mo rock approach (M2) |
| 14.30 | impact; crack S1-S4 to 15.20 |
| 15.20-15.50 | hold |
| 15.50 | hard cut to black (M3 heartbeats 15.9, 16.9; reverse swell 17.2-17.7) |
| 17.70 | REVEAL fade-up (M4 D-major chord) |
| 18.90 | UI sequence starts (banner, NEW +0.40, tags +0.55, speech box +1.00) |
| 20.10 | V2 voice (music ducked); speech sweep |
| 22.30 | ability card; then "Tap to continue"; loop music |
Active cinematic: 17.7 s (inside 12-18).
