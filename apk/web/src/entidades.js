// Corpos em blocos (R6: cabeça 1,6, tronco 2x2x1, braços/pernas 1x2x1), armas com as texturas do jogo e animação procedural.
import * as THREE from 'three';
import { H, DADOS, textura, tintaDe } from './mundo.js';
import TEX from './texdata.js';

const matCache = {};
function mat(cor) { return matCache[cor] || (matCache[cor] = new THREE.MeshLambertMaterial({ color: new THREE.Color(...H(cor)) })); }
function caixa(w, h, d, cor, x, y, z) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat(cor));
  m.position.set(x, y, z);
  return m;
}
const dist = (a, b) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);

// ---------- humanoide ----------
export function humanoide({ pele, camisa, calca, escala = 1, zumbi = false }) {
  const raiz = new THREE.Group();
  const corpo = new THREE.Group(); corpo.position.y = 2; raiz.add(corpo);
  corpo.add(caixa(2, 2, 1, camisa, 0, 1, 0));
  corpo.add(caixa(1.6, 1.6, 1.6, pele, 0, 2.8, 0));
  const olho = zumbi ? '#c01818' : '#161616';
  corpo.add(caixa(.3, .3, .06, olho, -.35, 2.95, .81)); corpo.add(caixa(.3, .3, .06, olho, .35, 2.95, .81));
  corpo.add(caixa(.8, .12, .06, '#161616', 0, 2.45, .81));
  const mira = new THREE.Group(); mira.position.y = 1.9; corpo.add(mira); // ombros: gira com a mira
  const braco = (x) => {
    const p = new THREE.Group(); p.position.set(x, 0, 0); p.rotation.order = 'YXZ';
    p.add(caixa(1, 2, 1, pele, 0, -1, 0)); p.add(caixa(1.02, .9, 1.02, camisa, 0, -.45, 0)); mira.add(p); return p;
  };
  const perna = (x) => { const p = new THREE.Group(); p.position.set(x, 0, 0); p.add(caixa(1, 2, 1, calca, 0, -1, 0)); corpo.add(p); return p; };
  const h = { raiz, corpo, mira, armD: braco(-1.5), armE: braco(1.5), legD: perna(-.5), legE: perna(.5), arma: null };
  raiz.scale.setScalar(escala);
  return h;
}

// ---------- armas ----------
const NAO = ['#f2f2e8', '#050505', '#0d0d0e', '#0c0c0e', '#c9a23a', '#8a6a2a', '#b08a3a', '#5a1712', '#e4e8ec', '#dfe3e8'].map(H);
function qualArma(b, cano) {
  const s = b.s, c = H(b.c), m = b.m;
  if (m === 'Neon' || Math.max(...s) < .15) return null;
  for (const x of NAO) if (dist(c, x) < .05) return null;
  if (m === 'CorrodedMetal') return null; // no Roblox vira adesivo de ferrugem: aqui só a cor
  if (m === 'Leather') return 'couro_cabo';
  if (m === 'Rubber') return 'borracha_soleira';
  if (m === 'Fabric') {
    if (dist(c, H('#8d8d88')) < .15) return 'fita_prata';
    if (dist(c, H('#4d5a2c')) < .15) return 'fita_oliva';
    if (dist(c, H('#1c1c1e')) < .1) return 'fita_isolante';
    return null;
  }
  if (m === 'Wood' || m === 'WoodPlanks') return dist(c, H('#3a2418')) < .1 ? 'tala_quadriculada' : 'madeira_coronha';
  const lum = (c[0] + c[1] + c[2]) / 3;
  if (m === 'Metal' || m === 'DiamondPlate') {
    if (dist(c, H('#8d9198')) < .15) return 'aco_escovado';
    if (lum < .36) {
      const dentro = [0, 1, 2].every(i => cano[i] >= b.o[i] - .08 && cano[i] <= b.o[i] + s[i] + .08);
      return dentro ? 'cano_fuligem' : 'aco_oxidado';
    }
    return null;
  }
  if ((m === 'SmoothPlastic' || m === 'Plastic') && lum < .2) return (s[1] > s[2] * .9 && s[1] > s[0]) ? 'grip_pontilhado' : 'polimero_gasto';
  return null;
}
export function armaMesh(id) {
  const d = DADOS.armas[id];
  const g = new THREE.Group();
  for (const b of d.cx) {
    const nome = qualArma(b, d.cano);
    const [sx, sy, sz] = b.s;
    const geo = new THREE.BoxGeometry(Math.max(sx, .005), Math.max(sy, .005), Math.max(sz, .005));
    let material;
    if (nome && TEX[nome]) {
      const t = TEX[nome], k = t.studs * d.escala / .12, tile = [k, k * t.h / t.w];
      const uv = geo.attributes.uv, dims = [[sz, sy], [sz, sy], [sx, sz], [sx, sz], [sx, sy], [sx, sy]];
      for (let f = 0; f < 6; f++) for (let v = 0; v < 4; v++) {
        const i = f * 4 + v;
        uv.setXY(i, uv.getX(i) * dims[f][0] / tile[0], uv.getY(i) * dims[f][1] / tile[1]);
      }
      material = new THREE.MeshLambertMaterial({ map: textura(nome), color: new THREE.Color(...tintaDe(H(b.c), nome)) });
    } else {
      const cor = new THREE.Color(...H(b.c));
      material = new THREE.MeshLambertMaterial({ color: cor, emissive: b.m === 'Neon' ? cor : new THREE.Color(0, 0, 0) });
    }
    const m = new THREE.Mesh(geo, material);
    m.position.set(b.o[0] + sx / 2 - d.pega[0], b.o[1] + sy / 2 - d.pega[1], b.o[2] + sz / 2 - d.pega[2]);
    g.add(m);
  }
  g.userData.cano = new THREE.Vector3(d.cano[0] - d.pega[0], d.cano[1] - d.pega[1], d.cano[2] - d.pega[2]);
  return g;
}
export function lanternaMesh() {
  const g = new THREE.Group();
  for (const b of DADOS.lanterna.cx)
    g.add(caixa(Math.max(b.s[0], .005), Math.max(b.s[1], .005), Math.max(b.s[2], .005), b.c, b.o[0] + b.s[0] / 2, b.o[1] + b.s[1] / 2, b.o[2] + b.s[2] / 2));
  return g;
}

