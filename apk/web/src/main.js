// Protótipo jogável do Fim do Mundo FORA do Roblox (APK/navegador), para testar a jogabilidade.
// Não é o jogo do Roblox: reescreve o essencial com os MESMOS modelos e números de roblox/src/shared (dados.json):
// cidade + texturas cartoon + reboco quebrado, aparência real de zumbis e jogador, 9 armas (7 de fogo + faca e machado),
// rolar, deitar, desmembramento, fome/sede, loot e itens, câmera de ombro com mira, interface no estilo quadrinho.
import * as THREE from 'three';
import { DADOS, montarCidade, mover, bate, raioMundo, solidos, criarCeu } from './mundo.js';
import { iniciarEfeitos, atualizarParticulas, faiscas, poeira, sangue, fioDoCano, clarao, destravarAudio, somTiro, somClique, somImpacto, somGemido, somDano,
  soltarPedaco, sangrarToco, atualizarPedacos, configPedacos } from './efeitos.js';
import { humanoide, armaMesh, itemMesh, caixasMesh, malhaLista, animar, animarZumbi, pontaDoCano, registrarVisual, trocarVisual, vestir, porte } from './entidades.js';
import { ler as lerAparencia, gravar as gravarAparencia, visualDe } from './aparencia.js';
import { abrirMenu, menuAberto } from './menu.js';
import { iniciarHud, hudBarras, hudMunicao, hudArmas, hudInventario, hudAcao, aviso, hudMira, hudMorte, hudPlacar, hudBotao, hudEquip, hudPegar, hudEspacos, icone } from './hud.js';

const C = DADOS.config, C2 = DADOS.config2, C3 = DADOS.config3;
const $ = id => document.getElementById(id);
const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
const rnd = (a, b) => a + Math.random() * (b - a);
const V3 = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
let relogio = 0;
configPedacos(C2.DESMEMBRAR_PEDACO_DURA, 60);

// ===================== render, céu, luz, qualidade =====================
const renderer = new THREE.WebGLRenderer({ canvas: $('tela'), antialias: false, powerPreference: 'high-performance' });
renderer.outputColorSpace = THREE.LinearSRGBColorSpace;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(70, 1, .1, 900);
const hemi = new THREE.HemisphereLight(0xeef2f6, 0x8a7b64, 1.15);
const sol = new THREE.DirectionalLight(0xfff0d0, 1.05);
sol.shadow.mapSize.set(1024, 1024);
Object.assign(sol.shadow.camera, { left: -55, right: 55, top: 55, bottom: -55, near: 1, far: 260 });
sol.shadow.bias = -.0008;
scene.add(hemi, sol, sol.target);
const lanterna = new THREE.SpotLight(0xfff0d0, 0, 90, .55, .35, 1); scene.add(lanterna, lanterna.target);
const ceu = criarCeu(scene);
let noite = false, escuro = 0, lanternaLigada = false, qualidade = 1;
const QUAL = [{ nome: 'BAIXO', pr: 1, sombra: false }, { nome: 'MÉDIO', pr: 1.5, sombra: false }, { nome: 'ALTO', pr: 2, sombra: true }];
const cor = (a, b, k) => new THREE.Color(a).lerp(new THREE.Color(b), k);
function clima() { // escuro: 0 dia, 1 noite (o ciclo passa por todos os valores no pôr e no nascer do sol)
  const k = escuro, tarde = 1 - Math.abs(k - .5) * 2; // laranja no meio da transição
  const horiz = cor(0xc9b79a, 0x141c28, k).lerp(new THREE.Color(0xd08a50), tarde * .45), topo = cor(0x7f98ad, 0x05070d, k);
  scene.background = horiz;
  scene.fog = new THREE.Fog(horiz, 110 - 80 * k, 420 - 270 * k);
  ceu.material.uniforms.topo.value.copy(topo); ceu.material.uniforms.horizonte.value.copy(horiz);
  ceu.material.uniforms.corSol.value.copy(cor(0xffe2a8, 0x222a38, k));
  hemi.intensity = 1.15 - .97 * k; sol.intensity = 1.05 - .98 * k;
  lanterna.intensity = lanternaLigada ? 3.4 : 0;
  hudBotao('bNoite', false); hudBotao('bLanterna', lanternaLigada);
  const bn = $('bNoite'); if (bn) bn.textContent = noite ? 'PULAR P/ DIA' : 'PULAR P/ NOITE';
}
function aplicarQualidade() {
  const q = QUAL[qualidade];
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, q.pr));
  renderer.shadowMap.enabled = q.sombra; sol.castShadow = q.sombra;
  scene.traverse(o => { if (o.material) o.material.needsUpdate = true; });
  $('bQualidade').textContent = 'GRÁF. ' + q.nome;
  ajustar();
}
iniciarEfeitos(scene);
const nGrupos = montarCidade(scene);
iniciarHud(); setTimeout(() => document.getElementById("dica")?.classList.add("some"), 12000);
clima();
const tracadores = [];
const geoCubo = new THREE.BoxGeometry(1, 1, 1);

// ===================== jogador =====================
const J = { pos: V3(), yaw: 0, pitch: .1, recoil: 0, vida: 100, fome: 80, sede: 70, folego: 100, cansado: false, vel: 0, fase: 0, correr: 0, vy: 0, noChao: true,
  deitado: false, deitadoF: 0, rolo: -1, roloDir: V3(), proxRolo: 0, morto: false, arma: 'pistola', coice: 0, calor: 0, proxFio: 0, mortes: 0,
  mirando: false, ombro: 1, pouso: 0, golpe: -1, golpePend: null, acao: null,
  armado: true, granadas: 0, infec: 0, proxTosse: 0, inc: 0, lad: 0, vF: 0, vL: 0, aF: 0, aL: 0, giro: 0, yawAnt: 0, resp: 0, pousoEm: -9, pousoForca: 0, lancar: -1, proxGranada: 0 };
const inv = { comida: 1, barra: 0, maca: 0, bolacha: 0, agua: 1, bandagem: 1, kit: 0 };
let apar = lerAparencia();
registrarVisual('jogador', visualDe(apar));
const corpoJ = humanoide('jogador', 1);
corpoJ.raiz.traverse(o => { if (o.isMesh) o.castShadow = true; });
scene.add(corpoJ.raiz);
const armaIds = Object.keys(DADOS.armas);
const estado = {}; for (const id of armaIds) estado[id] = { mag: DADOS.armas[id].capacidade, recarga: 0, prox: 0, combo: 0, ultimo: -9 };
const malhasArma = {};
// ===================== equipamento e porte das armas (Porte.luau / PorteModelo) =====================
let modo = localStorage.getItem('fimdomundo_modo') || 'completo';
const EQ = { colete: 0, capacete: 0, mochila: false, cinto: false, roupas: {} };
const tenho = new Set(); let presa = null;
const NOME_ANCORA = { cinto: 'cinto com suspensório', colete: 'colete', mochila: 'mochila' };
function ancoraDe(tipo) { for (const a of (DADOS.porte.armas[tipo] || {}).ancoras || []) if (a === 'sempre' || (a === 'colete' ? EQ.colete > 0 : EQ[a])) return a; return null; }
const precisa = t => ((DADOS.porte.armas[t] || {}).ancoras || []).map(a => NOME_ANCORA[a] || a).join(' ou ');
const listaArmas = () => presa ? [presa] : armaIds.filter(id => tenho.has(id));
function atualizarCorpo(noMenu) {
  vestir(corpoJ, { roupas: EQ.roupas, colete: EQ.colete > 0, capacete: EQ.capacete > 0 && !noMenu, mochila: EQ.mochila, cinto: EQ.cinto, largura: apar.sexo === 'f' ? 3 : 4 });
  const presas = {}; for (const t of tenho) { if (t === presa) continue; const a = ancoraDe(t); if (a) presas[t] = a; }
  porte(corpoJ, presas, EQ.colete > 0, J.armado ? J.arma : null);
  corpoJ.raiz.traverse(o => { if (o.isMesh) o.castShadow = true; });
  hudArmas(listaArmas(), J.armado ? J.arma : null); hudEspacos(espacosUsados(), espacosTotal());
}
// perdeu equipamento: o que não tem mais onde ficar vai para a mão (se livre) ou cai no chão
function reacomodar() {
  if (presa && ancoraDe(presa)) presa = null;
  for (const t of [...tenho]) {
    if (t === presa || ancoraDe(t)) continue;
    if (!presa) { presa = t; aviso(DADOS.armas[t].nome.toUpperCase() + ' PRESA NA MÃO'); trocarArma(t, true); }
    else { tenho.delete(t); soltarNoChao({ tipo: 'arma', id: t }, J.pos); aviso(DADOS.armas[t].nome.toUpperCase() + ' CAIU NO CHÃO'); }
  }
  atualizarCorpo();
}
function guardar() {
  if (J.morto || J.acao) return;
  if (!J.armado) return trocarArma(J.arma);
  if (presa) return aviso('SEM ONDE GUARDAR: PRECISA DE ' + precisa(presa).toUpperCase());
  J.armado = false; J.golpe = -1; J.golpePend = null; estado[J.arma].recarga = 0;
  if (corpoJ.arma && corpoJ.arma.parent) corpoJ.arma.parent.remove(corpoJ.arma);
  corpoJ.arma = null; somClique(); atualizarCorpo(); hudBotao('bGuardar', true); $('bGuardar').textContent = 'SACAR';
}
function trocarArma(id, forcar) {
  if (!DADOS.armas[id] || J.morto || (J.acao && !forcar)) return;
  if (!tenho.has(id)) return;
  if (presa && id !== presa) return aviso('MÃO PRESA: ACHE ' + precisa(presa).toUpperCase());
  J.armado = true; hudBotao('bGuardar', false); $('bGuardar').textContent = 'GUARDAR';
  if (corpoJ.arma && corpoJ.arma.parent) corpoJ.arma.parent.remove(corpoJ.arma);
  J.arma = id; estado[id].recarga = 0; J.golpe = -1; J.golpePend = null;
  malhasArma[id] = malhasArma[id] || armaMesh(id);
  corpoJ.arma = malhasArma[id]; corpoJ.mira.add(corpoJ.arma);
  hudMunicao(DADOS.armas[id], estado[id]);
  somClique(); atualizarCorpo();
}
// o que cada modo dá ao nascer
function equiparInicio() {
  tenho.clear(); presa = null;
  Object.assign(EQ, { colete: 0, capacete: 0, mochila: false, cinto: false, roupas: {} });
  for (const k in inv) inv[k] = 0;
  if (modo === 'completo') {
    for (const id of armaIds) tenho.add(id);
    Object.assign(EQ, { colete: C3.COLETE_DURABILIDADE, capacete: C3.CAPACETE_DURABILIDADE, mochila: true, cinto: true });
    J.granadas = C3.GRANADA_CAPACIDADE; Object.assign(inv, { comida: 2, barra: 1, agua: 2, bandagem: 2, kit: 1 });
    J.arma = 'pistola';
  } else {
    tenho.add('faca'); J.granadas = 0; inv.bandagem = 1; inv.comida = 1; J.arma = 'faca';
  }
  J.infec = 0;
  trocarArma(J.arma, true); hudInventario(inv); hudGranada();
}
function hudGranada() { const q = $('bGranada').querySelector('.qtd'); q.textContent = J.granadas; $('bGranada').classList.toggle('sem', J.granadas <= 0); }
// espaços do inventário (Inventario.luau): base + mochila + cinto + bolsos das roupas; cada pilha ocupa um
function espacosTotal() { let n = C3.INVENTARIO_ESPACOS + (EQ.mochila ? C3.MOCHILA_ESPACOS : 0) + (EQ.cinto ? C3.CINTO_ESPACOS : 0); for (const l in EQ.roupas) n += DADOS.roupas[EQ.roupas[l]].bolsos; return n; }
function espacosUsados(extraId) { let n = 0; for (const k in inv) n += Math.ceil((inv[k] + (k === extraId ? 1 : 0)) / (DADOS.itens[k].pilha || 1)); return n; }
function posicaoInicial() {
  for (const [x, z] of [[0, 0], [-12, 5], [10, 0], [-40, 20], [0, 30], [20, -20]]) if (!bate(x, z, 2)) { J.pos.set(x, 0, z); return; }
}
posicaoInicial();
const ehMelee = () => !!DADOS.armas[J.arma].melee;

