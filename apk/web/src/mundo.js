// Mundo do protótipo: a cidade do CidadeModelo (exportada de roblox/src/shared) com as texturas do jogo, colisão e raios.
import * as THREE from 'three';
import TEX from './texdata.js';
import DADOS from '../assets/dados.json';

THREE.ColorManagement.enabled = false;
const H = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
const dist = (a, b) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
export { H, DADOS };

// ---------- texturas (pixel nítido, repete) ----------
const cacheTex = {};
export function textura(nome) {
  if (!TEX[nome]) return null;
  if (cacheTex[nome]) return cacheTex[nome];
  const t = new THREE.TextureLoader().load(TEX[nome].uri);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.magFilter = THREE.NearestFilter;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  cacheTex[nome] = t;
  return t;
}

// ---------- qual textura (as mesmas regras do TexturasMundo.luau) ----------
const LATARIAS = [['#8a2a24', 'lataria_vinho'], ['#5a2f4a', 'lataria_vinho'], ['#2f5a8a', 'lataria_azul'], ['#c9c2b5', 'lataria_branca'], ['#e2ded4', 'lataria_branca'],
  ['#a8a49a', 'lataria_branca'], ['#4f6a3a', 'lataria_verde'], ['#1e2024', 'lataria_preta'], ['#3a3d41', 'lataria_preta'], ['#6a6e72', 'lataria_preta'],
  ['#b8862a', 'lataria_amarela'], ['#c9a23a', 'lataria_amarela'], ['#b3392c', 'lataria_vinho']].map(([c, n]) => [H(c), n]);
function qualMundo(b) {
  const s = b.s, maior = Math.max(...s);
  if (maior < 0.8) return null;
  const c = H(b.c), m = b.m;
  if (m === 'Asphalt') return 'asfalto';
  if (m === 'Concrete' || m === 'Plaster') {
    if (dist(c, H('#9a948a')) < .06 || dist(c, H('#7d776e')) < .06) return 'calcada';
    const quente = c[0] > c[2] + .05 && (c[0] + c[1] + c[2]) / 3 > .5;
    return (quente || m === 'Plaster') ? 'reboco' : 'concreto_rachado';
  }
  if (m === 'Brick') return 'tijolo';
  if (m === 'Slate') return c[0] > c[2] + .12 ? 'telha_barro' : 'telha_amianto';
  if (m === 'Wood' || m === 'WoodPlanks' || m === 'Cardboard') return 'compensado';
  if (m === 'CorrodedMetal') return 'ferrugem_pura';
  if (m === 'DiamondPlate') return 'chapa_zinco';
  if (m === 'Glass') return 'vidro_sujo';
  if (m === 'Rubber' || (m === 'Fabric' && dist(c, H('#232325')) < .06)) return 'pneu';
  if (m === 'Metal') {
    let best = null, d = 1e9;
    for (const [lc, n] of LATARIAS) { const dl = dist(c, lc); if (dl < d) { d = dl; best = n; } }
    if (d < .12) return best;
    const fino = Math.min(...s) < .6, cinza = Math.abs(c[0] - c[1]) < .05 && Math.abs(c[1] - c[2]) < .06;
    if (fino && cinza && maior > 3) return 'chapa_zinco';
  }
  return null;
}
// cor do vértice: mistura a cor da peça com a média da textura (como a transparência da Texture no Roblox)
export function tintaDe(corPeca, nome) {
  const t = TEX[nome], mean = t.cor;
  const transp = Math.min(Math.max((dist(corPeca, mean) - .08) * 1.6, 0), .6);
  return [0, 1, 2].map(i => Math.min(2.2, Math.max(.25, (corPeca[i] * transp + mean[i] * (1 - transp)) / Math.max(mean[i], .05))));
}

// ---------- geometria da cidade (uma malha por textura) ----------
function novoGrupo() { return { pos: [], nor: [], uv: [], col: [], idx: [] }; }
function addCaixa(g, b, tile, cor) {
  const [x, y, z] = b.o, [sx, sy, sz] = b.s, x1 = x + sx, y1 = y + sy, z1 = z + sz;
  const faces = [
    { n: [0, 1, 0], o: [x, y1, z1], u: [sx, 0, 0], v: [0, 0, -sz], mapa: 0 },
    { n: [0, 0, 1], o: [x, y, z1], u: [sx, 0, 0], v: [0, sy, 0], mapa: 1 },
    { n: [0, 0, -1], o: [x1, y, z], u: [-sx, 0, 0], v: [0, sy, 0], mapa: 1 },
    { n: [1, 0, 0], o: [x1, y, z1], u: [0, 0, -sz], v: [0, sy, 0], mapa: 2 },
    { n: [-1, 0, 0], o: [x, y, z], u: [0, 0, sz], v: [0, sy, 0], mapa: 2 },
  ];
  for (const f of faces) {
    const base = g.pos.length / 3;
    const ps = [f.o, f.o.map((v, i) => v + f.u[i]), f.o.map((v, i) => v + f.u[i] + f.v[i]), f.o.map((v, i) => v + f.v[i])];
    for (const p of ps) {
      g.pos.push(...p); g.nor.push(...f.n); g.col.push(...cor);
      const uu = f.mapa === 2 ? p[2] : p[0], vv = f.mapa === 0 ? p[2] : p[1];
      g.uv.push(uu / tile[0], vv / tile[1]);
    }
    g.idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
  }
}
function malha(g, material) {
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(g.pos, 3));
  geo.setAttribute('normal', new THREE.Float32BufferAttribute(g.nor, 3));
  geo.setAttribute('uv', new THREE.Float32BufferAttribute(g.uv, 2));
  geo.setAttribute('color', new THREE.Float32BufferAttribute(g.col, 3));
  geo.setIndex(g.idx);
  geo.computeBoundingSphere();
  return new THREE.Mesh(geo, material);
}

