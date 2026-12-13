// ARCA-7 — cena 3D (Three.js): nave, salas, móveis, espaço, câmera e seleção.
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { SALAS, CORREDOR, ALT_PAREDE as ALT, ZONAS, LOTES, X_PASSAGEM, TIPOS_MODULO } from './dados.js';

const V3 = THREE.Vector3;
const ESP = 0.28; // espessura das paredes
const rnd = (a, b) => a + Math.random() * (b - a);

// ---------- geometrias unitárias reaproveitadas ----------
const GB = new THREE.BoxGeometry(1, 1, 1);
const GC = new THREE.CylinderGeometry(1, 1, 1, 28);
const GC8 = new THREE.CylinderGeometry(1, 1, 1, 10);
const GS = new THREE.SphereGeometry(1, 24, 16);

// ---------- texturas desenhadas em canvas ----------
function texCanvas(w, h, desenhar, rep = false, cor = true) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  desenhar(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  if (cor) t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 8;
  if (rep) t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}
function ruido(g, w, h, n, a) { for (let i = 0; i < n; i++) { const v = Math.random() * 255 | 0; g.fillStyle = `rgba(${v},${v},${v},${a})`; g.fillRect(Math.random() * w, Math.random() * h, 1 + Math.random() * 2, 1 + Math.random() * 2); } }

const TX = {};
function criarTexturas() {
  // Piso: 2x2 painéis (cada painel = 1 m), com chanfro, parafusos e textura antiderrapante
  TX.piso = texCanvas(256, 256, (g) => {
    g.fillStyle = '#c9ced6'; g.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) {
      const x = i * 128, y = j * 128, v = 190 + (Math.random() * 30 | 0);
      g.fillStyle = `rgb(${v},${v + 3},${v + 8})`; g.fillRect(x + 3, y + 3, 122, 122);
      if ((i + j) % 2 === 0) { g.strokeStyle = 'rgba(0,0,0,0.07)'; g.lineWidth = 2; for (let k = -128; k < 128; k += 10) { g.beginPath(); g.moveTo(x + k, y); g.lineTo(x + k + 128, y + 128); g.stroke(); } }
      g.strokeStyle = 'rgba(0,0,0,0.55)'; g.lineWidth = 3; g.strokeRect(x + 1.5, y + 1.5, 125, 125);
      g.strokeStyle = 'rgba(255,255,255,0.35)'; g.lineWidth = 1; g.strokeRect(x + 4.5, y + 4.5, 119, 119);
      g.fillStyle = '#555c66'; for (const [a, b] of [[10, 10], [118, 10], [10, 118], [118, 118]]) { g.beginPath(); g.arc(x + a, y + b, 3, 0, 7); g.fill(); }
    }
    ruido(g, 256, 256, 2500, 0.06);
  }, true);
  // Parede: chapas verticais, faixa, grelhas de ventilação
  TX.parede = texCanvas(256, 256, (g) => {
    g.fillStyle = '#aeb5bf'; g.fillRect(0, 0, 256, 256);
    for (let i = 0; i < 2; i++) { const v = 165 + (Math.random() * 25 | 0); g.fillStyle = `rgb(${v},${v + 4},${v + 10})`; g.fillRect(i * 128 + 3, 0, 122, 256); g.fillStyle = 'rgba(0,0,0,0.5)'; g.fillRect(i * 128, 0, 3, 256); }
    g.fillStyle = '#6d7480'; g.fillRect(0, 150, 256, 22); g.fillStyle = 'rgba(255,255,255,0.25)'; g.fillRect(0, 150, 256, 2);
    g.fillStyle = '#3c424b'; for (let k = 0; k < 6; k++) g.fillRect(30 + k * 8, 40, 4, 50);
    g.fillStyle = '#3c424b'; for (let k = 0; k < 6; k++) g.fillRect(160 + k * 8, 200, 4, 36);
    ruido(g, 256, 256, 2000, 0.07);
  }, true);
  // Casco externo
  TX.casco = texCanvas(512, 512, (g) => {
    g.fillStyle = '#4a5160'; g.fillRect(0, 0, 512, 512);
    for (let i = 0; i < 8; i++) for (let j = 0; j < 8; j++) { const v = 62 + (Math.random() * 26 | 0); g.fillStyle = `rgb(${v},${v + 5},${v + 14})`; const w = Math.random() < 0.25 ? 126 : 62; g.fillRect(i * 64 + 1, j * 64 + 1, w, 62); }
    g.strokeStyle = 'rgba(0,0,0,0.6)'; g.lineWidth = 2; for (let i = 0; i <= 8; i++) { g.beginPath(); g.moveTo(i * 64, 0); g.lineTo(i * 64, 512); g.stroke(); g.beginPath(); g.moveTo(0, i * 64); g.lineTo(512, i * 64); g.stroke(); }
    for (let k = 0; k < 30; k++) { g.fillStyle = 'rgba(20,22,28,0.5)'; g.fillRect(Math.random() * 512, Math.random() * 512, 18, 6); }
    ruido(g, 512, 512, 6000, 0.08);
  }, true);
  // Faixas de perigo (amarelo/preto)
  TX.perigo = texCanvas(128, 32, (g) => {
    g.fillStyle = '#f2c230'; g.fillRect(0, 0, 128, 32); g.fillStyle = '#1b1b1b';
    for (let k = -32; k < 160; k += 32) { g.beginPath(); g.moveTo(k, 32); g.lineTo(k + 16, 32); g.lineTo(k + 48, 0); g.lineTo(k + 32, 0); g.fill(); }
    ruido(g, 128, 32, 400, 0.15);
  }, true);
  // Plataforma de pouso
  TX.pouso = texCanvas(512, 512, (g) => {
    g.fillStyle = '#2b3038'; g.fillRect(0, 0, 512, 512);
    g.strokeStyle = '#f2c230'; g.lineWidth = 14; g.beginPath(); g.arc(256, 256, 230, 0, 7); g.stroke();
    g.setLineDash([30, 20]); g.lineWidth = 6; g.strokeStyle = '#7dffef'; g.beginPath(); g.arc(256, 256, 200, 0, 7); g.stroke(); g.setLineDash([]);
    g.fillStyle = '#e8edf2'; g.font = 'bold 240px sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('H', 256, 268);
    ruido(g, 512, 512, 5000, 0.1);
  });
  // Telas dos consoles (usadas como cor + emissão)
  const tela = (tipo) => texCanvas(256, 160, (g, w, h) => {
    g.fillStyle = '#04121c'; g.fillRect(0, 0, w, h);
    g.strokeStyle = 'rgba(80,200,255,0.15)'; g.lineWidth = 1; for (let x = 0; x < w; x += 16) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); g.stroke(); } for (let y = 0; y < h; y += 16) { g.beginPath(); g.moveTo(0, y); g.lineTo(w, y); g.stroke(); }
    if (tipo === 0) { g.strokeStyle = '#5ce1ff'; g.lineWidth = 3; g.beginPath(); for (let x = 0; x < w; x += 6) g.lineTo(x, 80 + Math.sin(x * 0.05) * 30 + Math.random() * 12); g.stroke(); g.fillStyle = '#ffb347'; for (let k = 0; k < 10; k++) g.fillRect(12 + k * 24, h - 10 - Math.random() * 40, 14, 60); }
    if (tipo === 1) { g.strokeStyle = '#4dffb8'; g.lineWidth = 2; for (let r = 20; r < 80; r += 18) { g.beginPath(); g.arc(128, 80, r, 0, 7); g.stroke(); } g.beginPath(); g.moveTo(128, 80); g.lineTo(200, 40); g.stroke(); g.fillStyle = '#ff5b6e'; for (let k = 0; k < 5; k++) { g.beginPath(); g.arc(60 + Math.random() * 140, 20 + Math.random() * 120, 4, 0, 7); g.fill(); } }
    if (tipo === 2) { for (let y = 14; y < h - 6; y += 14) { g.fillStyle = Math.random() < 0.2 ? '#ffb347' : '#5ce1ff'; g.fillRect(12, y, 30 + Math.random() * 190, 6); } }
    if (tipo === 3) { g.strokeStyle = '#4dff7a'; g.lineWidth = 3; g.beginPath(); let x = 0; while (x < w) { g.lineTo(x, 90); x += 30; g.lineTo(x, 90); g.lineTo(x + 6, 30); g.lineTo(x + 12, 130); g.lineTo(x + 18, 90); x += 18; } g.stroke(); g.fillStyle = '#4dff7a'; g.font = 'bold 26px monospace'; g.fillText('72 BPM', 150, 34); }
  });
  TX.telas = [tela(0), tela(1), tela(2), tela(3)];
  // Brilho radial (sprites)
  TX.brilho = texCanvas(128, 128, (g) => { const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(0.25, 'rgba(255,255,255,0.45)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, 128, 128); });
  TX.anel = texCanvas(128, 128, (g) => { g.strokeStyle = '#fff'; g.lineWidth = 6; g.beginPath(); g.arc(64, 64, 56, 0, 7); g.stroke(); });
  // Painel solar
  TX.solar = texCanvas(256, 128, (g) => {
    g.fillStyle = '#0d1a3a'; g.fillRect(0, 0, 256, 128);
    for (let i = 0; i < 16; i++) for (let j = 0; j < 8; j++) { const v = 40 + Math.random() * 30; g.fillStyle = `rgb(${v * 0.4},${v * 0.7},${v * 1.8})`; g.fillRect(i * 16 + 1, j * 16 + 1, 14, 14); }
    g.fillStyle = 'rgba(200,220,255,0.2)'; g.fillRect(0, 63, 256, 2);
  }, true);
  // Nebulosa do céu
  TX.ceu = texCanvas(2048, 1024, (g, w, h) => {
    g.fillStyle = '#010106'; g.fillRect(0, 0, w, h);
    const cores = ['107,47,168', '31,111,139', '168,50,107', '40,60,170', '20,140,140'];
    for (let i = 0; i < 90; i++) {
      const x = Math.random() * w, y = h * 0.25 + Math.random() * h * 0.5 + Math.sin(x / w * 6.28) * 120, r = 80 + Math.random() * 380, c = cores[Math.random() * cores.length | 0];
      const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, `rgba(${c},${0.03 + Math.random() * 0.08})`); gr.addColorStop(1, `rgba(${c},0)`); g.fillStyle = gr; g.fillRect(x - r, y - r, r * 2, r * 2);
    }
    for (let i = 0; i < 2500; i++) { const a = Math.random(); g.fillStyle = `rgba(255,255,255,${a * a * 0.8})`; g.fillRect(Math.random() * w, Math.random() * h, 1, 1); }
  });
  // Planeta (faixas + nuvens + oceanos)
  TX.planeta = texCanvas(1024, 512, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#d9e7f0'); gr.addColorStop(0.12, '#2b6a8f'); gr.addColorStop(0.5, '#1d4f73'); gr.addColorStop(0.88, '#2b6a8f'); gr.addColorStop(1, '#d9e7f0'); g.fillStyle = gr; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 40; i++) { const x = Math.random() * w, y = h * 0.2 + Math.random() * h * 0.6, r = 20 + Math.random() * 90; g.fillStyle = `rgba(${120 + Math.random() * 60 | 0},${100 + Math.random() * 40 | 0},${60 + Math.random() * 30 | 0},0.85)`; g.beginPath(); for (let k = 0; k < 14; k++) { const a = k / 14 * 6.28, rr = r * (0.6 + Math.random() * 0.5); g.lineTo(x + Math.cos(a) * rr * 1.6, y + Math.sin(a) * rr * 0.7); } g.fill(); }
    for (let i = 0; i < 160; i++) { const y = Math.random() * h; g.fillStyle = `rgba(255,255,255,${0.05 + Math.random() * 0.25})`; g.fillRect(Math.random() * w, y, 40 + Math.random() * 260, 2 + Math.random() * 6); }
  });
}

// ---------- helpers de construção ----------
function escalarUV(geo, su, sv) { const uv = geo.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * su, uv.getY(i) * sv); return geo; }
function sombra(m, c = true, r = true) { m.castShadow = c; m.receiveShadow = r; return m; }
// caixa com y = base
function cx(par, mat, w, h, d, x, y, z, ry = 0) { const m = sombra(new THREE.Mesh(GB, mat)); m.scale.set(w, h, d); m.position.set(x, y + h / 2, z); m.rotation.y = ry; par.add(m); return m; }
// cilindro vertical com y = base
function cl(par, mat, r, h, x, y, z, geo = GC) { const m = sombra(new THREE.Mesh(geo, mat)); m.scale.set(r, h, r); m.position.set(x, y + h / 2, z); par.add(m); return m; }
// cilindro deitado (eixo 'x' ou 'z') com centro em (x,y,z)
function cd(par, mat, r, len, x, y, z, eixo = 'x', geo = GC8) { const m = sombra(new THREE.Mesh(geo, mat)); m.scale.set(r, len, r); m.position.set(x, y, z); if (eixo === 'x') m.rotation.z = Math.PI / 2; else m.rotation.x = Math.PI / 2; par.add(m); return m; }
function esf(par, mat, r, x, y, z) { const m = sombra(new THREE.Mesh(GS, mat)); m.scale.setScalar(r); m.position.set(x, y, z); par.add(m); return m; }

const MAT = {};
function std(cor, r = 0.6, m = 0.3, extra = {}) { return new THREE.MeshStandardMaterial({ color: cor, roughness: r, metalness: m, ...extra }); }
function emi(cor, int = 2.5) { return new THREE.MeshStandardMaterial({ color: 0x111111, emissive: cor, emissiveIntensity: int, roughness: 0.4, metalness: 0 }); }
function criarMateriais() {
  MAT.metal = std(0x8a929e, 0.45, 0.65);
  MAT.metalEsc = std(0x3a4049, 0.5, 0.6);
  MAT.metalClaro = std(0xd5dbe3, 0.5, 0.4);
  MAT.branco = std(0xe8ecf0, 0.5, 0.1);
  MAT.borracha = std(0x1c1f24, 0.9, 0);
  MAT.parede = new THREE.MeshStandardMaterial({ color: 0xc4cad3, map: TX.parede, roughness: 0.55, metalness: 0.35 });
  MAT.casco = new THREE.MeshStandardMaterial({ color: 0xffffff, map: TX.casco, roughness: 0.6, metalness: 0.55 });
  MAT.perigo = new THREE.MeshStandardMaterial({ map: TX.perigo, roughness: 0.7, metalness: 0.1 });
  MAT.vidro = new THREE.MeshStandardMaterial({ color: 0x9fe8ff, transparent: true, opacity: 0.18, roughness: 0.05, metalness: 0.2, emissive: 0x2a7090, emissiveIntensity: 0.25, depthWrite: false });
  MAT.colchao = std(0xe9e4da, 0.9, 0);
  MAT.madeira = std(0x6b4a33, 0.7, 0.05);
  MAT.solo = std(0x3b2a1e, 1, 0);
  MAT.verde = std(0x43c15c, 0.8, 0);
  MAT.tela = TX.telas.map(t => new THREE.MeshStandardMaterial({ color: 0x000000, map: t, emissive: 0xffffff, emissiveMap: t, emissiveIntensity: 1.6, roughness: 0.3 }));
  MAT.solar = new THREE.MeshStandardMaterial({ map: TX.solar, roughness: 0.25, metalness: 0.8, color: 0xaabbff });
  MAT.luzVerde = emi(0x3dff7a, 3); MAT.luzVerm = emi(0xff3344, 3); MAT.luzAzul = emi(0x4cc8ff, 3); MAT.luzLaranja = emi(0xff8a2a, 3); MAT.luzBranca = emi(0xffffff, 3);
}

function brilho(cor, escala, op = 1) {
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: TX.brilho, color: cor, transparent: true, opacity: op, blending: THREE.AdditiveBlending, depthWrite: false }));
  s.scale.setScalar(escala); return s;
}

