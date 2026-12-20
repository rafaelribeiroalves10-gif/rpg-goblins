// Partículas em pixel (mesmos números de Particulas.luau e Fumaca.luau) e sons sintetizados (WebAudio).
import * as THREE from 'three';

const rgb = (r, g, b) => new THREE.Color(r / 255, g / 255, b / 255);
const geoCubo = new THREE.BoxGeometry(1, 1, 1);
const MAX = 240;
const vivas = [], livres = [];
let cena = null;
export function iniciarEfeitos(scene) { cena = scene; }

function pegar() {
  const m = livres.pop();
  if (m) return m;
  const n = new THREE.Mesh(geoCubo, new THREE.MeshBasicMaterial({ transparent: true }));
  cena.add(n);
  return n;
}
const rnd = (a, b) => a + Math.random() * (b - a);
// física: gravidade, quique no chão (y = 0)
export function emitir(pos, n, d) {
  for (let i = 0; i < n; i++) {
    if (vivas.length >= MAX) return;
    const m = pegar();
    const tam = rnd(d.tam[0], d.tam[1]);
    m.material.color.copy(d.cores[(Math.random() * d.cores.length) | 0]);
    m.material.opacity = 1 - (d.transp || 0);
    m.visible = true;
    const e = d.espalha;
    vivas.push({ m, modo: 'fis', pos: pos.clone(), vel: new THREE.Vector3(d.vel[0] + (Math.random() - .5) * 2 * e, d.vel[1] + (Math.random() - .5) * e, d.vel[2] + (Math.random() - .5) * 2 * e),
      g: d.g, vida: 0, dur: rnd(d.vida[0], d.vida[1]), tam, cresce: d.cresce || 1, transp: d.transp || 0, chao: !!d.chao, quica: d.quica ?? .25, giro: Math.random() * 6 });
  }
}
// fumaça (como o Fumaca.luau): anda com ease-out, cresce e some em linha reta
export function fumaca(pos, tam, cinza, transp, anda, cresce, vida) {
  if (vivas.length >= MAX) return;
  const m = pegar();
  m.material.color.setRGB(cinza / 255, (cinza - 2) / 255, (cinza - 6) / 255);
  m.visible = true;
  vivas.push({ m, modo: 'tw', pos0: pos.clone(), pos: pos.clone(), anda, tam, cresce, transp, vida: 0, dur: vida, giro: 0 });
}
export function atualizarParticulas(dt) {
  for (let i = vivas.length - 1; i >= 0; i--) {
    const v = vivas[i];
    v.vida += dt;
    if (v.vida >= v.dur) { v.m.visible = false; livres.push(v.m); vivas.splice(i, 1); continue; }
    const t = v.vida / v.dur;
    let tam, alfa;
    if (v.modo === 'fis') {
      v.vel.y -= v.g * dt; v.pos.addScaledVector(v.vel, dt);
      if (v.chao && v.pos.y < v.tam / 2) {
        v.pos.y = v.tam / 2; v.vel.set(v.vel.x * .4, Math.abs(v.vel.y) * v.quica, v.vel.z * .4);
        if (v.vel.y < .4) { v.vel.x *= .5; v.vel.z *= .5; v.vel.y = 0; }
      }
      tam = v.tam * (1 + (v.cresce - 1) * t);
      alfa = 1 - (t > .55 ? v.transp + (1 - v.transp) * (t - .55) / .45 : v.transp);
    } else {
      const e = 1 - (1 - t) * (1 - t);
      v.pos.set(v.pos0.x + v.anda[0] * e, v.pos0.y + v.anda[1] * e, v.pos0.z + v.anda[2] * e);
      tam = v.tam * (1 + (v.cresce - 1) * e);
      alfa = 1 - (v.transp + (1 - v.transp) * t);
    }
    v.m.position.copy(v.pos); v.m.scale.setScalar(tam); v.m.rotation.set(v.giro * v.vida, v.giro * .7 * v.vida, 0);
    v.m.material.opacity = Math.max(0, alfa);
  }
}
const FAISCA = [rgb(255, 236, 160), rgb(255, 196, 90), rgb(255, 150, 60)];
const POEIRA = [rgb(150, 132, 108), rgb(128, 114, 96), rgb(170, 156, 134)];
const SANGUE = [rgb(120, 14, 14), rgb(96, 10, 10), rgb(140, 24, 20)];
export function faiscas(pos, n = 7) {
  emitir(pos, n, { cores: FAISCA, tam: [.05, .1], vel: [0, 12, 0], espalha: 7, g: 40, vida: [.18, .4], chao: true, quica: .35 });
  vivas.slice(-n).forEach(v => { v.m.material.color.multiplyScalar(1); });
}
export function poeira(pos, n = 4, f = .5) {
  emitir(pos, n, { cores: POEIRA, tam: [.12 + .1 * f, .22 + .2 * f], vel: [0, 1 + 2 * f, 0], espalha: 1.5 + 3 * f, g: 1.5, vida: [.5, .9 + .6 * f], cresce: 2.2, transp: .35 });
}
export function sangue(pos, dir, n = 5) {
  const d = dir.lengthSq() > .0001 ? dir.clone().normalize() : new THREE.Vector3();
  emitir(pos, n, { cores: SANGUE, tam: [.07, .13], vel: [d.x * 4, d.y * 4 + 2.5, d.z * 4], espalha: 2.5, g: 35, vida: [.5, .9], chao: true, quica: .1 });
}
// cano fumegando: fio fino que sobe e balança
export function fioDoCano(pos, k, agora) {
  const bal = [Math.sin(agora * 3.1) * .25, 0, Math.cos(agora * 2.3) * .25];
  fumaca(pos, .06 + .07 * k, 200 + (Math.random() - .5) * 24, .45 - .2 * k, [bal[0], 1.1 + k, bal[2]], 2.6, 1 + .6 * k);
}
export function clarao(pos) { // clarão do tiro: 2 cubinhos neon que somem em 60 ms
  emitir(pos, 3, { cores: [rgb(255, 240, 180), rgb(255, 200, 100)], tam: [.12, .24], vel: [0, 0, 0], espalha: .6, g: 0, vida: [.05, .09] });
}

