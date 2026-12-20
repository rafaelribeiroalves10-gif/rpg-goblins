// Porte fiel do Aparencia.montar (roblox/src/shared/Aparencia.luau): as caixas do visual do sobrevivente a partir das
// escolhas do menu. As LISTAS de opções vêm do dados.json (lidas do Roblox); a montagem está aqui porque muda com cada
// combinação. Se mudar o Aparencia.luau, mude aqui também.
// Pixels no estilo Minecraft: frente = +Z, cabeça 8x8x8, tronco 8x12x4, braços w x12x4 (w = 4, ou 3 no feminino), pernas 4x12x4.
import { DADOS } from './mundo.js';

const A = DADOS.aparencia;
const CHAVE = 'fimdomundo_aparencia_v1';
const hex = h => [parseInt(h.slice(1, 3), 16) / 255, parseInt(h.slice(3, 5), 16) / 255, parseInt(h.slice(5, 7), 16) / 255];
const paraHex = c => '#' + c.map(v => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, '0')).join('');
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const PRETO = [0, 0, 0], BRANCO = [1, 1, 1];

// valida como o Aparencia.validar: só valores das listas
export function validar(t) {
  const P = A.PADRAO, r = {}, ch = l => l.map(p => p[0]);
  const pega = (k, ok) => (t && ok.includes(t[k])) ? t[k] : P[k];
  r.sexo = pega('sexo', ch(A.SEXOS)); r.pele = pega('pele', A.PELES); r.olhos = pega('olhos', A.OLHOS);
  r.cabelo = pega('cabelo', ch(A.CABELOS)); r.corCabelo = pega('corCabelo', A.CORES_CABELO); r.barba = pega('barba', ch(A.BARBAS));
  r.calca = pega('calca', A.CALCAS);
  r.desgaste = t && ['0', '1', '2'].includes(String(t.desgaste)) ? +t.desgaste : P.desgaste;
  if (r.sexo === 'f') r.barba = 'nenhuma';
  return r;
}
export function ler() { try { return validar(JSON.parse(localStorage.getItem(CHAVE))); } catch { return validar(null); } }
export function gravar(c) { try { localStorage.setItem(CHAVE, JSON.stringify(c)); } catch { } }
export function sortear() {
  const s = l => l[Math.floor(Math.random() * l.length)];
  const sexo = s(['m', 'f']);
  return validar({ sexo, pele: s(A.PELES), olhos: s(A.OLHOS), corCabelo: s(A.CORES_CABELO), calca: s(A.CALCAS), cabelo: s(A.CABELOS)[0],
    barba: sexo === 'm' ? s(A.BARBAS)[0] : 'nenhuma', desgaste: Math.floor(Math.random() * 3) });
}