function textoPlano(txt, larg, cor = 'rgba(255,255,255,0.22)') {
  const t = texCanvas(1024, 128, (g) => { g.font = 'bold 84px "Orbitron", "Segoe UI", sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = cor; g.fillText(txt.toUpperCase(), 512, 70); });
  const m = new THREE.Mesh(new THREE.PlaneGeometry(larg, larg / 8), new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false }));
  m.rotation.x = -Math.PI / 2; return m;
}

// =====================================================================
export function iniciarCena(canvas) {
  criarTexturas(); criarMateriais();
  const C = { salas: {}, camas: [], assentos: [], leitosMed: [], spots: {}, anim: [], pisos: [], luzes: [], farois: new Map(), tempo: 0,
    plantas: [], ventiladores: [], listasCaixas: [], nucleos: [], lotes: {}, obras: {} };

  const toque = matchMedia('(pointer: coarse)').matches;
  const Q = C.qualidade = localStorage.getItem('arca7_graficos') || (toque ? 'baixo' : 'alto');
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: Q === 'alto' || devicePixelRatio < 2, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(devicePixelRatio, Q === 'alto' ? 1.75 : 1.25));
  renderer.shadowMap.enabled = Q === 'alto'; renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(38, 1, 0.5, 3000);
  C.renderer = renderer; C.scene = scene; C.camera = camera;

  // Ambiente para reflexos metálicos (cena pequena convertida em mapa de ambiente)
  {
    const pm = new THREE.PMREMGenerator(renderer), env = new THREE.Scene();
    env.add(new THREE.Mesh(new THREE.SphereGeometry(50, 32, 16), new THREE.MeshBasicMaterial({ color: 0x0b1020, side: THREE.BackSide })));
    const painel = (cor, x, y, z, s) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(s, s), new THREE.MeshBasicMaterial({ color: cor, side: THREE.DoubleSide })); m.position.set(x, y, z); m.lookAt(0, 0, 0); env.add(m); };
    painel(0xfff2dd, 0, 40, 0, 30); painel(0x5ea9ff, 40, 10, 0, 20); painel(0xff9a5e, -40, 10, 10, 16); painel(0x99ffee, 0, 5, -40, 18);
    scene.environment = pm.fromScene(env, 0.04).texture; scene.environmentIntensity = 0.45;
  }

  // Luzes globais: estrela distante (com sombras) + luz de preenchimento
  const sol = new THREE.DirectionalLight(0xfff1dc, 1.6); sol.position.set(35, 70, -25); sol.castShadow = true;
  sol.shadow.mapSize.set(Q === 'alto' ? 2048 : 1024, Q === 'alto' ? 2048 : 1024); Object.assign(sol.shadow.camera, { left: -48, right: 48, top: 30, bottom: -30, near: 10, far: 180 }); sol.shadow.bias = -0.0004; sol.shadow.normalBias = 0.03;
  scene.add(sol, sol.target);
  const hemi = new THREE.HemisphereLight(0x7d9cff, 0x201828, 0.55); scene.add(hemi);
  C.sol = sol; C.hemi = hemi;

  construirEspaco(C);
  construirCasco(C);
  construirCorredor(C);
  for (const id in SALAS) construirSala(C, id);
  construirAlas(C);
  C.lancadeira = criarLancadeira(); C.lancadeira.position.set(-30.5, 0.05, 0); scene.add(C.lancadeira);

  // Pós-processamento: brilho (bloom)
  const composer = new EffectComposer(renderer);
  composer.addPass(new RenderPass(scene, camera));
  C.bloom = new UnrealBloomPass(new THREE.Vector2(256, 256), 0.55, 0.45, 0.82); composer.addPass(C.bloom);
  composer.addPass(new OutputPass());
  C.composer = composer;

  configurarCamera(C, canvas);
  const redim = () => { const w = innerWidth, h = innerHeight; renderer.setSize(w, h, false); composer.setSize(w, h); camera.aspect = w / h; camera.updateProjectionMatrix(); };
  addEventListener('resize', redim); redim();

  C.criarBoneco = criarBoneco;
  C.criarFarol = (s) => criarFarol(C, s);
  C.removerFarol = (id) => { const f = C.farois.get(id); if (f) { scene.remove(f); C.farois.delete(id); } };
  C.atualizar = (dt, vis) => atualizarCena(C, dt, vis);
  C.ajustarNivel = (id, nv) => { const s = C.salas[id]; if (s) s.niveis.forEach((g, i) => g.visible = i < nv); };
  C.construirModulo = (d) => construirModulo(C, d);
  C.removerModulo = (id, lote) => removerModulo(C, id, lote);
  C.mostrarObra = (lote, tipo) => mostrarObra(C, lote, tipo);
  C.progressoObra = (lote, f) => { const o = C.obras[lote]; if (o) o.userData.prog = f; };
  return C;
}

// ---------------------------------------------------------------------
function construirEspaco(C) {
  const sc = C.scene;
  const ceu = new THREE.Mesh(new THREE.SphereGeometry(1400, 64, 32), new THREE.MeshBasicMaterial({ map: TX.ceu, side: THREE.BackSide, depthWrite: false, fog: false }));
  ceu.renderOrder = -10; sc.add(ceu); C.ceu = ceu;
  // Estrelas (duas camadas)
  const estrelas = (n, tam, r0, r1) => {
    const p = new Float32Array(n * 3), c = new Float32Array(n * 3), cor = new THREE.Color();
    for (let i = 0; i < n; i++) { const v = new V3().randomDirection().multiplyScalar(rnd(r0, r1)); p.set([v.x, v.y, v.z], i * 3); cor.setHSL(rnd(0.55, 0.68) - (Math.random() < 0.2 ? 0.5 : 0), rnd(0.2, 0.7), rnd(0.7, 1)); c.set([cor.r, cor.g, cor.b], i * 3); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('color', new THREE.BufferAttribute(c, 3));
    return new THREE.Points(g, new THREE.PointsMaterial({ size: tam, sizeAttenuation: false, vertexColors: true, map: TX.brilho, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }));
  };
  C.estrelas = new THREE.Group(); C.estrelas.add(estrelas(5000, 2.2, 700, 1100), estrelas(400, 4.5, 700, 1100)); sc.add(C.estrelas);
  // Sol distante
  const s = brilho(0xffe6b0, 260, 0.9); s.position.set(420, 700, -480); sc.add(s);
  // Planeta + atmosfera
  const pl = new THREE.Mesh(new THREE.SphereGeometry(150, 96, 64), new THREE.MeshStandardMaterial({ map: TX.planeta, roughness: 0.9, metalness: 0 }));
  pl.position.set(70, -330, -260); pl.rotation.z = 0.35; sc.add(pl); C.planeta = pl;
  const atm = new THREE.Mesh(new THREE.SphereGeometry(158, 64, 48), new THREE.ShaderMaterial({
    transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.BackSide,
    uniforms: { cor: { value: new THREE.Color(0x58b8ff) } },
    vertexShader: 'varying vec3 vN; varying vec3 vV; void main(){ vec4 mv = modelViewMatrix*vec4(position,1.); vN = normalize(normalMatrix*normal); vV = normalize(-mv.xyz); gl_Position = projectionMatrix*mv; }',
    fragmentShader: 'uniform vec3 cor; varying vec3 vN; varying vec3 vV; void main(){ float f = pow(1. - abs(dot(vN, vV)), 2.5); gl_FragColor = vec4(cor*f*0.9, f); }',
  }));
  atm.position.copy(pl.position); sc.add(atm);
  // Lua pequena
  const lua = new THREE.Mesh(new THREE.SphereGeometry(18, 48, 32), std(0x9a9490, 1, 0)); lua.position.set(-260, -160, -420); sc.add(lua);
  // Asteroides (3 formatos instanciados)
  C.asteroides = [];
  for (let k = 0; k < 3; k++) {
    const g = new THREE.IcosahedronGeometry(1, 2), pos = g.attributes.position;
    for (let i = 0; i < pos.count; i++) { const v = new V3().fromBufferAttribute(pos, i); v.multiplyScalar(0.75 + Math.random() * 0.45); pos.setXYZ(i, v.x, v.y * 0.8, v.z); }
    g.computeVertexNormals();
    const n = 26, im = new THREE.InstancedMesh(g, new THREE.MeshStandardMaterial({ color: [0x6e655c, 0x5a5650, 0x7a6a58][k], roughness: 0.95, flatShading: true }), n);
    const dados = [];
    for (let i = 0; i < n; i++) { const a = Math.random() * 6.28, r = rnd(130, 260); dados.push({ p: new V3(Math.cos(a) * r, rnd(-70, -15), Math.sin(a) * r * 0.7 - 40), q: new THREE.Euler(rnd(0, 6), rnd(0, 6), 0), s: rnd(1.2, 6.5), vr: rnd(-0.3, 0.3) }); }
    im.userData.dados = dados; sc.add(im); C.asteroides.push(im);
  }
  // Poeira passando (sensação de movimento)
  const n = 500, p = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) p.set([rnd(-120, 120), rnd(-25, 8), rnd(-80, 80)], i * 3);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  C.poeira = new THREE.Points(g, new THREE.PointsMaterial({ size: 0.25, color: 0x9fc8ff, transparent: true, opacity: 0.6, map: TX.brilho, depthWrite: false, blending: THREE.AdditiveBlending }));
  sc.add(C.poeira);
}

// ---------------------------------------------------------------------
function construirCasco(C) {
  const sc = C.scene, P = 3.2, BV = 0.5;
  // Silhueta vista de cima (x, z). A extrusão desce a partir do chão.
  const pts = [[-38, -12.5], [-24, -14], [17, -14], [21, -9.4], [30, -7.8], [34, 0], [30, 7.8], [21, 9.4], [17, 14], [-24, 14], [-38, 12.5]];
  const sh = new THREE.Shape(); pts.forEach(([x, z], i) => i ? sh.lineTo(x, -z) : sh.moveTo(x, -z));
  const geo = new THREE.ExtrudeGeometry(sh, { depth: P, bevelEnabled: true, bevelThickness: BV, bevelSize: 0.9, bevelSegments: 3 });
  escalarUV(geo, 1 / 8, 1 / 8);
  const casco = sombra(new THREE.Mesh(geo, MAT.casco)); casco.rotation.x = -Math.PI / 2; casco.position.y = -P - BV - 0.02; sc.add(casco);
  // Quilha inferior (volume extra embaixo)
  const sh2 = new THREE.Shape(); pts.forEach(([x, z], i) => { const xx = x * 0.85 - 2, zz = z * 0.7; i ? sh2.lineTo(xx, -zz) : sh2.moveTo(xx, -zz); });
  const g2 = new THREE.ExtrudeGeometry(sh2, { depth: 3, bevelEnabled: true, bevelThickness: 1, bevelSize: 1.5, bevelSegments: 2 }); escalarUV(g2, 1 / 8, 1 / 8);
  const q = sombra(new THREE.Mesh(g2, MAT.metalEsc)); q.rotation.x = -Math.PI / 2; q.position.y = -P - 4.6; sc.add(q);
  // Faixa luminosa na borda do casco
  const borda = new THREE.Shape(); pts.forEach(([x, z], i) => i ? borda.lineTo(x, -z) : borda.moveTo(x, -z));
  const linha = new THREE.LineLoop(new THREE.BufferGeometry().setFromPoints(pts.map(([x, z]) => new V3(x * 1.012, -0.35, z * 1.05))), new THREE.LineBasicMaterial({ color: 0x4cc8ff, transparent: true, opacity: 0.5 }));
  sc.add(linha);

  // Motores (duas naceles) + chamas
  C.chamas = [];
  for (const z of [-11.5, 11.5]) {
    const g = new THREE.Group(); g.position.set(-38, -1.2, z); sc.add(g);
    cd(g, MAT.metal, 2.4, 12, -1, 0, 0, 'x', GC);
    for (let k = 0; k < 4; k++) cd(g, MAT.metalEsc, 2.55, 0.35, 4 - k * 2.8, 0, 0, 'x', GC);
    cd(g, MAT.perigo, 2.45, 0.6, 4.8, 0, 0, 'x', GC);
    const bocal = sombra(new THREE.Mesh(new THREE.CylinderGeometry(2.1, 2.9, 2.2, 28, 1, true), std(0x2a2e35, 0.4, 0.8, { side: THREE.DoubleSide }))); bocal.rotation.z = Math.PI / 2; bocal.position.x = -8; g.add(bocal);
    const disco = new THREE.Mesh(new THREE.CircleGeometry(2.0, 28), emi(0x6fc8ff, 4)); disco.rotation.y = -Math.PI / 2; disco.position.x = -7.3; g.add(disco);
    const chama = new THREE.Mesh(new THREE.ConeGeometry(2.0, 9, 24, 1, true), new THREE.MeshBasicMaterial({ color: 0x5fb8ff, transparent: true, opacity: 0.35, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide }));
    chama.rotation.z = Math.PI / 2; chama.position.x = -12.6; g.add(chama);
    const b = brilho(0x7fcfff, 16, 0.8); b.position.x = -9; g.add(b);
    C.chamas.push({ chama, b, disco });
  }
  // Painéis solares em treliças laterais + luzes de navegação
  C.piscas = [];
  for (const lado of [-1, 1]) {
    const g = new THREE.Group(); sc.add(g);
    cd(g, MAT.metalClaro, 0.25, 12, 2, -1.2, lado * 34, 'z');
    for (let i = 0; i < 4; i++) {
      const px = -12 + i * 7.2;
      cd(g, MAT.metal, 0.12, 11, px, -1.0, lado * 34, 'z');
      const pn = sombra(new THREE.Mesh(escalarUV(new THREE.BoxGeometry(6.4, 0.12, 9.5), 3, 4), MAT.solar)); pn.position.set(px, -0.9, lado * 34.5); pn.rotation.x = lado * 0.08; g.add(pn);
    }
    cd(g, MAT.metal, 0.2, 30, -1.2, -1.15, lado * 29.5, 'x');
    const nav = esf(g, lado < 0 ? MAT.luzVerm : MAT.luzVerde, 0.35, 12.5, -0.6, lado * 39.5);
    const bl = brilho(lado < 0 ? 0xff3344 : 0x3dff7a, 6); bl.position.copy(nav.position); g.add(bl);
    C.piscas.push({ m: bl, fase: lado < 0 ? 0 : 0.5, per: 1.6 });
  }
  // Estrobos brancos na ponta e na cauda
  for (const [x, z] of [[34.5, 0], [-38.5, 0]]) { const b = brilho(0xffffff, 7); b.position.set(x, 0.2, z); C.scene.add(b); C.piscas.push({ m: b, fase: 0.2, per: 2.3, curto: true }); }
  // Radar giratório no nariz
  const radar = new THREE.Group(); radar.position.set(31.2, 0, 0); sc.add(radar);
  cl(radar, MAT.metalEsc, 0.25, 0.9, 0, -0.3, 0);
  const prato = sombra(new THREE.Mesh(new THREE.SphereGeometry(1.1, 24, 12, 0, 6.29, 0, 1.0), std(0xdfe6ee, 0.3, 0.6, { side: THREE.DoubleSide }))); prato.position.y = 1.1; prato.rotation.z = 1.2; radar.add(prato);
  C.anim.push(dt => { radar.rotation.y += dt * 0.8; });
  // Tubulações nos vãos entre as salas
  const canos = new THREE.Group(); sc.add(canos);
  const tubos = [[-11.5, 2.3, 11.8], [-11.5, -11.8, -2.3], [10.5, -11.8, -2.3], [16.6, -11.8, -2.3], [16.6, 2.3, 11.8]];
  tubos.forEach(([x, z0, z1]) => { for (let k = 0; k < 3; k++) cd(canos, [MAT.metal, MAT.luzLaranja, MAT.metalClaro][k === 1 && Math.random() < 0.5 ? 0 : k], 0.09, z1 - z0, x - 0.18 + k * 0.18, 0.12, (z0 + z1) / 2, 'z'); });
  for (const z of [12.8, -12.8]) for (let k = 0; k < 2; k++) cd(canos, MAT.metal, 0.12, 40, -3, 0.14, z + (k - 0.5) * 0.32, 'x');
}

