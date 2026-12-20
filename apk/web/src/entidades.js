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

// visual vindo do menu de customização (aparencia.js): troca as caixas do jogador
export function registrarVisual(id, v) {
  DADOS.visuais[id] = v;
  for (const k of Object.keys(cacheGeo)) if (k.startsWith(id + '|')) delete cacheGeo[k];
}
export function trocarVisual(h, id) {
  for (const parte in h.membros) h.membros[parte].geometry = geoMembro(id, parte);
}

// ---------- humanoide R6: raiz (pés) > corpo (quadril) > tronco, cabeça, mira (ombros) > braços; pernas ----------
export function humanoide(idVisual, escala = 1) {
  const raiz = new THREE.Group();
  const corpo = new THREE.Group(); corpo.position.y = 2; raiz.add(corpo);
  const malha = (parte) => { const m = new THREE.Mesh(geoMembro(idVisual, parte), matCorpo); m.userData.parte = parte; return m; };
  const membros = {};
  const tronco = malha('Torso'); tronco.position.y = 1; corpo.add(tronco); membros.Torso = tronco;
  const cabecaJ = new THREE.Group(); cabecaJ.position.y = 2; corpo.add(cabecaJ);
  const cabeca = malha('Head'); cabeca.position.y = .8; cabecaJ.add(cabeca); membros.Head = cabeca;
  const mira = new THREE.Group(); mira.position.y = 1.9; corpo.add(mira);
  const braco = (x, parte) => {
    const p = new THREE.Group(); p.position.set(x, 0, 0); p.rotation.order = 'YXZ';
    const m = malha(parte); m.position.y = -1; p.add(m); membros[parte] = m; mira.add(p); return p;
  };
  const perna = (x, parte) => { const p = new THREE.Group(); p.position.set(x, 0, 0); const m = malha(parte); m.position.y = -1; p.add(m); membros[parte] = m; corpo.add(p); return p; };
  const h = { raiz, corpo, mira, cabecaJ, armD: braco(-1.5, 'Right Arm'), armE: braco(1.5, 'Left Arm'), legD: perna(-.5, 'Right Leg'), legE: perna(.5, 'Left Leg'), membros, arma: null, escala };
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
export function itemMesh(id) { return caixasMesh(DADOS.itens[id].cx); }
// grupo de caixas {o,s,c} (itens, granada)
export function caixasMesh(cx) {
  const g = new THREE.Group();
  for (const b of cx) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(Math.max(b.s[0], .01), Math.max(b.s[1], .01), Math.max(b.s[2], .01)), new THREE.MeshLambertMaterial({ color: new THREE.Color(...H(b.c)) }));
    m.position.set(b.o[0] + b.s[0] / 2, b.o[1] + b.s[1] / 2, b.o[2] + b.s[2] / 2);
    g.add(m);
  }
  return g;
}

// ---------- roupas e equipamentos vestidos (RoupaModelo, ColeteModelo, MochilaModelo, CintoModelo, CapaceteModelo) ----------
// cada peça vira uma malha filha do membro (some junto se o membro sair)
const cacheVest = {};
function malhaVest(chave, lista) { return new THREE.Mesh(cacheVest[chave] || (cacheVest[chave] = geoCaixas(lista)), matCorpo); }
// eq: { roupas: {lugar: id}, colete: bool, capacete: bool, mochila: bool, cinto: bool, largura: 4|3 }
export function vestir(h, eq) {
  for (const m of h.vest || []) m.parent && m.parent.remove(m);
  h.vest = [];
  const por = (parte, chave, lista) => { if (!lista || !lista.length) return; const m = malhaVest(chave, lista); m.castShadow = true; h.membros[parte].add(m); h.vest.push(m); };
  const w = eq.largura === 3 ? 'w3' : 'w4';
  for (const lugar of ['calcado', 'calca', 'camisa', 'jaqueta']) {
    const id = eq.roupas && eq.roupas[lugar]; if (!id) continue;
    const r = DADOS.roupas[id]; for (const parte in r[w]) por(parte, id + w + parte, r[w][parte]);
  }
  const E = DADOS.equip;
  if (eq.colete) por('Torso', 'colete', E.colete);
  if (eq.cinto) por('Torso', eq.colete ? 'cintoC' : 'cinto', eq.colete ? E.cintoC : E.cinto);
  if (eq.mochila) por('Torso', eq.colete ? 'mochilaC' : 'mochila', eq.colete ? E.mochilaC : E.mochila);
  if (eq.capacete) por('Head', 'capacete', E.capacete);
}

