// ARCA-7 — lógica do jogo: recursos, tripulação, rotina, resgates, eventos, interface e salvamento.
import { iniciarCena } from './cena.js';
import { SALAS, ORDEM_SALAS, ZONAS, LOTES, TIPOS_MODULO, HORAS_OBRA, X_PASSAGEM, COR_FUNCAO, NOME_FUNCAO, NOMES, SOBRENOMES, PELES, CABELOS, TIPOS_SINAL, META_RESGATES, HORAS_POR_SEGUNDO, CHAVE_SAVE } from './dados.js';

const $ = (s) => document.querySelector(s);
const rnd = (a, b) => a + Math.random() * (b - a);
const rndi = (a, b) => Math.floor(rnd(a, b + 1));
const esc = (v, a, b) => Math.max(a, Math.min(b, v));
const pick = (arr) => arr[Math.random() * arr.length | 0];
const mult = (n) => 1 + 0.3 * (n - 1);
// ---------- registro de salas (as originais + as construídas) ----------
const DEFS = {};
for (const id of ORDEM_SALAS) DEFS[id] = { ...SALAS[id], id, tipo: id, zona: 'corredor' };
const BASE = new Set(ORDEM_SALAS);
function defModulo(m) {
  const L = LOTES[m.lote], T = TIPOS_MODULO[m.tipo];
  return { ...T, id: m.id, tipo: m.tipo, lote: m.lote, nome: m.nome, x0: L.x0, x1: L.x1, z0: L.z0, z1: L.z1, porta: L.porta, lado: L.lado, zona: L.zona, norte: L.norte, modulo: true };
}
const D = (id) => DEFS[id];
const salasAtivas = () => Object.keys(DEFS);
const salasDoTipo = (t) => salasAtivas().filter(id => DEFS[id].tipo === t);
const comTrabalho = () => salasAtivas().filter(id => DEFS[id].trabalho);
const tipoFuncao = (f) => f === 'ocioso' ? 'ocioso' : (DEFS[f] ? DEFS[f].tipo : 'ocioso');
const nomeFuncao = (f) => f === 'ocioso' ? NOME_FUNCAO.ocioso : DEFS[f] ? DEFS[f].trabalho + (DEFS[f].modulo ? ' (' + DEFS[f].nome + ')' : '') : NOME_FUNCAO.ocioso;
const corFuncao = (f) => COR_FUNCAO[tipoFuncao(f)] ?? COR_FUNCAO.ocioso;
const nivel = (id) => E.niveis[id] || 1;

const C = iniciarCena($('#tela'));
C.bonecos = [];
$('#metaTxt').textContent = META_RESGATES;

// ======================= ESTADO =======================
let E = null;
const vis3d = new Map(); // id da pessoa -> boneco 3D
function novoEstado() {
  const niveis = {}; for (const id in SALAS) niveis[id] = 1;
  E = { dia: 1, hora: 7, vel: 1, comida: 42, o2: 96, pecas: 40, moral: 70, niveis, pessoas: [], sinais: [], proxId: 1,
    lanc: { fase: 'doca', reparo: 0 }, missao: null, ev: { vazamento: 0, salaVaz: null, praga: 0, tempestade: 0 }, moralExtra: 0,
    resgatados: 0, mortos: 0, venceu: false, cresc: 0, log: [], modulos: [] };
  const inicio = ['hidro', 'hidro', 'hidro', 'reator', 'reator', 'suporte', 'ponte', 'hangar', 'enferm'];
  inicio.forEach(f => criarPessoa(f, rnd(-20, 10), rnd(-1, 1)));
  E.pessoas.forEach(p => { const d = destinoTrabalho(p); if (d) { p.x = d.x; p.z = d.z; } });
  registrar('A ARCA-7 está operacional. 9 tripulantes a bordo.', 'info');
  registrar('Dica: clique numa sala para ver detalhes e designar trabalhadores.', 'info');
  gerarSinal(); gerarSinal();
}

function destinoTrabalho(p) { if (p.funcao === 'ocioso') return null; const sp = C.spots[p.funcao]; return sp[membros(p.funcao).indexOf(p) % sp.length]; }
function criarPessoa(funcao = 'ocioso', x = 0, z = 0, idade) {
  const p = { id: E.proxId++, nome: pick(NOMES) + ' ' + pick(SOBRENOMES), idade: idade ?? rndi(19, 62), funcao, saude: 100,
    pele: pick(PELES), cabelo: pick(CABELOS), x, z, ry: 0 };
  E.pessoas.push(p); montarBoneco(p); return p;
}
function montarBoneco(p) {
  p.corRoupa = corFuncao(p.funcao);
  const b = C.criarBoneco(p); b.position.set(p.x, 0, p.z); C.scene.add(b);
  if (p.idade < 12) b.scale.setScalar(0.62);
  vis3d.set(p.id, b); C.bonecos.push(b);
  p._ia = { alvoKey: null, caminho: [], pose: 'parado', fase: Math.random() * 6 };
}
function removerBoneco(p) { const b = vis3d.get(p.id); if (b) { C.scene.remove(b); C.bonecos.splice(C.bonecos.indexOf(b), 1); vis3d.delete(p.id); } }
function mudarFuncao(p, f) {
  if (p.funcao === f) return;
  if (f !== 'ocioso' && (vagasLivres(f) <= 0 || p.idade < 14)) return false;
  p.funcao = f; const b = vis3d.get(p.id); b.userData.roupa.color.setHex(corFuncao(f)); b.userData.insig.material.emissive.setHex(corFuncao(f));
  p._ia.alvoKey = null; atualizarUI(true); return true;
}
const membros = (f) => E.pessoas.filter(p => p.funcao === f);
const vagas = (f) => DEFS[f] ? DEFS[f].vagas[nivel(f) - 1] : 0;
const vagasLivres = (f) => vagas(f) - membros(f).length;
// trabalhadores efetivos: fora de missão, feridos rendem metade
const trab = (f) => E.pessoas.reduce((s, p) => s + (p.funcao === f && !p.emMissao ? (p.saude > 40 ? 1 : 0.5) : 0), 0);
// soma dos trabalhadores de todas as salas de um tipo, já com o bônus de nível de cada sala
const trabTipo = (t) => salasDoTipo(t).reduce((s, id) => s + trab(id) * mult(nivel(id)), 0);
const somaNivel = (t, campo) => salasDoTipo(t).reduce((s, id) => s + DEFS[id][campo][nivel(id) - 1], 0);
const horaAbs = () => (E.dia - 1) * 24 + E.hora;

// ======================= ECONOMIA =======================
let R = {}; // valores calculados (taxas por dia)
function calcular() {
  const n = E.niveis, pop = E.pessoas.length;
  const prodE = (4 + 5 * trabTipo('reator')) * (E.ev.tempestade > 0 ? 0.65 : 1);
  let consE = 0; for (const id of salasAtivas()) consE += DEFS[id].energia * (1 + 0.3 * (nivel(id) - 1));
  const ef = esc(prodE / consE, 0, 1);
  const mm = 0.8 + 0.2 * E.moral / 100;
  const comidaProd = 3.2 * trabTipo('hidro') * ef * mm * (E.ev.praga > 0 ? 0.5 : 1);
  const o2Prod = (3 + 5 * trabTipo('suporte')) * ef * mm;
  const pecasProd = 1.6 * trabTipo('oficina') * ef * mm;
  const o2Cons = 0.8 * pop + (E.ev.vazamento > 0 ? 12 : 0);
  const camas = somaNivel('dorm', 'camas'), capComida = somaNivel('deposito', 'capComida');
  const cura = 2 + 7 * trabTipo('enferm') * ef;
  const taxaSinal = 0.45 + 0.7 * trabTipo('ponte') * ef;
  let alvoMoral = 62 + somaNivel('refeit', 'moral') + somaNivel('lazer', 'moral') + E.moralExtra;
  if (E.comida <= 0) alvoMoral -= 35; else if (E.comida < pop * 2) alvoMoral -= 10;
  if (E.o2 < 30) alvoMoral -= 20;
  alvoMoral -= Math.max(0, pop - camas) * 4;
  if (ef < 0.999) alvoMoral -= 10;
  R = { pecasProd, prodE, consE, ef, comidaProd, comidaCons: pop, o2Prod, o2Cons, camas, capComida, cura, taxaSinal, alvoMoral: esc(alvoMoral, 0, 100), pop };
}

function passoHoras(dh) {
  calcular();
  const d = dh / 24;
  E.comida = esc(E.comida + (R.comidaProd - R.comidaCons) * d, 0, R.capComida);
  E.o2 = esc(E.o2 + (R.o2Prod - R.o2Cons) * d, 0, 100);
  E.moral = esc(E.moral + (R.alvoMoral - E.moral) * 0.06 * dh, 0, 100);
  E.moralExtra *= Math.pow(0.97, dh);
  E.pecas += R.pecasProd * d;
  atualizarObras(dh);
  E.cresc += R.comidaProd * d * 0.12;
  // Saúde
  const fome = E.comida <= 0, sufoco = E.o2 < 15;
  for (const p of [...E.pessoas]) {
    if (p.emMissao) continue;
    if (fome) p.saude -= 14 * d;
    if (sufoco) p.saude -= 30 * d * (1 - E.o2 / 15);
    if (!fome && !sufoco) p.saude = Math.min(100, p.saude + R.cura * d * (p._ia.pose === 'leito' ? 2 : 1));
    if (p.saude <= 0) morrer(p, fome ? 'de fome' : 'por falta de oxigênio');
  }
  // Eventos em andamento
  if (E.ev.vazamento > 0) { E.ev.vazamento -= dh * (0.6 + 0.5 * trabTipo('reator')); if (E.ev.vazamento <= 0) { E.ev.vazamento = 0; registrar('Engenheiros selaram a brecha no casco.', 'bom'); aviso('Brecha selada!', 'bom'); } }
  if (E.ev.praga > 0) { E.ev.praga -= dh; if (E.ev.praga <= 0) registrar('A praga na hidroponia foi controlada.', 'bom'); }
  if (E.ev.tempestade > 0) { E.ev.tempestade -= dh; if (E.ev.tempestade <= 0) registrar('A tempestade solar passou.', 'bom'); }
  if (E.lanc.reparo > 0) { E.lanc.reparo -= dh * (0.5 + 0.5 * trabTipo('reator')); if (E.lanc.reparo <= 0) { E.lanc.reparo = 0; registrar('A lançadeira foi consertada.', 'bom'); } }
  // Sinais: surgem e expiram
  if (E.sinais.length < 5 && Math.random() < R.taxaSinal * d) gerarSinal();
  const agora = horaAbs();
  for (const s of [...E.sinais]) if (!s.emMissao && s.expira < agora) { E.sinais = E.sinais.filter(x => x !== s); C.removerFarol(s.id); registrar(`O sinal "${s.nome}" se perdeu.`, 'ruim'); }
  // Eventos aleatórios
  if (E.dia >= 2 && Math.random() < 0.013 * dh) eventoAleatorio();
  if (E.pessoas.length === 0) fimDeJogo(false);
}

function morrer(p, causa) {
  E.pessoas = E.pessoas.filter(x => x !== p); removerBoneco(p); E.mortos++; E.moralExtra -= 12;
  registrar(`${p.nome} morreu ${causa}.`, 'ruim'); aviso(`☠ ${p.nome} morreu ${causa}`, 'ruim');
  if (sel && sel.tipo === 'pessoa' && sel.id === p.id) selecionar(null);
}

