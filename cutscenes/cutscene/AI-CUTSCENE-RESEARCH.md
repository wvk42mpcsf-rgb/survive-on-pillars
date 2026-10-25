# How the viral "AI" Roblox gacha cutscenes are made (research, Oct 24 2026)

## Bottom line
- The creators showing their method don't use AI as a one-click "make a cutscene" button. **Claude (Opus 5.5) runs in Claude Code, hooked up to Roblox Studio and Blender through MCP.** It writes the Luau, builds the instances (ParticleEmitters, Beams, tweens, camera), drives Blender to model meshes and render texture sequences, and uploads assets through Open Cloud. **The images come from a separate image model** (ChatGPT, or Flux). The human writes the prompts, makes or picks a reference image, gives feedback round after round ("refining it while it works"), and does the final timing.
- **Kurumi / Anime Card Dice: the "fully made by Opus 5.5" claim is UNVERIFIED.** The TikTok caption and the YouTube mirror don't mention AI. The only creator words are the on-screen text "Took 3 days to make this but it looks beautiful". The one public comment asking ("Is this ai or nah") got no reply. Sources: TikTok https://www.tiktok.com/t/ZPLACvpHk/ (fetched); YouTube mirror by PickOrKick Games https://www.youtube.com/shorts/h-R4xOPWVRc (fetched, comments read).

## Creators' own words (all fetched)
- fwjelaa, "How to Make VFX in Roblox with AI (Claude Opus 5.5 + FREE SKILL)": "I make a reference picture, drop it into Claude Code together with my VFX skill file, and Claude builds the aura in Roblox Studio with VFX Studio's effects… One reference picture and a couple of follow-up prompts." His tools: Claude Code (Opus 5.5), Studio MCP, the VFX Studio plugin, and ChatGPT for the reference picture. https://youtu.be/-Ax_uc0x-UE
- SyphoDev, full workflow video (195k views): Claude Code + skills (SKILL.md) + Studio MCP + Rojo; "Flux on Cloudflare Workers AI for images and icons, Hi3DGen… for 3D models, Blender to get them under Roblox's triangle limit, and the Roblox Open Cloud API for uploads." https://www.youtube.com/watch?v=afuKhenJldY
- MrWonderHow, Ice Slash VFX: Claude, through Blender MCP, "generates VFX mesh and animation in Blender… exporting texture sequences and flipbooks… setting up animated texture mesh… Bloom". https://www.youtube.com/watch?v=r-714VT-k1U. He also built a reusable "cutscene skill" covering camera, animation, dialogue, particles, sound triggers and sequencing: https://www.youtube.com/watch?v=G7FIIh5Vr2Y. And an impact frame made with ChatGPT, plus camera blur, shake and flashes: https://www.youtube.com/watch?v=l9Qx5orXbs8
- fwjelaa's animation skill: frames from a reference video → blocked out in Blender → checked against the reference → imported into Studio. https://www.youtube.com/watch?v=QWRjV_7u-XE
- Blovica (one of Nguyen's picks) captions their work "cutscene vfx, commission #vfxartist", which reads like a human VFX artist, no AI mentioned. https://www.tiktok.com/@blovica/video/7690294293059161357. @dollglitchhunt is a Sol's RNG news/clip account, not a creator (15 recent captions read). I couldn't read the @animecarddice, @not_m1nh or @intensityrb profiles (TikTok wouldn't return them).

## What's in the Kurumi clip (my own frame grids; it's a Studio playtest filmed off a monitor, with Studio's toolbar visible)
1. Full-screen 2D illustration ImageLabels: the Kurumi portrait, and the eye close-up with a clock iris. The clock hands look like separate images rotating on top of the eye, and the Roman numerals are drawn into the iris.
2. A full-screen spiral image spinning (the transition).
3. A 3D stage under red lighting: a glass orb on a disc, neon rings, Roman-numeral clock pieces floating as parts/billboards, and red slash/streak beams.
4. A flash-cut to a white silhouette, then a card flip showing the art with a sparkle/swirl frame.
5. Most shots last 0.5–1 s, with one colour flooding the whole screen and heavy bloom.
6. The audio in the post is a flat music bed (RMS steady at about −22 dB), so it gives no evidence about SFX. Guess: the TikTok sound replaced the game audio.

