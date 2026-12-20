// Menu "CRIAR SOBREVIVENTE" (porte do Controllers/Menu.luau): sexo, pele, olhos, cabelo, cor do cabelo, barba, calça,
// desgaste, aleatório e PRONTO. A mais (só no protótipo): o modo de início (completo para testar tudo, ou sobrevivência
// como no Roblox: só a faca, o resto se acha no mapa).
import { DADOS } from './mundo.js';
import { validar, sortear } from './aparencia.js';
const A = DADOS.aparencia;
const $ = id => document.getElementById(id);

let cfg = null, modo = 'completo', cb = null;
function el(tag, cls, txt) { const e = document.createElement(tag); if (cls) e.className = cls; if (txt !== undefined) e.textContent = txt; return e; }
function toque(e, f) { e.addEventListener('pointerdown', ev => { ev.preventDefault(); ev.stopPropagation(); f(); }); return e; }
function grupo(pai, titulo) { const g = el('div', 'grp'); if (titulo) g.appendChild(el('div', 'tit', titulo.toUpperCase())); const o = el('div', 'ops'); g.appendChild(o); pai.appendChild(g); return o; }
function mudar(k, v) { cfg = validar({ ...cfg, [k]: v }); cb.mudou(cfg); desenhar(); }
function opBotoes(pai, titulo, k, pares) { const o = grupo(pai, titulo); for (const [v, nome] of pares) { const b = toque(el('button', String(cfg[k]) === String(v) ? 'on' : '', nome), () => mudar(k, k === 'desgaste' ? +v : v)); o.appendChild(b); } }
function opCores(pai, titulo, k, cores) { const o = grupo(pai, titulo); for (const h of cores) { const b = toque(el('button', 'cor' + (cfg[k] === h ? ' on' : '')), () => mudar(k, h)); b.style.background = h; o.appendChild(b); } }
function opCiclo(pai, titulo, k, pares) {
  const o = grupo(pai, titulo); o.classList.add('ciclo');
  const i = Math.max(0, pares.findIndex(p => p[0] === cfg[k]));
  const mv = n => mudar(k, pares[(i + n + pares.length) % pares.length][0]);
  o.appendChild(toque(el('button', '', '◀'), () => mv(-1))); o.appendChild(el('span', '', pares[i][1].toUpperCase())); o.appendChild(toque(el('button', '', '▶'), () => mv(1)));
}
function desenhar() {
  const m = $('menu'); m.innerHTML = '';
  m.appendChild(el('h2', '', 'CRIAR SOBREVIVENTE'));
  opBotoes(m, 'Sexo', 'sexo', A.SEXOS);
  opCores(m, 'Tom de pele', 'pele', A.PELES);
  opCores(m, 'Olhos', 'olhos', A.OLHOS);
  opCiclo(m, 'Cabelo', 'cabelo', A.CABELOS);
  opCores(m, 'Cor do cabelo', 'corCabelo', A.CORES_CABELO);
  if (cfg.sexo === 'm') opCiclo(m, 'Barba', 'barba', A.BARBAS);
  opCores(m, 'Calça', 'calca', A.CALCAS);
  opBotoes(m, 'Desgaste', 'desgaste', A.DESGASTES);
  const om = grupo(m, 'Começar (só no protótipo)');
  for (const [v, nome] of [['completo', 'COMPLETO'], ['sobrevivencia', 'SOBREVIVÊNCIA']]) om.appendChild(toque(el('button', modo === v ? 'on' : '', nome), () => { modo = v; desenhar(); }));
  m.appendChild(el('div', 'dicaModo', modo === 'completo'
    ? 'Todas as armas, colete, capacete, mochila, cinto e 3 granadas: para testar tudo de uma vez.'
    : 'Como no Roblox: nasce só com a faca, uma bandagem e uma lata. Armas, colete, mochila, cinto e roupas se acham pelo mapa.'));
  const ac = grupo(m, '');
  ac.appendChild(toque(el('button', '', '🎲 ALEATÓRIO'), () => { cfg = sortear(); cb.mudou(cfg); desenhar(); }));
  m.appendChild(toque(el('button', 'pronto', 'PRONTO! (M ABRE DE NOVO)'), () => fecharMenu()));
}
export function abrirMenu(c, modoAtual, callbacks) {
  cfg = validar(c); modo = modoAtual; cb = callbacks;
  desenhar(); $('menu').style.display = 'flex';
}
export function fecharMenu() { $('menu').style.display = 'none'; if (cb) cb.fechou(cfg, modo); }
export const menuAberto = () => $('menu').style.display === 'flex';