// ===================== zumbis =====================
const zumbis = [];
const MEMBROS = ['Head', 'Left Arm', 'Right Arm', 'Left Leg', 'Right Leg'];
function sortearTipo() { let r = Math.random(); for (const [id, c] of DADOS.sorteio) { r -= c; if (r <= 0) return id; } return DADOS.sorteio[0][0]; }
function criarZumbi(perto) {
  const tipoId = sortearTipo(), t = DADOS.zumbis[tipoId];
  let x = 0, z = 0, ok = false;
  for (let i = 0; i < 40 && !ok; i++) {
    const a = Math.random() * 6.28, d = perto ? rnd(45, 80) : rnd(60, 200);
    x = J.pos.x + Math.cos(a) * d; z = J.pos.z + Math.sin(a) * d;
    ok = x > -250 && x < 250 && z > -320 && z < 320 && !bate(x, z, 2 * t.escala);
  }
  if (!ok) return null;
  const h = humanoide(tipoId, t.escala);
  h.raiz.rotation.order = 'YXZ';
  h.raiz.traverse(o => { if (o.isMesh) o.castShadow = true; });
  scene.add(h.raiz);
  const zb = { h, t, tipoId, pos: V3(x, 0, z), hp: t.vida, morto: false, fase: Math.random() * 6, irritado: 0, rumo: Math.random() * 6.28, troca: 0, atk: 0, preso: 0, lado: 1, pre: 0,
    gemido: rnd(3, 9), sem: {}, vidaMembro: { Head: t.vida * C2.DESMEMBRAR_CABECA, 'Left Arm': t.vida * C2.DESMEMBRAR_BRACO, 'Right Arm': t.vida * C2.DESMEMBRAR_BRACO,
      'Left Leg': t.vida * C2.DESMEMBRAR_PERNA, 'Right Leg': t.vida * C2.DESMEMBRAR_PERNA }, rastejando: false, fatorVel: 1, fatorDano: 1, golpe: 0, vel: 0, correndo: false };
  for (const m of Object.values(h.membros)) m.userData.zumbi = zb;
  h.raiz.position.copy(zb.pos);
  zumbis.push(zb);
  return zb;
}
function povoar() { const vivos = zumbis.filter(z => !z.morto).length, max = maxZumbis(); for (let i = vivos; i < max; i++) { const z = criarZumbi(i < 4 || i >= C.ZUMBIS_MAX); if (z && i >= C.ZUMBIS_MAX) z.irritado = relogio + 40; } } // à noite: horda que já vem atrás de você
// onde fica a junta (o toco) de um membro agora
function juntaDe(h, parte) {
  const v = V3();
  if (parte === 'Head') return h.corpo.localToWorld(V3(0, 2, 0));
  const g = { 'Right Arm': h.armD, 'Left Arm': h.armE, 'Right Leg': h.legD, 'Left Leg': h.legE }[parte];
  return g ? g.getWorldPosition(v) : h.corpo.getWorldPosition(v);
}
// arranca o membro (Systems/Desmembramento): a cópia voa, o original some, sangue e toco pingando
function arrancar(h, sem, parte, dir, forca, vivo) {
  if (sem[parte] || !h.membros[parte]) return false;
  sem[parte] = true;
  const m = h.membros[parte];
  const d = dir.lengthSq() > 1e-4 ? dir.clone().setY(0).normalize() : V3(rnd(-1, 1), 0, rnd(-1, 1)).normalize();
  const pos = juntaDe(h, parte);
  soltarPedaco(m, d.clone().multiplyScalar(forca).add(V3(rnd(-3, 3), forca * .5 + 6, rnd(-3, 3))), V3(rnd(-9, 9), rnd(-9, 9), rnd(-9, 9)));
  m.visible = false;
  sangue(pos, d, 14); somImpacto(true);
  sangrarToco(() => (vivo() ? juntaDe(h, parte) : null));
  return true;
}
function arrancarZumbi(z, parte, dir, forca) {
  if (!arrancar(z.h, z.sem, parte, dir, forca, () => !z.morto)) return;
  const pernas = (z.sem['Left Leg'] ? 1 : 0) + (z.sem['Right Leg'] ? 1 : 0), bracos = (z.sem['Left Arm'] ? 1 : 0) + (z.sem['Right Arm'] ? 1 : 0);
  z.rastejando = pernas > 0;
  z.fatorVel = pernas === 0 ? 1 : pernas === 1 ? C2.DESMEMBRAR_VEL_UMA_PERNA : C2.DESMEMBRAR_VEL_SEM_PERNAS;
  z.fatorDano = 1 - C2.DESMEMBRAR_DANO_POR_BRACO * bracos;
  if (parte === 'Head') matarZumbi(z, dir);
}
// morreu: desmonta em blocos voando (como Zumbis.desmontar)
function matarZumbi(z, dir) {
  if (z.morto) return;
  z.morto = true; J.mortes++; hudPlacar(J.mortes);
  const emp = dir.lengthSq() > 1e-4 ? dir.clone().setY(0).normalize().multiplyScalar(8) : V3();
  for (const [parte, m] of Object.entries(z.h.membros)) {
    if (!m.visible) continue;
    soltarPedaco(m, V3(rnd(-1, 1), rnd(.5, 1.5), rnd(-1, 1)).multiplyScalar(12).add(emp), V3(rnd(-6, 6), rnd(-6, 6), rnd(-6, 6)));
  }
  scene.remove(z.h.raiz);
  sangue(z.pos.clone().setY(3 * z.t.escala), dir, 8);
}
function passoZumbis(dt, agora) {
  for (let i = zumbis.length - 1; i >= 0; i--) {
    const z = zumbis[i], h = z.h;
    if (z.morto) { zumbis.splice(i, 1); continue; }
    const dx = J.pos.x - z.pos.x, dz = J.pos.z - z.pos.z, d = Math.hypot(dx, dz);
    let faro = z.irritado > agora ? C.ZUMBIS_FARO_IRRITADO : C.ZUMBIS_FARO;
    if (J.deitadoF > .5 && z.irritado <= agora) faro *= C.DEITADO_FARO;
    let vx = 0, vz = 0, sp = 0;
    z.correndo = false;
    if (!J.morto && d < faro) { vx = dx / d; vz = dz / d; sp = d > 2.4 * z.t.escala ? z.t.vel : 0; z.correndo = true; }
    else {
      if (agora > z.troca) { z.rumo = Math.random() * 6.28; z.troca = agora + rnd(2, 5); z.para = Math.random() < .3; }
      vx = Math.sin(z.rumo); vz = Math.cos(z.rumo); sp = z.para ? 0 : z.t.vel * .45;
    }
    sp *= z.fatorVel;
    if (z.preso > 0) { z.preso -= dt; const a = Math.atan2(vx, vz) + z.lado * 1.2; vx = Math.sin(a); vz = Math.cos(a); }
    const ax = z.pos.x, az = z.pos.z;
    mover(z.pos, vx * sp * dt, vz * sp * dt, 1.1 * z.t.escala);
    const andou = Math.hypot(z.pos.x - ax, z.pos.z - az);
    if (sp > 0 && andou < sp * dt * .25) { z.pre += dt; if (z.pre > .5) { z.preso = 1; z.lado = Math.random() < .5 ? -1 : 1; z.pre = 0; } } else z.pre = 0;
    for (const o of zumbis) {
      if (o === z || o.morto) continue;
      const ex = z.pos.x - o.pos.x, ez = z.pos.z - o.pos.z, de = Math.hypot(ex, ez);
      if (de > 0 && de < 2.2) mover(z.pos, ex / de * 6 * dt, ez / de * 6 * dt, 1.1);
    }
    z.vel = sp; z.golpe = Math.max(0, z.golpe - dt * 3);
    h.raiz.position.set(z.pos.x, 0, z.pos.z);
    h.raiz.rotation.y = Math.atan2(dx, dz);
    animarZumbi(h, z, andou, dt);
    if (!J.morto && d < C.ZUMBIS_ALCANCE_ATAQUE + z.t.escala && agora > z.atk) {
      z.atk = agora + C.ZUMBIS_INTERVALO_ATAQUE; z.golpe = 1;
      const invenc = J.rolo >= C.ROLAR_INVENCIVEL[0] && J.rolo <= C.ROLAR_INVENCIVEL[1];
      if (!invenc) danoJogador(z.t.dano * z.fatorDano, V3(dx, 0, dz).negate());
    }
    z.gemido -= dt;
    if (z.gemido < 0) { z.gemido = rnd(5, 12); if (d < 50) somGemido(); }
  }
  povoar();
}
const semJ = {};
// colete e capacete seguram parte do dano até quebrar (Coletes.segurar)
function segurar(k, dano, tipo) {
  const K = k.toUpperCase(), resto = EQ[k], fator = (C3[K + '_ABSORVE'] || {})[tipo] || 0;
  if (resto <= 0 || fator <= 0 || dano <= 0) return 0;
  const desg = (C3[K + '_DESGASTE'] || {})[tipo] || 1, seg = Math.min(dano * fator, resto / desg);
  EQ[k] = resto - seg * desg;
  if (EQ[k] <= .5) { EQ[k] = 0; aviso((k === 'colete' ? 'O COLETE' : 'O CAPACETE') + ' QUEBROU'); somImpacto(false); reacomodar(); }
  return seg;
}
const defesaRoupa = () => { let d = 0; for (const l in EQ.roupas) d += DADOS.roupas[EQ.roupas[l]].defesa; return Math.min(.6, d); };
function danoJogador(n, dir, tipo = 'mordida', parte = null) {
  if (J.morto) return;
  if (tipo === 'mordida' || tipo === 'corte') n *= 1 - defesaRoupa();
  let seg = 0;
  if (tipo === 'bala') seg = parte === 'Head' ? segurar('capacete', n, tipo) : (!parte || parte === 'Torso') ? segurar('colete', n, tipo) : 0;
  else { seg = segurar('colete', n, tipo); seg += segurar('capacete', n - seg, tipo); }
  n -= seg;
  // infecção (Infeccao.luau): mordida que passou do colete pode infectar; já infectado, piora
  if (tipo === 'mordida' && n >= C3.INFECCAO_MINIMO) {
    if (J.infec > 0) J.infec = Math.min(100, J.infec + C3.INFECCAO_MORDIDA);
    else if (Math.random() < C3.INFECCAO_CHANCE) { J.infec = 1; aviso('VOCÊ FOI INFECTADO'); }
  }
  J.vida = Math.max(0, J.vida - n); somDano(); $('dano').style.opacity = 1;
  if (J.acao) { J.acao = null; hudAcao(null); } // mordido: para de comer/curar
  if (J.vida <= 0) { // golpe que mata: um braço sai (Desmembramento.ferir, jogador)
    J.morto = true;
    if (J.infec > 0) setTimeout(() => { const z = criarZumbi(true); if (z) { z.pos.copy(J.pos); z.irritado = relogio + 30; } }, 2500); // levanta como zumbi
    arrancar(corpoJ, semJ, Math.random() < .5 ? 'Left Arm' : 'Right Arm', dir.clone().negate(), 10, () => false);
    hudMorte(true);
  }
}

