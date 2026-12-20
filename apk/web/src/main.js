// Protótipo jogável para testar a jogabilidade do Fim do Mundo FORA do Roblox (APK/navegador).
// Não é o jogo do Roblox: reescreve só o essencial (andar, mirar, atirar, rolar, deitar, zumbis) com os MESMOS números
// do roblox/src/shared (Config, armas, zumbis), lidos de dados.json (gerado por apk/exportar/exportar.sh).
import * as THREE from 'three';
import { DADOS, montarCidade, mover, bate, raioMundo, raioCaixa, solidos } from './mundo.js';
import { iniciarEfeitos, atualizarParticulas, faiscas, poeira, sangue, fioDoCano, clarao, fumaca, destravarAudio, somTiro, somClique, somImpacto, somGemido, somDano } from './efeitos.js';
import { humanoide, armaMesh, animar, pontaDoCano, lanternaMesh } from './entidades.js';

const C = DADOS.config;
let relogio = 0; // relógio do jogo (segundos simulados)
const $ = id => document.getElementById(id);
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const rnd = (a, b) => a + Math.random() * (b - a);

// ===================== cena =====================
const renderer = new THREE.WebGLRenderer({ canvas: $('tela'), antialias: false, powerPreference: 'high-performance' });
renderer.outputColorSpace = THREE.LinearSRGBColorSpace;
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.5));
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(70, 1, .1, 700);
const hemi = new THREE.HemisphereLight(0xeef2f6, 0x8a7b64, 1.25);
const sol = new THREE.DirectionalLight(0xfff2d8, 1.0); sol.position.set(60, 100, 40);
scene.add(hemi, sol);
const lanterna = new THREE.SpotLight(0xfff0d0, 0, 90, .55, .35, 1); scene.add(lanterna, lanterna.target);
let noite = false, lanternaLigada = false;
function clima() {
  const cor = noite ? 0x0b1018 : 0xb7a98f;
  scene.background = new THREE.Color(cor); scene.fog = new THREE.Fog(cor, noite ? 30 : 90, noite ? 130 : 330);
  hemi.intensity = noite ? .2 : 1.25; sol.intensity = noite ? .08 : 1.0;
  lanterna.intensity = lanternaLigada ? 3.2 : 0;
}
clima();
iniciarEfeitos(scene);
const nGrupos = montarCidade(scene);
const tracadores = [];
const geoCubo = new THREE.BoxGeometry(1, 1, 1);

// ===================== jogador =====================
const J = { pos: new THREE.Vector3(), yaw: 0, pitch: .12, recoil: 0, vida: 100, folego: 100, cansado: false, vel: 0, fase: 0, correr: 0, vy: 0, noChao: true,
  deitado: false, deitadoF: 0, rolo: -1, roloDir: new THREE.Vector3(), proxRolo: 0, morto: false, mortoEm: 0, arma: 'pistola', coice: 0, calor: 0, proxFio: 0, mortes: 0 };
const corpoJ = humanoide({ pele: '#e0b890', camisa: '#4a5a3a', calca: '#3a4458', escala: 1 });
scene.add(corpoJ.raiz);
const armaIds = Object.keys(DADOS.armas);
const estado = {}; for (const id of armaIds) estado[id] = { mag: DADOS.armas[id].capacidade, recarga: 0, prox: 0, pronto: true };
const malhasArma = {};
function trocarArma(id) {
  if (!DADOS.armas[id] || J.morto) return;
  if (corpoJ.arma) corpoJ.mira.remove(corpoJ.arma);
  J.arma = id; estado[id].recarga = 0;
  malhasArma[id] = malhasArma[id] || armaMesh(id);
  corpoJ.arma = malhasArma[id]; corpoJ.mira.add(corpoJ.arma);
  document.querySelectorAll('#armas button').forEach(b => b.classList.toggle('on', b.dataset.id === id));
  somClique();
}
function posicaoInicial() {
  const cand = [[0, 0], [-12, 5], [10, 0], [-40, 20], [0, 30], [20, -20], [-30, -30], [50, 50]];
  for (const [x, z] of cand) if (!bate(x, z, 2)) { J.pos.set(x, 0, z); return; }
  J.pos.set(0, 0, 0);
}
posicaoInicial();