// ---------------------------------------------------------------------
// Parede reta. eixo 'x' = vai de a até b em x, na posição z=fixo; eixo 'z' = vai de a até b em z, em x=fixo.
function parede(par, a, b, fixo, eixo, aberturas = [], corTrim = 0x4cc8ff, mat = MAT.parede) {
  const segs = []; let ini = a;
  [...aberturas].sort((p, q) => p[0] - q[0]).forEach(([c, l]) => { const s = c - l / 2, e = c + l / 2; if (s > ini) segs.push([ini, s]); ini = e; });
  if (b > ini) segs.push([ini, b]);
  const trim = emi(corTrim, 2.2);
  for (const [s, e] of segs) {
    const len = e - s, m = (s + e) / 2;
    const geo = escalarUV(eixo === 'x' ? new THREE.BoxGeometry(len, ALT, ESP) : new THREE.BoxGeometry(ESP, ALT, len), len / 2, ALT / 2);
    const w = sombra(new THREE.Mesh(geo, mat)); w.position.set(eixo === 'x' ? m : fixo, ALT / 2, eixo === 'x' ? fixo : m); par.add(w);
    const t = new THREE.Mesh(GB, MAT.metalEsc); t.scale.set(eixo === 'x' ? len : ESP + 0.08, 0.08, eixo === 'x' ? ESP + 0.08 : len); t.position.set(w.position.x, ALT + 0.04, w.position.z); par.add(t);
    const l = new THREE.Mesh(GB, trim); l.scale.set(eixo === 'x' ? len : 0.07, 0.04, eixo === 'x' ? 0.07 : len); l.position.set(w.position.x, ALT + 0.1, w.position.z); par.add(l);
    // rodapé
    const r = new THREE.Mesh(GB, MAT.metalEsc); r.scale.set(eixo === 'x' ? len : ESP + 0.1, 0.16, eixo === 'x' ? ESP + 0.1 : len); r.position.set(w.position.x, 0.08, w.position.z); par.add(r);
  }
  // batentes das portas
  for (const [c, l] of aberturas) {
    for (const s of [-1, 1]) {
      const p = c + s * (l / 2 + 0.12), x = eixo === 'x' ? p : fixo, z = eixo === 'x' ? fixo : p;
      cx(par, MAT.metalEsc, eixo === 'x' ? 0.24 : 0.5, ALT + 0.3, eixo === 'x' ? 0.5 : 0.24, x, 0, z);
      cx(par, MAT.luzVerde, eixo === 'x' ? 0.06 : 0.52, 0.9, eixo === 'x' ? 0.52 : 0.06, x, 0.6, z);
    }
    const x = eixo === 'x' ? c : fixo, z = eixo === 'x' ? fixo : c;
    cx(par, MAT.perigo, eixo === 'x' ? l : 0.35, 0.02, eixo === 'x' ? 0.35 : l, x, 0, z);
  }
}

function piso(par, x0, x1, z0, z1, cor, y = 0.01) {
  const w = x1 - x0, d = z1 - z0;
  const m = new THREE.Mesh(escalarUV(new THREE.PlaneGeometry(w, d), w / 2, d / 2), new THREE.MeshStandardMaterial({ color: cor, map: TX.piso, roughness: 0.5, metalness: 0.35 }));
  m.rotation.x = -Math.PI / 2; m.position.set((x0 + x1) / 2, y, (z0 + z1) / 2); m.receiveShadow = true; par.add(m); return m;
}

function construirCorredor(C) {
  const g = new THREE.Group(); C.scene.add(g);
  const { x0, x1, z0, z1 } = CORREDOR;
  const p = piso(g, x0, x1, z0, z1, 0x7f8da3); p.userData.sala = 'corredor'; C.pisos.push(p);
  const portasN = [], portasS = [];
  for (const id in SALAS) { const s = SALAS[id]; if (s.lado === 'n') portasS.push([s.porta[0], 1.7]); if (s.lado === 's') portasN.push([s.porta[0], 1.7]); }
  portasN.push([X_PASSAGEM, 1.7]); portasS.push([X_PASSAGEM, 1.7]);
  parede(g, x0, x1, z1, 'x', portasN, 0x4cc8ff);
  parede(g, x0, x1, z0, 'x', portasS, 0x4cc8ff);
  // Faixa-guia luminosa no centro, com pontos que "correm" em direção ao hangar
  cx(g, MAT.metalEsc, x1 - x0, 0.03, 0.5, (x0 + x1) / 2, 0.01, 0);
  const pontos = new THREE.InstancedMesh(GB, new THREE.MeshBasicMaterial({ color: new THREE.Color(0.9, 2.4, 3.2) }), 70);
  const mm = new THREE.Matrix4();
  for (let i = 0; i < 70; i++) { mm.makeScale(0.22, 0.02, 0.1); mm.setPosition(x0 + 0.3 + i * 0.6, 0.05, 0); pontos.setMatrixAt(i, mm); }
  g.add(pontos);
  const corPt = new THREE.Color();
  C.anim.push((dt, t) => { for (let i = 0; i < 70; i++) { const f = 0.15 + 0.85 * Math.max(0, Math.sin(i * 0.5 + t * 4)) ** 6; pontos.setColorAt(i, corPt.setScalar(f)); } pontos.instanceColor.needsUpdate = true; });
  // Luzes do corredor
  for (const x of [-16, -3, 10]) { const l = new THREE.PointLight(0xbfe3ff, 14, 0, 2); l.position.set(x, 3.2, 0); g.add(l); C.luzes.push({ l, base: 14, sala: 'corredor' }); }
  // Placas de setor nas paredes
  const placa = textoPlano('ARCA-7  •  SETOR CENTRAL', 9, 'rgba(120,210,255,0.25)'); placa.position.set(-3, 0.03, 0.9); g.add(placa);
}

// ---------------------------------------------------------------------
function construirSala(C, id) {
  const s = SALAS[id], g = new THREE.Group(); C.scene.add(g);
  const cxs = (s.x0 + s.x1) / 2, czs = (s.z0 + s.z1) / 2, w = s.x1 - s.x0, d = s.z1 - s.z0;
  const tint = new THREE.Color(0xbfc6d0).lerp(new THREE.Color(s.cor), 0.18);
  const p = piso(g, s.x0, s.x1, s.z0, s.z1, tint); p.userData.sala = id; C.pisos.push(p);
  // Paredes (lado do corredor é desenhado pelo corredor nas salas norte/sul)
  const pt = [[s.porta[s.lado === 'o' || s.lado === 'l' ? 1 : 0], 1.7]];
  if (s.lado !== 'n') parede(g, s.x0, s.x1, s.z1, 'x', [], s.cor); // salas do sul: a parede norte é o corredor
  if (s.lado !== 's') parede(g, s.x0, s.x1, s.z0, 'x', [], s.cor); // salas do norte: a parede sul é o corredor
  if (id === 'hangar') { parede(g, s.z0, s.z1, s.x0, 'z', [[0, 12.4]], s.cor); parede(g, s.z0, s.z1, s.x1, 'z', pt, s.cor); }
  else if (id === 'ponte') { parede(g, s.z0, s.z1, s.x0, 'z', pt, s.cor); parede(g, s.z0, s.z1, s.x1, 'z', [], s.cor, MAT.vidro); }
  else { parede(g, s.z0, s.z1, s.x0, 'z', [], s.cor); parede(g, s.z0, s.z1, s.x1, 'z', [], s.cor); }
  // Nome pintado no chão perto da porta
  const nome = textoPlano(s.nome, Math.min(w - 1, 8));
  if (s.lado === 'n') nome.position.set(cxs, 0.03, s.z1 - 0.9); else if (s.lado === 's') nome.position.set(cxs, 0.03, s.z0 + 0.9);
  else { nome.rotation.z = s.lado === 'o' ? -Math.PI / 2 : Math.PI / 2; nome.position.set(s.lado === 'o' ? s.x1 - 1.0 : s.x0 + 0.9, 0.03, czs); if (id === 'hangar') nome.position.set(s.x1 - 1.0, 0.03, -6.5); if (id === 'ponte') nome.position.set(s.x0 + 0.9, 0.03, -3.5); }
  g.add(nome);
  // Luz da sala
  const luz = new THREE.PointLight(new THREE.Color(0xfff4e6).lerp(new THREE.Color(s.cor), 0.35), 0, 0, 2); luz.position.set(cxs, 5.6, czs);
  const base = 16 + w * d * 0.2; g.add(luz); C.luzes.push({ l: luz, base, sala: id });
  const niveis = [new THREE.Group(), new THREE.Group(), new THREE.Group()]; niveis.forEach(n => g.add(n));
  C.salas[id] = { grupo: g, luz, niveis, piso: p };
  C.spots[id] = [];
  MOVEIS[id](C, niveis, s);
}

// Posições de trabalho: {x, z, ry (direção que a pessoa olha), via?}
function spot(C, id, x, z, ry, via) { C.spots[id].push({ x, z, ry, via }); }
const olhar = (dx, dz) => Math.atan2(dx, dz);

function console_(par, x, z, ry, tela = 0, larg = 1.1) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; par.add(g);
  cx(g, MAT.metalEsc, larg, 0.85, 0.55, 0, 0, 0);
  cx(g, MAT.metalClaro, larg + 0.06, 0.06, 0.65, 0, 0.85, 0.04);
  const t = new THREE.Mesh(GB, MAT.tela[tela]); t.scale.set(larg * 0.9, 0.5, 0.05); t.position.set(0, 1.18, -0.18); t.rotation.x = -0.35; g.add(t);
  cx(g, MAT.metalEsc, larg * 0.95, 0.55, 0.05, 0, 0.92, -0.24).rotation.x = -0.35;
  for (let k = 0; k < 5; k++) { const b = new THREE.Mesh(GB, [MAT.luzVerde, MAT.luzAzul, MAT.luzLaranja][k % 3]); b.scale.set(0.07, 0.03, 0.05); b.position.set(-larg / 2 + 0.15 + k * 0.17, 0.9, 0.2); g.add(b); }
  return g;
}
function cadeira(par, x, z, ry, cor = 0x2b3a55, grande = false) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; par.add(g); const k = grande ? 1.3 : 1;
  cl(g, MAT.metalEsc, 0.06, 0.45, 0, 0, 0); cl(g, MAT.metal, 0.28 * k, 0.04, 0, 0, 0);
  const m = std(cor, 0.8, 0.1); cx(g, m, 0.55 * k, 0.12, 0.5 * k, 0, 0.45, 0); cx(g, m, 0.55 * k, 0.6 * k, 0.1, 0, 0.55, -0.24 * k);
  if (grande) { cx(g, MAT.metalEsc, 0.08, 0.25, 0.45, -0.38, 0.55, 0); cx(g, MAT.metalEsc, 0.08, 0.25, 0.45, 0.38, 0.55, 0); }
  return g;
}