// ===================== loot (mesmos pontos do CidadeModelo): itens, armas, equipamentos, roupas, granadas =====================
const loot = [];
const sorteia = l => l[Math.floor(Math.random() * l.length)];
function sortearItem() { const ids = Object.keys(DADOS.itens); let tot = 0; for (const id of ids) tot += DADOS.itens[id].peso; let r = Math.random() * tot; for (const id of ids) { r -= DADOS.itens[id].peso; if (r <= 0) return id; } return ids[0]; }
function sortearLoot() {
  const r = Math.random();
  if (r < .56) return { tipo: 'item', id: sortearItem() };
  if (r < .70) return { tipo: 'arma', id: sorteia(armaIds.filter(i => i !== 'faca')) };
  if (r < .81) return { tipo: 'equip', id: sorteia(['colete', 'capacete', 'mochila', 'cinto']) };
  if (r < .95) return { tipo: 'roupa', id: sorteia(Object.keys(DADOS.roupas)) };
  return { tipo: 'granada', id: 'granada' };
}
const NOME_EQUIP = { colete: 'Colete balístico', capacete: 'Capacete', mochila: 'Mochila', cinto: 'Cinto com suspensório' };
const nomeLoot = o => o.tipo === 'item' ? DADOS.itens[o.id].nome : o.tipo === 'arma' ? DADOS.armas[o.id].nome : o.tipo === 'equip' ? NOME_EQUIP[o.id] : o.tipo === 'roupa' ? DADOS.roupas[o.id].nome : 'Granada';
function malhaLoot(o) {
  if (o.tipo === 'item') return itemMesh(o.id);
  const g = new THREE.Group();
  if (o.tipo === 'arma') { const m = armaMesh(o.id); m.rotation.set(0, 0, Math.PI / 2); m.position.y = .25; g.add(m); }
  else if (o.tipo === 'equip') { const m = malhaLista(DADOS.equip[o.id]); if (o.id === 'capacete') m.position.y = .2; else { m.rotation.x = -Math.PI / 2; m.position.y = .45; } g.add(m); }
  else if (o.tipo === 'roupa') { const r = DADOS.roupas[o.id].w4, p = r.Torso || r['Right Leg'] || Object.values(r)[0]; const m = malhaLista(p); m.rotation.x = -Math.PI / 2; m.position.y = .3; g.add(m); }
  else { const m = caixasMesh(DADOS.granada.cx); m.scale.setScalar(2); g.add(m); }
  return g;
}
function soltarItem(p, o, unico) {
  const m = malhaLoot(o); m.position.set(p[0], Math.max(p[1], 0), p[2]); m.rotation.y = Math.random() * 6.28;
  scene.add(m);
  return { ...o, m, ponto: p, volta: 0, unico };
}
function soltarNoChao(o, pos) { loot.push(soltarItem([pos.x + rnd(-1.5, 1.5), 0, pos.z + rnd(-1.5, 1.5)], o, true)); }
for (const p of DADOS.loot) loot.push(soltarItem(p, sortearLoot()));
let pertoDe = null;
function tirarDoChao(l, agora) { scene.remove(l.m); l.m = null; l.volta = agora + 90; }
function passoLoot(dt, agora) {
  pertoDe = null; let dMin = 4.2;
  for (const l of loot) {
    if (!l.m) { if (!l.unico && agora > l.volta) { const n = soltarItem(l.ponto, sortearLoot()); Object.assign(l, n); } continue; }
    l.m.rotation.y += dt * .8;
    if (J.morto) continue;
    const d = Math.hypot(l.m.position.x - J.pos.x, l.m.position.z - J.pos.z);
    if (l.tipo === 'item' && d < 3.2) { // itens: pega sozinho, se couber
      if (espacosUsados(l.id) > espacosTotal()) { if (agora > (l.avisou || 0)) { aviso('INVENTÁRIO CHEIO'); l.avisou = agora + 3; } continue; }
      inv[l.id]++; aviso('+1 ' + DADOS.itens[l.id].nome.toUpperCase()); somClique();
      tirarDoChao(l, agora); hudInventario(inv); hudEspacos(espacosUsados(), espacosTotal());
    } else if (l.tipo !== 'item' && d < dMin) { dMin = d; pertoDe = l; }
  }
  hudPegar(pertoDe && !menuAberto() ? 'PEGAR ' + nomeLoot(pertoDe).toUpperCase() : null);
}
// armas, equipamentos, roupas e granadas: botão PEGAR (as regras do Porte/Coletes/Mochilas/Roupas)
function pegar() {
  const l = pertoDe; if (!l || !l.m || J.morto) return;
  if (l.tipo === 'arma') {
    if (tenho.has(l.id)) return aviso('VOCÊ JÁ TEM ' + DADOS.armas[l.id].nome.toUpperCase());
    const a = ancoraDe(l.id);
    if (a) { tenho.add(l.id); aviso('+ ' + DADOS.armas[l.id].nome.toUpperCase() + (a !== 'sempre' ? ' (' + NOME_ANCORA[a].toUpperCase() + ')' : '')); }
    else if (presa) return aviso('MÃO OCUPADA: PRECISA DE ' + precisa(l.id).toUpperCase());
    else { tenho.add(l.id); presa = l.id; aviso('SEM ONDE GUARDAR: PRESA NA MÃO'); trocarArma(l.id, true); }
  } else if (l.tipo === 'equip') {
    const k = l.id;
    if (k === 'colete' || k === 'capacete') { if (EQ[k] > 0) return aviso('JÁ ESTÁ USANDO ' + NOME_EQUIP[k].toUpperCase()); EQ[k] = C3[k.toUpperCase() + '_DURABILIDADE']; }
    else { if (EQ[k]) return aviso('JÁ ESTÁ USANDO ' + NOME_EQUIP[k].toUpperCase()); EQ[k] = true; }
    aviso('VESTIU ' + NOME_EQUIP[k].toUpperCase());
    reacomodar();
  } else if (l.tipo === 'roupa') {
    const r = DADOS.roupas[l.id], velha = EQ.roupas[r.lugar];
    if (velha === l.id) return aviso('JÁ ESTÁ VESTINDO');
    EQ.roupas[r.lugar] = l.id;
    if (velha) soltarNoChao({ tipo: 'roupa', id: velha }, J.pos);
    aviso('VESTIU ' + r.nome.toUpperCase());
  } else {
    if (J.granadas >= C3.GRANADA_CAPACIDADE) return aviso('SEM ESPAÇO PARA GRANADA');
    J.granadas++; hudGranada(); aviso('+1 GRANADA');
  }
  somClique(); tirarDoChao(l, relogio); atualizarCorpo();
}

