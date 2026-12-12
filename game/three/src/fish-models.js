import * as THREE from 'three';

const standard = (color, roughness = 0.68, metalness = 0) =>
  new THREE.MeshStandardMaterial({ color, roughness, metalness });

function finShape(color) {
  const shape = new THREE.Shape();
  shape.moveTo(0, 0);
  shape.quadraticCurveTo(0.24, 0.08, 0.43, 0.38);
  shape.quadraticCurveTo(0.19, 0.31, 0, 0.52);
  shape.quadraticCurveTo(-0.06, 0.24, 0, 0);
  return new THREE.Mesh(new THREE.ShapeGeometry(shape), standard(color));
}

/** Procedural first-pass northern pike model; all geometry is local and offline. */
export function createPike() {
  const root = new THREE.Group();
  const olive = standard(0x657342);
  const back = standard(0x3f512f);
  const pale = standard(0xb8ad78);
  const finMat = standard(0x8a7547);
  const dark = standard(0x1c2419, 0.45);
  const eyeMat = standard(0xe3bd65, 0.35, 0.05);
  const black = standard(0x10130f, 0.22);

  const body = new THREE.Mesh(new THREE.SphereGeometry(1, 20, 14), olive);
  body.scale.set(0.19, 0.17, 0.82);
  root.add(body);

  const backStripe = new THREE.Mesh(new THREE.SphereGeometry(1, 16, 10), back);
  backStripe.scale.set(0.135, 0.045, 0.68);
  backStripe.position.y = 0.105;
  root.add(backStripe);

  const belly = new THREE.Mesh(new THREE.SphereGeometry(1, 16, 10), pale);
  belly.scale.set(0.145, 0.065, 0.64);
  belly.position.set(0, -0.105, -0.02);
  root.add(belly);

  // Long, tapered pike snout.
  const snout = new THREE.Mesh(new THREE.ConeGeometry(0.105, 0.52, 16), olive);
  snout.rotation.x = Math.PI / 2;
  snout.position.z = 0.59;
  root.add(snout);

  const jaw = new THREE.Mesh(new THREE.ConeGeometry(0.075, 0.38, 12), pale);
  jaw.rotation.x = Math.PI / 2;
  jaw.position.set(0, -0.075, 0.62);
  root.add(jaw);

  const tail = finShape(0x7d6a43);
  tail.position.z = -0.78;
  tail.position.x = -0.01;
  tail.scale.set(0.78, 0.9, 1);
  root.add(tail);

  const dorsal = finShape(0x6b6840);
  dorsal.position.set(0, 0.12, -0.37);
  dorsal.rotation.x = -Math.PI / 2;
  dorsal.scale.set(0.58, 0.5, 1);
  root.add(dorsal);

  for (const side of [-1, 1]) {
    const pectoral = finShape(0x89754c);
    pectoral.position.set(side * 0.13, -0.035, 0.16);
    pectoral.rotation.y = side * -0.7;
    pectoral.rotation.z = side * 0.3;
    pectoral.scale.set(0.46, 0.48, 1);
    root.add(pectoral);

    const eye = new THREE.Mesh(new THREE.SphereGeometry(0.035, 10, 8), eyeMat);
    eye.position.set(side * 0.145, 0.045, 0.49);
    root.add(eye);
    const pupil = new THREE.Mesh(new THREE.SphereGeometry(0.017, 8, 6), black);
    pupil.position.set(side * 0.17, 0.045, 0.50);
    root.add(pupil);

    const gill = new THREE.Mesh(new THREE.TorusGeometry(0.105, 0.009, 5, 18, Math.PI), dark);
    gill.position.set(side * 0.145, 0, 0.27);
    gill.rotation.y = side * Math.PI / 2;
    gill.rotation.z = Math.PI / 2;
    root.add(gill);
  }

  // Sparse pale mottling gives the olive flanks a recognizable pike pattern.
  for (let row = 0; row < 3; row++) {
    for (let col = 0; col < 7; col++) {
      const spot = new THREE.Mesh(new THREE.SphereGeometry(0.018 + (col % 2) * 0.006, 7, 5), pale);
      const angle = -0.72 + row * 0.72;
      spot.position.set(Math.sin(angle) * 0.17, Math.cos(angle) * 0.13, -0.48 + col * 0.15);
      spot.scale.set(1.1, 0.65, 1.4);
      root.add(spot);
    }
  }

  root.scale.setScalar(1.45);
  root.userData.tail = tail;
  root.userData.pectoral = root.children.filter((_, i) => i === 8 || i === 11);
  return root;
}

export function animatePike(fish, time, strength = 0) {
  fish.rotation.y = Math.sin(time * 2.6) * (0.08 + strength * 0.18);
  fish.rotation.x = Math.sin(time * 3.1) * 0.035;
  if (fish.userData.tail) fish.userData.tail.rotation.y = Math.sin(time * 8) * 0.34;
}
