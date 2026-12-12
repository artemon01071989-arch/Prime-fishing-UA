import test from 'node:test';
import assert from 'node:assert/strict';
import { createPike, animatePike } from '../src/fish-models.js';

test('procedural pike has a visible 3D body and tail', () => {
  const fish = createPike();
  assert.ok(fish.children.length >= 15);
  assert.ok(fish.userData.tail);
  assert.ok(fish.scale.x > 1);
});

test('pike animation updates its tail without replacing the model', () => {
  const fish = createPike();
  const tail = fish.userData.tail;
  animatePike(fish, 1.25, 1);
  assert.equal(fish.userData.tail, tail);
  assert.notEqual(tail.rotation.y, 0);
});
