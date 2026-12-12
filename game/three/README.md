# 3D foundation — Пригоди діда Петра

This folder contains the first original, offline-capable Three.js scene for the Android game.

## Current prototype
- Real WebGL 3D scene (not the previous 2D Canvas pseudo-3D renderer).
- First-person camera, touch look, virtual movement joystick.
- Procedural riverbank, animated water surface, trees, reeds and a first-person fishing rod.
- Basic cast → wait for bite → strike → reel interaction.
- No CDN or remote runtime assets; Three.js is bundled by Vite into the Capacitor web assets.

## Build
From repository root:
```sh
npm install
npm run build:web
```
The build is written to `www/`, which Capacitor packages into the Android app.

## Known prototype limits
This is a technical 3D foundation, not a finished fishing game. The environment uses procedural placeholder geometry; there are no final photorealistic textures, Dido Petro character model, animated fish models, full fish-fight physics, real surveyed Ukraine map, or device-tested APK yet. The next stages are to add the accurate Horyn location terrain, fish models/AI, tackle and line physics, and the approved Dido Petro likeness.

Three.js is used under its MIT license. See https://github.com/mrdoob/three.js/blob/dev/LICENSE.
