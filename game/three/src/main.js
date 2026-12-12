import * as THREE from 'three';
import './style.css';
import { createFightState, reelFish, updateFight } from './fishing-simulation.js';
import { createPike, animatePike } from './fish-models.js';

const host = document.querySelector('#game');
const hint = document.querySelector('#hint');
const castButton = document.querySelector('#cast');
const reelButton = document.querySelector('#reel');
const meter = document.querySelector('#meter');
const meterFill = document.querySelector('#meter-fill');
const meterLabel = document.querySelector('#meter-label');

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x9bc6d0);
scene.fog = new THREE.FogExp2(0x9bc6d0, 0.012);
const camera = new THREE.PerspectiveCamera(68, innerWidth / innerHeight, 0.1, 180);
camera.position.set(0, 1.72, 12);
const renderer = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
renderer.setSize(innerWidth, innerHeight);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
host.appendChild(renderer.domElement);

scene.add(new THREE.HemisphereLight(0xc9e9f0, 0x34472d, 1.65));
const sun = new THREE.DirectionalLight(0xffe2ad, 2.2);
sun.position.set(-25, 35, 18);
scene.add(sun);

const mat = (color, roughness = 1) => new THREE.MeshStandardMaterial({ color, roughness });
const groundMat = mat(0x536b3b);
const grassMat = mat(0x71834a);
const trunkMat = mat(0x59412c);
const leafMats = [mat(0x294f36), mat(0x355e3b), mat(0x426b42)];
const sandMat = mat(0x9a8b61);

const ground = new THREE.Mesh(new THREE.PlaneGeometry(100, 100), groundMat);
ground.rotation.x = -Math.PI / 2;
ground.position.set(0, -0.12, 0);
scene.add(ground);

// Береги утворюють природний вигин річки, а не прямокутний басейн.
function makeBank(side) {
  const points = [];
  for (let i = 0; i <= 32; i++) {
    const z = -42 + i * 2.7;
    const center = Math.sin(z * 0.075) * 4.2 + Math.sin(z * 0.19) * 1.1;
    const edge = center + side * (8.2 + Math.sin(z * 0.11) * 1.0);
    points.push(new THREE.Vector2(edge, z));
  }
  const shape = new THREE.Shape();
  const first = points[0];
  shape.moveTo(first.x, first.y);
  for (let i = 1; i < points.length; i++) shape.lineTo(points[i].x, points[i].y);
  const farX = side * 52;
  shape.lineTo(farX, points.at(-1).y);
  shape.lineTo(farX, points[0].y);
  shape.closePath();
  const mesh = new THREE.Mesh(new THREE.ShapeGeometry(shape), side < 0 ? sandMat : groundMat);
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.y = 0.015;
  scene.add(mesh);
}
makeBank(-1); makeBank(1);

// Сітка води з хвилями у вершинному шейдері — локальна, без CDN.
const waterGeometry = new THREE.PlaneGeometry(18, 92, 48, 160);
const waterMaterial = new THREE.ShaderMaterial({
  uniforms: { uTime: { value: 0 } },
  vertexShader: `
    uniform float uTime;
    varying vec2 vUv;
    varying float vWave;
    void main(){
      vUv = uv;
      vec3 p = position;
      float w = sin(p.y*0.55 + uTime*1.1)*0.055 + sin(p.y*1.7-uTime*0.7)*0.022;
      p.z += w;
      vWave = w;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(p,1.0);
    }`,
  fragmentShader: `
    varying vec2 vUv;
    varying float vWave;
    void main(){
      float band = sin(vUv.y*230.0 + vWave*35.0)*0.035;
      vec3 deep = vec3(0.018,0.20,0.27);
      vec3 shallow = vec3(0.10,0.39,0.46);
      float depthMix = smoothstep(0.0,0.95,vUv.y);
      vec3 col = mix(shallow,deep,depthMix) + band;
      float glint = smoothstep(0.965,1.0,sin(vUv.y*510.0+vUv.x*17.0)*0.5+0.5);
      col += vec3(0.10,0.16,0.16)*glint;
      gl_FragColor = vec4(col,0.96);
    }`
});
const water = new THREE.Mesh(waterGeometry, waterMaterial);
water.rotation.x = -Math.PI / 2;
water.position.y = 0.08;
water.position.z = -7;
scene.add(water);

