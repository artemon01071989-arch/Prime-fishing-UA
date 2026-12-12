// Deterministic, frame-rate independent fishing-line and fish-fight simulation.
// Values are normalized; distance is the remaining line length in metres.
export function createFightState(random = Math.random) {
  return {
    tension: 0.34,
    distance: 18 + random() * 9,
    fishStamina: 1,
    fishPower: 0.55 + random() * 0.35,
    surgeTimer: 1.1 + random() * 1.3,
    surgeDuration: 0,
    surgeStrength: 0,
    landed: false,
    snapped: false,
    slack: false,
    elapsed: 0
  };
}

export function reelFish(state) {
  if (!state || state.landed || state.snapped) return { event: 'inactive' };
  // A short reel turn gains line but raises tension. Exhausted fish are easier to bring in.
  const effort = 0.105 + (1 - state.fishStamina) * 0.035;
  state.distance = Math.max(0, state.distance - effort * 10);
  state.tension += 0.105 + state.fishPower * 0.035;
  state.fishStamina = Math.max(0, state.fishStamina - 0.035);
  if (state.tension >= 1) {
    state.snapped = true;
    return { event: 'snapped' };
  }
  if (state.distance <= 0.7) {
    state.landed = true;
    return { event: 'landed' };
  }
  return { event: 'reel' };
}

export function updateFight(state, dt, random = Math.random) {
  if (!state || state.landed || state.snapped) return state;
  const step = Math.min(Math.max(dt, 0), 0.05);
  state.elapsed += step;
  state.surgeTimer -= step;

  if (state.surgeTimer <= 0 && state.surgeDuration <= 0) {
    state.surgeDuration = 0.65 + random() * 0.75;
    state.surgeStrength = 0.42 + random() * 0.48;
    state.surgeTimer = 2.0 + random() * 2.2;
  }

  const surging = state.surgeDuration > 0;
  if (surging) {
    state.surgeDuration -= step;
    state.tension += step * (0.22 + state.surgeStrength * 0.34);
    state.distance += step * (0.65 + state.fishPower * 0.65);
    state.fishStamina = Math.max(0, state.fishStamina - step * 0.018);
  } else {
    // Letting the fish run lowers tension; controlled pauses prevent a line break.
    state.tension -= step * 0.105;
  }

  state.tension = Math.max(0, Math.min(1.15, state.tension));
  state.distance = Math.max(0, Math.min(32, state.distance));
  state.slack = state.tension < 0.12;

  if (state.tension >= 1) state.snapped = true;
  if (state.distance <= 0.7) state.landed = true;
  return state;
}