// ===================== tiro e golpe =====================
const ray = new THREE.Raycaster();
function malhasZumbis() { const l = []; for (const z of zumbis) if (!z.morto) for (const m of Object.values(z.h.membros)) if (m.visible) l.push(m); return l; }
function acertoZumbi(o, d, max) {
  ray.set(o, d); ray.far = max;
  const hs = ray.intersectObjects(malhasZumbis(), false);
  if (!hs.length) return null;
  return { t: hs[0].distance, z: hs[0].object.userData.zumbi, parte: hs[0].object.userData.parte, ponto: hs[0].point };
}
const dCam = V3();
function direcaoMira() { const p = J.pitch + J.recoil, cp = Math.cos(p); return dCam.set(Math.sin(J.yaw) * cp, Math.sin(p), Math.cos(J.yaw) * cp); }
function ouviram() { for (const z of zumbis) if (!z.morto && Math.hypot(z.pos.x - J.pos.x, z.pos.z - J.pos.z) < 130) z.irritado = relogio + 12; }
function ferirZumbi(z, parte, dano, tipo, dir) {
  if (z.morto) return;
  if (parte === 'Head' && tipo === 'bala') dano *= C2.TIRO_CABECA;
  z.hp -= dano; z.irritado = relogio + 15;
  if (z.hp <= 0) { if (parte === 'Head') arrancar(z.h, z.sem, 'Head', dir, 21, () => false); matarZumbi(z, dir); return; }
  if (z.vidaMembro[parte] !== undefined) {
    z.vidaMembro[parte] -= dano * (tipo === 'corte' ? C2.DESMEMBRAR_CORTE : tipo === 'explosao' ? C2.DESMEMBRAR_EXPLOSAO : 1);
    if (z.vidaMembro[parte] <= 0) arrancarZumbi(z, parte, dir, tipo === 'corte' ? 22 : 16);
  }
}
function disparar() {
  const a = DADOS.armas[J.arma], e = estado[J.arma];
  if (J.morto || J.acao || (J.rolo >= 0 && J.rolo < C.ROLAR_MIRA) || J.lancar >= 0) return;
  if (!J.armado) { trocarArma(J.arma); return; } // mãos livres: o primeiro toque saca a arma
  if (relogio < e.prox) return;
  if (a.melee) return golpear(a, e);
  if (e.recarga > 0) { if (J.arma === 'escopeta' && e.mag > 0) e.recarga = 0; else return; }
  if (e.mag <= 0) { somClique(true); e.prox = relogio + .35; recarregar(); return; }
  e.mag--; e.prox = relogio + a.cadencia;
  scene.updateMatrixWorld();
  const boca = pontaDoCano(corpoJ);
  const dir0 = direcaoMira().clone();
  const mw0 = raioMundo(camera.position, dir0, a.alcance + 60), za = acertoZumbi(camera.position, dir0, mw0 ? mw0.t : a.alcance + 60);
  const alvo = camera.position.clone().addScaledVector(dir0, za ? za.t : mw0 ? mw0.t : 200);
  clarao(boca); somTiro(J.arma === 'escopeta' ? 1.6 : (J.arma === 'fuzil' || J.arma === 'ia2') ? 1.1 : J.arma === 'revolver' ? 1.2 : J.arma === 'sucata' ? .95 : .7);
  const s = a.espalha * (J.mirando ? .8 : 1) * (J.vel > 1 ? 1.25 : 1);
  for (let k = 0; k < a.chumbos; k++) {
    const d = alvo.clone().sub(boca).normalize().add(V3((Math.random() - .5) * 2 * s, (Math.random() - .5) * 2 * s, (Math.random() - .5) * 2 * s)).normalize();
    const mw = raioMundo(boca, d, a.alcance), zr = acertoZumbi(boca, d, mw ? mw.t : a.alcance);
    let fim = boca.clone().addScaledVector(d, a.alcance);
    if (zr) {
      fim = zr.ponto;
      let dn = a.dano * (1 - .6 * Math.min(1, zr.t / a.alcance)); // cai até 40% no alcance (como Armas.luau)
      ferirZumbi(zr.z, zr.parte, dn, 'bala', d);
      sangue(fim, d, 5); somImpacto(true); hudMira('acerto');
    } else if (mw) {
      fim = boca.clone().addScaledVector(d, mw.t);
      if (mw.tipo === 'caixa' && /Metal|DiamondPlate/.test(mw.m || '')) faiscas(fim, 7); else poeira(fim, 3, mw.tipo === 'chao' ? .7 : .4);
      if (k < 2) somImpacto(false);
    }
    tracador(boca, fim);
  }
  J.coice += .55; J.calor = Math.min(6, J.calor + (J.arma === 'escopeta' ? 2 : J.arma === 'fuzil' || J.arma === 'ia2' ? .8 : 1));
  J.recoil = Math.min(C2.CAMERA_COICE_MAX, J.recoil + C2.CAMERA_COICE_PITCH * a.coice);
  J.yaw += (Math.random() - .5) * 2 * C2.CAMERA_COICE_LADO * a.coice;
  ouviram(); hudMunicao(a, e);
}
function golpear(a, e) {
  e.combo = relogio - e.ultimo < a.janela ? e.combo % a.golpes.length + 1 : 1;
  e.ultimo = relogio; e.prox = relogio + a.intervalo;
  const g = a.golpes[e.combo - 1];
  J.golpe = 0; J.golpeDur = Math.max(.3, a.intervalo * .9); J.golpePend = { t: g.atraso, dano: g.dano };
}
function acertarGolpe(dano) {
  const a = DADOS.armas[J.arma];
  const f = V3(Math.sin(J.yaw), 0, Math.cos(J.yaw));
  const alvos = zumbis.filter(z => !z.morto).map(z => ({ z, rel: z.pos.clone().sub(J.pos).setY(0) }))
    .filter(o => o.rel.length() < a.alcance + z0(o.z) && o.rel.clone().normalize().dot(f) > .2).sort((p, q) => p.rel.length() - q.rel.length()).slice(0, 2);
  for (const { z } of alvos) {
    const r = Math.random(); // onde a lâmina pegou
    const parte = r < .35 ? (Math.random() < .5 ? 'Left Arm' : 'Right Arm') : r < .55 ? 'Head' : r < .85 ? 'Torso' : (Math.random() < .5 ? 'Left Leg' : 'Right Leg');
    ferirZumbi(z, parte, dano, 'corte', f.clone());
    if (!z.morto) mover(z.pos, f.x * 1.2, f.z * 1.2, 1.1 * z.t.escala);
    sangue(z.pos.clone().setY(3 * z.t.escala), f, 6); somImpacto(true); hudMira('acerto');
  }
  if (alvos.length) ouviram();
}
const z0 = z => z.t.escala * .8;
function tracador(a, b) {
  const m = new THREE.Mesh(geoCubo, new THREE.MeshBasicMaterial({ color: 0xffe9a0, transparent: true, opacity: .9 }));
  const d = b.clone().sub(a), len = d.length();
  m.position.copy(a).addScaledVector(d, .5); m.scale.set(.05, .05, len); m.lookAt(b);
  scene.add(m); tracadores.push({ m, t: 0 });
}
function recarregar() {
  const a = DADOS.armas[J.arma], e = estado[J.arma];
  if (a.melee || J.morto || J.acao || e.recarga > 0 || e.mag >= a.capacidade) return;
  e.recarga = a.recarga; somClique(true); hudMunicao(a, e);
}
function passoRecarga(dt) {
  const a = DADOS.armas[J.arma], e = estado[J.arma];
  if (a.melee || e.recarga <= 0) return;
  e.recarga -= dt;
  if (e.recarga <= 0) {
    if (J.arma === 'escopeta') { e.mag++; somClique(); if (e.mag < a.capacidade) e.recarga = a.recarga; } else { e.mag = a.capacidade; somClique(); }
    hudMunicao(a, e);
  }
}