// ===================== zumbis =====================
const zumbis = [];
function sortearTipo() {
  let r = Math.random();
  for (const [id, chance] of DADOS.sorteio) { r -= chance; if (r <= 0) return id; }
  return DADOS.sorteio[0][0];
}
function criarZumbi(primeiroPerto) {
  const tipoId = sortearTipo(), t = DADOS.zumbis[tipoId];
  let x = 0, z = 0, ok = false;
  for (let i = 0; i < 40 && !ok; i++) {
    const a = Math.random() * 6.28, d = primeiroPerto ? rnd(30, 70) : rnd(60, 200);
    x = J.pos.x + Math.cos(a) * d; z = J.pos.z + Math.sin(a) * d;
    ok = x > -250 && x < 250 && z > -320 && z < 320 && !bate(x, z, 2 * t.escala);
  }
  if (!ok) return;
  const h = humanoide({ pele: t.pele, camisa: t.camisa, calca: t.calca, escala: t.escala, zumbi: true });
  h.raiz.rotation.order = 'YXZ';
  scene.add(h.raiz);
  const zb = { h, t, tipoId, pos: new THREE.Vector3(x, 0, z), hp: t.vida, morto: false, tMorte: 0, fase: Math.random() * 6, irritado: 0, rumo: Math.random() * 6.28, troca: 0, atk: 0, preso: 0, lado: 1, gemido: rnd(3, 9) };
  h.raiz.position.copy(zb.pos);
  zumbis.push(zb);
}
function povoar() { const vivos = zumbis.filter(z => !z.morto).length; for (let i = vivos; i < C.ZUMBIS_MAX; i++) criarZumbi(i < 4); }
function passoZumbis(dt, agora) {
  for (let i = zumbis.length - 1; i >= 0; i--) {
    const z = zumbis[i], h = z.h;
    if (z.morto) {
      z.tMorte += dt; h.raiz.rotation.x = -Math.min(1, z.tMorte / .35) * Math.PI / 2;
      if (z.tMorte > 4) { scene.remove(h.raiz); zumbis.splice(i, 1); }
      continue;
    }
    const dx = J.pos.x - z.pos.x, dz = J.pos.z - z.pos.z, d = Math.hypot(dx, dz);
    let faro = z.irritado > agora ? C.ZUMBIS_FARO_IRRITADO : C.ZUMBIS_FARO;
    if (J.deitadoF > .5 && z.irritado <= agora) faro *= C.DEITADO_FARO; // deitado: passa mais despercebido
    let vx = 0, vz = 0, sp = 0;
    if (!J.morto && d < faro) { vx = dx / d; vz = dz / d; sp = d > 2.4 * z.t.escala ? z.t.vel : 0; }
    else {
      if (agora > z.troca) { z.rumo = Math.random() * 6.28; z.troca = agora + rnd(2, 5); z.para = Math.random() < .3; }
      vx = Math.sin(z.rumo); vz = Math.cos(z.rumo); sp = z.para ? 0 : z.t.vel * .45;
    }
    if (z.preso > 0) { z.preso -= dt; const a = Math.atan2(vx, vz) + z.lado * 1.2; vx = Math.sin(a); vz = Math.cos(a); }
    const antes = z.pos.clone();
    mover(z.pos, vx * sp * dt, vz * sp * dt, 1.1 * z.t.escala);
    const andou = Math.hypot(z.pos.x - antes.x, z.pos.z - antes.z);
    if (sp > 0 && andou < sp * dt * .25) { z.pre = (z.pre || 0) + dt; if (z.pre > .5) { z.preso = 1; z.lado = Math.random() < .5 ? -1 : 1; z.pre = 0; } } else z.pre = 0;
    for (const o of zumbis) { // não se empilham
      if (o === z || o.morto) continue;
      const ex = z.pos.x - o.pos.x, ez = z.pos.z - o.pos.z, de = Math.hypot(ex, ez);
      if (de > 0 && de < 2.2) mover(z.pos, ex / de * 6 * dt, ez / de * 6 * dt, 1.1);
    }
    z.fase += andou * .5;
    h.raiz.position.set(z.pos.x, 0, z.pos.z);
    h.raiz.rotation.y = Math.atan2(dx, dz);
    const b = Math.sin(z.fase) * .8 * Math.min(1, andou / (z.t.vel * dt || 1));
    h.legD.rotation.x = b; h.legE.rotation.x = -b;
    h.armD.rotation.x = -1.35 + b * .15; h.armE.rotation.x = -1.35 - b * .15;
    h.corpo.rotation.x = .12 + (sp > z.t.vel * .6 ? .12 : 0);
    // ataque
    if (!J.morto && d < C.ZUMBIS_ALCANCE_ATAQUE + z.t.escala && agora > z.atk) {
      z.atk = agora + C.ZUMBIS_INTERVALO_ATAQUE;
      const invenc = J.rolo >= C.ROLAR_INVENCIVEL[0] && J.rolo <= C.ROLAR_INVENCIVEL[1];
      if (!invenc) dano(z.t.dano);
    }
    z.gemido -= dt;
    if (z.gemido < 0) { z.gemido = rnd(5, 12); if (d < 50) somGemido(); }
  }
  povoar();
}
function dano(n) {
  J.vida = Math.max(0, J.vida - n); somDano(); $('dano').style.opacity = 1;
  if (J.vida <= 0 && !J.morto) { J.morto = true; J.mortoEm = relogio; $('morte').style.display = 'flex'; }
}