## Top 8 techniques to use (actionable)
1. **Bring the AI into Studio.** Claude Code + Studio MCP + a Blender MCP, with one "cutscene skill" file holding our house rules. That way it builds and iterates inside Studio instead of handing us scripts (sources above).
2. **Make a reference picture first** (an image model), then build to match it (fwjelaa).
3. **Full-screen 2D art layers in a ScreenGui:** ImageLabels plus sprite sheets stepped with ImageRectOffset/ImageRectSize. https://devforum.roblox.com/t/easysprite-spritesheet-handler-flipbook-animator/3055290
4. **Flipbook ParticleEmitters** for energy, sand and sparks: 2×2, 4×4 or 8×8 grids, or Custom (FlipbookSizeX/Y from 1–64, any rectangle; this was a Client Beta in Oct 2025 and I didn't confirm it has fully shipped). Modes: Loop, OneShot, PingPong, Random. Leave transparent padding between frames. https://devforum.roblox.com/t/animated-particles-with-the-particle-flipbooks-beta/1718023 · https://devforum.roblox.com/t/client-beta-optimize-your-particle-animations-with-custom-flipbook-layouts/4005128 · https://create.roblox.com/docs/effects/particle-emitters
5. **Blender-made slash/swirl meshes with rendered texture sequences** (an animated texture on a MeshPart). Scrolling uses OffsetStudsU/V. https://devforum.roblox.com/t/scrollable-textures-for-meshparts/2820890
6. **Rotate split layers** for the "clock in the eye" look (separate hand images, TweenService), plus a full-screen spinning spiral to cut between shots (seen in Kurumi).
7. **Colour flood + Bloom + ColorCorrection punches**, a 2–3 frame white flash, and a silhouette flash before the reveal (Kurumi; MrWonderHow uses Bloom/flash/shake).
8. **Camera shake and blur on impacts**, and impact frames drawn as single images (MrWonderHow l9Qx5orXbs8).

## Recipe: everything custom
- Images: generate or draw them as PNGs. Flipbooks are 1024² sheets: 8×8 means 64 frames of 128 px; 4×4 means 16 frames of 256 px. A frame drawn ≤1024 is the safe size. Roblox now renders textures up to 4096 "if a client device has enough resources", and the decal upload page still says 1024 (https://devforum.roblox.com/t/decal-upload-page-still-mentions-1024x1024-limit-instead-of-4096x4096/4526770). Open Cloud image upload: png/jpeg/bmp/tga, ≤20 MB, smaller than 8000×8000, cannot be updated in place (https://github.com/Roblox/creator-docs/blob/main/content/en-us/cloud/guides/usage-assets.md).
- Moderation: images get reviewed. DevForum reports it often takes about 5 minutes and sometimes much longer (https://devforum.roblox.com/t/how-long-does-it-take-for-a-decal-to-be-approvedrejected/331206). Text baked into an image increases the risk (Reddit https://www.reddit.com/r/robloxgamedev/comments/u5z7ql/). Keep text as TextLabels, not baked in.
- Phone performance: "clients automatically deactivate flipbooks when they are low on memory, which is likely for older mobile phones… Reusing textures costs less memory" (Roblox docs, link above). Mobile particle limits are much lower. Guess: put one or two big sheets per cutscene into ContentProvider:PreloadAsync before playing, and reuse each sheet across beats.

## Sound
- No creator sources on cutscene SFX. General editing practice is to layer whooshes, risers and impacts on every cut (https://www.youtube.com/watch?v=JOm_EqBoW0M). Guess: a riser into the reveal, an impact on the flash, then 0.2 s of silence before the card. Audio uploads cap at 100/month ID-verified, 10/month otherwise (Open Cloud doc above), so batch the SFX.