// ---------- colisão e raios ----------
const CEL = 16;
const grade = new Map();
export const solidos = [];
function celula(cx, cz) { return cx * 4096 + cz; }
function indexar(bx) {
  const i = solidos.length; solidos.push(bx);
  for (let cx = Math.floor(bx.x0 / CEL); cx <= Math.floor(bx.x1 / CEL); cx++)
    for (let cz = Math.floor(bx.z0 / CEL); cz <= Math.floor(bx.z1 / CEL); cz++) {
      const k = celula(cx, cz); if (!grade.has(k)) grade.set(k, []); grade.get(k).push(i);
    }
}
// círculo (aprox. quadrado) em (x,z) com raio r, do chão até y+altura, bate em algum sólido?
export function bate(x, z, r, y = 0, alt = 5) {
  for (let cx = Math.floor((x - r) / CEL); cx <= Math.floor((x + r) / CEL); cx++)
    for (let cz = Math.floor((z - r) / CEL); cz <= Math.floor((z + r) / CEL); cz++) {
      const l = grade.get(celula(cx, cz)); if (!l) continue;
      for (const i of l) {
        const b = solidos[i];
        if (x + r > b.x0 && x - r < b.x1 && z + r > b.z0 && z - r < b.z1 && y + alt > b.y0 && y < b.y1) return true;
      }
    }
  return false;
}
// move com deslize (eixo a eixo); devolve a nova posição
export function mover(p, dx, dz, r, y = 0, alt = 5) {
  if (dx && !bate(p.x + dx, p.z, r, y, alt)) p.x += dx;
  if (dz && !bate(p.x, p.z + dz, r, y, alt)) p.z += dz;
}
function raioCaixa(o, d, b) { // slab: devolve t de entrada ou Infinity
  let t0 = 0, t1 = Infinity;
  const mn = [b.x0, b.y0, b.z0], mx = [b.x1, b.y1, b.z1], oo = [o.x, o.y, o.z], dd = [d.x, d.y, d.z];
  for (let i = 0; i < 3; i++) {
    if (Math.abs(dd[i]) < 1e-9) { if (oo[i] < mn[i] || oo[i] > mx[i]) return Infinity; continue; }
    let a = (mn[i] - oo[i]) / dd[i], c = (mx[i] - oo[i]) / dd[i];
    if (a > c) [a, c] = [c, a];
    t0 = Math.max(t0, a); t1 = Math.min(t1, c);
    if (t0 > t1) return Infinity;
  }
  return t0;
}
export { raioCaixa };
// primeiro ponto que o raio acerta no mundo (prédios, chão); {t, normal} ou null
export function raioMundo(o, d, max) {
  let melhor = max, normal = null, mat = null;
  const vistos = new Set();
  for (let s = 0; s <= max + CEL; s += CEL * .6) {
    const px = o.x + d.x * Math.min(s, max), pz = o.z + d.z * Math.min(s, max);
    const l = grade.get(celula(Math.floor(px / CEL), Math.floor(pz / CEL)));
    if (!l) continue;
    for (const i of l) {
      if (vistos.has(i)) continue; vistos.add(i);
      const t = raioCaixa(o, d, solidos[i]);
      if (t < melhor) { melhor = t; normal = 'caixa'; mat = solidos[i].m; }
    }
  }
  if (d.y < -1e-6) { const tc = -o.y / d.y; if (tc > 0 && tc < melhor) { melhor = tc; normal = 'chao'; mat = null; } }
  return normal ? { t: melhor, tipo: normal, m: mat } : null;
}