function eventoAleatorio() {
  const r = Math.random();
  if (r < 0.3 && !E.ev.vazamento) {
    E.ev.vazamento = 14; E.ev.salaVaz = pick(ORDEM_SALAS);
    registrar(`Micrometeoro! Brecha no casco perto de ${D(E.ev.salaVaz)?.nome || 'a ponte'}. Oxigênio vazando.`, 'ruim'); aviso('⚠ Brecha no casco! Oxigênio vazando', 'ruim');
  } else if (r < 0.5 && !E.ev.praga) { E.ev.praga = 24; registrar('Fungos na hidroponia! Produção de comida cai pela metade por um dia.', 'ruim'); aviso('⚠ Praga na hidroponia', 'ruim'); }
  else if (r < 0.68 && !E.ev.tempestade) { E.ev.tempestade = 12; registrar('Tempestade solar! O reator perde potência por 12 horas.', 'ruim'); aviso('⚠ Tempestade solar', 'ruim'); }
  else if (r < 0.88) { const k = rndi(5, 14); E.pecas += k; registrar(`Detritos capturados pelos coletores: +${k} peças.`, 'bom'); aviso(`+${k} peças de detritos`, 'bom'); }
  else if (E.moral > 70 && E.pessoas.length >= 6 && E.pessoas.length < R.camas) {
    const p = criarPessoa('ocioso', 7, 4, 0); p.nome = pick(NOMES) + ' (bebê)'; E.moralExtra += 15;
    registrar(`Nasceu um bebê a bordo: ${p.nome}! A moral subiu.`, 'bom'); aviso('👶 Nasceu um bebê a bordo!', 'bom');
  }
}

// ======================= SINAIS E RESGATE =======================
function gerarSinal() {
  let tot = TIPOS_SINAL.reduce((s, t) => s + t.peso, 0), r = Math.random() * tot, t = TIPOS_SINAL[0];
  for (const x of TIPOS_SINAL) { if ((r -= x.peso) < 0) { t = x; break; } }
  const dist = rnd(...t.dist), ang = rnd(0, Math.PI * 2);
  const s = { id: E.proxId++, tipo: t.id, nome: t.nome, pessoas: rndi(...t.pessoas), comida: rndi(...t.comida), pecas: rndi(...t.pecas), risco: rnd(...t.risco), dist,
    pos: { x: -4 + Math.cos(ang) * dist, y: rnd(-6, 2), z: Math.sin(ang) * dist * 0.75 }, expira: horaAbs() + rnd(30, 60) };
  E.sinais.push(s); C.criarFarol(s);
  registrar(`Novo sinal detectado: ${s.nome} a ${dist | 0} km.`, 'info');
  return s;
}
function pilotoDisponivel() { return membros('hangar').filter(p => !p.emMissao && p.saude > 30).sort((a, b) => b.saude - a.saude)[0]; }
function podeEnviar() {
  if (E.missao) return 'A lançadeira já está em missão.';
  if (E.lanc.reparo > 0) return 'A lançadeira está em reparo.';
  if (!pilotoDisponivel()) return 'Designe um piloto saudável no Hangar.';
  return null;
}
function riscoEfetivo(s) { return esc(s.risco * (1 - 0.18 * (E.niveis.hangar - 1)), 0.02, 0.9); }
function duracaoViagem(s) { return (s.dist / 13) / (1 + 0.2 * (E.niveis.hangar - 1)); }

function enviarResgate(id) {
  const s = E.sinais.find(x => x.id === id); if (!s || podeEnviar()) return;
  const p = pilotoDisponivel(); p.emMissao = true; s.emMissao = true;
  E.missao = { sinal: id, piloto: p.id, fase: 'embarque', ini: horaAbs(), viagem: duracaoViagem(s), alvo: { x: s.pos.x + 4, y: s.pos.y + 3, z: s.pos.z }, rot0: 0 };
  registrar(`${p.nome} decola rumo a: ${s.nome}.`, 'info'); aviso(`🚀 Lançadeira a caminho de ${s.nome}`, 'info');
  atualizarUI(true);
}

const FASES = { decolar: 1, sair: 1.4, ir: 0, resgatar: 2, voltar: 0, entrar: 1.4, pousar: 1 };
const PAD = { x: -30.5, z: 0 }, BAIA = { x: -46, z: 0 };
function atualizarMissao() {
  const M = E.missao; if (!M) return;
  const s = E.sinais.find(x => x.id === M.sinal), L = C.lancadeira, agora = horaAbs();
  const piloto = E.pessoas.find(p => p.id === M.piloto);
  if (M.fase === 'embarque') {
    // piloto anda até a lançadeira; se demorar, embarca mesmo assim
    if (!piloto) { E.missao = null; s && (s.emMissao = false); return; }
    const b = vis3d.get(piloto.id);
    if (Math.hypot(piloto.x - (PAD.x + 1.8), piloto.z - 1.6) < 0.4 || agora - M.ini > 3) { b.visible = false; proxFase(M, 'decolar'); }
    return;
  }
  const dur = M.fase === 'ir' || M.fase === 'voltar' ? M.viagem : FASES[M.fase];
  const k = esc((agora - M.ini) / dur, 0, 1), ease = k * k * (3 - 2 * k);
  const ud = L.userData;
  const alvo = new THREE_V(M.alvo.x, M.alvo.y, M.alvo.z);
  if (M.fase === 'decolar') { L.position.set(PAD.x, 0.05 + ease * 1.3, PAD.z); ud.empuxo = 0.3 + k * 0.3; }
  else if (M.fase === 'sair') { L.rotation.y = Math.PI * ease; L.position.set(PAD.x + (BAIA.x - PAD.x) * ease, 1.35, 0); ud.empuxo = 0.6; }
  else if (M.fase === 'ir' || M.fase === 'voltar') {
    const t = M.fase === 'ir' ? ease : 1 - ease;
    const a = new THREE_V(BAIA.x, 1.35, 0), c = new THREE_V((BAIA.x + alvo.x) / 2 - 15, 6, (alvo.z) * 0.5), pos = bezier(a, c, alvo, t), dir = bezier(a, c, alvo, esc(t + (M.fase === 'ir' ? 0.01 : -0.01), 0, 1)).sub(pos);
    L.position.copy(pos); if (dir.lengthSq() > 1e-6) L.rotation.y = Math.atan2(-dir.z, dir.x); ud.empuxo = 1;
  } else if (M.fase === 'resgatar') { L.position.set(alvo.x, alvo.y + Math.sin(agora * 3) * 0.3, alvo.z); ud.empuxo = 0.2; }
  else if (M.fase === 'entrar') { L.rotation.y = suaveAng(M.rot0, 0, ease); L.position.set(BAIA.x + (PAD.x - BAIA.x) * ease, 1.35, 0); ud.empuxo = 0.5; }
  else if (M.fase === 'pousar') { L.rotation.y = 0; L.position.set(PAD.x, 1.35 - ease * 1.3, PAD.z); ud.empuxo = 0.4 * (1 - k); }
  if (k < 1) return;
  const ordem = ['decolar', 'sair', 'ir', 'resgatar', 'voltar', 'entrar', 'pousar'];
  if (M.fase === 'resgatar') resolverResgate(M, s);
  if (M.fase === 'pousar') { concluirMissao(M); return; }
  proxFase(M, ordem[ordem.indexOf(M.fase) + 1]);
}
function proxFase(M, f) { M.fase = f; M.ini = horaAbs(); M.rot0 = C.lancadeira.rotation.y; }
const bezier = (a, c, b, t) => new THREE_V().copy(a).multiplyScalar((1 - t) * (1 - t)).add(new THREE_V().copy(c).multiplyScalar(2 * (1 - t) * t)).add(new THREE_V().copy(b).multiplyScalar(t * t));
class THREE_V { constructor(x = 0, y = 0, z = 0) { this.x = x; this.y = y; this.z = z; } copy(v) { this.x = v.x; this.y = v.y; this.z = v.z; return this; } multiplyScalar(k) { this.x *= k; this.y *= k; this.z *= k; return this; } add(v) { this.x += v.x; this.y += v.y; this.z += v.z; return this; } sub(v) { this.x -= v.x; this.y -= v.y; this.z -= v.z; return this; } lengthSq() { return this.x * this.x + this.y * this.y + this.z * this.z; } }

function resolverResgate(M, s) {
  const piloto = E.pessoas.find(p => p.id === M.piloto);
  const r = riscoEfetivo(s) * (piloto && piloto.saude < 60 ? 1.3 : 1);
  const res = { pessoas: s.pessoas, comida: s.comida, pecas: s.pecas, falha: null };
  if (Math.random() < r) {
    if (Math.random() < 0.5) { res.falha = 'dano'; res.pessoas = Math.ceil(res.pessoas / 2); res.comida >>= 1; res.pecas >>= 1; }
    else { res.falha = 'ferido'; res.pessoas = Math.floor(res.pessoas / 3); res.comida = 0; res.pecas >>= 2; }
  }
  M.res = res;
  E.sinais = E.sinais.filter(x => x !== s); C.removerFarol(s.id);
}
function concluirMissao(M) {
  const piloto = E.pessoas.find(p => p.id === M.piloto), res = M.res || { pessoas: 0, comida: 0, pecas: 0 };
  C.lancadeira.userData.empuxo = 0;
  if (piloto) { piloto.emMissao = false; const b = vis3d.get(piloto.id); b.visible = true; piloto.x = PAD.x + 1.8; piloto.z = 1.6; b.position.set(piloto.x, 0, piloto.z); piloto._ia.alvoKey = null; }
  if (res.falha === 'dano') { E.lanc.reparo = 18; registrar('A lançadeira voltou avariada. Engenheiros iniciaram reparos.', 'ruim'); aviso('⚠ Lançadeira avariada', 'ruim'); }
  if (res.falha === 'ferido' && piloto) { piloto.saude = Math.max(5, piloto.saude - 50); registrar(`${piloto.nome} voltou ferido(a) de uma missão perigosa.`, 'ruim'); aviso(`⚠ ${piloto.nome} voltou ferido(a)`, 'ruim'); }
  for (let i = 0; i < res.pessoas; i++) { const p = criarPessoa('ocioso', PAD.x + 1.6 + Math.random(), -1.5 + i * 0.6); p.saude = rndi(45, 90); }
  calcular(); E.comida = Math.min(E.comida + res.comida, R.capComida); E.pecas += res.pecas; E.resgatados += res.pessoas;
  if (res.pessoas) E.moralExtra += 4 + res.pessoas * 2;
  const partes = []; if (res.pessoas) partes.push(`${res.pessoas} sobrevivente${res.pessoas > 1 ? 's' : ''}`); if (res.comida) partes.push(`${res.comida} rações`); if (res.pecas) partes.push(`${res.pecas} peças`);
  const txt = partes.length ? 'Resgate concluído: ' + partes.join(', ') + '.' : 'A lançadeira voltou de mãos vazias.';
  registrar(txt, partes.length ? 'bom' : 'ruim'); aviso((partes.length ? '✔ ' : '') + txt, partes.length ? 'bom' : 'ruim');
  E.missao = null;
  if (!E.venceu && E.resgatados >= META_RESGATES) { E.venceu = true; fimDeJogo(true); }
  atualizarUI(true);
}