// Каміння, очерет і дерева — процедурні об'єкти, без зовнішніх файлів.
for (let i = 0; i < 90; i++) {
  const z = -43 + Math.random() * 84;
  const center = Math.sin(z * 0.075) * 4.2 + Math.sin(z * 0.19) * 1.1;
  const side = Math.random() < 0.5 ? -1 : 1;
  const x = center + side * (9.3 + Math.random() * 15);
  const h = 2.2 + Math.random() * 3.8;
  const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.24, h, 6), trunkMat);
  trunk.position.set(x, h/2, z); scene.add(trunk);
  for (let j = 0; j < 3; j++) {
    const crown = new THREE.Mesh(new THREE.IcosahedronGeometry(1.15 + Math.random()*0.8, 1), leafMats[(i+j)%leafMats.length]);
    crown.position.set(x + (Math.random()-.5)*0.8, h + j*0.62, z + (Math.random()-.5)*0.7);
    crown.scale.y = 1.25; scene.add(crown);
  }
}
const reedMat = new THREE.MeshStandardMaterial({ color: 0x718044, roughness: 1 });
for (let i = 0; i < 170; i++) {
  const z = -38 + Math.random() * 72;
  const center = Math.sin(z * 0.075) * 4.2 + Math.sin(z * 0.19) * 1.1;
  const side = Math.random() < 0.5 ? -1 : 1;
  const x = center + side * (8.5 + Math.random() * 1.3);
  const h = 0.7 + Math.random() * 1.7;
  const reed = new THREE.Mesh(new THREE.CylinderGeometry(0.018,0.035,h,4), reedMat);
  reed.position.set(x,h/2,z); reed.rotation.z = (Math.random()-.5)*0.18; scene.add(reed);
}

// Камера від першої особи та вудилище в правій руці.
const rodGroup = new THREE.Group();
const rod = new THREE.Mesh(new THREE.CylinderGeometry(0.035,0.075,3.3,8), mat(0x342b22));
rod.rotation.x = -0.22; rod.rotation.z = -0.48;
rod.position.set(0.42,-0.36,-1.05);
rodGroup.add(rod);
const reel = new THREE.Mesh(new THREE.TorusGeometry(0.16,0.035,8,16), mat(0xc2a75d));
reel.position.set(0.12,-0.52,-0.92);
rodGroup.add(reel);
camera.add(rodGroup); scene.add(camera);

const bobber = new THREE.Group();
const bobberBody = new THREE.Mesh(new THREE.CylinderGeometry(0.045,0.07,0.42,10), mat(0xe8d7a0));
const bobberTop = new THREE.Mesh(new THREE.SphereGeometry(0.075,10,8), mat(0xd84b37));
bobberTop.position.y = 0.22;
bobber.add(bobberBody,bobberTop); scene.add(bobber); bobber.visible = false;
const lineGeometry = new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(),new THREE.Vector3()]);
const line = new THREE.Line(lineGeometry,new THREE.LineBasicMaterial({color:0xf4edcf}));
scene.add(line); line.visible = false;

// Перший видимий підводний трофей — процедурна 3D-щука.
const pike = createPike();
scene.add(pike); pike.visible = false;
const ripple = new THREE.Mesh(
  new THREE.RingGeometry(0.35, 0.48, 32),
  new THREE.MeshBasicMaterial({ color: 0xb8d7d0, transparent: true, opacity: 0.48, side: THREE.DoubleSide })
);
ripple.rotation.x = -Math.PI / 2;
ripple.position.y = 0.095;
scene.add(ripple); ripple.visible = false;