// ---------- móveis de cada sala (por nível) ----------
const MOVEIS = {
  ponte(C, N, s) {
    const g0 = N[0], cxp = 21.6;
    // Arco de consoles voltado para a janela
    const angs = [-50, -25, 0, 25, 50];
    angs.forEach((a, i) => { const r = a * Math.PI / 180, x = cxp + 4.4 * Math.cos(r), z = 4.4 * Math.sin(r); console_(i === 0 || i === 4 ? N[1] : g0, x, z, olhar(cxp - x, -z) + Math.PI, i % 4, 1.3); });
    [0, -25, 25, -50, 50].forEach(a => { const r = a * Math.PI / 180, x = cxp + 3.55 * Math.cos(r), z = 3.55 * Math.sin(r); spot(C, 'ponte', x, z, olhar(Math.cos(r), Math.sin(r))); });
    cadeira(g0, 20.3, 0, Math.PI / 2, 0x6b1d2b, true);
    // Mesa holográfica
    const holo = (par, x, z, cor) => {
      cl(par, MAT.metalEsc, 0.9, 0.8, x, 0, z); cl(par, MAT.metalClaro, 0.95, 0.06, x, 0.8, z);
      const anel = new THREE.Mesh(new THREE.TorusGeometry(0.85, 0.03, 8, 40), emi(cor, 3)); anel.rotation.x = Math.PI / 2; anel.position.set(x, 0.88, z); par.add(anel);
      const cone = new THREE.Mesh(new THREE.CylinderGeometry(0.85, 0.5, 1.2, 32, 1, true), new THREE.MeshBasicMaterial({ color: cor, transparent: true, opacity: 0.08, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide })); cone.position.set(x, 1.5, z); par.add(cone);
      const h = new THREE.Mesh(new THREE.IcosahedronGeometry(0.42, 1), new THREE.MeshBasicMaterial({ color: cor, wireframe: true, transparent: true, opacity: 0.8 })); h.position.set(x, 1.6, z); par.add(h);
      const lua = new THREE.Mesh(GS, new THREE.MeshBasicMaterial({ color: cor })); lua.scale.setScalar(0.06); par.add(lua);
      C.anim.push((dt, t) => { h.rotation.y += dt * 0.6; h.position.y = 1.6 + Math.sin(t * 1.5) * 0.05; lua.position.set(x + Math.cos(t) * 0.7, 1.6, z + Math.sin(t) * 0.7); });
    };
    holo(g0, 19.8, -4.6, 0x5ce1ff); holo(N[2], 19.8, 4.6, 0xffb347);
    // Consoles laterais nas paredes
    console_(N[1], 23.5, -6.4, 0, 2); console_(N[1], 23.5, 6.4, Math.PI, 1);
    console_(N[2], 26, -6.4, 0, 0); console_(N[2], 26, 6.4, Math.PI, 3);
    // Moldura da janela panorâmica
    for (const z of [-6.8, -3.4, 0, 3.4, 6.8]) cx(g0, MAT.metalEsc, 0.35, ALT + 0.2, 0.2, 28, 0, z);
    cx(g0, MAT.perigo, 0.5, 0.02, 13.6, 27.5, 0, 0);
  },
  dorm(C, N, s) {
    const cores = [0x3b5b92, 0x7a3b52, 0x3e7a5a, 0x8a6a2a, 0x4b4b6b, 0x2f6f7a, 0x7a4a2f];
    let k = 0;
    for (const zc of [10.8, 6.5]) for (let i = 0; i < 7; i++) {
      const bx = 1.5 + 2 * i, nivel = k < 5 ? 0 : k < 10 ? 1 : 2, par = N[nivel], g = new THREE.Group(); g.position.set(bx, 0, zc); par.add(g);
      for (const [px, pz] of [[-0.48, -0.98], [0.48, -0.98], [-0.48, 0.98], [0.48, 0.98]]) cx(g, MAT.metal, 0.07, 1.95, 0.07, px, 0, pz);
      for (const y of [0.35, 1.25]) {
        cx(g, MAT.metalEsc, 1.0, 0.08, 2.0, 0, y, 0);
        cx(g, MAT.colchao, 0.9, 0.12, 1.9, 0, y + 0.08, 0);
        cx(g, std(cores[(k * 2 + (y > 1 ? 1 : 0)) % cores.length], 0.95, 0), 0.92, 0.06, 1.15, 0, y + 0.17, 0.35);
        cx(g, MAT.branco, 0.6, 0.1, 0.3, 0, y + 0.2, -0.75);
      }
      for (let j = 0; j < 4; j++) cx(g, MAT.metal, 0.05, 0.04, 0.3, 0.5, 0.5 + j * 0.3, 0.9);
      const lamp = new THREE.Mesh(GB, emi(0xffd9a0, 2)); lamp.scale.set(0.15, 0.05, 0.08); lamp.position.set(0, 1.9, -0.95); g.add(lamp);
      for (const y of [0.62, 1.52]) C.camas.push({ x: bx, y, z: zc, ap: { x: bx + 1.0, z: zc }, nivel, sala: 'dorm', cab: -1 });
      k++;
    }
    // Armários
    for (let i = 0; i < 4; i++) { cx(N[0], std(0x5d6b7e, 0.5, 0.5), 0.6, 1.5, 1.0, 15.45, 0, 4 + i * 2.0); cx(N[0], MAT.luzAzul, 0.02, 0.06, 0.25, 15.14, 1.2, 4 + i * 2.0); }
    // Tapete e mesinha
    cx(N[1], std(0x3d2f5a, 1, 0), 3.2, 0.015, 1.4, 4.5, 0.01, 4.0);
    cx(N[2], std(0x5a2f3d, 1, 0), 3.2, 0.015, 1.4, 11.5, 0.01, 4.0);
    cl(N[2], MAT.madeira, 0.35, 0.45, 11.5, 0, 4.0);
  },
  refeit(C, N, s) {
    // Balcão de comida na parede norte
    cx(N[0], MAT.metalClaro, 8, 0.95, 0.8, -6.5, 0, 11.3);
    cx(N[0], MAT.metalEsc, 8.1, 0.05, 0.85, -6.5, 0.95, 11.3);
    for (let i = 0; i < 4; i++) { cx(N[0], MAT.metal, 0.9, 1.1, 0.5, -9 + i * 2, 0.95, 11.55); const l = new THREE.Mesh(GB, emi([0xff8a2a, 0x3dff7a, 0x4cc8ff, 0xffd23f][i], 2.5)); l.scale.set(0.6, 0.25, 0.04); l.position.set(-9 + i * 2, 1.6, 11.29); N[0].add(l); }
    const mesa = (par, tx, nivel) => {
      cx(par, std(0xc9d0d8, 0.85, 0.05), 1.0, 0.06, 4.0, tx, 0.72, 7.5); cx(par, MAT.metalEsc, 0.2, 0.72, 3.0, tx, 0, 7.5);
      for (const sd of [-1, 1]) { cx(par, std(0x8a4b2a, 0.7, 0.1), 0.38, 0.08, 4.0, tx + sd * 0.82, 0.42, 7.5); cx(par, MAT.metalEsc, 0.12, 0.42, 3.4, tx + sd * 0.82, 0, 7.5); }
      for (let j = 0; j < 4; j++) { cx(par, std([0xff8a2a, 0x3dff7a, 0xffd23f][j & 1 ? 0 : 2], 0.6, 0.1), 0.3, 0.03, 0.4, tx + (j % 2 ? 0.25 : -0.25), 0.78, 6 + j); }
      for (const sd of [-1, 1]) for (let j = 0; j < 4; j++) C.assentos.push({ x: tx + sd * 0.82, z: 6 + j, ry: sd < 0 ? Math.PI / 2 : -Math.PI / 2, ap: { x: tx + sd * 1.45, z: 6 + j }, nivel, sala: 'refeit' });
    };
    mesa(N[0], -9.2, 0); mesa(N[0], -6.5, 0); mesa(N[1], -3.8, 1);
    // Nível 2: vasos de plantas; nível 3: telão com vista do espaço
    for (const [x, z] of [[-10.5, 2.7], [-2.6, 2.7], [-10.5, 10.2]]) { cl(N[1], std(0xb5651d, 0.8, 0), 0.3, 0.5, x, 0, z); const f = esf(N[1], MAT.verde, 0.45, x, 0.9, z); f.scale.y = 0.6; }
    const telao = new THREE.Mesh(GB, MAT.tela[1]); telao.scale.set(0.06, 1.1, 3.2); telao.position.set(-2.22, 1.0, 7.5); N[2].add(telao);
    cx(N[2], MAT.metalEsc, 0.06, 1.3, 3.4, -2.17, 0.45, 7.5);
    for (let j = 0; j < 3; j++) cl(N[2], MAT.madeira, 0.28, 0.5, -5.2 + j * 1.5, 0, 3.4);
  },
  enferm(C, N, s) {
    const leito = (par, x, nivel) => {
      cx(par, MAT.metal, 1.0, 0.55, 2.0, x, 0, 10.4); cx(par, MAT.branco, 0.9, 0.12, 1.9, x, 0.55, 10.4); cx(par, std(0x6fd6c0, 0.9, 0), 0.92, 0.05, 1.1, x, 0.66, 10.0); cx(par, MAT.branco, 0.6, 0.1, 0.3, x, 0.68, 11.1);
      const arco = new THREE.Mesh(new THREE.TorusGeometry(0.62, 0.05, 8, 32, Math.PI), emi(0x4dffb8, 2.6)); arco.position.set(x, 0.55, 10.1); arco.rotation.y = 0; par.add(arco);
      C.anim.push((dt, t) => { arco.position.z = 10.4 + Math.sin(t * 1.2 + x) * 0.75; });
      cl(par, MAT.metalEsc, 0.04, 1.5, x + 0.75, 0, 11.2); const mon = new THREE.Mesh(GB, MAT.tela[3]); mon.scale.set(0.45, 0.3, 0.04); mon.position.set(x + 0.75, 1.6, 11.15); par.add(mon);
      C.leitosMed.push({ x, y: 0.75, z: 10.4, ap: { x: x - 0.85, z: 9.6 }, nivel, sala: 'enferm', cab: 1 });
      spot(C, 'enferm', x + 0.9, 8.9, olhar(-0.5, 1));
    };
    leito(N[0], -20.2, 0); leito(N[1], -17.6, 1); leito(N[2], -15.0, 2);
    // Armário de remédios + tubo de cura
    cx(N[0], MAT.branco, 0.6, 1.6, 2.2, -21.5, 0, 5.5); for (let i = 0; i < 3; i++) cx(N[0], emi(0x4dffb8, 1.5), 0.02, 0.05, 1.8, -21.18, 0.4 + i * 0.45, 5.5);
    cx(N[0], emi(0xff3344, 2.5), 0.02, 0.5, 0.15, -21.18, 1.2, 4.0); cx(N[0], emi(0xff3344, 2.5), 0.02, 0.15, 0.5, -21.18, 1.37, 4.0);
    const tubo = new THREE.Group(); tubo.position.set(-13.2, 0, 4.2); N[1].add(tubo);
    cl(tubo, MAT.metalEsc, 0.65, 0.3, 0, 0, 0); cl(tubo, MAT.metalEsc, 0.65, 0.2, 0, 2.1, 0);
    const liq = cl(tubo, new THREE.MeshStandardMaterial({ color: 0x3dffb0, emissive: 0x1aff9a, emissiveIntensity: 0.9, transparent: true, opacity: 0.45, roughness: 0.1 }), 0.5, 1.8, 0, 0.3, 0); liq.castShadow = false;
    const bolhas = []; for (let i = 0; i < 8; i++) { const b = esf(tubo, MAT.luzBranca, 0.04, rnd(-0.3, 0.3), rnd(0.4, 2), rnd(-0.3, 0.3)); b.castShadow = false; bolhas.push(b); }
    C.anim.push((dt) => bolhas.forEach(b => { b.position.y += dt * 0.5; if (b.position.y > 2.05) b.position.y = 0.4; }));
    cl(N[2], MAT.branco, 0.4, 0.9, -13.4, 0, 7.2); cl(N[2], MAT.luzVerde, 0.3, 0.04, -13.4, 0.9, 7.2);
  },
  hidro(C, N, s) {
    const racks = [[3.5, 0], [6.5, 0], [1.5, 1], [8.5, 1]];
    const geoP = new THREE.IcosahedronGeometry(0.21, 0), matP = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8, flatShading: true });
    racks.forEach(([x, nivel]) => {
      const par = N[nivel];
      cx(par, MAT.metal, 1.1, 0.55, 6.8, x, 0, -7.7); cx(par, MAT.solo, 1.0, 0.05, 6.7, x, 0.55, -7.7);
      for (const z of [-4.4, -7.7, -11]) for (const sx of [-0.5, 0.5]) cx(par, MAT.metalEsc, 0.05, 1.55, 0.05, x + sx, 0, z);
      for (const sx of [-0.5, 0.5]) cx(par, MAT.metalEsc, 0.06, 0.06, 6.8, x + sx, 1.55, -7.7);
      for (const z of [-4.4, -7.7, -11]) cx(par, MAT.metalEsc, 1.06, 0.05, 0.08, x, 1.55, z);
      const luz = new THREE.Mesh(GB, emi(0xff4dd8, 3.2)); luz.scale.set(0.1, 0.05, 6.4); luz.position.set(x, 1.52, -7.7); par.add(luz);
      // Plantas instanciadas
      const n = 26, im = new THREE.InstancedMesh(geoP, matP, n); im.castShadow = true; const cor = new THREE.Color(); const dados = [];
      for (let i = 0; i < n; i++) { const fila = i % 2, z = -4.6 - Math.floor(i / 2) * 0.5; dados.push({ x: x + (fila ? 0.24 : -0.24), z, fase: Math.random() }); cor.setHSL(rnd(0.24, 0.36), rnd(0.55, 0.8), rnd(0.35, 0.5)); if (Math.random() < 0.15) cor.setHSL(0.02, 0.8, 0.5); im.setColorAt(i, cor); }
      im.userData = { dados, nivel, sala: 'hidro' }; par.add(im); C.plantas.push(im);
    });
    // Caixas d'água e canos
    for (const z of [-11.3, -10.2]) { cl(N[2], std(0x3a7bd5, 0.3, 0.4), 0.45, 1.3, 9.45, 0, z); }
    cd(N[0], MAT.metalClaro, 0.06, 9.5, 5, 1.62, -11.8, 'x');
    [[2.5, -5.2], [5, -6.5], [7.5, -5.2], [2.5, -8.6], [7.5, -8.6], [5, -10], [0.6, -7]].forEach(([x, z]) => spot(C, 'hidro', x, z, olhar(x < 5 ? 1 : -1, 0)));
  },
  suporte(C, N, s) {
    const tanque = (par, x, z) => { cl(par, std(0xdfe6ee, 0.3, 0.5), 0.42, 1.6, x, 0, z); esf(par, std(0xdfe6ee, 0.3, 0.5), 0.42, x, 1.6, z).scale.y = 0.5; cl(par, std(0x2f9bff, 0.4, 0.3), 0.43, 0.18, x, 0.9, z); cl(par, MAT.metalEsc, 0.08, 0.3, x, 1.7, z); };
    tanque(N[0], 15.3, -3.4); tanque(N[0], 15.3, -4.4); tanque(N[1], 15.3, -5.4); tanque(N[2], 15.3, -6.4); tanque(N[2], 11.7, -3.4);
    // Ventilador grande no chão
    const ven = new THREE.Group(); ven.position.set(13.5, 0.02, -10.3); N[0].add(ven);
    const aro = new THREE.Mesh(new THREE.TorusGeometry(1.25, 0.12, 8, 40), MAT.metalEsc); aro.rotation.x = Math.PI / 2; aro.position.y = 0.08; ven.add(aro);
    const fundo = new THREE.Mesh(new THREE.CircleGeometry(1.2, 32), emi(0x5ce1ff, 1.2)); fundo.rotation.x = -Math.PI / 2; fundo.position.y = -0.0; ven.add(fundo);
    const pas = new THREE.Group(); ven.add(pas); for (let i = 0; i < 6; i++) { const p = new THREE.Mesh(GB, MAT.metal); p.scale.set(1.1, 0.04, 0.3); p.position.set(Math.cos(i * 1.047) * 0.55, 0.06, Math.sin(i * 1.047) * 0.55); p.rotation.y = -i * 1.047; p.rotation.x = 0.3; pas.add(p); }
    for (let i = -3; i <= 3; i++) cx(ven, MAT.metalEsc, 2.4, 0.03, 0.05, 0, 0.12, i * 0.32);
    C.ventiladores.push(pas);
    // Purificadores
    for (const [z, par] of [[-5.2, N[0]], [-7.4, N[1]]]) { cx(par, MAT.metalClaro, 0.9, 1.5, 1.8, 11.7, 0, z); for (let i = 0; i < 4; i++) cx(par, MAT.luzVerde, 0.02, 0.05, 1.2, 12.16, 0.4 + i * 0.25, z); const t = new THREE.Mesh(GB, MAT.tela[0]); t.scale.set(0.03, 0.3, 0.5); t.position.set(12.17, 1.3, z); par.add(t); }
    cd(N[0], MAT.metalClaro, 0.1, 9, 15.8, 1.5, -7, 'z'); cd(N[0], std(0x2f9bff, 0.4, 0.3), 0.08, 9, 11.2, 1.5, -7, 'z');
    [[13.4, -4.2], [13.4, -6.4], [13.4, -8.4], [14.5, -11.4]].forEach(([x, z], i) => spot(C, 'suporte', x, z, olhar(i < 3 ? (i % 2 ? -1 : 1) : 0, i < 3 ? 0 : -1)));
  },
  deposito(C, N, s) {
    // Prateleiras nas paredes
    for (const [par, x0] of [[N[0], -10.6], [N[1], -2.4]]) for (let i = 0; i < 4; i++) {
      const z = -4 - i * 2.2;
      for (const y of [0.05, 0.75, 1.45]) cx(par, MAT.metalEsc, 0.6, 0.05, 2.0, x0, y, z);
      for (const dz of [-0.95, 0.95]) cx(par, MAT.perigo, 0.06, 1.5, 0.06, x0, 0, z + dz);
      for (const y of [0.1, 0.8]) if (Math.random() < 0.8) cx(par, std([0x7a6a3a, 0x3a5a7a, 0x8a3a2a][i % 3], 0.8, 0.1), 0.45, 0.5, 1.5, x0, y, z);
    }
    // Caixas de ração empilháveis (quantidade visível = comida guardada)
    const caixas = [], mats = [std(0x6b7a3a, 0.8, 0.1), std(0xc8742a, 0.7, 0.1), std(0x8a929e, 0.5, 0.5)], faixa = emi(0x3dff7a, 1.5);
    for (let lvl = 0; lvl < 3; lvl++) for (let i = 0; i < 6; i++) for (let j = 0; j < 4; j++) {
      const x = -8.6 + i * 1.05 + (j % 2) * 0.05, z = -4.6 - j * 1.65, c = new THREE.Group(); c.position.set(x, lvl * 0.72, z); c.rotation.y = rnd(-0.08, 0.08);
      cx(c, mats[(i * 7 + j * 3 + lvl) % 3], 0.9, 0.7, 0.9, 0, 0, 0); cx(c, faixa, 0.92, 0.05, 0.1, 0, 0.5, 0.42);
      cx(c, MAT.metalEsc, 0.94, 0.06, 0.94, 0, 0.66, 0);
      N[0].add(c); caixas.push(c);
    }
    caixas.sort((a, b) => a.position.y - b.position.y);
    C.listasCaixas.push({ caixas, sala: 'deposito', porNivel: 24 });
    // Paletes
    for (let i = 0; i < 6; i++) cx(N[0], MAT.madeira, 1.0, 0.04, 6.6, -8.6 + i * 1.05, -0.03, -7.1);
    // Robô de carga que circula
    const robo = new THREE.Group(); N[0].add(robo);
    cx(robo, std(0xf2c230, 0.5, 0.3), 0.8, 0.4, 0.6, 0, 0.1, 0); cx(robo, MAT.metalEsc, 0.1, 1.0, 0.5, 0.4, 0.1, 0); cx(robo, MAT.metal, 0.6, 0.04, 0.4, 0.7, 0.3, 0);
    const olho = esf(robo, MAT.luzAzul, 0.08, -0.3, 0.55, 0); for (const [a, b] of [[-0.3, 0.3], [0.3, 0.3], [-0.3, -0.3], [0.3, -0.3]]) cd(robo, MAT.borracha, 0.12, 0.1, a, 0.12, b, 'z', GC);
    C.anim.push((dt, t) => { const u = t * 0.18, x = -5.6 + Math.sin(u) * 2.9, z = -3.1, dx = Math.cos(u); robo.position.set(x, 0, z); robo.rotation.y = dx > 0 ? 0 : Math.PI; olho.material.emissiveIntensity = 2 + Math.sin(t * 8); });
  },
  reator(C, N, s) {
    const g = new THREE.Group(); g.position.set(-17, 0, -7.2); N[0].add(g);
    const plat = new THREE.Mesh(escalarUV(new THREE.CylinderGeometry(2.4, 2.6, 0.3, 48), 6, 1), MAT.perigo); plat.position.y = 0.15; sombra(plat); g.add(plat);
    cl(g, MAT.metalEsc, 1.6, 0.25, 0, 0.3, 0);
    const vid = new THREE.Mesh(new THREE.CylinderGeometry(1.0, 1.0, 2.8, 40, 1, true), MAT.vidro); vid.position.y = 1.95; g.add(vid);
    cl(g, MAT.metal, 1.15, 0.25, 0, 3.35, 0);
    const nucleo = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.42, 2.6, 24), new THREE.MeshStandardMaterial({ color: 0x000000, emissive: 0x7fe8ff, emissiveIntensity: 4 })); nucleo.position.y = 1.95; g.add(nucleo);
    const bri = brilho(0x7fe8ff, 4.5, 0.6); bri.position.y = 2; g.add(bri);
    const luzN = new THREE.PointLight(0x7fe8ff, 12, 12, 2); luzN.position.y = 2; g.add(luzN);
    const aneis = [];
    for (let i = 0; i < 3; i++) { const a = new THREE.Mesh(new THREE.TorusGeometry(1.35 + i * 0.22, 0.05, 8, 60), emi(0xff8a2a, 3)); a.position.y = 1.95; (i < 2 ? g : N[i]).add(a); if (i === 2) a.position.set(-17, 1.95, -7.2); aneis.push(a); }
    C.reator = { nucleo, bri, luzN, aneis };
    // Canos de refrigeração radiais
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4, m = cd(g, std(0x2f9bff, 0.4, 0.4), 0.16, 2.4, Math.cos(a) * 3.0, 0.5, Math.sin(a) * 3.0, 'x', GC); cl(g, MAT.metalEsc, 0.24, 0.7, Math.cos(a) * 4.2, 0, Math.sin(a) * 4.2); m.rotation.set(0, -a, Math.PI / 2); }
    // Consoles e capacitores
    console_(N[0], -13.4, -4.2, -Math.PI / 2 + 0.6, 0); console_(N[0], -20.6, -4.2, Math.PI / 2 - 0.6, 2);
    for (const [x, z, par] of [[-21.2, -11.2, N[1]], [-12.8, -11.2, N[1]], [-21.2, -9.4, N[2]], [-12.8, -9.4, N[2]]]) { cl(par, MAT.metalEsc, 0.45, 1.8, x, 0, z); for (let k = 0; k < 4; k++) cl(par, MAT.luzLaranja, 0.47, 0.05, x, 0.3 + k * 0.4, z); }
    [[-14.2, -4.6], [-19.8, -4.6], [-13.8, -7.2], [-20.2, -7.2]].forEach(([x, z]) => spot(C, 'reator', x, z, olhar(-17 - x, -7.2 - z)));
  },
  hangar(C, N, s) {
    const pad = new THREE.Mesh(new THREE.CircleGeometry(4.3, 64), new THREE.MeshStandardMaterial({ map: TX.pouso, roughness: 0.6, metalness: 0.3, emissive: 0xffffff, emissiveMap: TX.pouso, emissiveIntensity: 0.15 }));
    pad.rotation.x = -Math.PI / 2; pad.position.set(-30.5, 0.025, 0); pad.receiveShadow = true; N[0].add(pad);
    // Campo de força na abertura da baía
    const campo = new THREE.Mesh(new THREE.PlaneGeometry(12.4, 2.6), new THREE.ShaderMaterial({
      transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { t: { value: 0 }, a: { value: 1 } },
      vertexShader: 'varying vec2 vU; void main(){ vU = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: 'uniform float t; uniform float a; varying vec2 vU; void main(){ float l = 0.5+0.5*sin(vU.y*60. - t*6.); float b = smoothstep(0.,0.1,vU.x)*smoothstep(1.,0.9,vU.x); gl_FragColor = vec4(vec3(0.3,0.85,1.)*(0.25+0.35*l)*b*a, 1.); }',
    }));
    campo.rotation.y = Math.PI / 2; campo.position.set(-36, 1.3, 0); N[0].add(campo); C.campo = campo;
    cx(N[0], MAT.perigo, 0.6, 0.02, 12.4, -35.6, 0, 0);
    // Faixas-guia até a baía
    const guias = [];
    for (let i = 0; i < 8; i++) for (const z of [-2.6, 2.6]) { const m = new THREE.Mesh(GB, emi(0x7dffef, 2)); m.scale.set(0.5, 0.02, 0.18); m.position.set(-25.5 - i * 1.3, 0.03, z); N[0].add(m); guias.push(m); }
    C.guias = guias;
    // Giroflex de alerta
    C.giroflex = [];
    for (const z of [-6.6, 6.6]) { const g = new THREE.Group(); g.position.set(-35.7, ALT + 0.2, z); N[0].add(g); cl(g, MAT.metalEsc, 0.18, 0.15, 0, -0.05, 0); const c = esf(g, MAT.luzLaranja, 0.15, 0, 0.15, 0); const fx = brilho(0xff8a2a, 2.5, 0); fx.position.set(0.25, 0.15, 0); g.add(fx); C.giroflex.push({ g, fx }); }
    // Tanques de combustível, caixas e bancada
    for (const z of [-8.8, -7.6]) { cd(N[0], std(0xb83a2a, 0.4, 0.4), 0.5, 2.4, -26.6, 0.55, z, 'x', GC); }
    for (const [x, z] of [[-34.8, 8.6], [-33.6, 8.8], [-34.6, 7.6]]) cx(N[0], std(0x6b7a3a, 0.8, 0.1), 0.9, 0.8, 0.9, x, 0, z, rnd(-0.3, 0.3));
    cx(N[1], MAT.metalEsc, 2.2, 0.9, 0.7, -27, 0, 9.4); console_(N[1], -29.5, 9.4, Math.PI, 2);
    cx(N[2], std(0xb83a2a, 0.4, 0.4), 1.3, 1.6, 1.3, -34.8, 0, -8.6); cl(N[2], MAT.metalEsc, 0.25, 2.2, -32.5, 0, -8.8); cd(N[2], MAT.metalClaro, 0.08, 3, -31.2, 2.1, -8.8, 'x');
    [[-26.8, -3.4], [-26.8, 3.4], [-28.6, 6.8]].forEach(([x, z]) => spot(C, 'hangar', x, z, olhar(-30.5 - x, -z)));
  },
};

