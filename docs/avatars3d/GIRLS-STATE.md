# Girl avatars: state as of Oct 18, 2026, 9:15 AM ET

Plan change (Nguyen, 9:03 AM): one blessing at a time, starting with Sloth. The girl work is paused. Nothing is running.

## Locked
- **Girl PHANTOM**: Nguyen picked her over boy Phantom (8:59 AM). Her picture is `phantom/concept-girl.png`. **No 3D yet** (see the 3D problem below).

## Waiting for his pick (drawings only, no 3D)
- PICK2, drawn in girl Phantom's style (she was the reference image): `PICK2-ALL.jpg`, 4 rows (Swimmer, Flash, Necromancer, Phoenix), option A | B each.
  Singles: `<blessing>/pick2-A.png`, `<blessing>/pick2-B.png`. Prompts are in tasks/12e052e3.../w/req-c2-*.json.
- Why Phantom worked, my read: a calm, cool half-smile instead of a big grin, long flowing sculpted hair, a layered cloak, and a restrained palette with one glowing accent. The v1 girls read as too cutesy/kiddy.

## Rejected (kept, not deleted)
- Girl v1 Swimmer, Flash, Necromancer, Phoenix ("just aren't good"): `<blessing>/concept-girl-v1-rejected.png` (+ `concept-raw-g*.png`).
  Swimmer and Necromancer v1 also got 3D: `model-girl-v1-rejected.glb`, `still-girl-v1-rejected.png`, `turntable-girl-v1-rejected.mp4`.
- Pick sheet round 1 (boy vs girl v1): `PICK-ALL.jpg`, `PICK-<blessing>.jpg`, `GIRLS-concepts.jpg`.

## Staying boys
- Web Shooter, Infinity and Chronos are restored to the original boy files (plain names). The girl tries are kept as `*-girl-unused.*`
  (Infinity and Chronos girl GLBs exist too, `model-girl-unused.glb`; their jobs finished even though I cancelled them).

## What the plain files are right now
- Every blessing folder's plain `concept.png / model.glb / still.png / turntable.mp4` is the **boy** version, the same as on last night's ALL-sheet.jpg and ALL-turntables.mp4 (neither sheet was rebuilt).
- Swimmer, Phantom, Flash, Necromancer and Phoenix also keep the boy files as `*-male-v1.*` (the plain ones are copies).
- `sloth/` was not touched.

## 3D problem with girl Phantom (and girl Flash v1)
- Hunyuan3D v3 image→3D (vendor proxy fal-queue) ended these jobs in **about 16 s** (a normal build takes 180–245 s). The status says COMPLETED, but the result GET answers 504 every time, so there was no file.
  It happened on Phantom twice (12:42 and 13:01 UTC, same background-removed picture) and on Flash v1 once. Swimmer, Necromancer, Infinity and Chronos girls were fine.
  My guess (unproven): the provider rejects or errors on that input, and the proxy turns the error into a 504.
- Next options, about $0.40 each: (a) **Tripo v2.5** image→3D on her picture. It needs a fal.media URL (run rembg first) and yaw -90 in turn.py; overnight it was a bit softer than Hunyuan. (b) Hunyuan again on the uncut grey-background picture as a data URI. I'd try (a) first.

## Spend this task: about $3.37 of the $3.50 cap
- 18 drawings ≈ $0.74; 4 finished Hunyuan jobs ≈ $1.50 (Swimmer, Necromancer, plus the unused Infinity and Chronos girls); 3 fast-failed Hunyuan jobs ≤ $1.13 (counted as $0.75 + $0.375; probably not billed, unconfirmed).

## Pipeline notes
- Concepts: gpt-image-2.5 sunburst/edit through the generation gateway. It delivers by basename into files/, so filenames must be unique; a re-run of the same request file returns the provider URL.
- Cancelling a fal queue job does NOT stop one already IN_PROGRESS.
- Renders: tasks/12e052e3.../w/driver.py (claim-file queue, 2 drivers × Blender -t 2 ≈ 14 min per turntable each).
