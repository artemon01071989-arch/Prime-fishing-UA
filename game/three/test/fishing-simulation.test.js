import test from 'node:test';
import assert from 'node:assert/strict';
import { createFightState, reelFish, updateFight } from '../src/fishing-simulation.js';

test('reeling makes measurable progress and raises line tension', () => {
  const state = createFightState(() => 0);
  const beforeDistance = state.distance;
  const beforeTension = state.tension;
  const result = reelFish(state);
  assert.equal(result.event, 'reel');
  assert.ok(state.distance < beforeDistance);
  assert.ok(state.tension > beforeTension);
});

test('fish surges increase tension and take line back', () => {
  const state = createFightState(() => 0);
  state.surgeTimer = 0.01;
  const beforeDistance = state.distance;
  updateFight(state, 0.05, () => 0);
  assert.ok(state.surgeDuration > 0);
  assert.ok(state.distance > beforeDistance);
  assert.ok(state.tension > 0.34);
});

test('excessive tension snaps the line', () => {
  const state = createFightState(() => 0);
  state.tension = 0.94;
  const result = reelFish(state);
  assert.equal(result.event, 'snapped');
  assert.equal(state.snapped, true);
});
