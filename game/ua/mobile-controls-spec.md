# Android controls — first playable build

Target device class: Android phones such as Moto G55 5G. Keep the first build offline.

## Touch mapping
- Left thumb: floating movement joystick (only when free-roam movement is enabled).
- Right drag: camera look; clamp vertical angle to avoid flipping.
- Hold CAST: charge the cast meter; release to cast.
- HOOK: large contextual button shown only during a bite window.
- REEL: hold to retrieve line; release during a fish surge to reduce tension.
- MAP / GEAR / CATCH LOG: large touch targets, safe-area aware.

## Performance defaults
- Start on low/medium quality: pixel ratio capped at 1.25, shadows off, reflection resolution 512.
- Avoid WebGPU-only features. Use WebGL2-compatible Three.js renderer.
- Bundle Three.js and addons locally; no CDN fonts, scripts, textures or audio.
- Pause simulation on app background; persist progress locally.
- Test on a physical Android device before calling an APK playable.

## First playable milestone
1. Horyn bank scene and water.
2. Cast / bite / hook / reel loop.
3. Ukrainian fish roster and catch card with length and weight.
4. Save/load and touch controls.
5. Only then add walking, travel map, extra locations and Dido Petro character model.