// ======================= ROTINA DA TRIPULAÇÃO =======================
const ehZona = (id) => !!ZONAS[id];
function salaEm(x, z) {
  for (const id in ZONAS) { const s = ZONAS[id]; if (x >= s.x0 && x <= s.x1 && z >= s.z0 && z <= s.z1) return id; }
  for (const id in DEFS) { const s = DEFS[id]; if (x >= s.x0 && x <= s.x1 && z >= s.z0 && z <= s.z1) return id; }
  return 'corredor';
}
const OFS = { n: [0, -1], s: [0, 1], o: [1, 0], l: [-1, 0] }; // direção "para dentro" da sala a partir da porta
function dentro(id) { const s = D(id), o = OFS[s.lado]; return { x: s.porta[0] + o[0] * 1.2, z: s.porta[1] + o[1] * 1.2 }; }
function fora(id) { const s = D(id), o = OFS[s.lado], eixo = ZONAS[s.zona].eixo; return o[0] ? { x: s.porta[0] - o[0] * 1.2, z: eixo } : { x: s.porta[0], z: eixo }; }
// Pontos de ligação: corredor central <-> passagem <-> corredor da ala
const JUNC = { cn: [{ x: X_PASSAGEM, z: 0 }, { x: X_PASSAGEM, z: ZONAS.cn.eixo }], cs: [{ x: X_PASSAGEM, z: 0 }, { x: X_PASSAGEM, z: ZONAS.cs.eixo }] };
function rotaZonas(zA, zB, p) {
  const pts = [];
  if (zA === 'pn' || zA === 'ps') {
    const ala = zA === 'pn' ? 'cn' : 'cs'; pts.push({ x: X_PASSAGEM, z: p.z });
    if (zB === ala || zB === zA) { if (zB === ala) pts.push(JUNC[ala][1]); return pts; }
    pts.push(JUNC[ala][0]); zA = 'corredor';
  }
  if (zA === zB) return pts;
  if (zA !== 'corredor') pts.push(JUNC[zA][1], JUNC[zA][0]);
  if (zB !== 'corredor') pts.push(JUNC[zB][0], JUNC[zB][1]);
  return pts;
}
function montarCaminho(p, d) {
  let a = salaEm(p.x, p.z); const b = d.sala, pts = [];
  if (!ehZona(a) && !D(a)) a = 'corredor';
  const zonaDe = (id) => ehZona(id) ? id : D(id).zona;
  if (!ehZona(a)) { pts.push(dentro(a)); if (a !== b) pts.push(fora(a)); }
  if (a !== b) pts.push(...rotaZonas(zonaDe(a), zonaDe(b), p));
  if (!ehZona(b)) {
    if (a !== b) pts.push(fora(b), dentro(b));
    const din = dentro(b), ap = d.ap || d, ladoZ = D(b).lado === 'n' || D(b).lado === 's';
    pts.push(ladoZ ? { x: ap.x, z: din.z } : { x: din.x, z: ap.z }, { x: ap.x, z: ap.z });
  }
  pts.push({ x: d.x, z: d.z });
  return pts;
}

function lugaresDisponiveis(lista) { return lista.filter(l => D(l.sala) && l.nivel < nivel(l.sala)); }
// Decide para onde cada pessoa deve ir agora
function planejarRotina() {
  const h = E.hora, noite = h >= 22 || h < 6, refeicao = (h >= 7 && h < 8) || (h >= 12 && h < 13) || (h >= 19 && h < 20);
  const camas = lugaresDisponiveis(C.camas), assentos = lugaresDisponiveis(C.assentos), leitos = lugaresDisponiveis(C.leitosMed);
  const salasLazer = salasDoTipo('lazer'); let iLazer = 0;
  let iCama = 0, iAss = 0, iLeito = 0, iChao = 0; const iTrab = {};
  const ordem = [...E.pessoas].sort((a, b) => a.id - b.id);
  for (const p of ordem) {
    if (p.emMissao) continue;
    let d = null;
    if (E.missao && E.missao.fase === 'embarque' && E.missao.piloto === p.id) d = { key: 'embarque', x: PAD.x + 1.8, z: 1.6, sala: 'hangar', pose: 'parado', ry: -Math.PI / 2 };
    else if (p.saude < 45 && iLeito < leitos.length) { const l = leitos[iLeito++]; d = { key: 'leito' + l.x + l.z, x: l.ap.x, z: l.ap.z, ap: l.ap, sala: l.sala, pose: 'leito', deitar: { x: l.x, y: l.y, z: l.z, cab: l.cab } }; }
    else if (noite) {
      if (iCama < camas.length) { const c = camas[iCama++]; d = { key: 'cama' + c.x + c.y + c.z, x: c.ap.x, z: c.ap.z, ap: c.ap, sala: c.sala, pose: 'dormir', deitar: { x: c.x, y: c.y, z: c.z, cab: c.cab } }; }
      else { const k = iChao++, x = -20 + (k % 18) * 2.1, z = k % 36 < 18 ? 0.9 : -0.9; d = { key: 'chao' + k, x, z, sala: 'corredor', pose: 'dormir', deitar: { x: x + 0.8, y: 0.0, z, cab: 0 } }; }
    } else if (refeicao) {
      if (iAss < assentos.length) { const a = assentos[iAss++]; d = { key: 'assento' + a.x + a.z, x: a.ap.x, z: a.ap.z, ap: a.ap, sala: a.sala, pose: 'sentar', sentar: a }; }
      else { const k = iAss++ - assentos.length, x = -10 + (k % 9) * 1.0, z = 10.2 - Math.floor(k / 9) * 0.7; d = { key: 'fila' + k, x, z, sala: 'refeit', pose: 'comer', ry: 0 }; }
    } else if (p.funcao !== 'ocioso') {
      const sp = C.spots[p.funcao] || [], i = iTrab[p.funcao] = (iTrab[p.funcao] ?? -1) + 1, s = sp[i % sp.length];
      if (s) d = { key: 'trab' + p.funcao + i, x: s.x, z: s.z, sala: p.funcao, pose: 'trabalhar', ry: s.ry };
    }
    if (!d && salasLazer.length && (p.id % 3 !== 0)) {
      // de folga: vai para uma sala de lazer, se houver lugar
      const vagasL = salasLazer.flatMap(id => (C.spots[id] || []).map(s => ({ ...s, sala: id })));
      const s = vagasL[iLazer++];
      if (s) d = { key: 'lazer' + s.sala + s.x + s.z, x: s.x, z: s.z, sala: s.sala, pose: s.sentar ? 'sentar' : 'parado', ry: s.ry, sentar: s.sentar ? { x: s.x, z: s.z, ry: s.ry, y: -0.08 } : null };
    }
    if (!d) {
      // lazer: anda pela nave de vez em quando
      if (!p._ia.lazer || Math.random() < 0.002) { const op = [['refeit', -6.5 + rnd(-3, 3), rnd(4.2, 9.8)], ['dorm', rnd(2, 14), rnd(3.4, 4.6)], ['corredor', rnd(-20, 14), rnd(-1.2, 1.2)]][rndi(0, 2)]; p._ia.lazer = { key: 'lazer' + Math.random(), x: op[1], z: op[2], sala: op[0], pose: 'parado', ry: rnd(-3, 3) }; }
      d = p._ia.lazer;
    }
    if (d.key !== p._ia.alvoKey) { p._ia.alvoKey = d.key; p._ia.dest = d; p._ia.caminho = montarCaminho(p, d); p._ia.pose = 'andar'; }
  }
}

// Move e anima os bonecos (tempo real)
function animarPessoas(dt) {
  const vel = E.vel, passo = 2.0 * Math.min(vel, 3) * dt;
  for (const p of E.pessoas) {
    const b = vis3d.get(p.id); if (!b || !b.visible) continue;
    const ia = p._ia, U = b.userData; ia.fase += dt * (vel ? 1 : 0);
    if (ia.caminho.length && vel > 0) {
      const alvo = ia.caminho[0], dx = alvo.x - p.x, dz = alvo.z - p.z, dd = Math.hypot(dx, dz);
      if (dd <= passo) { p.x = alvo.x; p.z = alvo.z; ia.caminho.shift(); }
      else { p.x += dx / dd * passo; p.z += dz / dd * passo; p.ry = suaveAng(p.ry, Math.atan2(dx, dz), dt * 12); }
      if (!ia.caminho.length) ia.pose = ia.dest.pose;
      poseAndar(U, ia.fase * 9 * Math.min(vel, 3)); U.corpo.rotation.x = 0; U.corpo.position.set(0, 0, 0);
      b.position.set(p.x, Math.abs(Math.sin(ia.fase * 9 * Math.min(vel, 3))) * 0.05, p.z); b.rotation.y = p.ry;
      continue;
    }
    const d = ia.dest || {};
    if ((ia.pose === 'dormir' || ia.pose === 'leito') && d.deitar) {
      const dt_ = d.deitar, cab = dt_.cab;
      U.corpo.rotation.x = -Math.PI / 2; zerar(U);
      if (cab === 0) { b.rotation.y = -Math.PI / 2; b.position.set(dt_.x, dt_.y + 0.2, dt_.z); }
      else { b.rotation.y = cab < 0 ? 0 : Math.PI; b.position.set(dt_.x, dt_.y + 0.2, dt_.z - cab * 0.8); }
      U.corpo.position.y = Math.sin(ia.fase * 1.5) * 0.01;
    } else if (ia.pose === 'sentar' && d.sentar) {
      U.corpo.rotation.x = 0; zerar(U); U.pE.rotation.x = U.pD.rotation.x = -1.4; U.bE.rotation.x = U.bD.rotation.x = -0.9 + Math.sin(ia.fase * 4) * 0.25;
      b.rotation.y = d.sentar.ry; b.position.set(d.sentar.x, d.sentar.y ?? -0.18, d.sentar.z);
    } else if (ia.pose === 'trabalhar') {
      U.corpo.rotation.x = 0; zerar(U); U.bE.rotation.x = -0.9 + Math.sin(ia.fase * 5) * 0.25; U.bD.rotation.x = -0.9 + Math.cos(ia.fase * 4.3) * 0.25;
      b.position.set(p.x, 0, p.z); p.ry = suaveAng(p.ry, d.ry ?? p.ry, dt * 6); b.rotation.y = p.ry;
    } else {
      U.corpo.rotation.x = 0; zerar(U); U.bE.rotation.z = -0.08; U.bD.rotation.z = 0.08; U.corpo.position.y = Math.sin(ia.fase * 2) * 0.01;
      b.position.set(p.x, 0, p.z); if (d.ry !== undefined) { p.ry = suaveAng(p.ry, d.ry, dt * 4); } b.rotation.y = p.ry;
      if (ia.pose === 'comer') U.bD.rotation.x = -1 + Math.sin(ia.fase * 3) * 0.3;
    }
  }
}
function poseAndar(U, f) { const s = Math.sin(f); U.pE.rotation.x = s * 0.6; U.pD.rotation.x = -s * 0.6; U.bE.rotation.x = -s * 0.5; U.bD.rotation.x = s * 0.5; U.bE.rotation.z = U.bD.rotation.z = 0; }
function zerar(U) { for (const k of ['pE', 'pD', 'bE', 'bD']) U[k].rotation.set(0, 0, 0); }
function suaveAng(a, b, k) { let d = ((b - a + Math.PI) % (Math.PI * 2) + Math.PI * 2) % (Math.PI * 2) - Math.PI; return a + d * Math.min(1, k); }