// ---------------------------------------------------------------------
// Lançadeira de resgate
function criarLancadeira() {
  const g = new THREE.Group(), corpo = new THREE.Group(); g.add(corpo);
  const sh = new THREE.Shape([[2.7, 0], [1.6, 0.75], [-1.6, 0.95], [-2.3, 0.75], [-2.3, -0.75], [-1.6, -0.95], [1.6, -0.75]].map(([x, z]) => new THREE.Vector2(x, z)));
  const geo = new THREE.ExtrudeGeometry(sh, { depth: 0.7, bevelEnabled: true, bevelThickness: 0.22, bevelSize: 0.2, bevelSegments: 4 });
  const casco = sombra(new THREE.Mesh(geo, std(0xe4e8ee, 0.35, 0.45))); casco.rotation.x = Math.PI / 2; casco.position.y = 1.15; corpo.add(casco);
  cx(corpo, std(0xff8a2a, 0.5, 0.2), 3.6, 0.08, 1.92, -0.2, 0.72, 0);
  const cab = sombra(new THREE.Mesh(GS, new THREE.MeshStandardMaterial({ color: 0x0b2a3a, roughness: 0.05, metalness: 0.6, emissive: 0x1d6f8a, emissiveIntensity: 0.4 }))); cab.scale.set(1.0, 0.38, 0.6); cab.position.set(1.0, 1.2, 0); corpo.add(cab);
  for (const sd of [-1, 1]) {
    const asa = new THREE.Shape([[0.8, 0], [-1.4, 0], [-1.9, 1.7], [-1.2, 1.75]].map(([x, z]) => new THREE.Vector2(x, z)));
    const a = sombra(new THREE.Mesh(new THREE.ExtrudeGeometry(asa, { depth: 0.12, bevelEnabled: false }), std(0xcfd6de, 0.4, 0.5)));
    a.rotation.x = sd > 0 ? Math.PI / 2 : -Math.PI / 2; a.position.set(-0.2, sd > 0 ? 0.74 : 0.62, sd * 0.85); corpo.add(a);
    esf(corpo, sd > 0 ? MAT.luzVerde : MAT.luzVerm, 0.08, -1.5, 0.7, sd * 2.6);
    cd(corpo, MAT.metalEsc, 0.32, 1.2, -2.2, 0.75, sd * 0.55, 'x', GC);
    const d = new THREE.Mesh(new THREE.CircleGeometry(0.26, 20), emi(0x7fcfff, 3)); d.rotation.y = -Math.PI / 2; d.position.set(-2.81, 0.75, sd * 0.55); corpo.add(d);
    cl(corpo, MAT.metalEsc, 0.05, 0.6, 0.6, 0, sd * 0.6); cl(corpo, MAT.metalEsc, 0.05, 0.6, -1.4, 0, sd * 0.6);
  }
  const fogo = []; for (const sd of [-1, 1]) { const b = brilho(0x7fcfff, 2.5, 0.2); b.position.set(-3.1, 0.75, sd * 0.55); corpo.add(b); fogo.push(b); }
  const luz = new THREE.PointLight(0x7fcfff, 0, 8, 2); luz.position.set(-3.5, 0.8, 0); corpo.add(luz);
  g.userData = { fogo, luz, empuxo: 0, corpo };
  return g;
}

// ---------------------------------------------------------------------
// Bonequinho da tripulação
const geoTorso = new THREE.CapsuleGeometry(0.2, 0.32, 6, 14), geoMembro = new THREE.CapsuleGeometry(0.065, 0.36, 4, 8), geoPerna = new THREE.CapsuleGeometry(0.08, 0.42, 4, 8);
const geoCabelo = new THREE.SphereGeometry(0.185, 16, 10, 0, Math.PI * 2, 0, 1.6);
const cacheMat = new Map();
function matCor(c, r = 0.65, m = 0.15) { const k = c + ':' + r; if (!cacheMat.has(k)) cacheMat.set(k, std(c, r, m)); return cacheMat.get(k); }
function criarBoneco(p) {
  const g = new THREE.Group();
  const corpo = new THREE.Group(); g.add(corpo);
  const roupa = std(p.corRoupa, 0.6, 0.15);
  const torso = sombra(new THREE.Mesh(geoTorso, roupa), true, false); torso.position.y = 0.98; torso.scale.set(1, 1, 0.78); corpo.add(torso);
  const cinto = new THREE.Mesh(GC8, matCor(0x22262c)); cinto.scale.set(0.205, 0.06, 0.16); cinto.position.y = 0.78; corpo.add(cinto);
  const insig = new THREE.Mesh(GB, emi(p.corRoupa, 2)); insig.scale.set(0.08, 0.08, 0.02); insig.position.set(0.09, 1.1, 0.16); corpo.add(insig);
  const cabeca = sombra(new THREE.Mesh(GS, matCor(p.pele, 0.7, 0)), true, false); cabeca.scale.setScalar(0.17); cabeca.position.y = 1.45; corpo.add(cabeca);
  const cab = new THREE.Mesh(geoCabelo, matCor(p.cabelo, 0.85, 0)); cab.position.set(0, 1.47, -0.02); cab.rotation.x = -0.35; corpo.add(cab);
  for (const sx of [-0.06, 0.06]) { const o = new THREE.Mesh(GS, matCor(0x111111, 0.3, 0)); o.scale.setScalar(0.022); o.position.set(sx, 1.47, 0.155); corpo.add(o); }
  const membro = (geo, mat, x, y, comp) => { const piv = new THREE.Group(); piv.position.set(x, y, 0); const m = sombra(new THREE.Mesh(geo, mat), true, false); m.position.y = -comp / 2; piv.add(m); corpo.add(piv); return piv; };
  const bE = membro(geoMembro, roupa, -0.27, 1.18, 0.5), bD = membro(geoMembro, roupa, 0.27, 1.18, 0.5);
  const calca = matCor(0x2b3040);
  const pE = membro(geoPerna, calca, -0.1, 0.68, 0.58), pD = membro(geoPerna, calca, 0.1, 0.68, 0.58);
  for (const pp of [pE, pD]) { const bota = new THREE.Mesh(GB, matCor(0x15171b)); bota.scale.set(0.15, 0.1, 0.24); bota.position.set(0, -0.6, 0.04); pp.add(bota); }
  const anel = new THREE.Mesh(new THREE.RingGeometry(0.38, 0.48, 32), new THREE.MeshBasicMaterial({ color: 0x7dffef, transparent: true, opacity: 0.9, depthWrite: false })); anel.rotation.x = -Math.PI / 2; anel.position.y = 0.04; anel.visible = false; g.add(anel);
  torso.userData.pessoa = p.id; cabeca.userData.pessoa = p.id;
  g.userData = { corpo, bE, bD, pE, pD, roupa, insig, anel, pick: [torso, cabeca] };
  return g;
}

// ---------------------------------------------------------------------
// Farol de sinal de socorro no espaço
function criarFarol(C, s) {
  const g = new THREE.Group(); g.position.set(s.pos.x, s.pos.y, s.pos.z); C.scene.add(g);
  const cor = s.risco < 0.15 ? 0x4dffb8 : s.risco < 0.3 ? 0xffd23f : 0xff5b6e;
  const obj = new THREE.Group(); g.add(obj);
  if (s.tipo === 'capsula') { const c = sombra(new THREE.Mesh(new THREE.CapsuleGeometry(0.7, 1.2, 6, 16), std(0xe0e4ea, 0.4, 0.5))); c.rotation.z = 1.2; obj.add(c); cx(obj, std(0xff8a2a, 0.5, 0.2), 0.5, 0.2, 1.5, 0, 0.6, 0); }
  else if (s.tipo === 'carg') { cx(obj, std(0x6b7280, 0.6, 0.5), 6, 1.6, 2.2, 0, -0.8, 0); cx(obj, std(0x8a5a2a, 0.7, 0.2), 1.6, 1.2, 1.6, -1.5, 0.8, 0.2); cx(obj, std(0x8a5a2a, 0.7, 0.2), 1.6, 1.2, 1.6, 0.6, 0.8, -0.1, 0.4); cd(obj, MAT.metalEsc, 0.6, 1.5, -3.6, 0, 0, 'x', GC); obj.rotation.set(0.3, 0, 0.2); }
  else if (s.tipo === 'estacao') { const t = sombra(new THREE.Mesh(new THREE.TorusGeometry(3.2, 0.45, 10, 32), std(0xb8c0cc, 0.5, 0.5))); t.rotation.x = Math.PI / 2; obj.add(t); cl(obj, MAT.metal, 0.8, 3, 0, -1.5, 0); for (let i = 0; i < 4; i++) { const r = cd(obj, MAT.metalEsc, 0.12, 3.2, Math.cos(i * 1.57) * 1.6, 0, Math.sin(i * 1.57) * 1.6, 'x'); r.rotation.set(0, -i * 1.57, Math.PI / 2); } }
  else { const o = new THREE.Mesh(new THREE.OctahedronGeometry(1.4, 0), new THREE.MeshStandardMaterial({ color: 0x1a0d2a, emissive: 0xa24dff, emissiveIntensity: 1.2, roughness: 0.2, metalness: 0.8, flatShading: true })); o.scale.y = 1.6; obj.add(o); }
  const pisca = brilho(cor, 5); pisca.position.y = 2.5; g.add(pisca);
  const onda = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: TX.anel, color: cor, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); onda.rotation.x = -Math.PI / 2; g.add(onda);
  const feixe = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.6, 40, 12, 1, true), new THREE.MeshBasicMaterial({ color: cor, transparent: true, opacity: 0.12, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide })); feixe.position.y = 20; g.add(feixe);
  const alvo = new THREE.Mesh(new THREE.SphereGeometry(5, 8, 6), new THREE.MeshBasicMaterial({ visible: false })); alvo.userData.sinal = s.id; g.add(alvo);
  g.userData = { obj, pisca, onda, feixe, alvo, fase: Math.random() * 6, rot: rnd(-0.3, 0.3) };
  C.farois.set(s.id, g);
  return g;
}

