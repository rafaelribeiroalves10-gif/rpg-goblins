// Corpos em blocos com a aparência REAL do jogo (ZumbiModelo / Aparencia, encaixadas como no VisualR6.aplicar),
// membros separáveis (desmembramento), armas com as texturas do jogo e animação procedural.
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { H, DADOS, textura, tintaDe } from './mundo.js';
import TEX from './texdata.js';

const dist = (a, b) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
const matCorpo = new THREE.MeshLambertMaterial({ vertexColors: true });
export { matCorpo };

// ---------- geometria de cada membro (caixa base com a cor do corpo + os blocos de roupa/rosto), em cache ----------
const TAM = { Head: [1.6, 1.6, 1.6], Torso: [2, 2, 1], 'Right Arm': [1, 2, 1], 'Left Arm': [1, 2, 1], 'Right Leg': [1, 2, 1], 'Left Leg': [1, 2, 1] };
const COR_BASE = { Head: 'cabeca', Torso: 'tronco', 'Right Arm': 'bracos', 'Left Arm': 'bracos', 'Right Leg': 'pernas', 'Left Leg': 'pernas' };
const cacheGeo = {};
function geoCaixas(lista) {
  const gs = lista.map(([x, y, z, sx, sy, sz, cor]) => {
    const g = new THREE.BoxGeometry(Math.max(sx, .01), Math.max(sy, .01), Math.max(sz, .01)).toNonIndexed();
    g.translate(x, y, z);
    const c = H(cor), n = g.attributes.position.count, col = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) col.set(c, i * 3);
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    g.deleteAttribute('uv');
    return g;
  });
  return mergeGeometries(gs);
}
function geoMembro(id, parte) {
  const k = id + '|' + parte;
  if (cacheGeo[k]) return cacheGeo[k];
  const v = DADOS.visuais[id], t = TAM[parte];
  const lista = [[0, 0, 0, t[0] * .995, t[1] * .995, t[2] * .995, v.cores[COR_BASE[parte]]], ...(v.partes[parte] || [])];
  return (cacheGeo[k] = geoCaixas(lista));
}

// ---------- humanoide R6: raiz (pés) > corpo (quadril) > tronco, cabeça, mira (ombros) > braços; pernas ----------
export function humanoide(idVisual, escala = 1) {
  const raiz = new THREE.Group();
  const corpo = new THREE.Group(); corpo.position.y = 2; raiz.add(corpo);
  const malha = (parte) => { const m = new THREE.Mesh(geoMembro(idVisual, parte), matCorpo); m.userData.parte = parte; return m; };
  const membros = {};
  const tronco = malha('Torso'); tronco.position.y = 1; corpo.add(tronco); membros.Torso = tronco;
  const cabeca = malha('Head'); cabeca.position.y = 2.8; corpo.add(cabeca); membros.Head = cabeca;
  const mira = new THREE.Group(); mira.position.y = 1.9; corpo.add(mira);
  const braco = (x, parte) => {
    const p = new THREE.Group(); p.position.set(x, 0, 0); p.rotation.order = 'YXZ';
    const m = malha(parte); m.position.y = -1; p.add(m); membros[parte] = m; mira.add(p); return p;
  };
  const perna = (x, parte) => { const p = new THREE.Group(); p.position.set(x, 0, 0); const m = malha(parte); m.position.y = -1; p.add(m); membros[parte] = m; corpo.add(p); return p; };
  const h = { raiz, corpo, mira, armD: braco(-1.5, 'Right Arm'), armE: braco(1.5, 'Left Arm'), legD: perna(-.5, 'Right Leg'), legE: perna(.5, 'Left Leg'), membros, arma: null, escala };
  raiz.scale.setScalar(escala);
  return h;
}

// ---------- armas ----------
const NAO = ['#f2f2e8', '#050505', '#0d0d0e', '#0c0c0e', '#c9a23a', '#8a6a2a', '#b08a3a', '#5a1712', '#e4e8ec', '#dfe3e8'].map(H);
function qualArma(b, cano) {
  const s = b.s, c = H(b.c), m = b.m;
  if (m === 'Neon' || Math.max(...s) < .15) return null;
  for (const x of NAO) if (dist(c, x) < .05) return null;
  if (m === 'CorrodedMetal') return null;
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
    m.castShadow = true;
    m.position.set(b.o[0] + sx / 2 - d.pega[0], b.o[1] + sy / 2 - d.pega[1], b.o[2] + sz / 2 - d.pega[2]);
    g.add(m);
  }
  g.userData.cano = new THREE.Vector3(d.cano[0] - d.pega[0], d.cano[1] - d.pega[1], d.cano[2] - d.pega[2]);
  return g;
}
// modelo de item no chão (Itens.caixas, já na escala do item)
export function itemMesh(id) {
  const d = DADOS.itens[id];
  const g = new THREE.Group();
  for (const b of d.cx) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(Math.max(b.s[0], .01), Math.max(b.s[1], .01), Math.max(b.s[2], .01)), new THREE.MeshLambertMaterial({ color: new THREE.Color(...H(b.c)) }));
    m.position.set(b.o[0] + b.s[0] / 2, b.o[1] + b.s[1] / 2, b.o[2] + b.s[2] / 2);
    g.add(m);
  }
  return g;
}

