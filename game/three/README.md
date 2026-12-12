# 3D foundation — Пригоди діда Петра

This folder contains the first original, offline-capable Three.js scene for the Android game.

## Current prototype
- Real WebGL 3D scene (not the previous 2D Canvas pseudo-3D renderer).
- First-person camera, touch look, virtual movement joystick.
- Procedural riverbank, animated water surface, trees, reeds and a first-person fishing rod.
- Cast → bite → strike → fish-fight loop with changing tension, fish surges, line slack, stamina and line-break / landing outcomes.
- Three-point fishing line with tension-dependent sag; the float moves closer as the fish is brought in.
- First procedural 3D northern pike model with olive mottled flanks, tapered snout, fins and animated tail; it surfaces during fish surges.
- Automated Node tests for fish-fight rules and procedural pike geometry/animation.
- No CDN or remote runtime assets; Three.js is bundled by Vite into the Capacitor web assets.

## Build
From repository root:
```sh
npm install
npm run build:web
```
The build is written to `www/`, which Capacitor packages into the Android app.

## Known prototype limits
This is a technical 3D foundation, not a finished fishing game. The environment uses procedural placeholder geometry; there are no final photorealistic textures, Dido Petro character model, multiple species models/AI, real surveyed Ukraine map, or device-tested APK yet. The current fish-fight model is a first playable approximation, not a validated physical simulation. The next stages are to add accurate Horyn terrain, visible fish models/AI, species and tackle tuning, and the approved Dido Petro likeness.

Three.js is used under its MIT license. See https://github.com/mrdoob/three.js/blob/dev/LICENSE.