// lista de caixas [x,y,z,sx,sy,sz,cor] numa malha só (equipamento e roupa no chão)
export function malhaLista(lista) { const m = new THREE.Mesh(geoCaixas(lista), matCorpo); m.castShadow = true; return m; }

// ---------- porte: armas presas no corpo (PorteModelo.vaga/quadro) + coldres, bainha e bandoleiras ----------
const GIRO = new THREE.Matrix4().makeRotationY(Math.PI); // espaço do Torso do Roblox (frente -Z) -> protótipo (frente +Z)
const cachePorte = {};
// presas: { tipo: ancora } ; naMao: tipo que está na mão (não aparece no corpo)
export function porte(h, presas, comColete, naMao) {
  for (const m of h.porte || []) m.parent && m.parent.remove(m);
  h.porte = [];
  const T = h.membros.Torso, P = DADOS.porte, c = comColete ? 'C' : '';
  const add = (chave, lista) => { if (!lista.length) return; const m = malhaVest('porte' + chave, lista); T.add(m); h.porte.push(m); };
  add('base' + c, comColete ? P.baseC : P.base);
  for (const tipo in presas) {
    const v = P.armas[tipo] && P.armas[tipo][presas[tipo] + c]; if (!v) continue;
    add(tipo + presas[tipo] + c, v.cx);
    if (tipo === naMao || !v.q || !DADOS.armas[tipo]) continue;
    const k = tipo + presas[tipo] + c;
    const g = cachePorte[k] || (cachePorte[k] = armaMesh(tipo));
    const q = v.q, pega = DADOS.armas[tipo].pega;
    const M = new THREE.Matrix4().set(q[3], q[4], q[5], q[0], q[6], q[7], q[8], q[1], q[9], q[10], q[11], q[2], 0, 0, 0, 1);
    M.premultiply(GIRO).multiply(new THREE.Matrix4().makeTranslation(pega[0], pega[1], pega[2]));
    g.matrixAutoUpdate = false; g.matrix.copy(M);
    T.add(g); h.porte.push(g);
  }
}

