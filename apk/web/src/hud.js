// Interface no estilo do TemaUI.luau (quadrinho: paleta de 12 cores, contorno em nanquim, fontes de HQ):
// barras com rastro que piscam no crítico, ícones em pixel dos próprios itens do jogo, cartões de arma, avisos
// "estourando", progresso de ação.
import { DADOS } from './mundo.js';
const $ = id => document.getElementById(id);

// ícone 16x16 (lista de retângulos {x,y,w,h,cor}, como Itens.luau) -> imagem
function icone(rets, tam = 32) {
  const c = document.createElement('canvas'); c.width = c.height = tam;
  const g = c.getContext('2d'), k = tam / 16;
  for (const [x, y, w, h, cor] of rets) { g.fillStyle = cor; g.fillRect(x * k, y * k, w * k, h * k); }
  return c.toDataURL();
}
const CORACAO = [[2, 3, 4, 2, '#a1302a'], [10, 3, 4, 2, '#a1302a'], [1, 4, 14, 5, '#a1302a'], [2, 9, 12, 2, '#a1302a'], [4, 11, 8, 2, '#a1302a'], [6, 13, 4, 1, '#a1302a'], [3, 5, 3, 2, '#e8dfc8'], [1, 4, 14, 1, '#c24a3a']];
const PULMAO = [[7, 1, 2, 6, '#e8dfc8'], [2, 6, 5, 7, '#d8a23c'], [9, 6, 5, 7, '#d8a23c'], [3, 13, 3, 1, '#d8a23c'], [10, 13, 3, 1, '#d8a23c'], [3, 7, 2, 3, '#f0c060'], [10, 7, 2, 3, '#f0c060']];
const BARRAS = [['vida', 'VIDA', CORACAO, '#a1302a'], ['fome', 'FOME', null, '#b4502c'], ['sede', 'SEDE', null, '#5b8aa8'], ['folego', 'FÔLEGO', PULMAO, '#d8a23c']];
const barras = {};
export function iniciarHud() {
  const st = $('status');
  for (const [id, nome, ic, cor] of BARRAS) {
    const rets = ic || (id === 'fome' ? DADOS.itens.comida.icone : DADOS.itens.agua.icone);
    const linha = document.createElement('div'); linha.className = 'linha';
    linha.innerHTML = `<div class="selo"><img src="${icone(rets)}"></div><div class="barra"><i class="rastro"></i><i class="cheia" style="background:${cor}"></i><b>${nome}</b></div>`;
    st.appendChild(linha);
    barras[id] = { linha, cheia: linha.querySelector('.cheia'), rastro: linha.querySelector('.rastro'), ultimo: -1 };
  }
  for (const [id, item] of [['bComer', 'comida'], ['bBeber', 'agua'], ['bCurar', 'kit']]) {
    $(id).innerHTML = `<img src="${icone(DADOS.itens[item].icone, 48)}"><span class="qtd">0</span>`;
  }
}
export function hudBarras(J) {
  for (const id of Object.keys(barras)) {
    const b = barras[id], v = Math.max(0, Math.min(100, J[id]));
    if (Math.abs(v - b.ultimo) < .2) continue;
    const caiu = v < b.ultimo;
    b.cheia.style.width = v + '%';
    b.rastro.style.transitionDelay = caiu ? '.35s' : '0s';
    b.rastro.style.width = v + '%';
    b.ultimo = v;
    b.linha.classList.toggle('critico', v < 25);
  }
  if (id_cansado !== J.cansado) { id_cansado = J.cansado; barras.folego.cheia.style.background = J.cansado ? '#6a2f1d' : '#d8a23c'; }
  const d = $('dano'), op = parseFloat(d.style.opacity || 0); if (op > 0) d.style.opacity = Math.max(0, op - .03);
}
let id_cansado = null;
export function hudMunicao(a, e) {
  $('munNome').textContent = a.nome.toUpperCase();
  $('munNum').textContent = a.melee ? '—' : e.recarga > 0 ? 'RECARREGANDO' : `${e.mag}/${a.capacidade}`;
  $('munNum').classList.toggle('vazio', !a.melee && e.mag === 0);
}
export function hudArmas(ids, atual) {
  const box = $('armas');
  if (box.dataset.ids !== ids.join()) { box.innerHTML = ''; box.dataset.ids = ids.join(); }
  if (!box.childElementCount) for (const [i, id] of ids.entries()) {
    const b = document.createElement('button'); b.dataset.id = id;
    b.innerHTML = `<small>${i + 1}</small>${DADOS.armas[id].nome}`;
    b.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); window.__jogo && window.__jogo.trocarArma(id); });
    box.appendChild(b);
  }
  box.querySelectorAll('button').forEach(b => b.classList.toggle('on', b.dataset.id === atual));
}
export function hudInventario(inv) {
  const comida = inv.comida + inv.barra + inv.maca + inv.bolacha;
  for (const [id, n] of [['bComer', comida], ['bBeber', inv.agua], ['bCurar', inv.bandagem + inv.kit]]) {
    const el = $(id); el.querySelector('.qtd').textContent = n; el.classList.toggle('sem', n === 0);
  }
}
const NOME_ACAO = { comer: 'COMENDO', beber: 'BEBENDO', curar: 'SE TRATANDO' };
export function hudAcao(a) {
  const el = $('acao');
  if (!a) { el.style.display = 'none'; return; }
  el.style.display = 'flex';
  el.querySelector('b').textContent = NOME_ACAO[a.tipo] + ' · ' + DADOS.itens[a.id].nome.toUpperCase();
  el.querySelector('i').style.width = Math.min(100, a.t / a.dur * 100) + '%';
}
let tAviso = 0;
export function aviso(t) {
  const el = $('aviso'); el.textContent = t;
  el.classList.remove('pop'); void el.offsetWidth; el.classList.add('pop');
  clearTimeout(tAviso); tAviso = setTimeout(() => el.classList.remove('pop'), 1500);
}
export function hudMira(tipo, abertura = 0) {
  const c = $('cruz');
  if (tipo === 'acerto') { c.classList.add('acerto'); setTimeout(() => c.classList.remove('acerto'), 90); return; }
  c.classList.toggle('melee', tipo === 'melee');
  c.style.setProperty('--ab', (6 + abertura * 260).toFixed(1) + 'px');
}
export function hudMorte(sim) { $('morte').style.display = sim ? 'flex' : 'none'; }
export function hudPlacar(n) { $('mortes').textContent = n; }
export function hudBotao(id, on) { const el = $(id); if (el) el.classList.toggle('on', !!on); }