// ---------- animação (inclinação, passos, rolar, deitar, coice) ----------
const ROLO = [[0, 0, 0], [.08, 15, -.3], [.2, 70, -.8], [.32, 180, -1.6], [.44, 270, -1.4], [.54, 340, -1], [.62, 370, -.5], [.75, 355, 0], [.85, 360, 0]];
function rolo(t) {
  for (let i = 0; i < ROLO.length - 1; i++) if (t < ROLO[i + 1][0]) {
    const a = ROLO[i], b = ROLO[i + 1], u = (t - a[0]) / (b[0] - a[0]);
    return [a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u];
  }
  return [360, 0];
}
// s: {fase, vel, correr 0..1, deitado 0..1, rolo (s desde o início ou -1), coice, pitch, armado}
export function animar(h, s) {
  const andar = Math.min(1, s.vel / 16) * (1 - s.deitado);
  const bal = Math.sin(s.fase) * .9 * andar;
  h.legD.rotation.x = bal; h.legE.rotation.x = -bal;
  if (s.deitado > .05) { // rasteja: alterna as pernas devagar
    const r = Math.sin(s.fase) * .35 * Math.min(1, s.vel / 3.5);
    h.legD.rotation.x += r * s.deitado; h.legE.rotation.x -= r * s.deitado;
  }
  const fr = s.armado ? 1 : 0;
  const baixa = s.correr * .75;
  const swing = s.armado ? 0 : bal;
  h.armD.rotation.set(-Math.PI / 2 * fr + .1 * fr + baixa * fr - swing, .57 * fr, 0);
  h.armE.rotation.set(-Math.PI / 2 * fr + .1 * fr + baixa * fr + swing, -.62 * fr, 0);
  h.mira.rotation.x = -s.pitch * .55 - s.coice * .9;
  if (h.arma) h.arma.position.set(-.45, -.2, 1.75 - s.coice * 1.4);
  // corpo: inclina com a velocidade (como Locomocao.luau), deita ou rola
  let ang = .04 * Math.min(1, s.vel / 16) + .1 * s.correr, y = 2;
  if (s.rolo >= 0) { const [g, dy] = rolo(s.rolo); ang = g * Math.PI / 180; y = 2 + dy * .8; }
  else if (s.deitado > 0) { ang = ang * (1 - s.deitado) + 84 * Math.PI / 180 * s.deitado; y = 2 - 1.4 * s.deitado; }
  h.corpo.rotation.x = ang; h.corpo.position.y = y;
}
export function pontaDoCano(h) { // ponta do cano no mundo
  const v = h.arma.userData.cano.clone();
  h.arma.localToWorld(v);
  return v;
}