// ---------------------------------------------------------------------
// Câmera: arrastar (esquerdo) = mover, botão direito = girar, roda = zoom, WASD/setas, Q/E
function configurarCamera(C, canvas) {
  const cam = C.cam = { alvo: new V3(-4, 0, 0), alvoD: new V3(-4, 0, 0), dist: 70, distD: 62, yaw: 0, yawD: 0, pitch: 0.98, pitchD: 0.98 };
  const teclas = new Set();
  addEventListener('keydown', e => { if (e.target.tagName === 'INPUT') return; teclas.add(e.key.toLowerCase()); });
  addEventListener('keyup', e => teclas.delete(e.key.toLowerCase()));
  addEventListener('blur', () => teclas.clear());
  let arr = null;
  const ray = new THREE.Raycaster(), ndc = new THREE.Vector2();
  C.pegar = (x, y) => {
    ndc.set(x / innerWidth * 2 - 1, -(y / innerHeight) * 2 + 1); ray.setFromCamera(ndc, C.camera);
    const pessoas = []; (C.bonecos || []).forEach(b => b.visible && pessoas.push(...b.userData.pick));
    let h = ray.intersectObjects(pessoas, false)[0]; if (h) return { tipo: 'pessoa', id: h.object.userData.pessoa };
    h = ray.intersectObjects([...C.farois.values()].map(f => f.userData.alvo), false)[0]; if (h) return { tipo: 'sinal', id: h.object.userData.sinal };
    h = ray.intersectObjects(C.pisos, false)[0]; if (h) return h.object.userData.lote ? { tipo: 'lote', id: h.object.userData.lote } : { tipo: 'sala', id: h.object.userData.sala, ponto: h.point };
    return null;
  };
  canvas.addEventListener('contextmenu', e => e.preventDefault());
  // Toque com dois dedos: pinça = zoom, girar = rotação, mover junto = arrastar
  const dedos = new Map(); let gesto = null;
  const medir = () => { const [a, b] = [...dedos.values()]; return { d: Math.hypot(b.x - a.x, b.y - a.y), ang: Math.atan2(b.y - a.y, b.x - a.x), mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2 }; };
  canvas.addEventListener('pointerdown', e => {
    canvas.setPointerCapture(e.pointerId);
    if (e.pointerType === 'touch') { dedos.set(e.pointerId, { x: e.clientX, y: e.clientY }); if (dedos.size === 2) { gesto = medir(); if (arr) arr.mov = 99; } if (dedos.size > 1) return; }
    arr = { x: e.clientX, y: e.clientY, b: e.button, mov: 0 };
  });
  canvas.addEventListener('pointercancel', e => { dedos.delete(e.pointerId); if (dedos.size < 2) gesto = null; arr = null; });
  canvas.addEventListener('pointermove', e => {
    if (e.pointerType === 'touch' && dedos.has(e.pointerId)) {
      dedos.set(e.pointerId, { x: e.clientX, y: e.clientY });
      if (dedos.size === 2 && gesto) {
        const g = medir(), k = cam.dist * 0.0017, c = Math.cos(cam.yaw), s = Math.sin(cam.yaw), dx = g.mx - gesto.mx, dy = g.my - gesto.my;
        cam.distD = THREE.MathUtils.clamp(cam.distD * gesto.d / Math.max(20, g.d), 12, 220);
        let da = g.ang - gesto.ang; if (da > Math.PI) da -= Math.PI * 2; if (da < -Math.PI) da += Math.PI * 2; cam.yawD += da;
        cam.alvoD.x -= (dx * c + dy * s) * k; cam.alvoD.z -= (-dx * s + dy * c) * k;
        gesto = g; return;
      }
    }
    if (!arr) { C.aoPassar && C.aoPassar(e.clientX, e.clientY); return; }
    const dx = e.clientX - arr.x, dy = e.clientY - arr.y; arr.x = e.clientX; arr.y = e.clientY; arr.mov += Math.abs(dx) + Math.abs(dy);
    if (arr.b === 0 && !e.shiftKey) { const k = cam.dist * 0.0017, c = Math.cos(cam.yaw), s = Math.sin(cam.yaw); cam.alvoD.x -= (dx * c + dy * s) * k; cam.alvoD.z -= (-dx * s + dy * c) * k; }
    else { cam.yawD -= dx * 0.006; cam.pitchD = THREE.MathUtils.clamp(cam.pitchD + dy * 0.004, 0.45, 1.45); }
  });
  canvas.addEventListener('pointerup', e => { dedos.delete(e.pointerId); if (dedos.size < 2) gesto = null; if (dedos.size === 1) { arr = null; return; } if (arr && arr.mov < (e.pointerType === 'touch' ? 12 : 6) && arr.b === 0 && C.aoClicar) C.aoClicar(C.pegar(e.clientX, e.clientY)); arr = null; });
  canvas.addEventListener('wheel', e => { e.preventDefault(); cam.distD = THREE.MathUtils.clamp(cam.distD * (1 + Math.sign(e.deltaY) * 0.12), 12, 220); }, { passive: false });
  C.focar = (x, z, dist) => { cam.alvoD.set(x, 0, z); if (dist) cam.distD = dist; };
  C.atualizarCamera = (dt) => {
    const v = cam.distD * 0.9 * dt, c = Math.cos(cam.yaw), s = Math.sin(cam.yaw);
    let fx = 0, fz = 0; if (teclas.has('w') || teclas.has('arrowup')) fz -= 1; if (teclas.has('s') || teclas.has('arrowdown')) fz += 1; if (teclas.has('a') || teclas.has('arrowleft')) fx -= 1; if (teclas.has('d') || teclas.has('arrowright')) fx += 1;
    cam.alvoD.x += (fx * c + fz * s) * v; cam.alvoD.z += (-fx * s + fz * c) * v;
    if (teclas.has('q')) cam.yawD += dt * 1.4; if (teclas.has('e')) cam.yawD -= dt * 1.4;
    cam.alvoD.x = THREE.MathUtils.clamp(cam.alvoD.x, -140, 140); cam.alvoD.z = THREE.MathUtils.clamp(cam.alvoD.z, -140, 140);
    const k = 1 - Math.exp(-dt * 8);
    cam.alvo.lerp(cam.alvoD, k); cam.dist += (cam.distD - cam.dist) * k; cam.yaw += (cam.yawD - cam.yaw) * k; cam.pitch += (cam.pitchD - cam.pitch) * k;
    const cp = Math.cos(cam.pitch);
    C.camera.position.set(cam.alvo.x + Math.sin(cam.yaw) * cp * cam.dist, Math.sin(cam.pitch) * cam.dist, cam.alvo.z + Math.cos(cam.yaw) * cp * cam.dist);
    C.camera.lookAt(cam.alvo);
  };
}

// ---------------------------------------------------------------------
const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _e = new THREE.Euler(), _s = new V3(), _cA = new THREE.Color(), _cB = new THREE.Color(0xff2a3a);
function atualizarCena(C, dt, vis) {
  C.tempo += dt; const t = C.tempo;
  C.atualizarCamera(dt);
  for (const f of C.anim) f(dt, t, vis);
  // Iluminação: eficiência de energia, ciclo dia/noite e alerta vermelho
  const alerta = vis.alerta ? 0.5 + 0.5 * Math.sin(t * 5) : 0;
  for (const L of C.luzes) {
    if (!L.cor0) L.cor0 = L.l.color.clone();
    let f = (0.3 + 0.7 * vis.ef) * (L.sala === 'corredor' ? (vis.noite ? 0.6 : 1) : (vis.noite ? 0.55 : 1));
    if (vis.ef < 0.7 && Math.random() < 0.04) f *= 0.3; // tremulação por falta de energia
    L.l.intensity = L.base * f * (1 + alerta * 0.4);
    L.l.color.copy(L.cor0).lerp(_cB, alerta * 0.75);
  }
  C.hemi.intensity = 0.45 + (vis.noite ? -0.1 : 0);
  // Estrelas/planeta/poeira
  C.estrelas.rotation.y += dt * 0.002; C.planeta.rotation.y += dt * 0.01;
  const pp = C.poeira.geometry.attributes.position; for (let i = 0; i < pp.count; i++) { let x = pp.getX(i) - dt * 9; if (x < -120) x += 240; pp.setX(i, x); } pp.needsUpdate = true;
  for (const im of C.asteroides) { im.userData.dados.forEach((d, i) => { d.q.y += d.vr * dt; d.q.x += d.vr * dt * 0.5; _q.setFromEuler(d.q); _m.compose(d.p, _q, _s.setScalar(d.s)); im.setMatrixAt(i, _m); }); im.instanceMatrix.needsUpdate = true; }
  // Motores e luzes de navegação
  C.chamas.forEach((c, i) => { const f = 0.85 + Math.random() * 0.15; c.chama.scale.set(1, f, 1); c.chama.material.opacity = 0.25 + Math.random() * 0.12; c.b.material.opacity = 0.6 + Math.random() * 0.2; });
  C.piscas.forEach(p => { const u = ((t / p.per + p.fase) % 1); p.m.material.opacity = p.curto ? (u < 0.08 ? 1 : 0) : (u < 0.5 ? 1 : 0.05); });
  // Reator pulsa conforme a produção
  if (C.reator) { const r = C.reator, puls = 0.75 + 0.25 * Math.sin(t * (2 + vis.reatorTaxa * 4)); r.nucleo.material.emissiveIntensity = 1.2 + 2.2 * vis.reatorTaxa * puls; r.bri.material.opacity = 0.25 + 0.35 * puls * vis.reatorTaxa; r.luzN.intensity = 3 + 8 * vis.reatorTaxa * puls; r.aneis.forEach((a, i) => { a.rotation.x = Math.PI / 2 + Math.sin(t * 0.7 + i) * 0.5; a.rotation.y += dt * (0.4 + vis.reatorTaxa) * (i % 2 ? -1 : 1); }); }
  C.ventiladores.forEach(v => v.rotation.y += dt * (1 + vis.o2Taxa * 10));
  C.nucleos.forEach(n => { const p = 0.75 + 0.25 * Math.sin(t * (2 + vis.reatorTaxa * 4) + 1); n.material.emissiveIntensity = 1 + 2 * vis.reatorTaxa * p; });
  for (const id in C.obras) animarObra(C.obras[id], t, dt);
  // Plantas crescem e são colhidas em ciclo
  for (const im of C.plantas) { if (!im.parent.visible) continue; im.userData.dados.forEach((d, i) => { const cres = ((vis.crescimento + d.fase) % 1); const s = 0.25 + cres * 1.05; _e.set(0, d.fase * 6, 0); _q.setFromEuler(_e); _m.compose(_s.set(d.x, 0.62 + s * 0.12, d.z), _q, new V3(s, s * 1.2, s)); im.setMatrixAt(i, _m); }); im.instanceMatrix.needsUpdate = true; }
  // Caixas no depósito
  for (const L of C.listasCaixas) { const n = Math.round((vis.fracComida ?? 0.5) * L.porNivel * ((vis.niveis && vis.niveis[L.sala]) || 1)); L.caixas.forEach((c, i) => c.visible = i < n); }
  // Hangar: campo de força, faixas-guia e giroflex
  if (C.campo) { C.campo.material.uniforms.t.value = t; C.campo.material.uniforms.a.value = vis.lancando ? 0.35 : 1; }
  if (C.guias) C.guias.forEach((m, i) => { const k = Math.floor(i / 2); m.material.emissiveIntensity = vis.lancando ? (((t * 6 - k) % 8 + 8) % 8 < 1.5 ? 4 : 0.3) : 1.2; });
  if (C.giroflex) C.giroflex.forEach(gf => { gf.g.rotation.y += dt * 6; gf.fx.material.opacity = vis.lancando ? 0.9 : 0; });
  // Lançadeira: chamas dos motores
  const L = C.lancadeira.userData; L.fogo.forEach(f => { f.material.opacity = 0.15 + L.empuxo * (0.7 + Math.random() * 0.3); f.scale.setScalar(1.5 + L.empuxo * 3); }); L.luz.intensity = L.empuxo * 12;
  // Faróis no espaço
  for (const f of C.farois.values()) { const u = f.userData; u.obj.rotation.y += dt * u.rot; const k = ((t * 0.6 + u.fase) % 1); u.onda.scale.setScalar(2 + k * 16); u.onda.material.opacity = (1 - k) * 0.8; u.pisca.material.opacity = (t * 1.5 + u.fase) % 1 < 0.5 ? 1 : 0.2; u.feixe.material.opacity = u.sel ? 0.35 : 0.12; }
  if (C.qualidade === 'alto') C.composer.render(); else C.renderer.render(C.scene, C.camera);
}