// ---------- animação ----------
const ROLO = [[0, 0, 0], [.08, 15, -.3], [.2, 70, -.8], [.32, 180, -1.6], [.44, 270, -1.4], [.54, 340, -1], [.62, 370, -.5], [.75, 355, 0], [.85, 360, 0]];
function rolo(t) {
  for (let i = 0; i < ROLO.length - 1; i++) if (t < ROLO[i + 1][0]) {
    const a = ROLO[i], b = ROLO[i + 1], u = (t - a[0]) / (b[0] - a[0]);
    return [a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u];
  }
  return [360, 0];
}
// s: {fase, vel, correr, deitado, rolo, coice, pitch, melee, golpe (0..1 ou -1), acao ('comer'|'beber'|'curar'|null), acaoT, pouso}
export function animar(h, s) {
  const andar = Math.min(1, s.vel / 16) * (1 - s.deitado);
  const bal = Math.sin(s.fase) * .9 * andar;
  h.legD.rotation.x = bal; h.legE.rotation.x = -bal;
  if (s.deitado > .05) {
    const r = Math.sin(s.fase) * .35 * Math.min(1, s.vel / 3.5);
    h.legD.rotation.x += r * s.deitado; h.legE.rotation.x -= r * s.deitado;
  }
  const baixa = s.correr * .75;
  if (s.acao) { // comendo/bebendo: mão à boca; curando: braços à frente enfaixando
    const k = Math.min(1, s.acaoT / .3), osc = Math.sin(s.acaoT * 9) * .12;
    if (s.acao === 'curar') { h.armD.rotation.set(-1.2 + osc, .5, 0); h.armE.rotation.set(-1.0 - osc, -.5, 0); }
    else { h.armD.rotation.set(-2.6 * k + osc, .55 * k, 0); h.armE.rotation.set(-.2, 0, 0); }
    h.mira.rotation.x = 0;
  } else if (s.melee) { // faca/machado: guarda e golpe em arco
    const g = s.golpe >= 0 ? Math.sin(Math.min(1, s.golpe) * Math.PI) : 0;
    const desce = s.golpe >= 0 ? Math.min(1, s.golpe * 1.6) : 0;
    h.armD.rotation.set(-1.1 - g * 1.3 + desce * 1.2, .35 - g * .2, 0);
    h.armE.rotation.set(-.9, -.4, 0);
    h.mira.rotation.x = -s.pitch * .4;
  } else {
    h.armD.rotation.set(-Math.PI / 2 + .1 + baixa, .57, 0);
    h.armE.rotation.set(-Math.PI / 2 + .1 + baixa, -.62, 0);
    h.mira.rotation.x = -s.pitch * .55 - s.coice * .9;
  }
  if (h.arma) {
    h.arma.visible = !s.acao;
    if (s.melee) { if (h.arma.parent !== h.armD) h.armD.add(h.arma); h.arma.position.set(0, -2, 0); h.arma.rotation.set(Math.PI / 2, 0, 0); } // na mão, continuando o braço
    else { h.arma.parent !== h.mira && h.mira.add(h.arma); h.arma.rotation.set(0, 0, 0); h.arma.position.set(-.45, -.2, 1.75 - s.coice * 1.4); }
  }
  let ang = .04 * Math.min(1, s.vel / 16) + .1 * s.correr, y = 2 - (s.pouso || 0);
  if (s.rolo >= 0) { const [g, dy] = rolo(s.rolo); ang = g * Math.PI / 180; y = 2 + dy * .8; }
  else if (s.deitado > 0) { ang = ang * (1 - s.deitado) + 84 * Math.PI / 180 * s.deitado; y = 2 - 1.4 * s.deitado; }
  h.corpo.rotation.x = ang; h.corpo.position.y = y;
}
// zumbi: andando com os braços à frente; rastejando (sem perna) de bruços puxando com os braços
export function animarZumbi(h, z, andou, dt) {
  z.fase += andou * .5;
  const b = Math.sin(z.fase) * .8 * Math.min(1, andou / (Math.max(z.vel, .1) * dt || 1));
  if (z.rastejando) {
    const puxa = Math.sin(z.fase * 1.6);
    h.corpo.rotation.x = 1.38; h.corpo.position.y = .75;
    h.armD.rotation.set(-Math.PI + puxa * .45, .1, 0); h.armE.rotation.set(-Math.PI - puxa * .45, -.1, 0);
    h.legD.rotation.x = .1 * puxa; h.legE.rotation.x = -.1 * puxa;
    h.mira.rotation.x = 0;
    return;
  }
  h.legD.rotation.x = b; h.legE.rotation.x = -b;
  h.armD.rotation.set(-1.35 + b * .15 - z.golpe * .6, 0, 0); h.armE.rotation.set(-1.35 - b * .15 - z.golpe * .6, 0, 0);
  h.corpo.rotation.x = .12 + (z.correndo ? .12 : 0); h.corpo.position.y = 2;
}
export function pontaDoCano(h) {
  const v = h.arma.userData.cano.clone();
  h.arma.localToWorld(v);
  return v;
}