// ===================== itens (comer, beber, curar) =====================
function usar(tipo) {
  if (J.acao || J.morto || J.rolo >= 0) return;
  let id = null, dur = 0;
  if (tipo === 'comer') {
    const ops = ['comida', 'bolacha', 'barra', 'maca'].filter(k => inv[k] > 0).sort((p, q) => DADOS.itens[q].fome - DADOS.itens[p].fome);
    id = ops[0]; dur = id ? (C2.COMER_TEMPOS[id] || C2.COMER_TEMPO) : 0;
    if (!id) return aviso('SEM COMIDA');
  } else if (tipo === 'beber') {
    if (inv.agua <= 0) return aviso("SEM ÁGUA");
    id = 'agua'; dur = C2.BEBER_TEMPO;
  } else {
    id = ((J.vida <= 45 || (J.infec > 0 && J.infec < C3.INFECCAO_LIMPAR)) && inv.kit > 0) ? 'kit' : inv.bandagem > 0 ? 'bandagem' : inv.kit > 0 ? 'kit' : null;
    if (!id) return aviso('SEM BANDAGEM OU KIT');
    if (J.vida >= 100 && !(id === 'kit' && J.infec > 0)) return aviso('VIDA CHEIA');
    dur = id === 'kit' ? C2.KIT_TEMPO : C2.BANDAGEM_TEMPO;
  }
  J.acao = { tipo, id, t: 0, dur };
}
function terminarAcao() {
  const a = J.acao, it = DADOS.itens[a.id];
  inv[a.id]--;
  if (a.tipo === 'comer') { J.fome = Math.min(100, J.fome + it.fome); J.sede = clamp(J.sede + it.sede, 0, 100); }
  else if (a.tipo === 'beber') J.sede = Math.min(100, J.sede + C2.AGUA_GARRAFA);
  else {
    J.vida = Math.min(100, J.vida + (a.id === 'kit' ? C2.KIT_CURA : C2.BANDAGEM_CURA));
    if (a.id === 'kit' && J.infec > 0 && J.infec < C3.INFECCAO_LIMPAR) { J.infec = 0; aviso('FERIDA LIMPA: INFECÇÃO CURADA'); }
  }
  J.acao = null; hudAcao(null); hudInventario(inv);
}

// ===================== granada (Armas.luau: arremesso, pavio, raio, parede protege) =====================
const granadas = [];
function lancarGranada() {
  if (J.morto || J.acao || J.rolo >= 0 || J.lancar >= 0) return;
  if (J.granadas <= 0) return aviso('SEM GRANADA');
  if (relogio < J.proxGranada) return;
  J.granadas--; hudGranada(); J.proxGranada = relogio + C3.GRANADA_INTERVALO; J.lancar = 0;
  J.lancarPavio = relogio + C3.GRANADA_PAVIO;
}
function soltarGranada() {
  scene.updateMatrixWorld();
  const mao = corpoJ.armD.localToWorld(V3(0, -2, 0)), dir = direcaoMira().clone();
  const mw = raioMundo(camera.position, dir, C3.GRANADA_ALCANCE + 20);
  const alvo = camera.position.clone().addScaledVector(dir, mw ? mw.t : C3.GRANADA_ALCANCE);
  const h = V3(alvo.x - mao.x, 0, alvo.z - mao.z); let dh = h.length(); h.normalize();
  dh = clamp(dh, 6, C3.GRANADA_ALCANCE);
  const T = .45 + dh / C3.GRANADA_ALCANCE * .9, g = 196.2 * .5;
  const vel = h.multiplyScalar(dh / T); vel.y = (Math.max(0, alvo.y) - mao.y) / T + g * T / 2;
  const m = caixasMesh(DADOS.granada.cx); m.scale.setScalar(1.6); m.position.copy(mao); scene.add(m);
  granadas.push({ m, vel, g, explode: J.lancarPavio });
}
function passoGranadas(dt) {
  for (let i = granadas.length - 1; i >= 0; i--) {
    const q = granadas[i], p = q.m.position;
    q.vel.y -= q.g * dt;
    const passo = q.vel.clone().multiplyScalar(dt), len = passo.length();
    const hit = len > 1e-4 && raioMundo(p, passo.clone().normalize(), len + .2);
    if (hit && hit.tipo !== 'chao') { q.vel.x *= -.35; q.vel.z *= -.35; } else p.add(passo);
    if (p.y < .15) { p.y = .15; if (q.vel.y < 0) { q.vel.y *= -.3; q.vel.x *= .6; q.vel.z *= .6; } }
    q.m.rotation.x += dt * 9;
    if (relogio >= q.explode) { explodir(p.clone()); scene.remove(q.m); granadas.splice(i, 1); }
  }
}
function explodir(p) {
  clarao(p.clone().setY(p.y + 1)); faiscas(p, 26); poeira(p, 22, 1.8); somTiro(3); somImpacto(false);
  const R = C3.GRANADA_RAIO, livre = (a, b) => { const d = b.clone().sub(a), l = d.length(); const h = raioMundo(a, d.normalize(), l); return !h || h.tipo === 'chao' || h.t > l - .5; };
  const centro = p.clone().setY(p.y + 1);
  for (const z of zumbis) {
    if (z.morto) continue;
    const alvo = z.pos.clone().setY(2.5 * z.t.escala), d = alvo.distanceTo(centro);
    if (d > R || !livre(centro, alvo)) continue;
    const dano = C3.GRANADA_DANO * (1 - d / R), dir = alvo.clone().sub(centro).setY(0).normalize();
    for (const parte of [sorteia(MEMBROS), sorteia(MEMBROS)]) ferirZumbi(z, parte, dano / 2, 'explosao', dir);
    if (!z.morto) mover(z.pos, dir.x * C3.GRANADA_EMPURRAO * .05 * (1 - d / R), dir.z * C3.GRANADA_EMPURRAO * .05 * (1 - d / R), 1.1 * z.t.escala);
  }
  const eu = J.pos.clone().setY(2.5), dj = eu.distanceTo(centro);
  if (!J.morto && dj < R && livre(centro, eu)) danoJogador(C3.GRANADA_DANO * (1 - dj / R), eu.clone().sub(centro).setY(0).normalize(), 'explosao');
  if (dj < R * 4) J.recoil = Math.min(C2.CAMERA_COICE_MAX * 2, J.recoil + .12 * (1 - dj / (R * 4)));
  ouviram();
}

// ===================== dia e noite (Ciclo.luau): o dia dura DIA_SEGUNDOS, a noite NOITE_SEGUNDOS; cada noite é uma horda =====================
const CICLO = C3.DIA_SEGUNDOS + C3.NOITE_SEGUNDOS;
let tCiclo = (8 - 6.5) / 12 * C3.DIA_SEGUNDOS, horda = 0, dia = 1, proxClima = 0;
function hora() { const h = tCiclo < C3.DIA_SEGUNDOS ? 6.5 + tCiclo / C3.DIA_SEGUNDOS * 12 : 18.5 + (tCiclo - C3.DIA_SEGUNDOS) / C3.NOITE_SEGUNDOS * 12; return h % 24; }
function passoCiclo(dt) {
  const antes = tCiclo >= C3.DIA_SEGUNDOS;
  tCiclo += dt;
  if (tCiclo >= CICLO) { tCiclo -= CICLO; dia++; }
  const n = tCiclo >= C3.DIA_SEGUNDOS;
  if (n && !antes) { horda++; aviso('ANOITECEU · HORDA ' + horda); }
  else if (!n && antes) aviso('AMANHECEU · DIA ' + dia);
  noite = n;
  // escurece/clareia em ~25 s perto do pôr e do nascer do sol
  const borda = Math.min(Math.abs(tCiclo - C3.DIA_SEGUNDOS), tCiclo, CICLO - tCiclo);
  const alvo = n ? Math.min(1, .5 + borda / 50) : Math.max(0, .5 - borda / 50);
  escuro = alvo;
  if (relogio > proxClima) { proxClima = relogio + .25; clima(); }
}
const maxZumbis = () => C.ZUMBIS_MAX + (noite && C.ZUMBIS_MAX > 0 ? Math.min(16, C3.HORDA_POR_NOITE * horda) : 0);
function pularHora() { tCiclo = noite ? CICLO - 3 : C3.DIA_SEGUNDOS - 3; }