// caixas em pixels por parte, igual ao Luau
function montarPixels(c) {
  const P = { cabeca: [], tronco: [], bracoE: [], bracoD: [], pernaE: [], pernaD: [] };
  const f = c.sexo === 'f', w = f ? 3 : 4;
  const pele = hex(c.pele), hc = hex(c.corCabelo), d = c.desgaste, calca = hex(c.calca);
  const camisa = hex(['#efeee8', '#e3dccb', '#d2c6aa'][d]);
  const sujo = hex('#5e4a30'), sangue = hex('#6a221b');
  const B = (L, x, y, z, sx, sy, sz, cor, i = 0) => L.push({ o: [x - i, y - i, z - i], s: [sx + 2 * i, sy + 2 * i, sz + 2 * i], c: cor });
  const H = P.cabeca, T = P.tronco;
  const F = (x, y, sx, sy, cor) => B(H, x, y, 4, sx, sy, .1, cor);
  const branco = hex('#f1ede2');
  F(-3, 4, 1, 1, branco); F(2, 4, 1, 1, branco); F(-2, 4, 1, 1, hex(c.olhos)); F(1, 4, 1, 1, hex(c.olhos));
  if (f) { const ci = hex('#221714'); F(-3, 5, 2, 1, ci); F(1, 5, 2, 1, ci); F(-4, 5, 1, 1, ci); F(3, 5, 1, 1, ci); F(-1, 1, 2, 1, hex('#a5534f')); }
  else { const sb = mix(hc, PRETO, .3); F(-3, 5, 2, 1, sb); F(1, 5, 2, 1, sb); F(-1, 1, 2, 1, mix(pele, hex('#3a1f14'), .45)); }
  F(-1, 3, 2, 1, mix(pele, PRETO, .13));
  if (d >= 1) F(2, 2, 1, 1, mix(pele, sujo, .35));
  if (d === 2) { F(-3, 2, 1, 1, hex('#8a3328')); F(-4, 6, 1, 1, mix(pele, sujo, .3)); }
  // barba
  if (!f && c.barba !== 'nenhuma') {
    const BF = (x, y, sx, sy, cor = hc, z = .2) => B(H, x, y, 4, sx, sy, z, cor);
    const lado = (y0, y1, z0, z1, cor = hc) => { B(H, -4.2, y0, z0, .2, y1 - y0, z1 - z0, cor); B(H, 4, y0, z0, .2, y1 - y0, z1 - z0, cor); };
    const cheia = () => { BF(-4, 2, 8, 1); BF(-4, 1, 3, 1); BF(1, 1, 3, 1); BF(-4, 0, 8, 1); lado(0, 4, -1, 4.2); B(H, -3, -1, 1, 6, 1, 3.2, hc); };
    if (c.barba === 'rala') { const sc = mix(pele, hc, .45); BF(-4, 2, 8, 1, sc, .13); BF(-4, 1, 3, 1, sc, .13); BF(1, 1, 3, 1, sc, .13); BF(-4, 0, 8, 1, sc, .13); lado(0, 3, 0, 4.13, sc); }
    else if (c.barba === 'bigode') { BF(-2, 2, 4, 1); BF(-2, 1, 1, 1); BF(1, 1, 1, 1); }
    else if (c.barba === 'cavanhaque') { BF(-2, 2, 4, 1); BF(-2, 1, 1, 1); BF(1, 1, 1, 1); BF(-2, 0, 4, 1); B(H, -1, -1, 3, 2, 1, 1.2, hc); }
    else if (c.barba === 'cheia') cheia();
    else if (c.barba === 'lenhador') { cheia(); B(H, -3, -4, 3, 6, 3, 1.25, hc); B(H, -2, -5.5, 3.2, 4, 1.5, 1, hc); }
  }
  // cabelo
  const HB = (x, y, z, sx, sy, sz, cor = hc) => B(H, x, y, z, sx, sy, sz, cor);
  const base = (e, cor, yl, yt, yf, zz = 2.5) => {
    HB(-4 - e, 8, -4 - e, 8 + 2 * e, e * 2, 8 + 2 * e, cor);
    HB(-4 - e, yf, 4, 8 + 2 * e, 8 - yf, e, cor);
    HB(-4 - e, yl, -4 - e, e, 8 - yl, zz + 4 + e, cor); HB(4, yl, -4 - e, e, 8 - yl, zz + 4 + e, cor);
    HB(-4 - e, yt, -4 - e, 8 + 2 * e, 8 - yt, e, cor);
  };
  const raspado = () => base(.06, mix(pele, hc, .55), 5, 4, 7, 1.5);
  const amarra = mix(hc, PRETO, .5), cab = c.cabelo;
  if (cab === 'raspado') raspado();
  else if (cab === 'curto') base(.3, hc, 4, 3, 6);
  else if (cab === 'baguncado') { base(.3, hc, 4, 2, 6); HB(-3, 8.6, -2, 2, 1, 2); HB(0, 8.6, 0, 2, 1.3, 3); HB(2, 8.6, -4, 2, .8, 2); HB(-1, 8.6, 2.3, 2, .7, 2); HB(-4.3, 5, 4, 1, 1, .3); HB(3.3, 5, 4, 1, 1, .3); HB(-4.6, 6, -1, .3, 2, 2); }
  else if (cab === 'moicano') { raspado(); HB(-1, 8, -4.4, 2, 3, 8.8); HB(-1, 6.5, 4, 2, 1.5, .5); HB(-1, 4, -4.6, 2, 4, .6); }
  else if (cab === 'medio') base(.3, hc, 1, 1, 6, 1.5);
  else if (cab === 'longo') { base(.3, hc, -2, -6, 6, 2); HB(-4.4, -3, 2, 1.1, 3, 2.3); HB(3.3, -3, 2, 1.1, 3, 2.3); }
  else if (cab === 'rabo') { base(.3, hc, 4, 3, 6); HB(-1.5, -1, -6.3, 3, 7, 2); HB(-1.6, 5, -4.7, 3.2, 1, .6, amarra); }
  else if (cab === 'coque') { base(.3, hc, 4, 3, 6); HB(-2, 8.4, -4, 4, 3, 3.2); HB(-2.1, 8.4, -4.1, 4.2, .6, 3.4, amarra); }
  // tronco
  if (f) B(T, -3.5, 6.5, 2, 7, 2.5, .35, camisa);
  B(T, -1.5, 11, 2, 3, 1, .08, pele);
  B(T, -2, 10.5, 2, 4, .5, .1, mix(camisa, PRETO, .12));
  B(T, -4.15, -.15, -2.15, 8.3, 1.2, 4.3, mix(camisa, PRETO, .05));
  const S = (x, y, sx, sy, cor, tras) => B(T, x, y, tras ? -2.06 : (f && y >= 6 && y < 9 ? 2.35 : 2), sx, sy, .06, cor);
  if (d >= 1) { const m = mix(camisa, sujo, .35); S(1, 3, 2, 2, m); S(-3, 8, 1, 1, m); S(2, 10, 1, 1, m); S(-2, 4, 3, 2, m, true); S(-3, 1, 2, 1, m); }
  if (d === 2) {
    const m = mix(camisa, sujo, .55), v = mix(camisa, sangue, .5);
    S(-1, 5, 2, 2, m); S(2, 6, 2, 3, v); S(3, 5, 1, 1, v); S(-3, 9, 1, 2, m); S(1, 7, 2, 3, m, true);
    S(-2, 1.2, 2, 1, pele); S(-3, 1.2, 1, 1, mix(camisa, BRANCO, .4)); S(-4, 0, 1, 2, m);
  }
  // braços: manga curta
  for (const s of [-1, 1]) {
    const L = s < 0 ? P.bracoE : P.bracoD;
    B(L, -w / 2, -2, -2, w, 4, 4, camisa, .2);
    B(L, -w / 2, -2, -2, w, .6, 4, mix(camisa, PRETO, .1), .24);
    if (d >= 1) B(L, -w / 2, -10, -2, w, 1.5, 4, mix(pele, sujo, .35), .02);
    if (d === 2 && s > 0) { B(L, -w / 2, -7, -2, w, 1.5, 4, hex('#d8cfb8'), .12); B(L, -w / 2, -6.8, 2.12, 1, .8, .08, mix(hex('#d8cfb8'), sangue, .6)); }
    if (d === 2 && s < 0) B(L, -w / 2, -4, 2, w, .4, .06, hex('#8a3328'));
  }
  // pernas: botina e rasgos
  for (const s of [-1, 1]) {
    const L = s < 0 ? P.pernaE : P.pernaD;
    B(L, -2, -12, -2, 4, 2.5, 4, hex('#3b2c21'), .12);
    B(L, -2, -12, -2, 4, .5, 4, hex('#1e1712'), .18);
    if (d === 2 && s < 0) { B(L, -1, -7, 2, 2, 2, .08, pele); B(L, -1.5, -7.5, 2, 3, .5, .1, mix(calca, BRANCO, .35)); B(L, -1.5, -5, 2, 3, .5, .1, mix(calca, BRANCO, .35)); }
    else if (d >= 1) B(L, -1.5, -7, 2, 3, 2, .06, mix(calca, sujo, .4));
    if (d >= 1) B(L, -2, -9.5, -2, 4, 1, 4, mix(calca, sujo, .45), .04);
  }
  return { P, pele, camisa, calca, w };
}