// ===================== tiro =====================
function atirou(arma) { // zumbis por perto escutam e vêm (irritados)
  const agora = relogio;
  for (const z of zumbis) if (!z.morto && Math.hypot(z.pos.x - J.pos.x, z.pos.z - J.pos.z) < 130) z.irritado = agora + 12;
}
const vCam = new THREE.Vector3(), dCam = new THREE.Vector3();
function direcaoMira() {
  const p = J.pitch + J.recoil, cp = Math.cos(p);
  return dCam.set(Math.sin(J.yaw) * cp, Math.sin(p), Math.cos(J.yaw) * cp);
}
function raioZumbis(o, d, max) {
  let melhor = max, quem = null;
  for (const z of zumbis) {
    if (z.morto) continue;
    const e = z.t.escala, r = 1.05 * e;
    const t = raioCaixa(o, d, { x0: z.pos.x - r, x1: z.pos.x + r, z0: z.pos.z - r, z1: z.pos.z + r, y0: 0, y1: 5.7 * e });
    if (t < melhor) { melhor = t; quem = z; }
  }
  return quem ? { t: melhor, z: quem } : null;
}
function disparar() {
  const a = DADOS.armas[J.arma], e = estado[J.arma], agora = relogio;
  if (J.morto || J.rolo >= 0 && J.rolo < C.ROLAR_MIRA) return;
  if (agora < e.prox) return;
  if (e.recarga > 0) { if (J.arma === 'escopeta' && e.mag > 0) e.recarga = 0; else return; }
  if (e.mag <= 0) { somClique(true); e.prox = agora + .35; recarregar(); return; }
  e.mag--; e.prox = agora + a.cadencia;
  corpoJ.raiz.updateMatrixWorld(true);
  const boca = pontaDoCano(corpoJ);
  const alvoDir = direcaoMira().clone();
  const mundoAlvo = raioMundo(camera.position, alvoDir, a.alcance + 60);
  const zAlvo = raioZumbis(camera.position, alvoDir, mundoAlvo ? mundoAlvo.t : a.alcance + 60);
  const tAlvo = zAlvo ? zAlvo.t : (mundoAlvo ? mundoAlvo.t : 200);
  const alvo = camera.position.clone().addScaledVector(alvoDir, tAlvo);
  clarao(boca); somTiro(J.arma === 'escopeta' ? 1.6 : (J.arma === 'fuzil' || J.arma === 'ia2') ? 1.1 : J.arma === 'revolver' ? 1.2 : .7);
  for (let k = 0; k < a.chumbos; k++) {
    const d = alvo.clone().sub(boca).normalize();
    const s = a.espalha;
    d.add(new THREE.Vector3((Math.random() - .5) * 2 * s, (Math.random() - .5) * 2 * s, (Math.random() - .5) * 2 * s)).normalize();
    const mw = raioMundo(boca, d, a.alcance), zr = raioZumbis(boca, d, mw ? mw.t : a.alcance);
    let fim = boca.clone().addScaledVector(d, a.alcance);
    if (zr) {
      fim = boca.clone().addScaledVector(d, zr.t);
      let dn = a.dano; if (J.arma === 'escopeta') dn *= 1 - .6 * zr.t / a.alcance; // cai até 40% no alcance máximo
      zr.z.hp -= dn; zr.z.irritado = agora + 15; sangue(fim, d, 5); somImpacto(true);
      $('cruz').classList.add('acerto'); setTimeout(() => $('cruz').classList.remove('acerto'), 90);
      if (zr.z.hp <= 0 && !zr.z.morto) { zr.z.morto = true; zr.z.tMorte = 0; J.mortes++; }
    } else if (mw) {
      fim = boca.clone().addScaledVector(d, mw.t);
      if (mw.tipo === 'caixa' && /Metal|DiamondPlate/.test(mw.m || '')) faiscas(fim, 7); else poeira(fim, 3, mw.tipo === 'chao' ? .7 : .4);
      if (k < 2) somImpacto(false);
    }
    tracador(boca, fim);
  }
  J.coice += .55; J.calor = Math.min(6, J.calor + (J.arma === 'escopeta' ? 2 : J.arma === 'fuzil' || J.arma === 'ia2' ? .8 : 1));
  J.recoil = Math.min(.11, J.recoil + .05 * a.coice);
  J.yaw += (Math.random() - .5) * 2 * .012 * a.coice;
  atirou(J.arma);
  atualizarHud();
}
function tracador(a, b) {
  const m = new THREE.Mesh(geoCubo, new THREE.MeshBasicMaterial({ color: 0xffe9a0, transparent: true, opacity: .9 }));
  const d = b.clone().sub(a), len = d.length();
  m.position.copy(a).addScaledVector(d, .5); m.scale.set(.05, .05, len); m.lookAt(b);
  scene.add(m); tracadores.push({ m, t: 0 });
}
function recarregar() {
  const a = DADOS.armas[J.arma], e = estado[J.arma];
  if (J.morto || e.recarga > 0 || e.mag >= a.capacidade) return;
  e.recarga = a.recarga; somClique(true); atualizarHud();
}
function passoRecarga(dt) {
  const a = DADOS.armas[J.arma], e = estado[J.arma];
  if (e.recarga <= 0) return;
  e.recarga -= dt;
  if (e.recarga <= 0) {
    if (J.arma === 'escopeta') { e.mag++; somClique(); if (e.mag < a.capacidade) e.recarga = a.recarga; } else { e.mag = a.capacidade; somClique(); }
    atualizarHud();
  }
}