// ===================== controles =====================
const IN = { mx: 0, mz: 0, correr: false, fogo: false, fogoBorda: false, teclas: {}, joyX: 0, joyY: 0, correrBotao: false };
let travado = false;
function olhar(dx, dy, k = .0055) { k *= J.mirando ? .55 : 1; J.yaw -= dx * k; J.pitch = clamp(J.pitch - dy * k, -1.15, 1.2); }
const toques = new Map();
const joy = $('joy'), joyBola = $('joyBola'), JR = 62;
document.addEventListener('pointerdown', e => {
  destravarAudio();
  if (e.target.closest('.btn, #armas, #morte, .mini, #bPegar, #menu, #inv')) return;
  if (e.pointerType === 'mouse') {
    if (!travado && e.target === $('tela')) $('tela').requestPointerLock?.();
    if (e.button === 0) { IN.fogo = true; IN.fogoBorda = true; } else if (e.button === 2) J.mirando = true;
    return;
  }
  const lado = e.clientX < innerWidth * .42 ? 'joy' : 'olhar';
  toques.set(e.pointerId, { tipo: lado, x: e.clientX, y: e.clientY, x0: e.clientX, y0: e.clientY });
  if (lado === 'joy') { joy.style.display = 'block'; joy.style.left = (e.clientX - JR) + 'px'; joy.style.top = (e.clientY - JR) + 'px'; joyBola.style.transform = 'translate(0,0)'; }
}, { passive: false });
document.addEventListener('pointermove', e => {
  if (e.pointerType === 'mouse') { if (travado) olhar(e.movementX, e.movementY, .0028); return; }
  const t = toques.get(e.pointerId); if (!t) return;
  if (t.tipo === 'olhar') { olhar(e.clientX - t.x, e.clientY - t.y); t.x = e.clientX; t.y = e.clientY; }
  else {
    let jx = e.clientX - t.x0, jy = e.clientY - t.y0; const m = Math.hypot(jx, jy);
    if (m > JR) { jx = jx / m * JR; jy = jy / m * JR; }
    IN.joyX = jx / JR; IN.joyY = -jy / JR; joyBola.style.transform = `translate(${jx}px,${jy}px)`;
    IN.correr = m > JR * 1.25;
  }
}, { passive: false });
const fimToque = e => {
  if (e.pointerType === 'mouse') { if (e.button === 0) IN.fogo = false; else if (e.button === 2) J.mirando = false; return; }
  const t = toques.get(e.pointerId); if (!t) return;
  if (t.tipo === 'joy') { IN.joyX = IN.joyY = 0; IN.correr = false; joy.style.display = 'none'; }
  toques.delete(e.pointerId);
};
document.addEventListener('pointerup', fimToque); document.addEventListener('pointercancel', fimToque);
document.addEventListener('pointerlockchange', () => { travado = document.pointerLockElement === $('tela'); });
document.addEventListener('contextmenu', e => e.preventDefault());
function botao(id, aoApertar, aoSoltar) {
  const el = $(id); if (!el) return;
  el.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); destravarAudio(); el.classList.add('ap'); aoApertar(e); });
  const solta = e => { el.classList.remove('ap'); if (aoSoltar) aoSoltar(e); };
  el.addEventListener('pointerup', solta); el.addEventListener('pointerleave', solta); el.addEventListener('pointercancel', solta);
}
botao('bFogo', () => { IN.fogo = true; IN.fogoBorda = true; }, () => { IN.fogo = false; });
botao('bMirar', () => { J.mirando = !J.mirando; hudBotao('bMirar', J.mirando); });
botao('bRecarga', () => recarregar());
botao('bRolar', () => rolar());
botao('bDeitar', () => alternarDeitar());
botao('bPular', () => pular());
botao('bCorrer', () => { IN.correrBotao = !IN.correrBotao; hudBotao('bCorrer', IN.correrBotao); });
botao('bComer', () => usar('comer'));
botao('bBeber', () => usar('beber'));
botao('bCurar', () => usar('curar'));
botao('bLanterna', () => { lanternaLigada = !lanternaLigada; clima(); });
botao('bNoite', () => pularHora());
botao('bGuardar', () => guardar());
botao('bGranada', () => lancarGranada());
botao('bPegar', () => pegar());
botao('bMenu', () => abrirPersonagem());
botao('bInv', () => alternarInv());
botao('bOmbro', () => { J.ombro *= -1; });
botao('bQualidade', () => { qualidade = (qualidade + 1) % QUAL.length; aplicarQualidade(); });
botao('bRenasce', () => renascer());
addEventListener('keydown', e => {
  if (e.repeat) return; IN.teclas[e.code] = true; destravarAudio();
  const k = e.code;
  if (k === 'KeyR') recarregar(); else if (k === 'KeyC') rolar(); else if (k === 'KeyZ') alternarDeitar(); else if (k === 'Space') pular();
  else if (k === 'KeyF') { lanternaLigada = !lanternaLigada; clima(); } else if (k === 'KeyN') pularHora();
  else if (k === 'KeyG') lancarGranada(); else if (k === 'KeyX') guardar(); else if (k === 'KeyT') pegar(); else if (k === 'KeyM') abrirPersonagem(); else if (k === 'KeyI') alternarInv();
  else if (k === 'KeyV') J.ombro *= -1; else if (k === 'KeyE') usar('comer'); else if (k === 'KeyQ') usar('beber'); else if (k === 'KeyH') usar('curar');
  else if (/^Digit[1-9]$/.test(k)) trocarArma(listaArmas()[+k.slice(5) - 1]);
});
addEventListener('keyup', e => { IN.teclas[e.code] = false; });
function alternarDeitar() { if (J.morto || J.rolo >= 0) return; if (!J.deitado && !J.noChao) return; J.deitado = !J.deitado; hudBotao('bDeitar', J.deitado); }
function pular() { if (J.noChao && !J.morto && J.rolo < 0) { if (J.deitado) { J.deitado = false; hudBotao('bDeitar', false); return; } J.vy = 50; J.noChao = false; J.vyMin = 0; } }
function rolar() {
  if (J.morto || J.deitado || !J.noChao || J.rolo >= 0 || J.acao || relogio < J.proxRolo) return;
  if (J.cansado || J.folego < C.ROLAR_FOLEGO) { aviso('SEM FÔLEGO PARA ROLAR'); return; }
  J.folego -= C.ROLAR_FOLEGO;
  const f = V3(Math.sin(J.yaw), 0, Math.cos(J.yaw)), r = V3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  if (Math.hypot(IN.mx, IN.mz) > .1) J.roloDir.copy(f).multiplyScalar(IN.mz).addScaledVector(r, IN.mx).normalize(); else J.roloDir.copy(f);
  J.rolo = 0;
}
function renascer() {
  Object.assign(J, { vida: 100, fome: 80, sede: 70, folego: 100, morto: false, cansado: false, deitado: false, rolo: -1, acao: null, lancar: -1 });
  for (const k of Object.keys(semJ)) delete semJ[k];
  for (const m of Object.values(corpoJ.membros)) m.visible = true;
  hudMorte(false); hudBotao('bDeitar', false);
  for (const z of zumbis) scene.remove(z.h.raiz); zumbis.length = 0;
  for (const id of armaIds) { estado[id].mag = DADOS.armas[id].capacidade; estado[id].recarga = 0; }
  posicaoInicial(); equiparInicio(); povoar(); hudMunicao(DADOS.armas[J.arma], estado[J.arma]);
}