let yaw = 0, pitch = -0.04;
let moveX = 0, moveY = 0, phase = 'idle', biteAt = 0;
let fightState = null;
let bobberTarget = new THREE.Vector3(0,0.22,-12);
const clock = new THREE.Clock();

function updateLook(dx,dy) {
  yaw -= dx * 0.003;
  pitch = THREE.MathUtils.clamp(pitch - dy * 0.0025, -0.8, 0.55);
  camera.rotation.set(pitch,yaw,0,'YXZ');
}
let lookPointer = null;
renderer.domElement.addEventListener('pointerdown',e=>{lookPointer={id:e.pointerId,x:e.clientX,y:e.clientY};renderer.domElement.setPointerCapture(e.pointerId);});
renderer.domElement.addEventListener('pointermove',e=>{if(!lookPointer||lookPointer.id!==e.pointerId)return;updateLook(e.clientX-lookPointer.x,e.clientY-lookPointer.y);lookPointer.x=e.clientX;lookPointer.y=e.clientY;});
renderer.domElement.addEventListener('pointerup',()=>lookPointer=null);
renderer.domElement.addEventListener('pointercancel',()=>lookPointer=null);

// Віртуальний джойстик для руху по берегу.
const stick = document.querySelector('#stick'), knob = document.querySelector('#stick-knob');
let stickId = null;
stick.addEventListener('pointerdown',e=>{stickId=e.pointerId;stick.setPointerCapture(stickId);moveStick(e);});
stick.addEventListener('pointermove',e=>{if(e.pointerId===stickId)moveStick(e);});
function moveStick(e){
  const r=stick.getBoundingClientRect(), cx=r.left+r.width/2, cy=r.top+r.height/2;
  let dx=e.clientX-cx,dy=e.clientY-cy; const len=Math.hypot(dx,dy),max=34;
  if(len>max){dx=dx/len*max;dy=dy/len*max;}
  knob.style.transform=`translate(${dx}px,${dy}px)`;
  moveX=dx/max;moveY=dy/max;
}
function releaseStick(){stickId=null;moveX=0;moveY=0;knob.style.transform='translate(0,0)';}
stick.addEventListener('pointerup',releaseStick);stick.addEventListener('pointercancel',releaseStick);

function setHint(text){hint.textContent=text;}
function finishFight(message){
  setPhase('idle'); bobber.visible=false; line.visible=false; pike.visible=false; ripple.visible=false; fightState=null;
  setHint(message);
}
function setPhase(next){
  phase=next;
  castButton.classList.toggle('hidden',next==='bite'||next==='fight');
  reelButton.classList.toggle('hidden',next==='idle'||next==='waiting');
  meter.style.display=next==='fight'?'block':'none';
  reelButton.textContent=next==='bite'?'ПІДСІКТИ':'ПІДМОТУВАТИ';
}
castButton.addEventListener('click',()=>{
  if(phase!=='idle')return;
  bobberTarget.set( (Math.random()-.5)*4, 0.22, -13-Math.random()*8 );
  bobber.position.copy(bobberTarget); bobber.visible=true; line.visible=true;
  setPhase('waiting'); setHint('Поплавець на воді. Стеж за клюванням…');
  biteAt=performance.now()+4500+Math.random()*6500;
});
reelButton.addEventListener('click',()=>{
  if(phase==='bite'){
    fightState = createFightState();
    pike.visible = true; ripple.visible = true;
    setPhase('fight');
    setHint('Є риба! Натискай «ПІДМОТУВАТИ», але стеж за натягом: під час ривків дай рибі трохи волосіні.');
  } else if(phase==='fight'){
    const result = reelFish(fightState);
    if(result.event==='snapped') finishFight('Обрив волосіні! Натяг був завеликий. Спробуй знову й роби паузи під час ривків.');
    else if(result.event==='landed') finishFight('Є улов! Рибу підведено до берега. Далі додамо визначення виду, вагу та садок.');
  }
});