// ---------- sons sintetizados (não há áudio do Roblox aqui) ----------
let ac = null, mestre = null;
export function destravarAudio() {
  if (ac) { if (ac.state === 'suspended') ac.resume(); return; }
  try { ac = new (window.AudioContext || window.webkitAudioContext)(); mestre = ac.createGain(); mestre.gain.value = .5; mestre.connect(ac.destination); } catch (e) { ac = null; }
}
function ruido(dur) {
  const b = ac.createBuffer(1, Math.max(1, (ac.sampleRate * dur) | 0), ac.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / d.length);
  return b;
}
function tocar(fn) { if (ac && ac.state === 'running') try { fn(ac.currentTime); } catch (e) { /* ignora */ } }
export function somTiro(peso = 1) { // peso: 0,6 pistola .. 1,6 escopeta
  tocar(t => {
    const s = ac.createBufferSource(); s.buffer = ruido(.28 * peso);
    const f = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.setValueAtTime(5200, t); f.frequency.exponentialRampToValueAtTime(500, t + .2 * peso);
    const g = ac.createGain(); g.gain.setValueAtTime(.9, t); g.gain.exponentialRampToValueAtTime(.001, t + .28 * peso);
    s.connect(f).connect(g).connect(mestre); s.start(t);
    const o = ac.createOscillator(); o.frequency.setValueAtTime(150 / peso, t); o.frequency.exponentialRampToValueAtTime(40, t + .12);
    const og = ac.createGain(); og.gain.setValueAtTime(.7, t); og.gain.exponentialRampToValueAtTime(.001, t + .14);
    o.connect(og).connect(mestre); o.start(t); o.stop(t + .15);
  });
}
export function somClique(grave = false) {
  tocar(t => { const o = ac.createOscillator(); o.type = 'square'; o.frequency.value = grave ? 140 : 900;
    const g = ac.createGain(); g.gain.setValueAtTime(.15, t); g.gain.exponentialRampToValueAtTime(.001, t + .05); o.connect(g).connect(mestre); o.start(t); o.stop(t + .06); });
}
export function somImpacto(carne) {
  tocar(t => { const s = ac.createBufferSource(); s.buffer = ruido(.12);
    const f = ac.createBiquadFilter(); f.type = carne ? 'lowpass' : 'bandpass'; f.frequency.value = carne ? 400 : 2400;
    const g = ac.createGain(); g.gain.value = carne ? .5 : .3; s.connect(f).connect(g).connect(mestre); s.start(t); });
}
export function somGemido() {
  tocar(t => { const o = ac.createOscillator(); o.type = 'sawtooth'; o.frequency.setValueAtTime(90, t); o.frequency.linearRampToValueAtTime(60, t + .6);
    const f = ac.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 400;
    const g = ac.createGain(); g.gain.setValueAtTime(.001, t); g.gain.linearRampToValueAtTime(.18, t + .15); g.gain.exponentialRampToValueAtTime(.001, t + .7);
    o.connect(f).connect(g).connect(mestre); o.start(t); o.stop(t + .72); });
}
export function somDano() { tocar(t => { const o = ac.createOscillator(); o.frequency.setValueAtTime(220, t); o.frequency.exponentialRampToValueAtTime(70, t + .2);
  const g = ac.createGain(); g.gain.setValueAtTime(.5, t); g.gain.exponentialRampToValueAtTime(.001, t + .22); o.connect(g).connect(mestre); o.start(t); o.stop(t + .23); }); }