// ===================== controles =====================
const IN = { mx: 0, mz: 0, correr: false, fogo: false, fogoBorda: false, teclas: {}, joyX: 0, joyY: 0 };
let travado = false;
function olhar(dx, dy, k = .0055) { J.yaw -= dx * k; J.pitch = clamp(J.pitch - dy * k, -1.15, 1.2); }
// toque: olhar (arrasta fora dos botões), joystick (lado esquerdo)
const toques = new Map();
const joy = $('joy'), joyBola = $('joyBola'), JR = 62;
document.addEventListener('pointerdown', e => {
  destravarAudio();
  if (e.target.closest('.btn, #armas, #morte')) return;
  if (e.pointerType === 'mouse') {
    if (!travado && e.target === $('tela')) { $('tela').requestPointerLock?.(); }
    if (e.button === 0) { IN.fogo = true; IN.fogoBorda = true; }
    return;
  }
  const lado = e.clientX < innerWidth * .42 ? 'joy' : 'olhar';
  toques.set(e.pointerId, { tipo: lado, x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY });
  if (lado === 'joy') { joy.style.display = 'block'; joy.style.left = (e.clientX - JR) + 'px'; joy.style.top = (e.clientY - JR) + 'px'; joyBola.style.transform = 'translate(0,0)'; }
}, { passive: false });
document.addEventListener('pointermove', e => {
  if (e.pointerType === 'mouse') { if (travado) olhar(e.movementX, e.movementY, .0028); else if (e.buttons & 4) olhar(e.movementX, e.movementY); return; }
  const t = toques.get(e.pointerId); if (!t) return;
  if (t.tipo === 'olhar') { olhar(e.clientX - t.x, e.clientY - t.y); t.x = e.clientX; t.y = e.clientY; }
  else {
    let jx = e.clientX - t.x0, jy = e.clientY - t.y0; const m = Math.hypot(jx, jy);
    if (m > JR) { jx = jx / m * JR; jy = jy / m * JR; }
    IN.joyX = jx / JR; IN.joyY = -jy / JR; joyBola.style.transform = `translate(${jx}px,${jy}px)`;
    IN.correr = m > JR * 1.25; // empurrou até a borda: corre
  }
}, { passive: false });
const fimToque = e => {
  if (e.pointerType === 'mouse') { if (e.button === 0) IN.fogo = false; return; }
  const t = toques.get(e.pointerId); if (!t) return;
  if (t.tipo === 'joy') { IN.joyX = IN.joyY = 0; IN.correr = false; joy.style.display = 'none'; }
  toques.delete(e.pointerId);
};
document.addEventListener('pointerup', fimToque); document.addEventListener('pointercancel', fimToque);
document.addEventListener('pointerlockchange', () => { travado = document.pointerLockElement === $('tela'); });
document.addEventListener('contextmenu', e => e.preventDefault());
// botões
function botao(id, aoApertar, aoSoltar) {
  const el = $(id); if (!el) return;
  el.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); destravarAudio(); el.classList.add('ap'); aoApertar(e); });
  const solta = e => { el.classList.remove('ap'); if (aoSoltar) aoSoltar(e); };
  el.addEventListener('pointerup', solta); el.addEventListener('pointerleave', solta); el.addEventListener('pointercancel', solta);
}
botao('bFogo', () => { IN.fogo = true; IN.fogoBorda = true; }, () => { IN.fogo = false; });
botao('bRecarga', () => recarregar());
botao('bRolar', () => rolar());
botao('bDeitar', () => alternarDeitar());
botao('bPular', () => pular());
botao('bLanterna', () => { lanternaLigada = !lanternaLigada; clima(); });
botao('bNoite', () => { noite = !noite; clima(); });
botao('bCorrer', () => { IN.correrBotao = !IN.correrBotao; $('bCorrer').classList.toggle('on', IN.correrBotao); });
botao('bRenasce', () => renascer());
// teclado (para testar no computador)
addEventListener('keydown', e => {
  if (e.repeat) return; IN.teclas[e.code] = true; destravarAudio();
  const k = e.code;
  if (k === 'KeyR') recarregar(); else if (k === 'KeyC') rolar(); else if (k === 'KeyZ') alternarDeitar(); else if (k === 'Space') pular();
  else if (k === 'KeyF') { lanternaLigada = !lanternaLigada; clima(); } else if (k === 'KeyN') { noite = !noite; clima(); }
  else if (/^Digit[1-7]$/.test(k)) trocarArma(armaIds[+k.slice(5) - 1]);
});
addEventListener('keyup', e => { IN.teclas[e.code] = false; });