function statusPessoa(p) {
  if (p.emMissao) return 'Em missão de resgate';
  const ia = p._ia, d = ia.dest || {};
  if (ia.pose === 'andar') return 'Caminhando' + (d.sala && D(d.sala) ? ' para ' + D(d.sala).nome : '');
  return { dormir: d.sala === 'corredor' ? 'Dormindo no chão (sem cama!)' : 'Dormindo', leito: 'Em tratamento', sentar: D(d.sala)?.tipo === 'lazer' ? 'Relaxando no sofá' : 'Comendo', comer: 'Comendo em pé (faltam mesas)', trabalhar: 'Trabalhando: ' + D(d.sala)?.nome, parado: D(d.sala)?.tipo === 'lazer' ? 'Relaxando na ' + D(d.sala).nome : 'Descansando' }[ia.pose] || '—';
}

// ======================= INTERFACE =======================
const ICO = {
  pessoas: '<svg viewBox="0 0 24 24" fill="none" stroke="#7dffef" stroke-width="2"><circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.5 2.7-6 6-6s6 2.5 6 6"/><circle cx="17" cy="9" r="2.4"/><path d="M16 14.2c3 .2 5 2.4 5 5.3"/></svg>',
  comida: '<svg viewBox="0 0 24 24" fill="none" stroke="#9dff5c" stroke-width="2"><path d="M12 21c-5-2-7-6-6-11 3 0 6 2 6 6 0-4 3-6 6-6 1 5-1 9-6 11z"/><path d="M12 16V5"/><path d="M12 7c-1-2-3-3-5-3"/></svg>',
  o2: '<svg viewBox="0 0 24 24" fill="none" stroke="#5ce1ff" stroke-width="2"><circle cx="9" cy="12" r="5"/><path d="M16 14h4l-4 5h4"/></svg>',
  energia: '<svg viewBox="0 0 24 24" fill="none" stroke="#ffd23f" stroke-width="2"><path d="M13 2 4 14h7l-1 8 9-12h-7z"/></svg>',
  pecas: '<svg viewBox="0 0 24 24" fill="none" stroke="#ff8a2a" stroke-width="2"><circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/></svg>',
  moral: '<svg viewBox="0 0 24 24" fill="none" stroke="#ff7ad9" stroke-width="2"><path d="M12 20s-7-4.3-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.7-7 10-7 10z"/></svg>',
  resg: '<svg viewBox="0 0 24 24" fill="none" stroke="#b88bff" stroke-width="2"><path d="M12 2c3 3 4 7 3 12H9C8 9 9 5 12 2z"/><path d="M9 14l-3 3v3l3-2M15 14l3 3v3l-3-2"/><circle cx="12" cy="9" r="1.5"/></svg>',
};
const fmt = (v, c = 0) => (Math.round(v * 10 ** c) / 10 ** c).toLocaleString('pt-BR', { minimumFractionDigits: c, maximumFractionDigits: c });
const cacheHTML = new Map();
function html(sel_, h) { if (cacheHTML.get(sel_) !== h) { cacheHTML.set(sel_, h); $(sel_).innerHTML = h; } }
const sinalTxt = (v, c = 1) => `<span class="${v > 0.05 ? 'pos' : v < -0.05 ? 'neg' : 'neu'}">${v > 0 ? '+' : ''}${fmt(v, c)}</span>`;

function hudRecursos() {
  const pop = E.pessoas.length, sobra = R.comidaProd - R.comidaCons;
  const recs = [
    ['pessoas', 'Tripulação', `${pop}/${R.camas}`, pop > R.camas ? '<span class="neg">sem cama: ' + (pop - R.camas) + '</span>' : `<span class="neu">${E.pessoas.filter(p => p.funcao === 'ocioso').length} sem função</span>`, pop > R.camas],
    ['comida', 'Comida', `${fmt(E.comida)}<small style="font-size:10px;color:#7f93ab">/${R.capComida}</small>`, sinalTxt(sobra) + '/dia', E.comida < pop * 1.5],
    ['o2', 'Oxigênio', fmt(E.o2) + '%', sinalTxt(R.o2Prod - R.o2Cons) + '/dia', E.o2 < 30 || E.ev.vazamento > 0],
    ['energia', 'Energia', `${fmt(R.prodE)}/${fmt(R.consE)}`, R.ef < 1 ? `<span class="neg">${fmt(R.ef * 100)}% eficiência</span>` : '<span class="pos">estável</span>', R.ef < 1],
    ['pecas', 'Peças', fmt(E.pecas), '<span class="neu">melhorias</span>', false],
    ['moral', 'Moral', fmt(E.moral) + '%', E.moral < 35 ? '<span class="neg">baixa</span>' : E.moral > 70 ? '<span class="pos">alta</span>' : '<span class="neu">ok</span>', E.moral < 30],
    ['resg', 'Resgatados', `${E.resgatados}/${META_RESGATES}`, `<span class="neu">${E.mortos} perdas</span>`, false],
  ];
  html('#recursos', recs.map(([ic, l, v, t, al]) => `<div class="rec${al ? ' alerta' : ''}${sel && sel.tipo === 'recurso' && sel.id === ic ? ' sel' : ''}" title="${l} — toque para ver de onde vem" ${ic !== 'resg' ? `data-recurso="${ic}"` : 'data-aba="radar"'}>${ICO[ic]}<div><div class="rl">${l}</div><div class="rv">${v}</div><div class="rt">${t}</div></div></div>`).join(''));
  $('#dia').textContent = 'DIA ' + E.dia; $('#hora').textContent = String(Math.floor(E.hora)).padStart(2, '0') + ':' + String(Math.floor((E.hora % 1) * 60 / 10) * 10).padStart(2, '0');
}

function hudSetores() {
  const linha = (id) => {
    const s = D(id), n = nivel(id), cor = '#' + s.cor.toString(16).padStart(6, '0');
    let v = s.trabalho ? `${membros(id).length}/${vagas(id)}` : s.tipo === 'dorm' ? `${s.camas[n - 1]}🛏` : s.tipo === 'deposito' ? `${Math.round(E.comida / R.capComida * 100)}%` : s.moral ? `+${s.moral[n - 1]}♥` : '';
    return `<div class="setor${sel && sel.tipo === 'sala' && sel.id === id ? ' sel' : ''}" data-sala="${id}"><span class="bola" style="color:${cor};background:${cor}"></span><span class="sn">${s.nome}</span><span class="niv">${'★'.repeat(n)}</span><span class="sv">${v}</span></div>`;
  };
  const obras = E.modulos.filter(m => m.obra > 0).map(m => `<div class="setor${sel && sel.tipo === 'lote' && sel.id === m.lote ? ' sel' : ''}" data-lote="${m.lote}"><span class="bola" style="color:#ffd23f;background:#ffd23f"></span><span class="sn">🏗 ${m.nome}</span><span class="sv">${Math.round((1 - m.obra / HORAS_OBRA) * 100)}%</span></div>`).join('');
  const mods = salasAtivas().filter(id => !BASE.has(id));
  html('#listaSetores', ORDEM_SALAS.map(linha).join('') + (mods.length || obras ? '<div class="sep">EXPANSÃO</div>' + mods.map(linha).join('') + obras : '') +
    `<button class="btConstruir" data-construir-menu>🏗 Construir sala (${Object.keys(LOTES).length - E.modulos.length} lotes)</button>`);
}

let sel = null, chavePainel = '', confDemolir = null;
const telaPequena = () => matchMedia('(max-width:950px), (max-height:560px)').matches;
function selecionar(s) {
  if (s && telaPequena()) { ['setores', 'radar', 'registro'].forEach(a => $('#' + a).classList.remove('aberto')); document.querySelectorAll('#abas button').forEach(b => b.classList.remove('on')); }
  if (sel && sel.tipo === 'pessoa') { const b = vis3d.get(sel.id); if (b) b.userData.anel.visible = false; }
  if (sel && sel.tipo === 'sinal') { const f = C.farois.get(sel.id); if (f) f.userData.sel = false; }
  sel = s; chavePainel = '';
  const area = s && s.tipo === 'sala' && D(s.id) ? D(s.id) : s && s.tipo === 'lote' ? LOTES[s.id] : null;
  C.marcarArea(area, area ? (area.cor ?? 0xffd23f) : 0);
  if (s && s.tipo === 'pessoa') { const b = vis3d.get(s.id); if (b) b.userData.anel.visible = true; }
  if (s && s.tipo === 'sinal') { const f = C.farois.get(s.id); if (f) f.userData.sel = true; }
  atualizarUI(true);
}

function painelSala(id) {
  const s = D(id), n = nivel(id), M = membros(id), custo = s.custo[n - 1], t = s.tipo;
  let linhas = '';
  const L = (a, b) => linhas += `<div class="linha"><span>${a}</span><b>${b}</b></div>`;
  const parte = (v, tot) => tot > 0 ? ` <span class="neu">(${fmt(v / tot * 100)}%)</span>` : '';
  if (t === 'hidro') { L('Produção desta sala', '+' + fmt(producaoSala(id).v, 1) + '/dia'); L('Produção total de comida', sinalTxt(R.comidaProd) + '/dia'); L('Consumo da tripulação', `<span class="neg">-${R.comidaCons}</span>/dia`); if (E.ev.praga > 0) L('Praga ativa', `<span class="neg">${Math.ceil(E.ev.praga)}h</span>`); }
  if (t === 'suporte') { L('Produção desta sala', '+' + fmt(producaoSala(id).v, 1) + '%/dia'); L('Produção total de O₂', sinalTxt(R.o2Prod) + '%/dia'); L('Consumo', `<span class="neg">-${fmt(R.o2Cons, 1)}</span>%/dia`); if (E.ev.vazamento > 0) L('Brecha no casco', `<span class="neg">vazando</span>`); }
  if (t === 'reator') { L('Geração desta sala', fmt(producaoSala(id).v, 1) + ' MW'); L('Geração total', fmt(R.prodE, 1) + ' MW'); L('Consumo da nave', fmt(R.consE, 1) + ' MW'); L('Eficiência', fmt(R.ef * 100) + '%'); if (E.ev.tempestade > 0) L('Tempestade solar', `<span class="neg">${Math.ceil(E.ev.tempestade)}h</span>`); }
  if (t === 'ponte') L('Sinais esperados', fmt(R.taxaSinal, 1) + '/dia');
  if (t === 'enferm') { L('Leitos', C.leitosMed.filter(l => l.sala === id && l.nivel < n).length); L('Recuperação de saúde', '+' + fmt(R.cura, 1) + '/dia'); }
  if (t === 'dorm') { L('Camas nesta sala', s.camas[n - 1]); L('Tripulação / camas na nave', `${E.pessoas.length}/${R.camas}`); if (E.pessoas.length > R.camas) L('Sem cama', `<span class="neg">${E.pessoas.length - R.camas}</span>`); }
  if (t === 'refeit') { L('Lugares à mesa', C.assentos.filter(a => a.nivel < n).length); L('Bônus de moral', '+' + s.moral[n - 1]); }
  if (t === 'lazer') { L('Bônus de moral', '+' + s.moral[n - 1]); L('Lugares de descanso', (C.spots[id] || []).length); }
  if (t === 'oficina') { L('Peças desta oficina', '+' + fmt(producaoSala(id).v, 1) + '/dia'); L('Peças fabricadas (total)', '+' + fmt(R.pecasProd, 1) + '/dia'); }
  if (t === 'deposito') { L('Capacidade desta sala', s.capComida[n - 1]); L('Comida guardada', `${fmt(E.comida)}/${R.capComida}`); }
  if (t === 'hangar') { L('Lançadeira', estadoLancTxt()); L('Risco reduzido', `-${(nivel('hangar') - 1) * 18}%`); }
  if (s.energia) L('Consumo de energia', fmt(s.energia * (1 + 0.3 * (n - 1)), 1) + ' MW');
  let trabs = '';
  if (s.trabalho) {
    trabs = `<div class="linha"><span>${s.trabalho}s</span><b>${M.length}/${vagas(id)}</b></div><div class="lista">` +
      M.map(p => `<div class="trab"><span class="nm" data-pessoa="${p.id}">${p.nome}${p.emMissao ? ' 🚀' : ''}</span><div class="mini"><i style="width:${p.saude}%;background:${corSaude(p.saude)}"></i></div><button data-remover="${p.id}" title="Tirar da função">✕</button></div>`).join('') +
      `</div><div class="acoes"><button data-designar="${id}" ${vagasLivres(id) <= 0 || !ociosoDisponivel() ? 'disabled' : ''}>+ Designar ${s.trabalho.toLowerCase()}</button></div>`;
  }
  const up = n < 3 ? `<button class="prim" data-melhorar="${id}" ${E.pecas < custo ? 'disabled' : ''}>Melhorar → nível ${n + 1} · ${custo} peças</button>` : '<button disabled>Nível máximo</button>';
  const dem = s.modulo ? `<button class="perigo" data-demolir="${id}" title="Devolve metade das peças">${confDemolir === id ? 'Confirmar demolição?' : 'Demolir'}</button>` : '';
  return `<button class="fechar" data-fechar>✕</button><h2><span class="bola" style="width:12px;height:12px;border-radius:50%;background:#${s.cor.toString(16).padStart(6, '0')}"></span>${s.nome}</h2>
    <div class="niveis">${[1, 2, 3].map(k => `<i class="${k <= n ? 'on' : ''}"></i>`).join('')}</div><div class="desc">${s.desc}</div>${linhas}${trabs}<div class="acoes">${up}${dem}</div>`;
}
const corSaude = (v) => v > 60 ? 'var(--verde)' : v > 30 ? 'var(--ouro)' : 'var(--verm)';
const ociosoDisponivel = () => E.pessoas.find(p => p.funcao === 'ocioso' && p.idade >= 14 && !p.emMissao);