// ---------- pedaços (desmembramento): a cópia do membro voa, quica no chão e some (como workspace.Pedacos) ----------
const pedacos = [];
let PEDACO_DURA = 20, PEDACOS_MAX = 40;
export function configPedacos(dura, max) { PEDACO_DURA = dura; PEDACOS_MAX = max; }
const tmpP = new THREE.Vector3(), tmpQ = new THREE.Quaternion(), tmpS = new THREE.Vector3();
export function soltarPedaco(malha, vel, giro) {
  malha.updateWorldMatrix(true, false);
  malha.matrixWorld.decompose(tmpP, tmpQ, tmpS);
  const ud = malha.userData; malha.userData = {}; // userData aponta para o zumbi (circular): não copia
  const m = malha.clone();
  malha.userData = ud;
  m.position.copy(tmpP); m.quaternion.copy(tmpQ); m.scale.copy(tmpS);
  m.castShadow = true;
  cena.add(m);
  const meia = Math.max(tmpS.x, tmpS.y, tmpS.z) * .5;
  pedacos.push({ m, vel: vel.clone(), giro: giro.clone(), t: 0, meia });
  if (pedacos.length > PEDACOS_MAX) { const v = pedacos.shift(); cena.remove(v.m); }
  return m;
}
const tocos = [];
// sangra do toco: `posFn` devolve onde está a junta agora (ou null)
export function sangrarToco(posFn, dura = 2.5) { tocos.push({ posFn, t: 0, prox: 0, dura }); }
const baixo = new THREE.Vector3(0, -.3, 0);
export function atualizarPedacos(dt) {
  for (let i = pedacos.length - 1; i >= 0; i--) {
    const p = pedacos[i];
    p.t += dt;
    if (p.t > PEDACO_DURA) { cena.remove(p.m); pedacos.splice(i, 1); continue; }
    if (p.parado) continue;
    p.vel.y -= 196.2 * dt;
    p.m.position.addScaledVector(p.vel, dt);
    p.m.rotation.x += p.giro.x * dt; p.m.rotation.y += p.giro.y * dt; p.m.rotation.z += p.giro.z * dt;
    const chao = p.meia * .55;
    if (p.m.position.y < chao) {
      p.m.position.y = chao;
      p.vel.set(p.vel.x * .5, Math.abs(p.vel.y) * .3, p.vel.z * .5); p.giro.multiplyScalar(.5);
      if (p.vel.y < 1.5) { p.vel.set(0, 0, 0); p.giro.set(0, 0, 0); p.parado = true; }
    }
  }
  for (let i = tocos.length - 1; i >= 0; i--) {
    const k = tocos[i];
    k.t += dt;
    if (k.t > k.dura) { tocos.splice(i, 1); continue; }
    if (k.t >= k.prox) {
      k.prox = k.t + .12 + k.t * .08; // vai diminuindo
      const pos = k.posFn();
      if (pos) sangue(pos, baixo, 2);
    }
  }
}