function alternarDeitar() {
  if (J.morto || J.rolo >= 0) return;
  if (!J.deitado && !J.noChao) return;
  J.deitado = !J.deitado;
}
function pular() { if (J.noChao && !J.morto && J.rolo < 0) { if (J.deitado) { J.deitado = false; return; } J.vy = 50; J.noChao = false; } }
function rolar() {
  const agora = relogio;
  if (J.morto || J.deitado || !J.noChao || J.rolo >= 0 || agora < J.proxRolo) return;
  if (J.cansado || J.folego < C.ROLAR_FOLEGO) { aviso('SEM FÔLEGO PARA ROLAR'); return; }
  J.folego -= C.ROLAR_FOLEGO;
  const f = new THREE.Vector3(Math.sin(J.yaw), 0, Math.cos(J.yaw)), r = new THREE.Vector3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  const mx = IN.mx, mz = IN.mz;
  if (Math.hypot(mx, mz) > .1) J.roloDir.copy(f).multiplyScalar(mz).addScaledVector(r, mx).normalize(); else J.roloDir.copy(f);
  J.rolo = 0;
}
function renascer() {
  J.vida = 100; J.folego = 100; J.morto = false; J.cansado = false; J.deitado = false; J.rolo = -1; $('morte').style.display = 'none';
  for (const z of zumbis) scene.remove(z.h.raiz); zumbis.length = 0;
  for (const id of armaIds) { estado[id].mag = DADOS.armas[id].capacidade; estado[id].recarga = 0; }
  posicaoInicial(); povoar(); atualizarHud();
}