function painelPessoa(p) {
  const opcoes = ['ocioso', ...comTrabalho()].map(f => { const ok = f === 'ocioso' || f === p.funcao || vagasLivres(f) > 0; return `<option value="${f}" ${f === p.funcao ? 'selected' : ''} ${ok && (p.idade >= 14 || f === 'ocioso') ? '' : 'disabled'}>${nomeFuncao(f)}${f !== 'ocioso' ? ` (${membros(f).length}/${vagas(f)})` : ''}</option>`; }).join('');
  return `<button class="fechar" data-fechar>✕</button><h2>${p.nome}</h2><div class="desc">${p.idade < 1 ? 'Recém-nascido' : p.idade + ' anos'} · ${nomeFuncao(p.funcao)}</div>
    <div class="linha"><span>Saúde</span><b>${fmt(p.saude)}%</b></div><div class="barra"><i style="width:${p.saude}%;background:${corSaude(p.saude)}"></i></div>
    <div class="linha"><span>Situação</span><b style="font-family:Rajdhani;font-size:14px">${statusPessoa(p)}</b></div>
    <div style="margin-top:10px"><div class="rl" style="color:var(--apagado);font-size:12px;margin-bottom:4px">FUNÇÃO</div><select data-funcao="${p.id}" ${p.emMissao || p.idade < 14 ? 'disabled' : ''}>${opcoes}</select></div>
    <div class="acoes"><button data-seguir="${p.id}">${seguir === p.id ? 'Parar de seguir' : '👁 Seguir com a câmera'}</button></div>`;
}

// ---------- construção ----------
function painelLote(loteId) {
  const L = LOTES[loteId], m = E.modulos.find(x => x.lote === loteId);
  const titulo = `<button class="fechar" data-fechar>✕</button><h2>🏗 Lote ${loteId} · Ala ${L.norte ? 'Norte' : 'Sul'}</h2>`;
  if (m && m.obra > 0) {
    const f = 1 - m.obra / HORAS_OBRA;
    return titulo + `<div class="desc">Construindo: <b>${m.nome}</b>. Drones de montagem trabalhando.</div><div class="barra"><i style="width:${f * 100}%;background:linear-gradient(90deg,#ffd23f,#ffef9a)"></i></div>
      <div class="linha"><span>Tempo restante</span><b>${fmt(m.obra, 1)} h</b></div><div class="acoes"><button class="perigo" data-cancelar="${loteId}">Cancelar obra (devolve as peças)</button></div>`;
  }
  const opcoes = Object.entries(TIPOS_MODULO).map(([t, T]) => {
    const cor = '#' + T.cor.toString(16).padStart(6, '0'), qtd = salasDoTipo(t).length;
    const ef = T.trabalho ? `+${T.vagas[0]} ${T.trabalho.toLowerCase()}s` : T.camas ? `+${T.camas[0]} camas` : T.capComida ? `+${T.capComida[0]} de estoque` : T.moral ? `+${T.moral[0]} de moral` : '';
    return `<div class="opcao" style="border-left-color:${cor}"><div class="o1"><b>${T.nome}</b><span class="tag" style="color:${E.pecas >= T.preco ? 'var(--ouro)' : 'var(--verm)'}">⚙ ${T.preco}</span></div>
      <div class="o2">${T.desc}</div><div class="o2"><span class="pos">${ef}</span> · ⚡ ${T.energia} MW${qtd ? ` · já tem ${qtd}` : ''}</div>
      <button class="prim" data-construir="${loteId}:${t}" ${E.pecas < T.preco ? 'disabled' : ''}>Construir (${HORAS_OBRA} h)</button></div>`;
  }).join('');
  return titulo + `<div class="desc">Escolha que sala construir neste lote. A obra leva ${HORAS_OBRA} horas e a sala nova começa no nível 1.</div><div class="opcoes">${opcoes}</div>`;
}
function construir(loteId, tipo) {
  const T = TIPOS_MODULO[tipo];
  if (!T || E.pecas < T.preco || E.modulos.some(m => m.lote === loteId)) return;
  E.pecas -= T.preco;
  const qtd = E.modulos.filter(m => m.tipo === tipo).length + 1;
  const m = { id: 'm' + (E.proxId++), tipo, lote: loteId, nome: qtd > 1 ? `${T.nome} ${qtd}` : T.nome, obra: HORAS_OBRA };
  E.modulos.push(m); C.mostrarObra(loteId, tipo);
  registrar(`Obra iniciada: ${m.nome} no lote ${loteId}.`, 'info'); aviso(`🏗 Construindo ${m.nome}`, 'info');
  atualizarUI(true);
}
function ativarModulo(m) {
  const d = defModulo(m); DEFS[m.id] = d; if (!E.niveis[m.id]) E.niveis[m.id] = 1;
  C.construirModulo(d); C.ajustarNivel(m.id, E.niveis[m.id]);
}
function atualizarObras(dh) {
  for (const m of E.modulos) {
    if (!(m.obra > 0)) continue;
    m.obra -= dh; C.progressoObra(m.lote, 1 - Math.max(0, m.obra) / HORAS_OBRA);
    if (m.obra <= 0) {
      m.obra = 0; ativarModulo(m); E.moralExtra += 3;
      registrar(`${m.nome} pronta! Já pode ser usada.`, 'bom'); aviso(`✔ ${m.nome} construída!`, 'bom');
      if (sel && sel.tipo === 'lote' && sel.id === m.lote) selecionar({ tipo: 'sala', id: m.id });
      E.pessoas.forEach(p => p._ia.alvoKey = null);
    }
  }
}
function demolir(id, cancelar) {
  const m = E.modulos.find(x => x.id === id); if (!m) return;
  const T = TIPOS_MODULO[m.tipo];
  E.pessoas.forEach(p => { if (p.funcao === id && !p.emMissao) mudarFuncao(p, 'ocioso'); });
  if (E.pessoas.some(p => p.funcao === id)) { aviso('Espere o piloto voltar antes de demolir.', 'ruim'); return; }
  const volta = cancelar ? T.preco : Math.floor(T.preco / 2);
  E.pecas += volta; E.modulos = E.modulos.filter(x => x !== m); delete DEFS[id]; delete E.niveis[id];
  C.removerModulo(id, m.lote);
  E.pessoas.forEach(p => p._ia.alvoKey = null);
  registrar(cancelar ? `Obra de ${m.nome} cancelada (+${volta} peças).` : `${m.nome} foi demolida (+${volta} peças).`, 'info');
  selecionar(null);
}
function painelSinal(s) {
  const motivo = podeEnviar(), risco = riscoEfetivo(s);
  return `<button class="fechar" data-fechar>✕</button><h2>📡 ${s.nome}</h2><div class="desc">Sinal de socorro captado pela ponte de comando.</div>
    <div class="linha"><span>Distância</span><b>${fmt(s.dist)} km</b></div><div class="linha"><span>Sobreviventes estimados</span><b>${s.pessoas}</b></div>
    <div class="linha"><span>Suprimentos</span><b>${s.comida} rações · ${s.pecas} peças</b></div><div class="linha"><span>Risco</span><b style="color:${corRisco(risco)}">${fmt(risco * 100)}%</b></div>
    <div class="linha"><span>Duração da missão</span><b>≈ ${fmt(duracaoViagem(s) * 2 + 7)} h</b></div><div class="linha"><span>Sinal some em</span><b>${fmt(Math.max(0, s.expira - horaAbs()))} h</b></div>
    <div class="acoes"><button class="prim" data-enviar="${s.id}" ${motivo || s.emMissao ? 'disabled' : ''}>🚀 Enviar lançadeira</button></div>${motivo && !s.emMissao ? `<div class="desc" style="color:var(--ouro)">${motivo}</div>` : ''}`;
}
const corRisco = (r) => r < 0.15 ? 'var(--verde)' : r < 0.3 ? 'var(--ouro)' : 'var(--verm)';

function estadoLancTxt() {
  if (E.lanc.reparo > 0) return `Em reparo (${Math.ceil(E.lanc.reparo)}h)`;
  if (!E.missao) return 'Na doca, pronta';
  return { embarque: 'Piloto embarcando', decolar: 'Decolando', sair: 'Saindo da baía', ir: 'A caminho', resgatar: 'Resgatando', voltar: 'Voltando', entrar: 'Entrando na baía', pousar: 'Pousando' }[E.missao.fase];
}