function animate(){
  const dt=Math.min(clock.getDelta(),0.04), now=performance.now(), time=clock.elapsedTime;
  waterMaterial.uniforms.uTime.value=time;
  if(phase==='waiting'&&now>=biteAt){setPhase('bite');setHint('КЛЮЄ! Натисни «ПІДСІКТИ»!');}
  if(phase==='fight' && fightState){
    updateFight(fightState,dt);
    if(fightState.snapped) finishFight('Риба зробила сильний ривок — волосінь обірвалася. Під час наступної риболовлі контролюй натяг.');
    else if(fightState.landed) finishFight('Є улов! Рибу підведено до берега. Далі додамо визначення виду, вагу та садок.');
    else {
      const pct=Math.round(fightState.tension*100);
      meterFill.style.width=`${Math.min(100,pct)}%`;
      meterLabel.textContent=`Натяг ${pct}% · До берега ${fightState.distance.toFixed(1)} м${fightState.slack?' · ВИБИРАЙ СЛАБИНУ':''}`;
      if(fightState.slack) setHint('Волосінь провисла! Зроби коротке підмотування.');
      else if(fightState.surgeDuration>0) setHint('Риба робить ривок! Не підмотуй — дай їй трохи волосіні.');
      else setHint('Риба втомлюється. Підмотуй короткими натисканнями.');
    }
  }
  const forward = new THREE.Vector3(-Math.sin(yaw),0,-Math.cos(yaw));
  const right = new THREE.Vector3(Math.cos(yaw),0,-Math.sin(yaw));
  if(phase==='idle'||phase==='waiting'){
    camera.position.addScaledVector(forward,-moveY*dt*3.0);
    camera.position.addScaledVector(right,moveX*dt*3.0);
    camera.position.x=THREE.MathUtils.clamp(camera.position.x,-6.5,6.5);
    camera.position.z=THREE.MathUtils.clamp(camera.position.z,3,18);
  }
  camera.position.y=1.72+Math.sin(time*1.6)*0.012;
  if(bobber.visible){
    bobber.position.y=0.22+Math.sin(time*2.2)*0.035;
    const tip=camera.localToWorld(new THREE.Vector3(0.42,0.18,-2.65));
    if(phase==='fight' && fightState){
      bobber.position.z = -2.2 - fightState.distance * 0.78;
      bobber.position.x = bobberTarget.x + Math.sin(time*1.4)*0.22;
      const surging = fightState.surgeDuration > 0;
      pike.position.set(bobber.position.x, surging ? 0.28 + Math.sin(time*8)*0.08 : -0.06 + Math.sin(time*3.5)*0.035, bobber.position.z + 0.35);
      pike.rotation.y = Math.PI + Math.sin(time*2.1)*0.12;
      animatePike(pike,time,surging?1:0);
      ripple.position.x = bobber.position.x;
      ripple.position.z = bobber.position.z + 0.35;
      const pulse = 1 + (Math.sin(time*3.8)+1)*0.18;
      ripple.scale.set(pulse,pulse,pulse);
      ripple.material.opacity = surging ? 0.72 : 0.38;
    }
    const end=bobber.position.clone(); end.y+=0.18;
    const mid=tip.clone().lerp(end,0.5);
    const sag=phase==='fight'&&fightState ? (1-fightState.tension)*0.85 : 0.48;
    mid.y-=sag;
    line.geometry.setFromPoints([tip,mid,end]);
  }
  renderer.render(scene,camera);
  requestAnimationFrame(animate);
}
addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight);renderer.setPixelRatio(Math.min(devicePixelRatio,1.5));});
setHint('Річка Горинь. Лівий джойстик — рух, проведи пальцем по екрану — огляд, кнопка — закид.');
animate();