// ===================== passo =====================
let ultimoAviso = 0;
function aviso(t) { const el = $('aviso'); el.textContent = t; el.style.opacity = 1; ultimoAviso = performance.now(); }
const rv = new THREE.Vector3();
function passoJogador(dt, agora) {
  // entrada de movimento (joystick + WASD)
  const T = IN.teclas;
  IN.mx = clamp(IN.joyX + (T.KeyD ? 1 : 0) + (T.KeyA ? -1 : 0), -1, 1);
  IN.mz = clamp(IN.joyY + (T.KeyW ? 1 : 0) + (T.KeyS ? -1 : 0), -1, 1);
  // mx positivo = direita do personagem (R = (-cos, 0, sin))
  const f = new THREE.Vector3(Math.sin(J.yaw), 0, Math.cos(J.yaw)), r = new THREE.Vector3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  const mov = Math.hypot(IN.mx, IN.mz);
  let dir = new THREE.Vector3();
  if (mov > .05) dir.copy(f).multiplyScalar(IN.mz).addScaledVector(r, IN.mx).normalize();
  const quer = IN.correr || IN.correrBotao || T.ShiftLeft || T.ShiftRight;
  let vel = 0, correr = false;
  if (J.rolo >= 0) {
    J.rolo += dt;
    if (J.rolo < C.ROLAR_MOVE) vel = 2 * C.ROLAR_DIST / C.ROLAR_MOVE * (1 - J.rolo / C.ROLAR_MOVE);
    dir.copy(J.roloDir);
    if (J.rolo >= C.ROLAR_TEMPO) { J.rolo = -1; J.proxRolo = agora + C.ROLAR_RECARGA; }
  } else if (mov > .05) {
    if (J.deitado) vel = C.DEITADO_VEL;
    else if (J.cansado) vel = C.ANDAR_CANSADO;
    else if (quer && IN.mz > -.3 && J.folego > 0) { vel = C.CORRER_VEL; correr = true; }
    else vel = C.ANDAR_VEL;
    vel *= Math.max(.35, Math.min(1, mov)) >= .9 ? 1 : Math.max(.35, mov);
  }
  // fôlego
  if (correr) { J.folego -= C.FOLEGO_GASTO * dt; if (J.folego <= 0) { J.folego = 0; J.cansado = true; aviso('SEM FÔLEGO'); } }
  else J.folego = Math.min(100, J.folego + C.FOLEGO_RECUPERA * dt);
  if (J.cansado && J.folego >= C.FOLEGO_VOLTA) J.cansado = false;
  // move
  if (vel > 0) mover(J.pos, dir.x * vel * dt, dir.z * vel * dt, 1.1, J.pos.y, 5);
  // pulo / gravidade
  if (!J.noChao) { J.vy -= 196.2 * dt; J.pos.y += J.vy * dt; if (J.pos.y <= 0) { J.pos.y = 0; J.vy = 0; J.noChao = true; poeira(J.pos.clone().setY(.1), 4, .5); } }
  J.vel = vel; J.fase += dt * (6 + vel * .25) * (vel > 0 ? 1 : 0);
  J.correr += ((correr ? 1 : 0) - J.correr) * Math.min(1, dt * 8);
  J.deitadoF += ((J.deitado ? 1 : 0) - J.deitadoF) * Math.min(1, dt * (J.deitado ? 7 : 9));
  if (Math.abs(J.deitadoF - (J.deitado ? 1 : 0)) < .01) J.deitadoF = J.deitado ? 1 : 0;
  J.coice *= Math.exp(-dt * 12); J.recoil *= Math.exp(-dt * 8); if (J.recoil < 1e-4) J.recoil = 0;
  // disparo
  if (IN.fogo) { const a = DADOS.armas[J.arma]; if (a.auto || IN.fogoBorda) disparar(); }
  IN.fogoBorda = false;
  passoRecarga(dt);
  // cano fumegando
  J.calor = Math.max(0, J.calor - dt * .55);
  if (J.calor > 0 && agora > J.proxFio) {
    const k = clamp(J.calor / 6, 0, 1); J.proxFio = agora + .16 - .1 * k;
    corpoJ.raiz.updateMatrixWorld(true); fioDoCano(pontaDoCano(corpoJ), k, agora);
  }
  // modelo
  corpoJ.raiz.position.copy(J.pos);
  corpoJ.raiz.rotation.y = J.rolo >= 0 ? Math.atan2(J.roloDir.x, J.roloDir.z) : J.yaw;
  animar(corpoJ, { fase: J.fase, vel: J.vel, correr: J.correr, deitado: J.deitadoF, rolo: J.rolo, coice: J.coice, pitch: J.pitch + J.recoil, armado: true });
}
function passoCamera(dt) {
  const f = new THREE.Vector3(Math.sin(J.yaw), 0, Math.cos(J.yaw)), r = new THREE.Vector3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  const dir = direcaoMira().clone();
  const pivo = new THREE.Vector3(J.pos.x, J.pos.y + 4.6 - C.DEITADO_CAMERA * J.deitadoF, J.pos.z);
  if (J.rolo >= 0) pivo.y -= Math.sin(clamp(J.rolo / .75, 0, 1) * Math.PI) * 1.2;
  const ombro = pivo.clone().addScaledVector(r, 1.9);
  const alvoPos = ombro.clone().addScaledVector(dir, -9);
  const v = alvoPos.clone().sub(pivo), len = v.length(); v.normalize();
  const hit = raioMundo(pivo, v, len);
  const cam = hit && hit.t < len ? pivo.clone().addScaledVector(v, Math.max(.8, hit.t - .6)) : alvoPos;
  cam.y = Math.max(.6, cam.y);
  camera.position.copy(cam); camera.lookAt(cam.clone().add(dir));
  if (window.__camDebug) window.__camDebug(camera, J);
  lanterna.position.copy(pivo).addScaledVector(r, .4); lanterna.target.position.copy(pivo).addScaledVector(dir, 20);
}