// =====================================================================
// EXPANSÃO: alas laterais, lotes, obras e salas construídas
// =====================================================================
function construirAlas(C) {
  const g = new THREE.Group(); C.scene.add(g); C.alas = g;
  // Plataformas do casco das alas (norte e sul)
  const P = 2.4, BV = 0.4;
  for (const sg of [1, -1]) {
    const pts = [[-25.5, 13], [17, 13], [19.5, 15.5], [19.5, 26.8], [16.8, 29.2], [-22.8, 29.2], [-25.5, 26.5]];
    const sh = new THREE.Shape(); pts.forEach(([x, z], i) => i ? sh.lineTo(x, -z * sg) : sh.moveTo(x, -z * sg));
    const geo = escalarUV(new THREE.ExtrudeGeometry(sh, { depth: P, bevelEnabled: true, bevelThickness: BV, bevelSize: 0.7, bevelSegments: 2 }), 1 / 8, 1 / 8);
    const m = sombra(new THREE.Mesh(geo, MAT.casco)); m.rotation.x = -Math.PI / 2; m.position.y = -P - BV - 0.03; g.add(m);
    // vigas de ligação com o casco principal
    for (const x of [-20, -6, 8]) cx(g, MAT.metalEsc, 1.2, 1.6, 2.4, x, -2.4, sg * 13.4);
    const borda = new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts.slice(1).concat([pts[0]]).map(([x, z]) => new V3(x * 1.01, -0.3, z * sg * 1.01))), new THREE.LineBasicMaterial({ color: 0x4cc8ff, transparent: true, opacity: 0.45 }));
    g.add(borda);
  }
  // Passagens do corredor central até as alas
  for (const [zn, sg] of [['pn', 1], ['ps', -1]]) {
    const Z = ZONAS[zn], p = piso(g, Z.x0, Z.x1, Z.z0, Z.z1, 0x7f8da3); p.userData.sala = zn; C.pisos.push(p);
    for (const x of [Z.x0, Z.x1]) parede(g, sg > 0 ? 12 : -14, sg > 0 ? 14 : -12, x, 'z', [], 0x4cc8ff);
    const seta = textoPlano('▲ ALA ' + (sg > 0 ? 'NORTE' : 'SUL'), 5, 'rgba(120,210,255,0.3)'); seta.rotation.z = sg > 0 ? -Math.PI / 2 : Math.PI / 2; seta.position.set(X_PASSAGEM, 0.03, sg * 8); g.add(seta);
  }
  // Corredores externos das alas
  for (const [zn, sg] of [['cn', 1], ['cs', -1]]) {
    const Z = ZONAS[zn], p = piso(g, Z.x0, Z.x1, Z.z0, Z.z1, 0x7f8da3); p.userData.sala = zn; C.pisos.push(p);
    const portas = Object.values(LOTES).filter(l => l.zona === zn).map(l => [l.porta[0], 1.7]);
    const zInt = sg > 0 ? Z.z0 : Z.z1, zExt = sg > 0 ? Z.z1 : Z.z0;
    parede(g, Z.x0, Z.x1, zInt, 'x', [[X_PASSAGEM, 1.7]], 0x4cc8ff);
    parede(g, Z.x0, Z.x1, zExt, 'x', portas, 0x4cc8ff);
    parede(g, Z.z0, Z.z1, Z.x0, 'z', [], 0x4cc8ff); parede(g, Z.z0, Z.z1, Z.x1, 'z', [], 0x4cc8ff);
    cx(g, MAT.metalEsc, Z.x1 - Z.x0, 0.03, 0.4, (Z.x0 + Z.x1) / 2, 0.01, Z.eixo);
    for (let i = 0; i < 26; i++) { const m = new THREE.Mesh(GB, MAT.luzAzul); m.scale.set(0.2, 0.02, 0.08); m.position.set(Z.x0 + 0.8 + i * 1.5, 0.04, Z.eixo); g.add(m); }
    for (const x of [-14, 6]) { const l = new THREE.PointLight(0xbfe3ff, 10, 0, 2); l.position.set(x, 3.2, Z.eixo); g.add(l); C.luzes.push({ l, base: 10, sala: zn }); }
    const t = textoPlano('ALA DE EXPANSÃO ' + (sg > 0 ? 'NORTE' : 'SUL'), 8, 'rgba(120,210,255,0.22)'); t.position.set(-8, 0.03, Z.eixo); g.add(t);
  }
  // Lotes vazios: holograma, pilares e porta bloqueada
  for (const id in LOTES) {
    const L = LOTES[id], cxl = (L.x0 + L.x1) / 2, czl = (L.z0 + L.z1) / 2, gv = new THREE.Group(); g.add(gv);
    const chao = new THREE.Mesh(new THREE.PlaneGeometry(L.x1 - L.x0, L.z1 - L.z0), new THREE.MeshStandardMaterial({ color: 0x1b2a3a, roughness: 0.8, metalness: 0.4, transparent: true, opacity: 0.85 }));
    chao.rotation.x = -Math.PI / 2; chao.position.set(cxl, 0.012, czl); chao.receiveShadow = true; chao.userData.lote = id; gv.add(chao); C.pisos.push(chao);
    const pts = [[L.x0 + 0.2, L.z0 + 0.2], [L.x1 - 0.2, L.z0 + 0.2], [L.x1 - 0.2, L.z1 - 0.2], [L.x0 + 0.2, L.z1 - 0.2], [L.x0 + 0.2, L.z0 + 0.2]].map(([x, z]) => new V3(x, 0.05, z));
    const linha = new THREE.Line(new THREE.BufferGeometry().setFromPoints(pts), new THREE.LineDashedMaterial({ color: 0x5ce1ff, dashSize: 0.6, gapSize: 0.35, transparent: true, opacity: 0.9 })); linha.computeLineDistances(); gv.add(linha);
    for (let i = 1; i < 9; i++) { const a = new THREE.Mesh(GB, new THREE.MeshBasicMaterial({ color: 0x5ce1ff, transparent: true, opacity: 0.08 })); a.scale.set(L.x1 - L.x0 - 0.4, 0.01, 0.03); a.position.set(cxl, 0.03, L.z0 + i); gv.add(a); }
    for (const [x, z] of [[L.x0 + 0.3, L.z0 + 0.3], [L.x1 - 0.3, L.z0 + 0.3], [L.x1 - 0.3, L.z1 - 0.3], [L.x0 + 0.3, L.z1 - 0.3]]) { cx(gv, MAT.perigo, 0.3, 0.9, 0.3, x, 0, z); const b = esf(gv, MAT.luzLaranja, 0.1, x, 1.0, z); b.castShadow = false; }
    const txt = textoPlano('+ LOTE LIVRE', 6, 'rgba(92,225,255,0.55)'); txt.position.set(cxl, 0.04, czl); gv.add(txt);
    const bloq = new THREE.Group(); g.add(bloq);
    cx(bloq, MAT.metalEsc, 1.7, ALT, 0.18, L.porta[0], 0, L.porta[1]); cx(bloq, MAT.perigo, 1.7, 0.3, 0.2, L.porta[0], 0.7, L.porta[1]);
    C.lotes[id] = { vazio: gv, bloq, chao };
  }
}

// Holograma de obra sobre o lote
function mostrarObra(C, loteId, tipo) {
  const L = LOTES[loteId], cor = TIPOS_MODULO[tipo].cor, w = L.x1 - L.x0, d = L.z1 - L.z0, cxl = (L.x0 + L.x1) / 2, czl = (L.z0 + L.z1) / 2;
  const g = new THREE.Group(); g.position.set(cxl, 0, czl); C.scene.add(g);
  const caixa = new THREE.Mesh(new THREE.BoxGeometry(w - 0.2, ALT, d - 0.2), new THREE.MeshBasicMaterial({ color: cor, transparent: true, opacity: 0.07, depthWrite: false, blending: THREE.AdditiveBlending }));
  caixa.position.y = ALT / 2; g.add(caixa);
  const arestas = new THREE.LineSegments(new THREE.EdgesGeometry(caixa.geometry), new THREE.LineBasicMaterial({ color: cor, transparent: true, opacity: 0.8 })); arestas.position.y = ALT / 2; g.add(arestas);
  const plano = new THREE.Mesh(new THREE.PlaneGeometry(w - 0.3, d - 0.3), new THREE.MeshBasicMaterial({ color: cor, transparent: true, opacity: 0.25, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide })); plano.rotation.x = -Math.PI / 2; g.add(plano);
  // vigas sendo montadas (aparecem com o progresso)
  const vigas = [];
  for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2, x = Math.cos(a) * (w / 2 - 0.4), z = Math.sin(a) * (d / 2 - 0.4); const v = cx(g, MAT.metal, 0.18, ALT, 0.18, Math.max(-w / 2 + 0.3, Math.min(w / 2 - 0.3, x * 1.3)), 0, Math.max(-d / 2 + 0.3, Math.min(d / 2 - 0.3, z * 1.3))); v.visible = false; vigas.push(v); }
  // drones de construção com faíscas
  const drones = [];
  for (let i = 0; i < 3; i++) {
    const dr = new THREE.Group(); g.add(dr); cx(dr, std(0xf2c230, 0.4, 0.4), 0.5, 0.18, 0.5, 0, 0, 0); for (const [a, b] of [[-0.3, -0.3], [0.3, -0.3], [-0.3, 0.3], [0.3, 0.3]]) cl(dr, MAT.metalEsc, 0.14, 0.03, a, 0.18, b);
    const f = brilho(0xffd27a, 1.2, 1); f.position.y = -0.3; dr.add(f); drones.push({ dr, f, fase: i * 2.1 });
  }
  g.userData = { caixa, plano, vigas, drones, prog: 0, w, d };
  C.obras[loteId] = g;
  const lt = C.lotes[loteId]; lt.vazio.children.forEach(c => { if (c !== lt.chao) c.visible = false; });
}
function animarObra(g, t, dt) {
  const u = g.userData, p = u.prog;
  u.plano.position.y = (Math.sin(t * 1.5) * 0.5 + 0.5) * ALT * Math.max(0.15, p);
  u.caixa.material.opacity = 0.04 + 0.08 * p;
  u.vigas.forEach((v, i) => v.visible = i / u.vigas.length < p);
  u.drones.forEach((o, i) => { const a = t * 0.8 + o.fase; o.dr.position.set(Math.cos(a) * u.w * 0.3, 2.6 + Math.sin(t * 2 + i) * 0.3, Math.sin(a * 1.3) * u.d * 0.3); o.f.material.opacity = Math.random() < 0.5 ? 1 : 0.1; o.f.scale.setScalar(0.6 + Math.random()); });
}

function removerModulo(C, id, loteId) {
  const s = C.salas[id]; if (s) { C.scene.remove(s.grupo); delete C.salas[id]; }
  C.pisos = C.pisos.filter(p => p.userData.sala !== id);
  C.luzes = C.luzes.filter(l => l.sala !== id);
  for (const k of ['camas', 'assentos', 'leitosMed', 'plantas', 'listasCaixas', 'ventiladores', 'nucleos']) C[k] = C[k].filter(x => (x.sala ?? x.userData?.sala) !== id);
  C.anim = C.anim.filter(f => f.sala !== id);
  delete C.spots[id];
  if (C.obras[loteId]) { C.scene.remove(C.obras[loteId]); delete C.obras[loteId]; }
  const lt = C.lotes[loteId]; if (lt) { lt.vazio.visible = true; lt.vazio.children.forEach(c => c.visible = true); lt.bloq.visible = true; if (!C.pisos.includes(lt.chao)) C.pisos.push(lt.chao); }
}

// Constrói a sala de verdade num lote. d = { id, tipo, lote, nome, cor, x0, x1, z0, z1, norte }
function construirModulo(C, d) {
  if (C.obras[d.lote]) { C.scene.remove(C.obras[d.lote]); delete C.obras[d.lote]; }
  const lt = C.lotes[d.lote]; lt.vazio.visible = false; lt.bloq.visible = false; C.pisos = C.pisos.filter(p => p !== lt.chao);
  const g = new THREE.Group(); C.scene.add(g);
  const cxs = (d.x0 + d.x1) / 2, czs = (d.z0 + d.z1) / 2, w = d.x1 - d.x0, dd = d.z1 - d.z0;
  const tint = new THREE.Color(0xbfc6d0).lerp(new THREE.Color(d.cor), 0.2);
  const p = piso(g, d.x0, d.x1, d.z0, d.z1, tint); p.userData.sala = d.id; C.pisos.push(p);
  parede(g, d.x0, d.x1, d.norte ? d.z1 : d.z0, 'x', [], d.cor);
  parede(g, d.z0, d.z1, d.x0, 'z', [], d.cor); parede(g, d.z0, d.z1, d.x1, 'z', [], d.cor);
  const nome = textoPlano(d.nome, 6.5); nome.position.set(cxs, 0.03, d.norte ? d.z0 + 0.8 : d.z1 - 0.8); g.add(nome);
  const luz = new THREE.PointLight(new THREE.Color(0xfff4e6).lerp(new THREE.Color(d.cor), 0.35), 0, 0, 2); luz.position.set(cxs, 5.6, czs); g.add(luz);
  C.luzes.push({ l: luz, base: 16 + w * dd * 0.2, sala: d.id });
  const Lg = new THREE.Group(); Lg.position.set(cxs, 0, d.norte ? d.z0 : d.z1); Lg.rotation.y = d.norte ? 0 : Math.PI; g.add(Lg);
  const niveis = [new THREE.Group(), new THREE.Group(), new THREE.Group()]; niveis.forEach(n => Lg.add(n));
  C.salas[d.id] = { grupo: g, luz, niveis, piso: p };
  C.spots[d.id] = [];
  const toW = (lx, lz) => d.norte ? { x: cxs + lx, z: d.z0 + lz } : { x: cxs - lx, z: d.z1 - lz };
  const o = { C, N: niveis, d, toW, ry: (r) => d.norte ? r : r + Math.PI, cab: (c) => d.norte ? c : -c,
    spot: (lx, lz, r, extra = {}) => C.spots[d.id].push({ ...toW(lx, lz), ry: d.norte ? r : r + Math.PI, ...extra }),
    anim: (f) => { f.sala = d.id; C.anim.push(f); } };
  MODULOS[d.tipo](o);
}

// Móveis das salas construídas, em coordenadas locais: x de -4.5 a 4.5, z de 0 (porta) a 9 (fundo)
function prateleiraHidro(par, x, zc, len, sala, nivel, lista) {
  cx(par, MAT.metal, 1.1, 0.55, len, x, 0, zc); cx(par, MAT.solo, 1.0, 0.05, len - 0.1, x, 0.55, zc);
  for (const z of [zc - len / 2 + 0.1, zc, zc + len / 2 - 0.1]) { for (const sx of [-0.5, 0.5]) cx(par, MAT.metalEsc, 0.05, 1.55, 0.05, x + sx, 0, z); cx(par, MAT.metalEsc, 1.06, 0.05, 0.08, x, 1.55, z); }
  for (const sx of [-0.5, 0.5]) cx(par, MAT.metalEsc, 0.06, 0.06, len, x + sx, 1.55, zc);
  const luz = new THREE.Mesh(GB, emi(0xff4dd8, 3.2)); luz.scale.set(0.1, 0.05, len - 0.4); luz.position.set(x, 1.52, zc); par.add(luz);
  const n = Math.floor((len - 0.4) / 0.5) * 2, im = new THREE.InstancedMesh(new THREE.IcosahedronGeometry(0.21, 0), new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.8, flatShading: true }), n);
  im.castShadow = true; const cor = new THREE.Color(), dados = [];
  for (let i = 0; i < n; i++) { dados.push({ x: x + (i % 2 ? 0.24 : -0.24), z: zc - len / 2 + 0.4 + Math.floor(i / 2) * 0.5, fase: Math.random() }); cor.setHSL(rnd(0.24, 0.36), rnd(0.55, 0.8), rnd(0.35, 0.5)); if (Math.random() < 0.15) cor.setHSL(0.02, 0.8, 0.5); im.setColorAt(i, cor); }
  im.userData = { dados, nivel, sala }; par.add(im); lista.push(im);
}
function tanqueO2(par, x, z) { cl(par, std(0xdfe6ee, 0.3, 0.5), 0.42, 1.6, x, 0, z); esf(par, std(0xdfe6ee, 0.3, 0.5), 0.42, x, 1.6, z).scale.y = 0.5; cl(par, std(0x2f9bff, 0.4, 0.3), 0.43, 0.18, x, 0.9, z); cl(par, MAT.metalEsc, 0.08, 0.3, x, 1.7, z); }
function ventiladorChao(par, x, z, r = 1.2) {
  const ven = new THREE.Group(); ven.position.set(x, 0.02, z); par.add(ven);
  const aro = new THREE.Mesh(new THREE.TorusGeometry(r + 0.05, 0.12, 8, 40), MAT.metalEsc); aro.rotation.x = Math.PI / 2; aro.position.y = 0.08; ven.add(aro);
  const fundo = new THREE.Mesh(new THREE.CircleGeometry(r, 32), emi(0x5ce1ff, 1.2)); fundo.rotation.x = -Math.PI / 2; ven.add(fundo);
  const pas = new THREE.Group(); ven.add(pas); for (let i = 0; i < 6; i++) { const p = new THREE.Mesh(GB, MAT.metal); p.scale.set(r * 0.9, 0.04, 0.3); p.position.set(Math.cos(i * 1.047) * r * 0.45, 0.06, Math.sin(i * 1.047) * r * 0.45); p.rotation.y = -i * 1.047; p.rotation.x = 0.3; pas.add(p); }
  return pas;
}
function beliche(par, bx, zc, semente) {
  const cores = [0x3b5b92, 0x7a3b52, 0x3e7a5a, 0x8a6a2a, 0x4b4b6b, 0x2f6f7a, 0x7a4a2f];
  const g = new THREE.Group(); g.position.set(bx, 0, zc); par.add(g);
  for (const [px, pz] of [[-0.48, -0.98], [0.48, -0.98], [-0.48, 0.98], [0.48, 0.98]]) cx(g, MAT.metal, 0.07, 1.95, 0.07, px, 0, pz);
  for (const y of [0.35, 1.25]) { cx(g, MAT.metalEsc, 1.0, 0.08, 2.0, 0, y, 0); cx(g, MAT.colchao, 0.9, 0.12, 1.9, 0, y + 0.08, 0); cx(g, std(cores[(semente * 2 + (y > 1 ? 1 : 0)) % cores.length], 0.95, 0), 0.92, 0.06, 1.15, 0, y + 0.17, 0.35); cx(g, MAT.branco, 0.6, 0.1, 0.3, 0, y + 0.2, -0.75); }
  for (let j = 0; j < 4; j++) cx(g, MAT.metal, 0.05, 0.04, 0.3, 0.5, 0.5 + j * 0.3, 0.9);
  const lamp = new THREE.Mesh(GB, emi(0xffd9a0, 2)); lamp.scale.set(0.15, 0.05, 0.08); lamp.position.set(0, 1.9, -0.95); g.add(lamp);
}