// ===================== passo do jogador =====================
function passoJogador(dt, agora) {
  const T = IN.teclas;
  IN.mx = clamp(IN.joyX + (T.KeyD ? 1 : 0) + (T.KeyA ? -1 : 0), -1, 1);
  IN.mz = clamp(IN.joyY + (T.KeyW ? 1 : 0) + (T.KeyS ? -1 : 0), -1, 1);
  const f = V3(Math.sin(J.yaw), 0, Math.cos(J.yaw)), r = V3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  const mov = Math.hypot(IN.mx, IN.mz);
  const dir = V3();
  if (mov > .05) dir.copy(f).multiplyScalar(IN.mz).addScaledVector(r, IN.mx).normalize();
  const mancando = J.vida < C3.VIDA_MANCANDO; // pouca vida: manca e não corre
  const quer = (IN.correr || IN.correrBotao || T.ShiftLeft || T.ShiftRight) && !J.mirando && !J.acao && !mancando;
  let velRoupa = 0, folRoupa = 1; for (const l in EQ.roupas) { velRoupa += DADOS.roupas[EQ.roupas[l]].vel; folRoupa *= DADOS.roupas[EQ.roupas[l]].folego; }
  const px = J.pos.x, pz = J.pos.z;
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
    if (!J.deitado) vel += velRoupa;
    if (mov < .9) vel *= Math.max(.35, mov);
    if (J.mirando && !J.deitado) vel = Math.min(vel, C.ANDAR_VEL * .7);
  }
  if (correr) { J.folego -= C.FOLEGO_GASTO * folRoupa * dt; if (J.folego <= 0) { J.folego = 0; J.cansado = true; aviso('SEM FÔLEGO'); } }
  else J.folego = Math.min(100, J.folego + C.FOLEGO_RECUPERA * dt * (J.sede <= 0 ? .5 : 1) * (J.infec >= 60 ? .5 : 1));
  if (J.cansado && J.folego >= C.FOLEGO_VOLTA) J.cansado = false;
  // fome e sede (Sobrevivencia.luau): correndo gastam mais; zeradas tiram vida
  J.fome = Math.max(0, J.fome - 100 / C2.FOME_DURACAO * (correr ? 1.5 : 1) * dt);
  J.sede = Math.max(0, J.sede - 100 / C2.SEDE_DURACAO * (correr ? 2 : 1) * (J.infec >= 30 ? 1.5 : 1) * dt);
  // infecção: sobe sozinha; grave tosse (perde vida), terminal perde vida sem parar, em 100 morre
  if (J.infec > 0) {
    J.infec = Math.min(100, J.infec + 100 / C3.INFECCAO_DURACAO * dt);
    if (J.infec >= 60 && agora > J.proxTosse) { J.proxTosse = agora + rnd(C3.INFECCAO_TOSSE[0], C3.INFECCAO_TOSSE[1]); J.vida -= C3.INFECCAO_TOSSE_DANO; aviso('COF! COF!'); J.tosse = agora; }
    if (J.infec >= 90) J.vida -= C3.INFECCAO_TERMINAL_DANO * dt;
    if (J.infec >= 100) J.vida = 0;
  }
  if (J.fome <= 0) J.vida -= C2.FOME_DANO * dt;
  if (J.sede <= 0) J.vida -= C2.SEDE_DANO * dt;
  if (J.vida <= 0 && !J.morto) danoJogador(0.001, V3());
  if (vel > 0) mover(J.pos, dir.x * vel * dt, dir.z * vel * dt, 1.1, J.pos.y, 5);
  if (!J.noChao) {
    J.vy -= 196.2 * dt; J.vyMin = Math.min(J.vyMin || 0, J.vy); J.pos.y += J.vy * dt;
    if (J.pos.y <= 0) { J.pos.y = 0; J.noChao = true; J.pousoEm = agora; J.pousoForca = clamp((-J.vyMin - 12) / 45, .25, 1); J.vy = 0; poeira(J.pos.clone().setY(.1), 4, .5); }
  }
  { // pouso (Locomocao.curvaPouso): desce rápido e volta devagar
    const u = (agora - J.pousoEm) / C3.POUSO_TEMPO, d = C3.POUSO_DESCE, sv = x => { x = clamp(x, 0, 1); return x * x * (3 - 2 * x); };
    const c = u < 0 || u > 1 ? 0 : u < d ? Math.sin(u / d * Math.PI / 2) : 1 - sv((u - d) / (1 - d));
    J.pouso = C3.POUSO_AGACHA * J.pousoForca * c;
  }
  locomocao(dt, px, pz);
  J.resp += dt * (J.cansado ? 9 : 2.5);
  J.vel = vel; J.fase += dt * (6 + vel * .25) * (vel > 0 ? 1 : 0);
  J.correr += ((correr ? 1 : 0) - J.correr) * Math.min(1, dt * 8);
  J.deitadoF += ((J.deitado ? 1 : 0) - J.deitadoF) * Math.min(1, dt * (J.deitado ? 7 : 9));
  if (Math.abs(J.deitadoF - (J.deitado ? 1 : 0)) < .01) J.deitadoF = J.deitado ? 1 : 0;
  J.coice *= Math.exp(-dt * 12); J.recoil *= Math.exp(-dt * 7); if (J.recoil < 1e-4) J.recoil = 0;
  // ação (comer/beber/curar)
  if (J.acao) {
    J.acao.t += dt; hudAcao(J.acao);
    if (J.rolo >= 0) { J.acao = null; hudAcao(null); } else if (J.acao.t >= J.acao.dur) terminarAcao();
  }
  // golpe corpo a corpo
  if (J.golpe >= 0) { J.golpe += dt / J.golpeDur; if (J.golpe > 1) J.golpe = -1; }
  if (J.golpePend) { J.golpePend.t -= dt; if (J.golpePend.t <= 0) { const d = J.golpePend.dano; J.golpePend = null; acertarGolpe(d); } }
  if (J.lancar >= 0) { const a = J.lancar; J.lancar += dt / (C3.GRANADA_SOLTA * 1.4); if (a < .7 && J.lancar >= .7) soltarGranada(); if (J.lancar >= 1) J.lancar = -1; }
  if (IN.fogo) { const a = DADOS.armas[J.arma]; if (a.auto || IN.fogoBorda) disparar(); }
  IN.fogoBorda = false;
  passoRecarga(dt);
  J.calor = Math.max(0, J.calor - dt * .55);
  if (J.calor > 0 && agora > J.proxFio && !ehMelee()) {
    const k = clamp(J.calor / 6, 0, 1); J.proxFio = agora + .16 - .1 * k;
    corpoJ.raiz.updateMatrixWorld(true); fioDoCano(pontaDoCano(corpoJ), k, agora);
  }
  corpoJ.raiz.position.copy(J.pos);
  corpoJ.raiz.rotation.y = J.rolo >= 0 ? Math.atan2(J.roloDir.x, J.roloDir.z) : J.yaw;
  animar(corpoJ, { fase: J.fase, vel: J.vel, correr: J.correr, deitado: J.deitadoF, rolo: J.rolo, coice: J.coice, pitch: J.pitch + J.recoil,
    melee: ehMelee(), golpe: J.golpe, acao: J.acao, pouso: J.pouso, inclina: J.inc, lado: -J.lad, armado: J.armado,
    cansado: J.cansado, mancando: J.vida < C3.VIDA_MANCANDO, respira: J.resp, lancar: J.lancar });
}

// inclinação do corpo (Locomocao.luau): para a frente com a velocidade e a aceleração, para dentro das curvas e para o lado do passo
function locomocao(dt, px, pz) {
  const f = V3(Math.sin(J.yaw), 0, Math.cos(J.yaw)), r = V3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  const vx = (J.pos.x - px) / Math.max(dt, 1e-3), vz = (J.pos.z - pz) / Math.max(dt, 1e-3);
  const ap = (a, b, tau) => a + (b - a) * (1 - Math.exp(-dt / tau));
  const vF0 = J.vF, vL0 = J.vL;
  J.vF = ap(J.vF, vx * f.x + vz * f.z, .12); J.vL = ap(J.vL, vx * r.x + vz * r.z, .12);
  J.aF = ap(J.aF, (J.vF - vF0) / Math.max(dt, 1e-3), .1); J.aL = ap(J.aL, (J.vL - vL0) / Math.max(dt, 1e-3), .1);
  let dy = J.yaw - J.yawAnt; dy = Math.atan2(Math.sin(dy), Math.cos(dy)); J.yawAnt = J.yaw;
  J.giro = ap(J.giro, clamp(dy / Math.max(dt, 1e-3), -12, 12), .08);
  const A = C.ANDAR_VEL, vh = Math.hypot(J.vF, J.vL);
  const base = C3.CORPO_INCLINA_ANDAR * clamp(J.vF / A, -.5, 1) + C3.CORPO_INCLINA_CORRER * clamp((J.vF - A) / (C.CORRER_VEL - A), 0, 1);
  let alvoP = base + .0012 * J.aF; // CORPO_INCLINA_ACEL (0,0012: o exportador arredonda para 3 casas)
  let alvoR = C3.CORPO_INCLINA_CURVA * J.giro * clamp(vh / A, 0, 1.5) - .0012 * J.aL - C3.CORPO_INCLINA_LADO * clamp(J.vL / A, -1, 1);
  if (!J.noChao || J.rolo >= 0) { alvoP *= .3; alvoR = 0; }
  const m = C3.CORPO_INCLINA_MAX;
  J.inc = ap(J.inc, clamp(alvoP, -m * .5, m), .12); J.lad = ap(J.lad, clamp(alvoR, -m * .6, m * .6), .12);
}