// ===================== HUD =====================
function atualizarHud() {
  const a = DADOS.armas[J.arma], e = estado[J.arma];
  $('munNome').textContent = a.nome;
  $('munNum').textContent = e.recarga > 0 ? '…' : `${e.mag}/${a.capacidade}`;
}
function hud() {
  $('vida').style.width = J.vida + '%'; $('folego').style.width = J.folego + '%';
  $('folego').style.background = J.cansado ? '#8a6a2a' : '#d8a23c';
  $('mortes').textContent = J.mortes;
  const op = parseFloat($('dano').style.opacity || 0); if (op > 0) $('dano').style.opacity = Math.max(0, op - .03);
  if (performance.now() - ultimoAviso > 1400) $('aviso').style.opacity = 0;
  const s = estado[J.arma]; $('munNum').textContent = s.recarga > 0 ? 'RECARREGANDO' : `${s.mag}/${DADOS.armas[J.arma].capacidade}`;
}
// seletor de armas
for (const [i, id] of armaIds.entries()) {
  const b = document.createElement('button'); b.textContent = DADOS.armas[id].nome; b.dataset.id = id;
  b.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); destravarAudio(); trocarArma(id); atualizarHud(); });
  $('armas').appendChild(b);
}

// ===================== laço =====================
function ajustar() { renderer.setSize(innerWidth, innerHeight, false); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); }
addEventListener('resize', ajustar); ajustar();
let ultimo = performance.now() / 1000, fpsN = 0, fpsT = 0;
function passoGeral(dt) {
  relogio += dt;
  const agora = relogio;
  if (J.morto) { if (agora - J.mortoEm > 3.2) { /* espera o toque em RENASCER */ } }
  else passoJogador(dt, agora);
  passoCamera(dt);
  passoZumbis(dt, agora);
  atualizarParticulas(dt);
  for (let i = tracadores.length - 1; i >= 0; i--) { const t = tracadores[i]; t.t += dt; t.m.material.opacity = Math.max(0, .9 - t.t / .07); if (t.t > .07) { scene.remove(t.m); t.m.material.dispose(); tracadores.splice(i, 1); } }
  hud();
}
function laco() {
  const agora = performance.now() / 1000, dt = Math.min(.05, agora - ultimo); ultimo = agora;
  passoGeral(dt);
  renderer.render(scene, camera);
  fpsN++; fpsT += dt; if (fpsT > 1) { $('fps').textContent = Math.round(fpsN / fpsT) + ' fps'; fpsN = 0; fpsT = 0; }
  requestAnimationFrame(laco);
}
trocarArma('pistola'); atualizarHud(); povoar();
window.__jogo = { J, zumbis, estado, IN, DADOS, passo: passoGeral, trocarArma, disparar, rolar, alternarDeitar, camera, scene, renderer, solidos, nGrupos, criarZumbi, recarregar };
requestAnimationFrame(laco);
setTimeout(() => { $('dica').style.transition = 'opacity 1s'; $('dica').style.opacity = 0; }, 14000);
document.documentElement.dataset.pronto = '1';