function hudRadar() {
  const M = E.missao, pil = pilotoDisponivel();
  html('#estadoLanc', `<b>LANÇADEIRA</b>${estadoLancTxt()}<br><span style="color:var(--apagado)">Piloto: ${M ? (E.pessoas.find(p => p.id === M.piloto)?.nome || '—') : pil ? pil.nome : '<span class="neg">nenhum</span>'}</span>
    <br><span style="color:var(--apagado)">Sinais: ${E.sinais.length}</span>${M && M.fase !== 'embarque' ? '<br><button data-focar-lanc style="margin-top:6px;padding:3px 8px;font-size:12px">Ver lançadeira</button>' : ''}`);
  const motivo = podeEnviar();
  html('#sinais', E.sinais.length ? E.sinais.map(s => { const r = riscoEfetivo(s); return `<div class="sinal${sel && sel.tipo === 'sinal' && sel.id === s.id ? ' sel' : ''}" data-sinal="${s.id}">
      <div class="s1"><span>${s.nome}</span><span class="tag" style="color:${corRisco(r)}">${fmt(r * 100)}% risco</span></div>
      <div class="s2"><span>👥 ${s.pessoas}</span><span>🌱 ${s.comida}</span><span>⚙ ${s.pecas}</span><span>${fmt(s.dist)} km</span><span>⏳ ${fmt(Math.max(0, s.expira - horaAbs()))}h</span></div>
      ${s.emMissao ? '<div class="s2" style="color:var(--ciano2)">Lançadeira em rota…</div>' : sel && sel.tipo === 'sinal' && sel.id === s.id ? `<button class="prim" data-enviar="${s.id}" ${motivo ? 'disabled title="' + motivo + '"' : ''}>🚀 Enviar lançadeira</button>` : ''}</div>`; }).join('')
    : '<div class="vazio">Nenhum sinal no momento. Operadores na Ponte aumentam a detecção.</div>');
}

function desenharRadar(t) {
  const cv = $('#cRadar'), g = cv.getContext('2d'), W = cv.width, c = W / 2, esc_ = (c - 8) / 130;
  g.clearRect(0, 0, W, W);
  g.strokeStyle = 'rgba(92,225,255,.18)'; g.lineWidth = 1.5; for (const r of [0.33, 0.66, 1]) { g.beginPath(); g.arc(c, c, (c - 6) * r, 0, 7); g.stroke(); }
  g.beginPath(); g.moveTo(c, 6); g.lineTo(c, W - 6); g.moveTo(6, c); g.lineTo(W - 6, c); g.stroke();
  const a = t * 1.2, gr = g.createConicGradient ? g.createConicGradient(a, c, c) : null;
  if (gr) { gr.addColorStop(0, 'rgba(92,225,255,.35)'); gr.addColorStop(0.12, 'rgba(92,225,255,0)'); gr.addColorStop(1, 'rgba(92,225,255,0)'); g.fillStyle = gr; g.beginPath(); g.arc(c, c, c - 6, 0, 7); g.fill(); }
  g.fillStyle = '#7dffef'; g.fillRect(c - 7, c - 2.5, 14, 5);
  for (const s of E.sinais) { const x = c + (s.pos.x + 4) * esc_, y = c + s.pos.z * esc_; g.fillStyle = corRisco(riscoEfetivo(s)).replace('var(--verde)', '#4dffb8').replace('var(--ouro)', '#ffd23f').replace('var(--verm)', '#ff5b6e'); g.globalAlpha = 0.6 + 0.4 * Math.sin(t * 4 + s.id); g.beginPath(); g.arc(x, y, sel && sel.id === s.id ? 7 : 5, 0, 7); g.fill(); g.globalAlpha = 1; }
  if (E.missao && E.missao.fase !== 'embarque') { const L = C.lancadeira.position; g.fillStyle = '#fff'; g.beginPath(); g.arc(c + (L.x + 4) * esc_, c + L.z * esc_, 3.5, 0, 7); g.fill(); }
}

function hudPainel() {
  const pn = $('#painel');
  if (!sel) { pn.classList.add('oculto'); return; }
  let h = '';
  if (sel.tipo === 'sala' && D(sel.id)) h = painelSala(sel.id);
  else if (sel.tipo === 'lote' && LOTES[sel.id]) { const m = E.modulos.find(x => x.lote === sel.id); if (m && !(m.obra > 0)) { sel = { tipo: 'sala', id: m.id }; h = painelSala(m.id); } else h = painelLote(sel.id); }
  else if (sel.tipo === 'pessoa') { const p = E.pessoas.find(x => x.id === sel.id); if (!p) { sel = null; pn.classList.add('oculto'); return; } h = painelPessoa(p); }
  else if (sel.tipo === 'recurso') h = painelRecurso(sel.id);
  else if (sel.tipo === 'sinal') { const s = E.sinais.find(x => x.id === sel.id); if (!s) { sel = null; pn.classList.add('oculto'); return; } h = painelSinal(s); }
  else { sel = null; pn.classList.add('oculto'); return; }
  if (h !== chavePainel) { pn.innerHTML = h; chavePainel = h; }
  pn.classList.remove('oculto');
}

let ultUI = 0;
function atualizarUI(forcar) {
  const agora = performance.now(); if (!forcar && agora - ultUI < 250) return; ultUI = agora;
  calcular(); hudRecursos(); hudSetores(); hudPainel(); hudRadar(); hudRotulos();
  $('#alertaTela').style.opacity = alertaAtivo() ? 0.6 : 0;
  document.querySelectorAll('#vel button').forEach(b => b.classList.toggle('ativo', +b.dataset.v === E.vel));
}
const alertaAtivo = () => E.ev.vazamento > 0 || E.o2 < 25 || E.comida <= 0;

function registrar(txt, tipo = 'info') {
  const h = `D${E.dia} ${String(Math.floor(E.hora)).padStart(2, '0')}h`; E.log.push({ h, txt, tipo }); if (E.log.length > 60) E.log.shift();
  const el = document.createElement('div'); el.className = tipo; el.innerHTML = `<span>${h}</span>${txt}`; const log = $('#log'); log.prepend(el); while (log.children.length > 60) log.lastChild.remove();
}
function aviso(txt, tipo = 'info') { const el = document.createElement('div'); el.className = 'toast caixa ' + tipo; el.textContent = txt; $('#toasts').append(el); setTimeout(() => el.remove(), 4200); while ($('#toasts').children.length > 4) $('#toasts').firstChild.remove(); }