// ===== v3: equipamento (HudColete), relógio (HudCiclo), infecção, espaços, botão de pegar, menu e inventário =====
let extra = null;
function linhaExtra(id, nome, cor) {
  const l = document.createElement('div'); l.className = 'linha mini-l'; l.style.display = 'none';
  l.innerHTML = `<div class="barra fina"><i class="cheia" style="background:${cor}"></i><b>${nome}</b></div>`;
  $('status').appendChild(l); return { l, i: l.querySelector('.cheia') };
}
export function hudEquip(eq, max, info) {
  if (!extra) {
    extra = { colete: linhaExtra('colete', 'COLETE', '#5b6876'), capacete: linhaExtra('capacete', 'CAPACETE', '#857e72'), infec: linhaExtra('infec', 'INFECÇÃO', '#6b8a2a') };
    const r = document.createElement('div'); r.id = 'relogio'; r.className = 'hq'; $('status').appendChild(r); extra.rel = r;
  }
  for (const k of ['colete', 'capacete']) {
    const v = eq[k] || 0; extra[k].l.style.display = v > 0 ? 'flex' : 'none';
    extra[k].i.style.width = (v / max[k] * 100) + '%';
  }
  const inf = info.infec || 0;
  extra.infec.l.style.display = inf > 0 ? 'flex' : 'none';
  extra.infec.i.style.width = inf + '%';
  extra.infec.l.querySelector('b').textContent = 'INFECÇÃO · ' + info.estagio;
  extra.rel.textContent = info.relogio;
}
export function hudPegar(txt) {
  const el = $('bPegar'); if (!el) return;
  if (!txt) { el.style.display = 'none'; return; }
  el.style.display = 'flex'; if (el.dataset.t !== txt) { el.dataset.t = txt; el.textContent = txt; }
}
export function hudEspacos(usado, total) { const el = $('espacos'); if (el) el.textContent = `ESPAÇOS ${usado}/${total}`; }
export { icone };