// ---------- animação (AnimCorpo + Locomocao do Roblox) ----------
const RAD = Math.PI / 180;
const AN = DADOS.anim;
// acha o trecho entre duas chaves (igual ao trecho() do AnimCorpo) e interpola todas as colunas
function chave(tab, t) {
  for (let i = 0; i < tab.length - 1; i++) if (t < tab[i + 1][0]) {
    const a = tab[i], b = tab[i + 1], u = Math.min(1, Math.max(0, (t - a[0]) / (b[0] - a[0]))), k = u * u * (3 - 2 * u);
    return a.map((v, j) => v + (b[j] - v) * k);
  }
  return tab[tab.length - 1].slice();
}
// aponta o braço (grupo no ombro) para um alvo da mão no espaço do tronco do Roblox (x direita, y cima, -z frente)
const vA = new THREE.Vector3(), vB = new THREE.Vector3(0, -1, 0), qA = new THREE.Quaternion();
function mao(braco, x, y, z, ombroX) {
  vA.set(-x - ombroX, y - .5, -z).normalize(); // alvo relativo ao ombro (no R6 o ombro fica 0,5 acima do centro do tronco)
  qA.setFromUnitVectors(vB, vA); braco.quaternion.copy(qA);
}
function zera(h) {
  h.cabecaJ.rotation.set(0, 0, 0); h.legD.rotation.set(0, 0, 0); h.legE.rotation.set(0, 0, 0);
  h.armD.rotation.set(0, 0, 0); h.armE.rotation.set(0, 0, 0); h.mira.rotation.set(0, 0, 0); h.corpo.rotation.set(0, 0, 0);
}
// objeto na mão direita (comida, garrafa, bandagem, kit) enquanto faz a ação
function naMao(h, id) {
  if (h.objMao && h.objMao.userData.id === id) return;
  if (h.objMao) { h.objMao.parent.remove(h.objMao); h.objMao = null; }
  if (!id || !DADOS.itens[id]) return;
  const m = itemMesh(id); m.userData.id = id; m.scale.setScalar(1.6); m.position.set(0, -2.1, .2);
  h.armD.add(m); h.objMao = m;
}
// s: {fase, vel, correr, deitado, rolo, coice, pitch, melee, golpe, acao{tipo,id,t,dur}, pouso, inclina, lado, armado, cansado, mancando, respira}
export function animar(h, s) {
  zera(h);
  const andar = Math.min(1, s.vel / 16) * (1 - s.deitado);
  let bal = Math.sin(s.fase) * (.9 + .35 * s.correr) * andar;
  h.legD.rotation.x = bal; h.legE.rotation.x = -bal;
  if (s.deitado > .05) {
    const r = Math.sin(s.fase) * .35 * Math.min(1, s.vel / 3.5);
    h.legD.rotation.x += r * s.deitado; h.legE.rotation.x -= r * s.deitado;
  }
  let ang = s.inclina || 0, rolo = s.lado || 0, y = 2 - (s.pouso || 0);
  const resp = Math.sin(s.respira || 0);
  const ac = s.acao;
  naMao(h, ac && ac.tipo !== 'curar' ? ac.id : ac && ac.id === 'bandagem' ? 'bandagem' : null);
  if (s.rolo >= 0) { // ROLAMENTO do AnimCorpo: tronco gira 360, desce, pescoço, quadris e mãos junto ao peito
    const k = chave(AN.rolo, s.rolo);
    ang = k[1] * RAD; y = 2 + k[2] * .8; h.cabecaJ.rotation.x = k[3] * RAD;
    h.legD.rotation.x = -k[4] * RAD; h.legE.rotation.x = -k[5] * RAD;
    mao(h.armD, k[6], k[7], k[8], -1.5); mao(h.armE, k[9], k[10], k[11], 1.5);
  } else if (ac && ac.id === 'kit') { // KIT (desenhado para 5 s, esticado para o tempo do kit)
    const k = chave(AN.kit, ac.t / ac.dur * 5);
    ang = k[1] * RAD; h.cabecaJ.rotation.x = k[2] * RAD; h.cabecaJ.rotation.z = k[3] * RAD; h.legE.rotation.x = -k[4] * RAD;
    mao(h.armD, k[5], k[6], k[7], -1.5); mao(h.armE, k[8], k[9], k[10], 1.5);
  } else if (ac && ac.tipo === 'comer') { // COMER: abre/desembrulha com as duas mãos, mordidas com tranco, mastiga
    const pl = AN.comer[ac.id] || { mordidas: [] }, t = ac.t;
    const prep = pl.abrir || pl.desembrulhar;
    let boca = .35, tranco = 0;
    if (prep && t < prep[1]) { boca = 0; mao(h.armE, -.35, .1, -1.0, 1.5); mao(h.armD, .3 + Math.sin(t * 18) * .08, .2, -1.0, -1.5); }
    else {
      for (const m of pl.mordidas) { const d = t - m; if (d > -.35 && d < .25) boca = Math.max(boca, 1 - Math.abs(d) / .35); if (d >= 0 && d < .15) tranco = 1 - d / .15; }
      if (pl.beber && t > pl.beber - .3) { boca = 1; h.cabecaJ.rotation.x = -.45; ang -= 5 * RAD; }
      mao(h.armD, .15, .6 + 1.4 * boca, -.55 - .4 * (1 - boca), -1.5); mao(h.armE, -.3, -.1, -.8, 1.5);
      h.cabecaJ.rotation.x += .12 * tranco + Math.max(0, Math.sin(t * 14)) * .05 * (1 - boca);
      if (h.objMao) h.objMao.rotation.y = pl.girar ? t * 2 : 0;
    }
    ang += 4 * RAD;
  } else if (ac && ac.tipo === 'beber') { // garrafa à boca, cabeça para trás a cada gole
    const k = Math.min(1, ac.t / .35), gole = Math.max(0, Math.sin(ac.t * 6));
    mao(h.armD, .1, .5 + 1.7 * k, -.5, -1.5); mao(h.armE, -.3, -.2, -.6, 1.5);
    h.cabecaJ.rotation.x = -.55 * k - .08 * gole; ang -= 6 * RAD * k;
  } else if (ac) { // bandagem: braço esquerdo na frente, a direita dá voltas com o rolo
    const a = ac.t * 7;
    mao(h.armE, -.1, .1, -1.1, 1.5); mao(h.armD, -.1 + Math.cos(a) * .35, .1 + Math.sin(a) * .35, -1.0, -1.5);
    h.cabecaJ.rotation.x = .45; ang += 8 * RAD;
  } else if (s.melee && s.armado) { // faca/machado: guarda e golpe em arco
    const g = s.golpe >= 0 ? Math.sin(Math.min(1, s.golpe) * Math.PI) : 0;
    const desce = s.golpe >= 0 ? Math.min(1, s.golpe * 1.6) : 0;
    h.armD.rotation.set(-1.1 - g * 1.3 + desce * 1.2, .35 - g * .2, 0);
    h.armE.rotation.set(-.9, -.4, 0);
    h.mira.rotation.x = -s.pitch * .4;
  } else if (s.armado) {
    const baixa = s.correr * .75;
    h.armD.rotation.set(-Math.PI / 2 + .1 + baixa, .57, 0);
    h.armE.rotation.set(-Math.PI / 2 + .1 + baixa, -.62, 0);
    h.mira.rotation.x = -s.pitch * .55 - s.coice * .9;
  } else if (s.cansado && s.vel < .5 && s.deitado < .05) { // cansado parado sem arma: curvado, mãos nas coxas, ofegando
    ang = (32 + resp * 3) * RAD; y = 2 - .25; h.cabecaJ.rotation.x = -.5;
    mao(h.armD, .55, -1.4, -.65, -1.5); mao(h.armE, -.55, -1.4, -.65, 1.5);
    h.legD.rotation.x = -.25; h.legE.rotation.x = -.25;
  } else { // mãos livres: braços balançam (correndo balançam mais e dobram para a frente)
    const b2 = Math.sin(s.fase) * (.75 + .55 * s.correr) * andar;
    h.armD.rotation.set(-b2 - .15 * s.correr, 0, .06); h.armE.rotation.set(b2 - .15 * s.correr, 0, -.06);
    if (s.deitado > .05) { h.armD.rotation.x = -2.6 * s.deitado; h.armE.rotation.x = -2.6 * s.deitado; }
  }
  if (s.lancar >= 0) { // granada: braço vai para trás por cima da cabeça e arremessa
    const u = s.lancar, volta = Math.min(1, u / .6), joga = Math.max(0, (u - .6) / .4);
    h.armD.rotation.set(-2.9 * volta + 2.2 * joga, .2, 0); ang += (-.12 * volta + .3 * joga);
  }
  if (h.arma) {
    h.arma.visible = !ac && s.armado && !(s.lancar >= 0);
    if (s.melee) { if (h.arma.parent !== h.armD) h.armD.add(h.arma); h.arma.position.set(0, -2, 0); h.arma.rotation.set(Math.PI / 2, 0, 0); }
    else { h.arma.parent !== h.mira && h.mira.add(h.arma); h.arma.rotation.set(0, 0, 0); h.arma.position.set(-.45, -.2, 1.75 - s.coice * 1.4); }
  }
  if (s.mancando && s.vel > .5 && s.rolo < 0) rolo += Math.max(0, Math.sin(s.fase)) * .14; // pouca vida: cai para um lado a cada passo
  if (s.cansado && s.armado) ang += (.18 + resp * .04); // andando/armado cansado: só inclina e respira pesado
  if (s.rolo < 0 && s.deitado > 0) { ang = ang * (1 - s.deitado) + 84 * RAD * s.deitado; y = 2 - 1.4 * s.deitado; rolo *= 1 - s.deitado; }
  h.corpo.rotation.order = 'YXZ'; h.corpo.rotation.x = ang; h.corpo.rotation.z = rolo; h.corpo.position.y = y;
  // o quadril desfaz a inclinação de andar (pernas retas), como no AnimCorpo
  if (s.rolo < 0 && s.deitado < .05 && !(s.cansado && s.vel < .5)) { const d = s.inclina || 0; h.legD.rotation.x -= d; h.legE.rotation.x -= d; }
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