// ---------- eventos da interface ----------
document.addEventListener('pointerdown', (e) => {
  if (e.button !== 0) return;
  const t = e.target.closest('[data-sala],[data-pessoa],[data-remover],[data-designar],[data-melhorar],[data-fechar],[data-sinal],[data-enviar],[data-seguir],[data-focar-lanc],[data-lote],[data-construir],[data-cancelar],[data-demolir],[data-construir-menu],#vel button,[data-aba],[data-recurso],[data-cam]');
  if (!t) return; const d = t.dataset;
  if (d.cam) { acaoCamera(d.cam); return; }
  if (d.aba) { const alvo = $('#' + d.aba), abrir = !alvo.classList.contains('aberto'); ['setores', 'radar', 'registro'].forEach(a => $('#' + a).classList.remove('aberto')); document.querySelectorAll('#abas button').forEach(b => b.classList.remove('on')); if (abrir) { alvo.classList.add('aberto'); t.classList.add('on'); if (telaPequena()) selecionar(null); } return; }
  if (!E) return;
  if (d.v !== undefined) { E.vel = +d.v; atualizarUI(true); return; }
  if (d.enviar) { enviarResgate(+d.enviar); return; }
  if (d.remover) { const p = E.pessoas.find(x => x.id === +d.remover); if (p && !p.emMissao) mudarFuncao(p, 'ocioso'); return; }
  if (d.designar) { const p = E.pessoas.filter(p => p.funcao === 'ocioso' && p.idade >= 14 && !p.emMissao).sort((a, b) => b.saude - a.saude)[0]; if (p && mudarFuncao(p, d.designar)) { registrar(`${p.nome} agora: ${nomeFuncao(d.designar).toLowerCase()}.`, 'info'); } return; }
  if (d.melhorar) { const id = d.melhorar, n = E.niveis[id], c = D(id).custo[n - 1]; if (n < 3 && E.pecas >= c) { E.pecas -= c; E.niveis[id]++; C.ajustarNivel(id, E.niveis[id]); registrar(`${D(id).nome} melhorado(a) para o nível ${E.niveis[id]}.`, 'bom'); aviso(`🔧 ${D(id).nome} → nível ${E.niveis[id]}`, 'bom'); E.pessoas.forEach(p => p._ia.alvoKey = null); atualizarUI(true); } return; }
  if (d.fechar !== undefined) { selecionar(null); return; }
  if (d.recurso) { selecionar(sel && sel.tipo === 'recurso' && sel.id === d.recurso ? null : { tipo: 'recurso', id: d.recurso }); return; }
  if (d.seguir) { seguir = seguir === +d.seguir ? null : +d.seguir; chavePainel = ''; atualizarUI(true); return; }
  if (d.focarLanc !== undefined) { const L = C.lancadeira.position; C.focar(L.x, L.z, 80); return; }
  if (d.sinal) { const s = E.sinais.find(x => x.id === +d.sinal); if (s) { if (!(sel && sel.id === s.id)) { selecionar({ tipo: 'sinal', id: s.id }); C.focar((s.pos.x - 4) / 2, s.pos.z / 2, Math.max(90, s.dist * 1.6)); } } return; }
  if (d.pessoa) { selecionar({ tipo: 'pessoa', id: +d.pessoa }); return; }
  if (d.sala) { selecionar({ tipo: 'sala', id: d.sala }); const s = D(d.sala); C.focar((s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2, 34); return; }
  if (d.lote) { selecionar({ tipo: 'lote', id: d.lote }); const L = LOTES[d.lote]; C.focar((L.x0 + L.x1) / 2, (L.z0 + L.z1) / 2, 34); return; }
  if (d.construir) { const [l, t] = d.construir.split(':'); construir(l, t); return; }
  if (d.cancelar) { const m = E.modulos.find(x => x.lote === d.cancelar); if (m) demolir(m.id, true); return; }
  if (d.demolir) { if (confDemolir === d.demolir) { confDemolir = null; demolir(d.demolir); } else { confDemolir = d.demolir; chavePainel = ''; atualizarUI(true); } return; }
  if (d.construirMenu !== undefined) { const livre = Object.keys(LOTES).find(l => !E.modulos.some(m => m.lote === l)); if (livre) { selecionar({ tipo: 'lote', id: livre }); C.focar(-4, 0, 95); } else aviso('Todos os lotes já estão ocupados.', 'ruim'); }
});
document.addEventListener('change', (e) => { const t = e.target; if (t.dataset.funcao) { const p = E.pessoas.find(x => x.id === +t.dataset.funcao); if (p) { chavePainel = ''; if (mudarFuncao(p, t.value)) registrar(`${p.nome} agora: ${nomeFuncao(t.value).toLowerCase()}.`, 'info'); } } });
addEventListener('keydown', (e) => {
  if (!E || e.target.tagName === 'SELECT') return;
  if (e.code === 'Space') { e.preventDefault(); E.vel = E.vel ? 0 : (E._velAnt || 1); if (E.vel) E._velAnt = E.vel; atualizarUI(true); }
  const k = e.key.toLowerCase(); if (k === 'h') acaoCamera('geral'); if (k === 'l') acaoCamera('rotulos'); if (k === 'c') acaoCamera('centro'); if (k === 't') acaoCamera('topo');
  if (e.key === '1') E.vel = 1; if (e.key === '2') E.vel = 2; if (e.key === '3') E.vel = 4; if (e.key === 'Escape') selecionar(null);
  if (['1', '2', '3'].includes(e.key)) { E._velAnt = E.vel; atualizarUI(true); }
});
let seguir = null;
// ---------- controles de câmera na tela (segurar o botão = movimento contínuo) ----------
let segurarCam = null;
const centroDe = (a) => ({ x: (a.x0 + a.x1) / 2, z: (a.z0 + a.z1) / 2 });
function acaoCamera(a) {
  if (['mais', 'menos', 'esq', 'dir', 'cima', 'baixo'].includes(a)) { C.passoCam(a); clearTimeout(segurarCam); segurarCam = setTimeout(() => C.acaoCam = a, 260); return; }
  if (a === 'recolher') { const c = $('#camCtl').classList; c.toggle('min'); localStorage.setItem('arca7_camMin', c.contains('min') ? '1' : '0'); }
  if (a === 'geral') { seguir = null; C.visaoGeral(); }
  if (a === 'topo') C.vistaDeCima();
  if (a === 'rotulos') { mostrarRotulos = !mostrarRotulos; localStorage.setItem('arca7_rotulos', mostrarRotulos ? '1' : '0'); flut.splice(0).forEach(f => f.el.remove()); $('#btRot').classList.toggle('on', mostrarRotulos); if (E) hudRotulos(); else $('#rotulos').classList.add('oculto'); aviso(mostrarRotulos ? '🏷 Rótulos de produção ligados' : 'Rótulos desligados', 'info'); }
  if (a === 'centro' && E) {
    if (sel && sel.tipo === 'sala' && D(sel.id)) { const c = centroDe(D(sel.id)); C.focar(c.x, c.z, 30); }
    else if (sel && sel.tipo === 'lote') { const c = centroDe(LOTES[sel.id]); C.focar(c.x, c.z, 30); }
    else if (sel && sel.tipo === 'pessoa') { const b = vis3d.get(sel.id); if (b) C.focar(b.position.x, b.position.z, 22); }
    else C.visaoGeral();
  }
}
if (localStorage.getItem('arca7_camMin') === '1') $('#camCtl').classList.add('min');
const pararCam = () => { clearTimeout(segurarCam); C.acaoCam = null; };
addEventListener('pointerup', pararCam); addEventListener('pointercancel', pararCam);
// toque/clique duplo: aproxima da sala, segue a pessoa ou dá zoom no ponto
C.aoDuplo = (h, x, y) => {
  if (!E) return C.zoomEm(0.6, x, y);
  if (h && h.tipo === 'sala' && D(h.id)) { selecionar({ tipo: 'sala', id: h.id }); const c = centroDe(D(h.id)); C.focar(c.x, c.z, 26); }
  else if (h && h.tipo === 'lote') { selecionar({ tipo: 'lote', id: h.id }); const c = centroDe(LOTES[h.id]); C.focar(c.x, c.z, 28); }
  else if (h && h.tipo === 'pessoa') { selecionar({ tipo: 'pessoa', id: h.id }); seguir = h.id; C.cam.distD = Math.min(C.cam.distD, 24); }
  else C.zoomEm(0.6, x, y);
};
C.aoClicar = (h) => { if (!E) return; if (!h) { selecionar(null); return; } if (h.tipo === 'sala' && ZONAS[h.id]) { selecionar(null); return; } selecionar({ tipo: h.tipo, id: h.id }); };
let pendHover = null;
C.aoPassar = (x, y) => { pendHover = [x, y]; };
function tooltip() {
  if (!pendHover || !E) return; const [x, y] = pendHover; pendHover = null; const h = C.pegar(x, y), tt = $('#tooltip');
  let txt = '';
  if (h && h.tipo === 'pessoa') { const p = E.pessoas.find(q => q.id === h.id); if (p) txt = `<b>${p.nome}</b> · ${nomeFuncao(p.funcao)}<br><span style="color:var(--apagado)">${statusPessoa(p)} · saúde ${fmt(p.saude)}%</span>`; }
  else if (h && h.tipo === 'sinal') { const s = E.sinais.find(q => q.id === h.id); if (s) txt = `<b>📡 ${s.nome}</b><br><span style="color:var(--apagado)">${s.pessoas} sobreviventes · clique para detalhes</span>`; }
  else if (h && h.tipo === 'sala' && D(h.id)) txt = `<b>${D(h.id).nome}</b> · nível ${nivel(h.id)}`;
  else if (h && h.tipo === 'lote') { const m = E.modulos.find(x => x.lote === h.id); txt = m ? `<b>🏗 ${m.nome}</b> · em obra` : `<b>Lote livre ${h.id}</b> · clique para construir`; }
  if (txt) { tt.innerHTML = txt; tt.style.left = x + 16 + 'px'; tt.style.top = y + 14 + 'px'; tt.classList.remove('oculto'); } else tt.classList.add('oculto');
}

// ======================= INDICADORES DE PRODUÇÃO =======================
// Rótulo flutuante em cima de cada sala (o que ela gera/consome) + números que sobem quando algo é produzido.
const hex = (c) => '#' + c.toString(16).padStart(6, '0');
function producaoSala(id) {
  const s = D(id), t = s.tipo, nv = nivel(id) - 1, w = trab(id) * mult(nivel(id)), ef = R.ef ?? 1, mm = 0.8 + 0.2 * E.moral / 100, base = BASE.has(id);
  const r = { ico: '', v: null, un: '', txt: '', rec: null, c: 1, gasto: s.energia ? s.energia * (1 + 0.3 * nv) : 0 };
  if (t === 'hidro') Object.assign(r, { ico: '🌱', v: 3.2 * w * ef * mm * (E.ev.praga > 0 ? 0.5 : 1), un: 'comida/dia', rec: 'comida' });
  if (t === 'suporte') Object.assign(r, { ico: '💨', v: ((base ? 3 : 0) + 5 * w) * ef * mm, un: 'O₂/dia', rec: 'o2' });
  if (t === 'reator') Object.assign(r, { ico: '⚡', v: ((base ? 4 : 0) + 5 * w) * (E.ev.tempestade > 0 ? 0.65 : 1), un: 'MW gerados', rec: 'energia' });
  if (t === 'oficina') Object.assign(r, { ico: '🔧', v: 1.6 * w * ef * mm, un: 'peças/dia', rec: 'pecas' });
  if (t === 'enferm') Object.assign(r, { ico: '❤', v: (base ? 2 : 0) + 7 * w * ef, un: 'cura/dia', rec: 'cura' });
  if (t === 'ponte') Object.assign(r, { ico: '📡', v: 0.45 + 0.7 * w * ef, un: 'sinais/dia' });
  if (t === 'dorm') Object.assign(r, { ico: '🛏', txt: s.camas[nv] + ' camas' });
  if (t === 'deposito') Object.assign(r, { ico: '📦', txt: 'guarda ' + s.capComida[nv] });
  if (t === 'refeit' || t === 'lazer') Object.assign(r, { ico: '😊', txt: s.moral[nv] ? '+' + s.moral[nv] + ' moral' : 'sem bônus' });
  if (t === 'hangar') Object.assign(r, { ico: '🚀', txt: E.missao ? 'em missão' : E.lanc.reparo > 0 ? 'em reparo' : 'pronta' });
  return r;
}
let mostrarRotulos = localStorage.getItem('arca7_rotulos') !== '0';
const rotulos = new Map(), flut = [], acum = new Map();
$('#btRot').classList.toggle('on', mostrarRotulos);
function hudRotulos() {
  const camada = $('#rotulos'); camada.classList.toggle('oculto', !mostrarRotulos);
  if (!mostrarRotulos) return;
  const ativas = new Set(salasAtivas());
  for (const [id, r] of rotulos) if (!ativas.has(id)) { r.el.remove(); rotulos.delete(id); }
  for (const id of ativas) {
    const s = D(id); let r = rotulos.get(id);
    if (!r) { const el = document.createElement('div'); el.className = 'rot'; el.dataset.sala = id; el.style.setProperty('--c', hex(s.cor)); camada.append(el); r = { el, h: '' }; rotulos.set(id, r); }
    const p = producaoSala(id), semEquipe = s.trabalho && membros(id).length === 0;
    const l1 = semEquipe ? '<b class="neg">⚠ sem equipe</b>' : p.v !== null ? `<b>${p.ico} ${p.v > 0 ? '+' : ''}${fmt(p.v, p.v < 10 ? 1 : 0)}</b><small>${p.un}</small>` : `<b>${p.ico} ${p.txt}</b>`;
    const l2 = [s.trabalho ? `👤${membros(id).length}/${vagas(id)}` : '', p.gasto ? `<span class="neg">−${fmt(p.gasto, 1)}⚡</span>` : ''].filter(Boolean).join(' · ');
    const h = `<em>${s.nome}</em>${l1}${l2 ? `<i>${l2}</i>` : ''}`;
    if (h !== r.h) { r.el.innerHTML = h; r.h = h; }
    r.el.classList.toggle('sel', !!(sel && sel.tipo === 'sala' && sel.id === id));
  }
}
function posicionarRotulos(dt) {
  const dist = C.cam.dist, k = esc(52 / dist, 0.55, 1.05), longe = dist > 175;
  if (mostrarRotulos) for (const [id, r] of rotulos) {
    const s = D(id); if (!s) continue; const p = C.projetar((s.x0 + s.x1) / 2, 2.3, (s.z0 + s.z1) / 2);
    if (!p.ok || longe) { r.el.style.display = 'none'; continue; }
    r.el.style.display = ''; r.el.style.transform = `translate(${p.x | 0}px,${p.y | 0}px) translate(-50%,-100%) scale(${k.toFixed(2)})`;
  }
  for (let i = flut.length - 1; i >= 0; i--) {
    const f = flut[i]; f.t += dt; const p = C.projetar(f.x, f.y + f.t * 1.1, f.z);
    if (f.t > 1.9 || !p.ok) { f.el.remove(); flut.splice(i, 1); continue; }
    f.el.style.transform = `translate(${p.x | 0}px,${p.y | 0}px) translate(-50%,-50%) scale(${esc(60 / C.cam.dist, 0.7, 1.2).toFixed(2)})`; f.el.style.opacity = f.t < 0.2 ? f.t / 0.2 : 1 - Math.max(0, f.t - 1.2) / 0.7;
  }
}
function flutuar(id, txt, cls = 'pos') {
  if (!mostrarRotulos || document.hidden || flut.length > 30) return; const s = D(id); if (!s) return;
  const x = (s.x0 + s.x1) / 2 + rnd(-1.2, 1.2), z = (s.z0 + s.z1) / 2 + rnd(-1, 1); if (!C.projetar(x, 1.5, z).ok) return;
  const el = document.createElement('div'); el.className = 'flut ' + cls; el.innerHTML = txt; $('#rotulos').append(el); flut.push({ el, x, y: 1.5, z, t: 0 });
}
// chamado a cada passo de simulação: acumula o que cada sala produziu e mostra a cada ~3 horas de jogo
function gerarFlutuantes(dh, horaAnt) {
  const ferido = E.pessoas.some(p => p.saude < 99 && !p.emMissao);
  for (const id of salasAtivas()) {
    const p = producaoSala(id); if (!p.rec || !(p.v > 0)) continue;
    let a = acum.get(id); if (!a) { a = { h: Math.random() * 3, q: 0 }; acum.set(id, a); }
    a.h += dh; a.q += p.rec === 'energia' ? 0 : p.v * dh / 24;
    if (a.h < 3) continue; a.h = 0;
    if (p.rec === 'energia') flutuar(id, `⚡ ${fmt(p.v, 0)} MW`, 'ouro');
    else if (p.rec === 'cura') { if (ferido) flutuar(id, `❤ +${fmt(a.q, 1)} saúde`); }
    else if (a.q >= 0.05) flutuar(id, `+${fmt(a.q, 1)} ${p.ico}`, p.rec === 'pecas' ? 'ouro' : 'pos');
    a.q = 0;
  }
  for (const hm of [7, 12, 19]) if (horaAnt < hm && E.hora >= hm) salasDoTipo('refeit').forEach(id => flutuar(id, `−${fmt(E.pessoas.length / 3, 1)} 🍲`, 'neg'));
}

// Painel "de onde vem / para onde vai" de cada recurso (toque no recurso da barra de cima)
function painelRecurso(r) {
  const titulos = { comida: '🌱 Comida', o2: '💨 Oxigênio', energia: '⚡ Energia', pecas: '🔧 Peças', moral: '😊 Moral', pessoas: '👥 Tripulação e camas' };
  let h = '', tot = 0; const L = (a, b, sala) => h += `<div class="linha${sala ? ' clic' : ''}"${sala ? ` data-sala="${sala}"` : ''}><span>${a}</span><b>${b}</b></div>`;
  const porTipo = (tipos, f) => salasAtivas().filter(id => tipos.includes(D(id).tipo)).forEach(id => f(id, producaoSala(id)));
  const sec = (t) => h += `<div class="sep">${t}</div>`;
  if (r === 'comida') { sec('PRODUZ'); porTipo(['hidro'], (id, p) => L(D(id).nome, sinalTxt(p.v) + '/dia', id)); sec('CONSOME'); L(`Tripulação (${R.pop} × 1)`, sinalTxt(-R.comidaCons) + '/dia'); sec('GUARDA'); porTipo(['deposito'], (id) => L(D(id).nome, D(id).capComida[nivel(id) - 1], id)); tot = R.comidaProd - R.comidaCons; L('Saldo', sinalTxt(tot) + '/dia'); }
  if (r === 'o2') { sec('PRODUZ'); porTipo(['suporte'], (id, p) => L(D(id).nome, sinalTxt(p.v) + '%/dia', id)); sec('CONSOME'); L(`Respiração (${R.pop} × 0,8)`, sinalTxt(-0.8 * R.pop) + '%/dia'); if (E.ev.vazamento > 0) L('Brecha no casco', sinalTxt(-12) + '%/dia'); L('Saldo', sinalTxt(R.o2Prod - R.o2Cons) + '%/dia'); }
  if (r === 'energia') { sec('GERA'); porTipo(['reator'], (id, p) => L(D(id).nome, sinalTxt(p.v) + ' MW', id)); sec('CONSOME'); salasAtivas().forEach(id => { const g = producaoSala(id).gasto; if (g) L(D(id).nome, sinalTxt(-g) + ' MW', id); }); L('Eficiência da nave', fmt(R.ef * 100) + '%'); }
  if (r === 'pecas') { sec('PRODUZ'); const of = salasDoTipo('oficina'); of.forEach(id => L(D(id).nome, sinalTxt(producaoSala(id).v) + '/dia', id)); if (!of.length) h += '<div class="vazio">Construa uma Oficina para fabricar peças.</div>'; sec('OUTRAS FONTES'); L('Missões de resgate', 'bônus por missão'); }
  if (r === 'moral') { sec('AUMENTA'); L('Base', '+62'); porTipo(['refeit', 'lazer'], (id, p) => L(D(id).nome, '+' + D(id).moral[nivel(id) - 1], id)); if (E.moralExtra > 0.5) L('Eventos recentes', '+' + fmt(E.moralExtra)); sec('DIMINUI'); if (E.comida <= 0) L('Sem comida', sinalTxt(-35)); else if (E.comida < R.pop * 2) L('Comida acabando', sinalTxt(-10)); if (E.o2 < 30) L('Pouco oxigênio', sinalTxt(-20)); if (R.pop > R.camas) L('Gente sem cama', sinalTxt(-4 * (R.pop - R.camas))); if (R.ef < 0.999) L('Falta de energia', sinalTxt(-10)); L('Moral tende a', fmt(R.alvoMoral) + '%'); }
  if (r === 'pessoas') { sec('CAMAS'); porTipo(['dorm'], (id) => L(D(id).nome, D(id).camas[nivel(id) - 1], id)); L('Tripulação a bordo', `${R.pop}/${R.camas}`); L('Sem função', E.pessoas.filter(p => p.funcao === 'ocioso').length); sec('FUNÇÕES'); comTrabalho().forEach(id => L(nomeFuncao(id), `${membros(id).length}/${vagas(id)}`, id)); }
  return `<button class="fechar" data-fechar>✕</button><h2>${titulos[r]}</h2><div class="desc">De onde vem e para onde vai. Toque numa sala para ir até ela.</div>${h}`;
}

// ======================= SALVAR / CARREGAR =======================
function salvar() {
  if (!E || E.fim) return;
  const pessoas = E.pessoas.map(({ _ia, corRoupa, ...p }) => p);
  try { localStorage.setItem(CHAVE_SAVE, JSON.stringify({ ...E, pessoas, missao: null, _velAnt: undefined })); } catch (e) { }
}
function carregar() {
  const raw = localStorage.getItem(CHAVE_SAVE); if (!raw) return false;
  try {
    const dados = JSON.parse(raw), pessoas = dados.pessoas; E = { ...dados, pessoas: [] };
    // missão em andamento não é salva: piloto volta, sinal fica disponível
    pessoas.forEach(p => { p.emMissao = false; E.pessoas.push(p); montarBoneco(p); });
    E.sinais.forEach(s => { s.emMissao = false; C.criarFarol(s); });
    E.modulos = E.modulos || [];
    for (const m of E.modulos) { if (m.obra > 0) C.mostrarObra(m.lote, m.tipo); else ativarModulo(m); }
    for (const id in SALAS) C.ajustarNivel(id, E.niveis[id]);
    E.log.slice(-20).forEach(l => { const el = document.createElement('div'); el.className = l.tipo; el.innerHTML = `<span>${l.h}</span>${l.txt}`; $('#log').prepend(el); });
    registrar('Jornada retomada.', 'info');
    return true;
  } catch (e) { console.warn('Salvamento inválido', e); return false; }
}
addEventListener('beforeunload', salvar);
document.addEventListener('visibilitychange', () => { if (document.hidden) salvar(); }); // no celular o app pode ser fechado sem aviso
$('#btGraf').textContent = C.qualidade === 'alto' ? '⚙ Alto' : '⚙ Leve';
$('#btGraf').onclick = () => { salvar(); localStorage.setItem('arca7_graficos', C.qualidade === 'alto' ? 'baixo' : 'alto'); location.reload(); };

function fimDeJogo(vitoria) {
  E.vel = 0;
  $('#fimTit').textContent = vitoria ? 'MISSÃO CUMPRIDA' : 'A ARCA SILENCIOU';
  $('#fimTxt').innerHTML = vitoria ? `Em ${E.dia} dias, você resgatou <b>${E.resgatados}</b> sobreviventes. A ARCA-7 é agora o lar de ${E.pessoas.length} pessoas.` : `Ninguém restou a bordo no dia ${E.dia}. ${E.resgatados} pessoas foram resgatadas antes do fim.`;
  $('#fimBotoes').innerHTML = (vitoria ? '<button class="prim" id="btSeguir">CONTINUAR JOGANDO</button>' : '') + '<button id="btReini">NOVA JORNADA</button>';
  $('#fim').classList.remove('oculto');
  if (!vitoria) { E.fim = true; localStorage.removeItem(CHAVE_SAVE); }
  $('#btReini').onclick = () => { localStorage.removeItem(CHAVE_SAVE); location.reload(); };
  if (vitoria) $('#btSeguir').onclick = () => { $('#fim').classList.add('oculto'); E.vel = 1; atualizarUI(true); };
}

// ======================= LAÇO PRINCIPAL =======================
let ultimo = performance.now(), rodando = false;
function quadro(agora) {
  requestAnimationFrame(quadro);
  const dt = Math.min(0.05, (agora - ultimo) / 1000); ultimo = agora;
  if (rodando && E.vel > 0) {
    let dh = dt * HORAS_POR_SEGUNDO * E.vel;
    while (dh > 0) { const p = Math.min(dh, 0.25); const diaAnt = E.dia, horaAnt = E.hora; E.hora += p; if (E.hora >= 24) { E.hora -= 24; E.dia++; } passoHoras(p); gerarFlutuantes(p, E.dia !== diaAnt ? horaAnt - 24 : horaAnt); if (E.dia !== diaAnt) { registrar(`Começa o dia ${E.dia}.`, 'info'); salvar(); } dh -= p; }
  }
  if (rodando) {
    atualizarMissao(); planejarRotina(); animarPessoas(dt);
    if (seguir) { const b = vis3d.get(seguir); if (b && b.visible) C.focar(b.position.x, b.position.z); else seguir = null; }
    atualizarUI(); desenharRadar(agora / 1000); tooltip(); posicionarRotulos(dt);
  }
  const noite = E ? (E.hora >= 22 || E.hora < 6) : false;
  C.atualizar(dt, E ? { ef: R.ef ?? 1, noite, alerta: alertaAtivo(), reatorTaxa: esc((R.prodE ?? 10) / 20, 0.15, 1), o2Taxa: esc((R.o2Prod ?? 5) / 15, 0, 1), fracComida: R.capComida ? E.comida / R.capComida : 0.5, niveis: E.niveis, crescimento: E.cresc, lancando: !!(E.missao && ['decolar', 'sair', 'entrar', 'pousar'].includes(E.missao.fase)) }
    : { ef: 1, noite: false, alerta: false, reatorTaxa: 0.6, o2Taxa: 0.5, fracComida: 0.8, niveis: null, crescimento: agora / 9000, lancando: false });
}

function comecar(continuar) {
  if (!(continuar && carregar())) { localStorage.removeItem(CHAVE_SAVE); novoEstado(); for (const id in SALAS) C.ajustarNivel(id, 1); }
  $('#inicio').classList.add('oculto'); rodando = true; calcular(); atualizarUI(true);
  C.focar(-4, 0, 62); C.cam.yawD = 0;
}
$('#btNovo').onclick = () => comecar(false);
if (localStorage.getItem(CHAVE_SAVE)) { $('#btContinuar').classList.remove('oculto'); $('#btContinuar').onclick = () => comecar(true); }
for (const id in SALAS) C.ajustarNivel(id, 3); // tela inicial mostra a nave completa
$('#carregando').remove();
C.cam.distD = 95; C.cam.yawD = -0.35;
requestAnimationFrame(quadro);
// Acesso pelo console para testes
window.ARCA = { get E() { return E; }, get R() { return R; }, calc: () => calcular(), C, gerarSinal: () => gerarSinal(), salvar, novaPessoa: () => criarPessoa('ocioso', -5, 0), rota: (p, d) => montarCaminho(p, d),
  avancar: (h) => { for (let i = 0; i < h * 4; i++) { E.hora += 0.25; if (E.hora >= 24) { E.hora -= 24; E.dia++; } passoHoras(0.25); atualizarMissao(); } } };