// ===================== câmera (CameraOmbro: ombro, mira, troca de lado, colisão, suave) =====================
const camOff = V3(1.9, .6, 9);
let fovAtual = 70;
function passoCamera(dt) {
  if (menuAberto()) { // menu do personagem: câmera de frente, girando devagar em volta
    const a = J.yaw + Math.sin(relogio * .4) * .5 + .3; // de frente (o jogador olha para sin/cos do yaw)
    camera.position.set(J.pos.x + Math.sin(a) * 12, J.pos.y + 3.4, J.pos.z + Math.cos(a) * 12);
    const peito = V3(J.pos.x, J.pos.y + 2.9, J.pos.z), fr = peito.clone().sub(camera.position).normalize(), dir = fr.clone().cross(V3(0, 1, 0)).normalize();
    camera.lookAt(peito.addScaledVector(dir, 2.6)); // personagem no lado esquerdo da tela, o menu no direito
    if (camera.fov !== 50) { camera.fov = 50; camera.updateProjectionMatrix(); fovAtual = 50; }
    ceu.position.copy(camera.position); sol.position.set(J.pos.x + 60, 110, J.pos.z + 40); sol.target.position.copy(J.pos);
    return;
  }
  const r = V3(-Math.cos(J.yaw), 0, Math.sin(J.yaw));
  const dir = direcaoMira().clone();
  const alvoOff = J.mirando ? V3(1.4, .45, 5.6) : V3(1.9, .6, 9);
  camOff.lerp(alvoOff, Math.min(1, dt * 10));
  const pivo = V3(J.pos.x, J.pos.y + 4.1 + camOff.y - C.DEITADO_CAMERA * J.deitadoF - J.pouso * 1.4, J.pos.z);
  if (J.rolo >= 0) pivo.y -= Math.sin(clamp(J.rolo / .75, 0, 1) * Math.PI) * 1.2;
  const ombro = pivo.clone().addScaledVector(r, camOff.x * J.ombro);
  const alvoPos = ombro.clone().addScaledVector(dir, -camOff.z);
  const v = alvoPos.clone().sub(pivo), len = v.length(); v.normalize();
  const hit = raioMundo(pivo, v, len);
  const cam = hit && hit.t < len ? pivo.clone().addScaledVector(v, Math.max(.8, hit.t - .6)) : alvoPos;
  cam.y = Math.max(.6, cam.y);
  camera.position.copy(cam); camera.lookAt(cam.clone().add(dir));
  if (J.infec >= 30) { const k = J.infec >= 60 ? .02 : .01; camera.rotation.z += Math.sin(relogio * 1.3) * k; } // febre: tontura
  fovAtual += ((J.mirando ? 52 : 70) - fovAtual) * Math.min(1, dt * 10);
  if (Math.abs(camera.fov - fovAtual) > .05) { camera.fov = fovAtual; camera.updateProjectionMatrix(); }
  if (window.__camDebug) window.__camDebug(camera, J);
  ceu.position.copy(camera.position);
  lanterna.position.copy(pivo).addScaledVector(r, .4); lanterna.target.position.copy(pivo).addScaledVector(dir, 20);
  sol.position.set(J.pos.x + 60, 110, J.pos.z + 40); sol.target.position.copy(J.pos);
  const a = DADOS.armas[J.arma];
  hudMira(a.melee ? 'melee' : null, (a.espalha || 0) * (J.mirando ? .8 : 1) * (J.vel > 1 ? 1.25 : 1) + J.recoil * .3);
}

// ===================== laço =====================
function ajustar() { renderer.setSize(innerWidth, innerHeight, false); camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix(); }
addEventListener('resize', ajustar);
let ultimo = performance.now() / 1000, fpsN = 0, fpsT = 0;
function passoGeral(dt) {
  relogio += dt;
  const agora = relogio;
  if (menuAberto()) { // menu aberto: o mundo para; o personagem fica parado respirando
    corpoJ.raiz.position.copy(J.pos); corpoJ.raiz.rotation.y = J.yaw; J.resp += dt * 2;
    animar(corpoJ, { fase: 0, vel: 0, correr: 0, deitado: 0, rolo: -1, coice: 0, pitch: 0, melee: ehMelee(), golpe: -1, acao: null, pouso: 0, inclina: 0, lado: 0,
      armado: false, cansado: false, mancando: false, respira: J.resp, lancar: -1 });
    passoCamera(dt); return;
  }
  passoCiclo(dt);
  if (!J.morto) passoJogador(dt, agora);
  passoCamera(dt);
  passoZumbis(dt, agora);
  passoLoot(dt, agora);
  passoGranadas(dt);
  hudEquip(EQ, { colete: C3.COLETE_DURABILIDADE, capacete: C3.CAPACETE_DURABILIDADE },
    { infec: J.infec, estagio: ['', 'INCUBAÇÃO', 'FEBRE', 'GRAVE', 'TERMINAL'][J.infec <= 0 ? 0 : J.infec < 30 ? 1 : J.infec < 60 ? 2 : J.infec < 90 ? 3 : 4],
      relogio: `DIA ${dia} · ${String(Math.floor(hora())).padStart(2, '0')}:${String(Math.floor(hora() % 1 * 60)).padStart(2, '0')} ${noite ? '☾ HORDA ' + horda : '☀'}` });
  atualizarParticulas(dt); atualizarPedacos(dt);
  for (let i = tracadores.length - 1; i >= 0; i--) { const t = tracadores[i]; t.t += dt; t.m.material.opacity = Math.max(0, .9 - t.t / .07); if (t.t > .07) { scene.remove(t.m); t.m.material.dispose(); tracadores.splice(i, 1); } }
  hudBarras(J);
}
function laco() {
  const agora = performance.now() / 1000, dt = Math.min(.05, agora - ultimo); ultimo = agora;
  passoGeral(dt);
  renderer.render(scene, camera);
  fpsN++; fpsT += dt; if (fpsT > 1) { $('fps').textContent = Math.round(fpsN / fpsT) + ' fps'; fpsN = 0; fpsT = 0; }
  requestAnimationFrame(laco);
}
aplicarQualidade();
// ===================== menu do personagem e inventário =====================
function abrirPersonagem() {
  if (J.morto) return;
  IN.fogo = false; J.mirando = false; $('inv').style.display = 'none';
  document.body.classList.add('emMenu'); atualizarCorpo(true);
  abrirMenu(apar, modo, {
    mudou: c => { apar = c; gravarAparencia(c); registrarVisual('jogador', visualDe(c)); trocarVisual(corpoJ, 'jogador'); atualizarCorpo(true); },
    fechou: (c, m) => { document.body.classList.remove('emMenu'); atualizarCorpo(); if (m !== modo) { modo = m; localStorage.setItem('fimdomundo_modo', m); renascer(); aviso(m === 'completo' ? 'MODO COMPLETO' : 'MODO SOBREVIVÊNCIA'); } },
  });
}
function alternarInv() {
  const el = $('inv');
  if (el.style.display === 'block') { el.style.display = 'none'; return; }
  const tot = espacosTotal(), slots = [];
  for (const k in inv) { let n = inv[k]; const p = DADOS.itens[k].pilha || 1; while (n > 0) { slots.push([k, Math.min(n, p)]); n -= p; } }
  let h = `<h3>INVENTÁRIO · ${slots.length}/${tot} ESPAÇOS</h3><div class="grade">`;
  for (let i = 0; i < tot; i++) { const s = slots[i]; h += s ? `<div class="slot"><img src="${icone(DADOS.itens[s[0]].icone, 48)}"><span>${s[1]}</span></div>` : '<div class="slot vazio"></div>'; }
  h += '</div><h3>NO CORPO</h3><div class="eq">';
  if (EQ.colete > 0) h += `<div>COLETE ${Math.round(EQ.colete)}/${C3.COLETE_DURABILIDADE}</div>`;
  if (EQ.capacete > 0) h += `<div>CAPACETE ${Math.round(EQ.capacete)}/${C3.CAPACETE_DURABILIDADE}</div>`;
  if (EQ.mochila) h += `<div>MOCHILA +${C3.MOCHILA_ESPACOS}</div>`;
  if (EQ.cinto) h += `<div>CINTO +${C3.CINTO_ESPACOS}</div>`;
  for (const l in EQ.roupas) { const r = DADOS.roupas[EQ.roupas[l]]; h += `<div>${r.nome}${r.bolsos ? ' · BOLSOS +' + r.bolsos : ''}${r.defesa ? ' · DEFESA ' + Math.round(r.defesa * 100) + '%' : ''}${r.vel ? ' · VEL ' + (r.vel > 0 ? '+' : '') + r.vel : ''}</div>`; }
  if (J.granadas) h += `<div>GRANADAS ${J.granadas}</div>`;
  h += '</div><h3>ARMAS</h3><div class="eq">';
  for (const t of armaIds) if (tenho.has(t)) { const a = t === presa ? 'presa na mão' : (ancoraDe(t) === 'sempre' ? 'bainha' : NOME_ANCORA[ancoraDe(t)]); h += `<div>${DADOS.armas[t].nome} · ${a}</div>`; }
  h += '</div><button class="fechar" id="bFecharInv">FECHAR</button>';
  el.innerHTML = h; el.style.display = 'block';
  $('bFecharInv').addEventListener('pointerdown', e => { e.preventDefault(); el.style.display = 'none'; });
}
equiparInicio(); hudPlacar(0); povoar();
if (!localStorage.getItem('fimdomundo_aparencia_v1')) setTimeout(abrirPersonagem, 300); // primeira vez: abre o menu
window.__jogo = { J, zumbis, estado, inv, IN, DADOS, passo: passoGeral, trocarArma, disparar, rolar, alternarDeitar, camera, scene, renderer, solidos, nGrupos, criarZumbi, recarregar, usar, ferirZumbi, loot,
  EQ, tenho, soltarNoChao, guardar, pegar, lancarGranada, danoJogador, abrirPersonagem, alternarInv, equiparInicio, reacomodar, corpoJ, get presa() { return presa; }, get modo() { return modo; }, set modo(m) { modo = m; }, pularHora, get horda() { return horda; }, espacosTotal, espacosUsados, get pertoDe() { return pertoDe; } };
requestAnimationFrame(laco);
setTimeout(() => { const d = $('dica'); if (d) { d.style.transition = 'opacity 1s'; d.style.opacity = 0; } }, 14000);
document.documentElement.dataset.pronto = '1';