// ---------- monta a cidade ----------
export function montarCidade(scene) {
  const grupos = {};
  for (const b of DADOS.cidade) {
    const nome = qualMundo(b);
    const g = grupos[nome || '_lisa'] || (grupos[nome || '_lisa'] = novoGrupo());
    const c = H(b.c);
    let tile = [8, 8], cor = c;
    if (nome) {
      const t = TEX[nome];
      const tu = t.studs > 0 ? t.studs : 8;
      tile = [tu * (t.q > 1 ? t.q : 1), tu * t.h / t.w];
      cor = tintaDe(c, nome);
    }
    addCaixa(g, b, tile, cor);
    if (b.k && b.s[1] > 0.8 && b.o[1] < 3 && b.s[0] > 0.3 && b.s[2] > 0.3)
      indexar({ x0: b.o[0], x1: b.o[0] + b.s[0], z0: b.o[2], z1: b.o[2] + b.s[2], y0: b.o[1], y1: b.o[1] + b.s[1], m: b.m });
  }
  for (const [nome, g] of Object.entries(grupos)) {
    const mat = new THREE.MeshLambertMaterial({ vertexColors: true, map: nome === '_lisa' ? null : textura(nome) });
    const m = malha(g, mat); m.castShadow = true; m.receiveShadow = true;
    scene.add(m);
  }
  rebocoQuebrado(scene);
  // chão fora das ruas
  const chao = new THREE.Mesh(new THREE.PlaneGeometry(2000, 2000), new THREE.MeshLambertMaterial({ color: new THREE.Color(.55, .5, .4) }));
  chao.rotation.x = -Math.PI / 2; chao.position.y = -0.3; chao.receiveShadow = true;
  scene.add(chao);
  return Object.keys(grupos).length;
}

// ---------- reboco quebrado: as mesmas paredes e lugares que o TexturasMundo.luau sorteia ----------
const sorte = (c, sal) => { const h = Math.sin(c[0] * 12.9898 + c[1] * 78.233 + c[2] * 37.719 + sal) * 43758.5453; return h - Math.floor(h); };
function rebocoQuebrado(scene) {
  const t = TEX.reboco_quebrado; if (!t) return;
  const g = { pos: [], nor: [], uv: [], idx: [] };
  const up = new THREE.Vector3(0, 1, 0);
  for (const b of DADOS.cidade) {
    if (qualMundo(b) !== 'reboco') continue;
    const [sx, sy, sz] = b.s;
    const c = [b.o[0] + sx / 2, b.o[1] + sy / 2, b.o[2] + sz / 2];
    if (sy < 4 || Math.max(sx, sz) < 6 || sorte(c, 19) >= .6) continue;
    const n = Math.min(4, 1 + Math.floor(Math.max(sx, sz) * sy / 120));
    for (let k = 1; k <= n; k++) {
      const lado = Math.floor(sorte(c, 31 + k) * 4); // Front(-Z), Back(+Z), Left(-X), Right(+X)
      const comp = lado < 2 ? sx : sz;
      if (comp < 5) continue;
      const larg = Math.min(5 + sorte(c, 29 + k) * 7, comp * .6, sy * .8 * t.w / t.h), alt = larg * t.h / t.w;
      const u = (sorte(c, 37 + k) - .5) * (comp - larg), v = (sorte(c, 41 + k) - .5) * (sy - alt);
      const nrm = [new THREE.Vector3(0, 0, -1), new THREE.Vector3(0, 0, 1), new THREE.Vector3(-1, 0, 0), new THREE.Vector3(1, 0, 0)][lado];
      const centro = new THREE.Vector3(...c).addScaledVector(nrm, (lado < 2 ? sz : sx) / 2 + .04);
      if (lado < 2) centro.x += u; else centro.z += u;
      centro.y += v;
      const U = new THREE.Vector3().crossVectors(up, nrm);
      const base = g.pos.length / 3;
      for (const [a, bb] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) {
        const p = centro.clone().addScaledVector(U, a * larg / 2).addScaledVector(up, bb * alt / 2);
        g.pos.push(p.x, p.y, p.z); g.nor.push(nrm.x, nrm.y, nrm.z); g.uv.push((a + 1) / 2, (bb + 1) / 2);
      }
      g.idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
    }
  }
  if (!g.idx.length) return;
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(g.pos, 3));
  geo.setAttribute('normal', new THREE.Float32BufferAttribute(g.nor, 3));
  geo.setAttribute('uv', new THREE.Float32BufferAttribute(g.uv, 2));
  geo.setIndex(g.idx);
  const tx = textura('reboco_quebrado'); tx.wrapS = tx.wrapT = THREE.ClampToEdgeWrapping;
  const m = new THREE.Mesh(geo, new THREE.MeshLambertMaterial({ map: tx, alphaTest: .5 }));
  m.receiveShadow = true;
  scene.add(m);
}

// ---------- céu em degradê (topo -> horizonte), acompanha a câmera ----------
export function criarCeu(scene) {
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { topo: { value: new THREE.Color() }, horizonte: { value: new THREE.Color() }, sol: { value: new THREE.Vector3(.4, .5, .3).normalize() }, corSol: { value: new THREE.Color() } },
    vertexShader: 'varying vec3 v; void main(){ v = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform vec3 topo, horizonte, sol, corSol; varying vec3 v; void main(){ float h = clamp(v.y * 1.6, 0., 1.); vec3 c = mix(horizonte, topo, pow(h, .7)); float s = pow(max(dot(v, sol), 0.), 220.); gl_FragColor = vec4(c + corSol * s, 1.); }',
  });
  const ceu = new THREE.Mesh(new THREE.SphereGeometry(600, 24, 12), mat);
  ceu.renderOrder = -1; ceu.frustumCulled = false;
  scene.add(ceu);
  return ceu;
}
export { qualMundo };