const MODULOS = {
  hidro(o) {
    const { C, N, d } = o;
    [[-3.2, 0], [-1.1, 0], [1.1, 1], [3.2, 2]].forEach(([x, nv]) => prateleiraHidro(N[nv], x, 5.3, 6.2, d.id, nv, C.plantas));
    cd(N[0], MAT.metalClaro, 0.06, 8.6, 0, 1.62, 8.75, 'x');
    for (const x of [-2.15, 2.15]) for (const z of [3.3, 6.6]) o.spot(x, z, olhar(x < 0 ? -1 : 1, 0));
    o.spot(0, 4.5, olhar(-1, 0)); o.spot(-4.1, 4.8, olhar(1, 0)); o.spot(4.1, 4.8, olhar(-1, 0));
  },
  suporte(o) {
    const { C, N } = o;
    tanqueO2(N[0], 3.8, 3.0); tanqueO2(N[0], 3.8, 4.0); tanqueO2(N[1], 3.8, 5.0); tanqueO2(N[2], 3.8, 6.0); tanqueO2(N[2], 3.8, 7.0);
    const pas = ventiladorChao(N[0], 0, 6.6, 1.3); pas.sala = o.d.id; C.ventiladores.push(pas);
    for (const [z, par] of [[3.2, N[0]], [5.6, N[1]]]) { cx(par, MAT.metalClaro, 0.9, 1.5, 1.8, -3.9, 0, z); for (let i = 0; i < 4; i++) cx(par, MAT.luzVerde, 0.02, 0.05, 1.2, -3.44, 0.4 + i * 0.25, z); }
    cd(N[0], std(0x2f9bff, 0.4, 0.3), 0.08, 8.6, -4.3, 1.5, 4.5, 'z');
    o.spot(-2.9, 3.2, olhar(-1, 0)); o.spot(2.9, 3.5, olhar(1, 0)); o.spot(-2.9, 5.6, olhar(-1, 0)); o.spot(2.9, 6.0, olhar(1, 0));
  },
  reator(o) {
    const { C, N } = o, g = new THREE.Group(); g.position.set(0, 0, 5.4); N[0].add(g);
    const plat = sombra(new THREE.Mesh(escalarUV(new THREE.CylinderGeometry(1.7, 1.9, 0.25, 40), 5, 1), MAT.perigo)); plat.position.y = 0.12; g.add(plat);
    const vid = new THREE.Mesh(new THREE.CylinderGeometry(0.75, 0.75, 2.2, 32, 1, true), MAT.vidro); vid.position.y = 1.4; g.add(vid);
    cl(g, MAT.metal, 0.85, 0.2, 0, 2.5, 0);
    const nuc = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 2.0, 20), new THREE.MeshStandardMaterial({ color: 0x000000, emissive: 0xffa24d, emissiveIntensity: 3 })); nuc.position.y = 1.4; nuc.sala = o.d.id; g.add(nuc); C.nucleos.push(nuc);
    const b = brilho(0xffa24d, 3.5, 0.4); b.position.y = 1.4; g.add(b);
    const aneis = [0, 1].map(i => { const a = new THREE.Mesh(new THREE.TorusGeometry(1.05 + i * 0.18, 0.04, 8, 48), emi(0xff8a2a, 3)); a.position.y = 1.4; g.add(a); return a; });
    o.anim((dt, t) => aneis.forEach((a, i) => { a.rotation.x = Math.PI / 2 + Math.sin(t * 0.9 + i) * 0.6; a.rotation.y += dt * (i ? -0.7 : 0.7); }));
    for (const [x, z, par] of [[-3.9, 8.3, N[1]], [3.9, 8.3, N[1]], [-3.9, 2.6, N[2]], [3.9, 2.6, N[2]]]) { cl(par, MAT.metalEsc, 0.4, 1.7, x, 0, z); for (let k = 0; k < 4; k++) cl(par, MAT.luzLaranja, 0.42, 0.05, x, 0.3 + k * 0.38, z); }
    console_(N[0], -3.6, 5.4, Math.PI / 2, 0); console_(N[0], 3.6, 5.4, -Math.PI / 2, 2);
    o.spot(-2.8, 5.4, olhar(-1, 0)); o.spot(2.8, 5.4, olhar(1, 0)); o.spot(0, 2.7, olhar(0, 1));
  },
  dorm(o) {
    const { C, N, d } = o; let k = 0;
    for (const zc of [7.6, 4.6]) for (const bx of [-3.5, -1.5, 0.5, 2.5]) {
      const nv = k < 3 ? 0 : k < 6 ? 1 : 2; beliche(N[nv], bx, zc, k + d.x0);
      const w = o.toW(bx, zc);
      for (const y of [0.62, 1.52]) C.camas.push({ x: w.x, y, z: w.z, ap: o.toW(bx + 1, zc), nivel: nv, sala: d.id, cab: o.cab(-1) });
      k++;
    }
    for (const z of [2.0, 2.8]) cx(N[0], std(0x5d6b7e, 0.5, 0.5), 0.6, 1.5, 0.7, -4.1, 0, z);
    cx(N[1], std(0x3d2f5a, 1, 0), 2.6, 0.015, 1.0, 1.5, 0.01, 2.4);
  },
  deposito(o) {
    const { C, N, d } = o;
    for (const [par, x0] of [[N[0], -4.0], [N[1], 4.0]]) for (const z of [3.2, 5.6]) {
      for (const y of [0.05, 0.75, 1.45]) cx(par, MAT.metalEsc, 0.6, 0.05, 2.0, x0, y, z);
      for (const dz of [-0.95, 0.95]) cx(par, MAT.perigo, 0.06, 1.5, 0.06, x0, 0, z + dz);
      cx(par, std([0x7a6a3a, 0x3a5a7a, 0x8a3a2a][Math.abs(Math.round(z)) % 3], 0.8, 0.1), 0.45, 0.5, 1.5, x0, 0.1, z);
    }
    const caixas = [], mats = [std(0x6b7a3a, 0.8, 0.1), std(0xc8742a, 0.7, 0.1), std(0x8a929e, 0.5, 0.5)], faixa = emi(0x3dff7a, 1.5);
    for (let lvl = 0; lvl < 3; lvl++) for (let i = 0; i < 4; i++) for (let j = 0; j < 3; j++) {
      const c = new THREE.Group(); c.position.set(-1.6 + i * 1.05, lvl * 0.72, 3.4 + j * 1.6); c.rotation.y = rnd(-0.08, 0.08);
      cx(c, mats[(i * 7 + j * 3 + lvl) % 3], 0.9, 0.7, 0.9, 0, 0, 0); cx(c, faixa, 0.92, 0.05, 0.1, 0, 0.5, 0.42); cx(c, MAT.metalEsc, 0.94, 0.06, 0.94, 0, 0.66, 0);
      N[0].add(c); caixas.push(c);
    }
    caixas.sort((a, b) => a.position.y - b.position.y);
    C.listasCaixas.push({ caixas, sala: d.id, porNivel: 12 });
    cx(N[2], std(0xf2c230, 0.5, 0.3), 0.9, 0.5, 1.4, 3.2, 0, 8.0); cx(N[2], MAT.metalEsc, 0.1, 1.6, 1.0, 3.2, 0.5, 7.4);
  },
  enferm(o) {
    const { C, N, d } = o;
    const leito = (par, x, nv) => {
      cx(par, MAT.metal, 1.0, 0.55, 2.0, x, 0, 7.5); cx(par, MAT.branco, 0.9, 0.12, 1.9, x, 0.55, 7.5); cx(par, std(0x6fd6c0, 0.9, 0), 0.92, 0.05, 1.1, x, 0.66, 7.1); cx(par, MAT.branco, 0.6, 0.1, 0.3, x, 0.68, 8.2);
      const arco = new THREE.Mesh(new THREE.TorusGeometry(0.62, 0.05, 8, 32, Math.PI), emi(0x4dffb8, 2.6)); arco.position.set(x, 0.55, 7.5); par.add(arco);
      o.anim((dt, t) => { arco.position.z = 7.5 + Math.sin(t * 1.2 + x) * 0.75; });
      cl(par, MAT.metalEsc, 0.04, 1.5, x + 0.75, 0, 8.3); const mon = new THREE.Mesh(GB, MAT.tela[3]); mon.scale.set(0.45, 0.3, 0.04); mon.position.set(x + 0.75, 1.6, 8.25); par.add(mon);
      const w = o.toW(x, 7.5); C.leitosMed.push({ x: w.x, y: 0.75, z: w.z, ap: o.toW(x - 0.85, 6.6), nivel: nv, sala: d.id, cab: o.cab(1) });
      o.spot(x + 0.9, 6.0, olhar(-0.5, 1));
    };
    leito(N[0], -2.6, 0); leito(N[1], 0.6, 1);
    cx(N[0], MAT.branco, 0.6, 1.6, 2.0, 4.0, 0, 4.0); for (let i = 0; i < 3; i++) cx(N[0], emi(0x4dffb8, 1.5), 0.02, 0.05, 1.6, 3.68, 0.4 + i * 0.45, 4.0);
    cx(N[0], emi(0xff3344, 2.5), 0.5, 0.02, 0.15, 0, 0.02, 4.0); cx(N[0], emi(0xff3344, 2.5), 0.15, 0.02, 0.5, 0, 0.02, 4.0);
    cl(N[2], MAT.branco, 0.4, 0.9, 3.6, 0, 7.4); cl(N[2], MAT.luzVerde, 0.3, 0.04, 3.6, 0.9, 7.4);
  },
  oficina(o) {
    const { C, N } = o;
    const bancada = (par, x, z, ry, len = 2.4) => {
      const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = ry; par.add(g);
      cx(g, std(0x6b4a33, 0.7, 0.1), len, 0.08, 0.9, 0, 0.85, 0); for (const sx of [-len / 2 + 0.1, len / 2 - 0.1]) cx(g, MAT.metalEsc, 0.08, 0.85, 0.8, sx, 0, 0);
      cx(g, MAT.metalEsc, len, 1.0, 0.06, 0, 0.93, -0.42); for (let i = 0; i < 5; i++) cx(g, [MAT.metal, std(0xc8742a, 0.6, 0.3), MAT.luzAzul][i % 3], 0.05, 0.3, 0.03, -len / 2 + 0.3 + i * 0.4, 1.3, -0.38);
      for (let i = 0; i < 4; i++) cx(g, [MAT.metal, std(0xb83a2a, 0.5, 0.3), std(0xf2c230, 0.5, 0.3)][i % 3], rnd(0.15, 0.4), rnd(0.08, 0.25), rnd(0.15, 0.3), rnd(-len / 2 + 0.3, len / 2 - 0.3), 0.93, rnd(-0.2, 0.2));
      const f = brilho(0xffd27a, 0.9, 0); f.position.set(rnd(-0.6, 0.6), 1.05, 0); g.add(f);
      o.anim((dt, t) => { f.material.opacity = Math.sin(t * 3 + x) > 0.6 && Math.random() < 0.6 ? 1 : 0; });
    };
    bancada(N[0], -3.9, 4.5, Math.PI / 2); bancada(N[0], 3.9, 4.5, -Math.PI / 2); bancada(N[1], 0, 6.6, Math.PI, 2.8);
    // braço robótico
    const braco = new THREE.Group(); braco.position.set(0, 0, 8.2); N[0].add(braco);
    cl(braco, std(0xf2c230, 0.5, 0.3), 0.4, 0.3, 0, 0, 0);
    const b1 = new THREE.Group(); b1.position.y = 0.3; braco.add(b1); cx(b1, std(0xf2c230, 0.5, 0.3), 0.2, 1.1, 0.2, 0, 0, 0);
    const b2 = new THREE.Group(); b2.position.y = 1.1; b1.add(b2); cx(b2, MAT.metalClaro, 0.16, 0.9, 0.16, 0, 0, 0); const garra = esf(b2, MAT.luzLaranja, 0.1, 0, 0.95, 0);
    o.anim((dt, t) => { braco.rotation.y = Math.sin(t * 0.6) * 1.2; b1.rotation.x = -0.5 + Math.sin(t * 0.9) * 0.3; b2.rotation.x = -0.9 + Math.sin(t * 1.3) * 0.4; });
    // sucata
    for (let i = 0; i < 7; i++) cx(N[2], [MAT.metal, MAT.metalEsc, std(0x8a5a2a, 0.8, 0.3)][i % 3], rnd(0.3, 0.7), rnd(0.15, 0.5), rnd(0.3, 0.7), rnd(-3.8, -2.4), 0, rnd(7.4, 8.6), rnd(0, 3));
    o.spot(-3.0, 4.0, olhar(-1, 0)); o.spot(3.0, 4.0, olhar(1, 0)); o.spot(0, 5.6, olhar(0, 1)); o.spot(-3.0, 5.2, olhar(-1, 0));
  },
  lazer(o) {
    const { C, N } = o, sofa = std(0x6b3a8a, 0.9, 0), almof = std(0x8a5ab0, 0.9, 0);
    // sofá em L de frente para o telão
    cx(N[0], sofa, 3.6, 0.45, 0.9, -1.2, 0, 4.3); cx(N[0], sofa, 3.6, 0.6, 0.25, -1.2, 0.45, 3.95); for (let i = 0; i < 3; i++) cx(N[0], almof, 1.0, 0.15, 0.7, -2.4 + i * 1.2, 0.45, 4.4);
    cx(N[0], sofa, 0.9, 0.45, 2.0, -3.5, 0, 5.7); cx(N[0], sofa, 0.25, 0.6, 2.0, -3.85, 0.45, 5.7);
    const tv = new THREE.Mesh(GB, MAT.tela[1]); tv.scale.set(3.4, 1.4, 0.06); tv.position.set(-1.2, 1.2, 8.8); N[0].add(tv); cx(N[0], MAT.metalEsc, 3.6, 0.5, 0.5, -1.2, 0, 8.6);
    cx(N[0], std(0x2a2a3a, 0.9, 0), 3.2, 0.015, 2.2, -1.2, 0.01, 6.4); cl(N[0], MAT.madeira, 0.45, 0.4, -1.2, 0, 6.2);
    // mesa de sinuca (nível 2)
    const sn = new THREE.Group(); sn.position.set(2.4, 0, 4.4); sn.rotation.y = Math.PI / 2; N[1].add(sn);
    cx(sn, MAT.madeira, 2.2, 0.8, 1.2, 0, 0, 0); cx(sn, std(0x1f7a3a, 0.95, 0), 2.0, 0.03, 1.0, 0, 0.8, 0);
    for (let i = 0; i < 7; i++) esf(sn, std([0xffffff, 0xf2c230, 0xb83a2a, 0x2f5bd5, 0x111111, 0xff8a2a, 0x3dff7a][i], 0.3, 0.1), 0.05, rnd(-0.8, 0.8), 0.88, rnd(-0.4, 0.4));
    // fliperamas (nível 3)
    for (const z of [6.6, 7.8]) { cx(N[2], std(0x1a1a2e, 0.5, 0.3), 0.8, 1.7, 0.7, 3.9, 0, z); const t = new THREE.Mesh(GB, MAT.tela[(z * 10 | 0) % 4]); t.scale.set(0.05, 0.5, 0.55); t.position.set(3.53, 1.25, z); N[2].add(t); cx(N[2], emi(0xff7ad9, 3), 0.05, 0.1, 0.6, 3.53, 1.65, z); }
    for (const [x, z] of [[-4.0, 8.3], [4.0, 2.2]]) { cl(N[1], std(0xb5651d, 0.8, 0), 0.3, 0.5, x, 0, z); const f = esf(N[1], MAT.verde, 0.45, x, 0.9, z); f.scale.y = 0.6; }
    // lugares de descanso (para quem está de folga)
    for (const x of [-2.4, -1.2, 0]) o.spot(x, 4.35, olhar(0, 1), { sentar: true });
    o.spot(-3.45, 5.3, olhar(1, 0), { sentar: true }); o.spot(-3.45, 6.2, olhar(1, 0), { sentar: true }); o.spot(1.4, 3.2, olhar(1, 0.3)); o.spot(3.2, 5.8, olhar(-1, 0));
  },
};