// limites (Aparencia.LIMITES) e tamanho de cada parte R6 -> caixas na parte do protótipo (como o exportar/dados.luau)
const PARTE = { cabeca: 'Head', tronco: 'Torso', bracoE: 'Right Arm', bracoD: 'Left Arm', pernaE: 'Right Leg', pernaD: 'Left Leg' };
function limites(nome, w) {
  if (nome === 'cabeca') return [[-4, 0, -4], [4, 8, 4]];
  if (nome === 'tronco') return [[-4, 0, -2], [4, 12, 2]];
  if (nome === 'pernaE' || nome === 'pernaD') return [[-2, -12, -2], [2, 0, 2]];
  return [[-w / 2, -10, -2], [w / 2, 2, 2]];
}
// devolve um visual no formato de DADOS.visuais ({cores, partes}) para o humanoide()
export function visualDe(c) {
  const { P, pele, camisa, calca, w } = montarPixels(c);
  const cab = DADOS.config.CABECA_STUDS || 1.6;
  const TAM = { Head: [cab, cab, cab], Torso: [2, 2, 1], 'Right Arm': [1, 2, 1], 'Left Arm': [1, 2, 1], 'Right Leg': [1, 2, 1], 'Left Leg': [1, 2, 1] };
  const partes = {};
  for (const nome in P) {
    const parte = PARTE[nome], [mn, mx] = limites(nome, w), t = TAM[parte];
    const esc = [0, 1, 2].map(i => t[i] / (mx[i] - mn[i])), meio = [0, 1, 2].map(i => (mn[i] + mx[i]) / 2);
    partes[parte] = P[nome].map(b => [...[0, 1, 2].map(i => (b.o[i] + b.s[i] / 2 - meio[i]) * esc[i]), ...[0, 1, 2].map(i => b.s[i] * esc[i]), paraHex(b.c)]);
  }
  return { cores: { cabeca: paraHex(pele), bracos: paraHex(pele), tronco: paraHex(camisa), pernas: paraHex(calca) }, partes, largura: w };
}
