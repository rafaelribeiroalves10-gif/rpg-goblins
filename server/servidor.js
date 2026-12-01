// ================= servidor do multijogador da Masmorra do Rei Goblin =================
// Entrega o jogo (index.html, manifesto e ícones) e cuida das salas por WebSocket em /ws.
// Sem dependências: basta `node server/servidor.js` (porta 8080, ou a variável PORT).
// O servidor só repassa mensagens entre quem está na mesma sala; cada jogador simula o próprio mundo.
'use strict';
const http = require('http'), fs = require('fs'), path = require('path'), crypto = require('crypto');
const PORTA = +process.env.PORT || 8080, RAIZ = path.join(__dirname, '..');
const MAX_SALA = 8, MAX_MSG = 16 * 1024, MAX_POR_SEG = 40, GUID = '258EAFA5-E914-47DA-95CA-C5AB0DC85B11';
// só estes arquivos são entregues (nada de .git, server/ ou outros)
const PUBLICOS = {'/': 'index.html', '/index.html': 'index.html', '/manifest.json': 'manifest.json', '/icone-180.png': 'icone-180.png', '/icone-192.png': 'icone-192.png', '/icone-512.png': 'icone-512.png', '/icone-512-mascara.png': 'icone-512-mascara.png'};
const TIPOS = {'.html': 'text/html; charset=utf-8', '.json': 'application/json; charset=utf-8', '.png': 'image/png'};
const SALAS = new Map(); let proxId = 1;
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);

const servidor = http.createServer((req, res) => {
  const url = (req.url || '/').split('?')[0];
  if (url == '/saude') { res.writeHead(200, {'Content-Type': 'text/plain'}); return res.end('ok'); }
  if (url == '/salas') { res.writeHead(200, {'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*'}); return res.end(JSON.stringify({salas: SALAS.size, jogadores: [...SALAS.values()].reduce((a, s) => a + s.size, 0)})); }
  const arq = PUBLICOS[url]; if (!arq || req.method != 'GET') { res.writeHead(404, {'Content-Type': 'text/plain; charset=utf-8'}); return res.end('não encontrado'); }
  fs.readFile(path.join(RAIZ, arq), (err, dados) => { if (err) { res.writeHead(500); return res.end('erro'); }
    if (arq == 'index.html') dados = Buffer.from(dados.toString('utf8').replace('<head>', '<head>\n<meta name="mp-servidor" content="1">')); // o jogo sabe que pode usar este mesmo endereço para as salas
    res.writeHead(200, {'Content-Type': TIPOS[path.extname(arq)] || 'application/octet-stream', 'Cache-Control': 'no-cache'}); res.end(dados); });
});

// ---------- WebSocket (RFC 6455) escrito à mão: aperto de mão, quadros de texto, ping/pong e fechamento
servidor.on('upgrade', (req, sock) => {
  const chave = req.headers['sec-websocket-key'];
  if ((req.url || '').split('?')[0] != '/ws' || !chave || (req.headers.upgrade || '').toLowerCase() != 'websocket') { sock.end('HTTP/1.1 400 Bad Request\r\n\r\n'); return; }
  const aceite = crypto.createHash('sha1').update(chave + GUID).digest('base64');
  sock.write('HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ' + aceite + '\r\n\r\n');
  sock.setNoDelay(true); novoCliente(sock);
});
function quadro(op, carga) { const n = carga.length; let cab;
  if (n < 126) cab = Buffer.from([0x80 | op, n]); else if (n < 65536) { cab = Buffer.alloc(4); cab[0] = 0x80 | op; cab[1] = 126; cab.writeUInt16BE(n, 2); } else { cab = Buffer.alloc(10); cab[0] = 0x80 | op; cab[1] = 127; cab.writeBigUInt64BE(BigInt(n), 2); }
  return Buffer.concat([cab, carga]); }
function novoCliente(sock) {
  const c = {sock, id: String(proxId++), sala: null, estado: null, vivo: true, buf: Buffer.alloc(0), partes: [], cota: 0, cotaT: Date.now(), fechado: false};
  c.enviar = obj => { if (c.fechado) return; try { sock.write(quadro(1, Buffer.from(JSON.stringify(obj)))); } catch (_) {} };
  c.fechar = () => { if (c.fechado) return; c.fechado = true; try { sock.write(quadro(8, Buffer.alloc(0))); } catch (_) {} sock.destroy(); sair(c); };
  sock.on('data', d => { c.buf = Buffer.concat([c.buf, d]); if (c.buf.length > MAX_MSG * 2) return c.fechar();
    while (c.buf.length >= 2) { const b0 = c.buf[0], b1 = c.buf[1], fim = b0 & 0x80, op = b0 & 0x0f, mascara = b1 & 0x80; let n = b1 & 0x7f, p = 2;
      if (n == 126) { if (c.buf.length < 4) return; n = c.buf.readUInt16BE(2); p = 4; } else if (n == 127) { if (c.buf.length < 10) return; const g = c.buf.readBigUInt64BE(2); if (g > BigInt(MAX_MSG)) return c.fechar(); n = Number(g); p = 10; }
      if (!mascara || n > MAX_MSG) return c.fechar(); if (c.buf.length < p + 4 + n) return;
      const m = c.buf.subarray(p, p + 4), carga = Buffer.from(c.buf.subarray(p + 4, p + 4 + n)); for (let i = 0; i < n; i++) carga[i] ^= m[i & 3]; c.buf = c.buf.subarray(p + 4 + n);
      if (op == 8) return c.fechar(); if (op == 9) { try { sock.write(quadro(10, carga)); } catch (_) {} continue; } if (op == 10) { c.vivo = true; continue; }
      if (op == 1 || op == 0) { c.partes.push(carga); if (!fim) continue; const txt = Buffer.concat(c.partes).toString('utf8'); c.partes = []; c.vivo = true; receber(c, txt); } } });
  sock.on('close', () => { c.fechado = true; sair(c); }); sock.on('error', () => { c.fechado = true; sair(c); });
  c.batida = setInterval(() => { if (!c.vivo) return c.fechar(); c.vivo = false; try { sock.write(quadro(9, Buffer.alloc(0))); } catch (_) {} }, 25000);
}

// ---------- salas
const limpa = (s, n) => String(s || '').replace(/[\u0000-\u001f<>]/g, '').trim().slice(0, n);
const num = (v, lim) => { v = +v; return Number.isFinite(v) ? Math.max(-lim, Math.min(lim, v)) : 0; };
const REPASSA = new Set(['anim', 'acerto', 'morte', 'emote']); // mensagens que só ganham o id de quem mandou e seguem para a sala
function paraSala(c, obj) { const s = SALAS.get(c.sala); if (!s) return; for (const o of s) if (o != c) o.enviar(obj); }
function receber(c, txt) {
  const agora = Date.now(); if (agora - c.cotaT > 1000) { c.cotaT = agora; c.cota = 0; } if (++c.cota > MAX_POR_SEG) return; // mensagens demais: ignora
  let m; try { m = JSON.parse(txt); } catch (_) { return; } if (!m || typeof m.t != 'string') return;
  if (m.t == 'entrar') { if (c.sala) sair(c); const sala = limpa(m.sala, 8).toUpperCase().replace(/[^A-Z0-9]/g, ''); if (!sala) return c.enviar({t: 'erro', msg: 'Código de sala inválido.'});
    const s = SALAS.get(sala) || new Set(); if (s.size >= MAX_SALA) return c.enviar({t: 'erro', msg: `A sala ${sala} está cheia (${MAX_SALA} jogadores).`});
    c.sala = sala; c.estado = estadoDe(m.j, c.id); s.add(c); SALAS.set(sala, s);
    c.enviar({t: 'bemvindo', id: c.id, sala, jogadores: [...s].filter(o => o != c && o.estado).map(o => o.estado)}); paraSala(c, {t: 'entrou', j: c.estado}); log(`+ ${c.estado.nome} entrou na sala ${sala} (${s.size})`); return; }
  if (!c.sala) return;
  if (m.t == 'pos') { const e = c.estado; for (const k of ['x', 'y', 'z']) e[k] = num(m[k], 1000); e.yaw = num(m.yaw, 100); e.mov = num(m.mov, 3); e.hp = num(m.hp, 1e6); e.mhp = num(m.mhp, 1e6); e.casa = num(m.casa, 999); e.arma = m.arma == 'd' ? 'd' : 'm'; e.zona = limpa(m.zona, 12);
    paraSala(c, {t: 'pos', id: c.id, x: e.x, y: e.y, z: e.z, yaw: e.yaw, mov: e.mov, hp: e.hp, mhp: e.mhp, casa: e.casa, arma: e.arma, zona: e.zona}); return; }
  if (m.t == 'visual') { Object.assign(c.estado, estadoDe(m.j, c.id), {x: c.estado.x, y: c.estado.y, z: c.estado.z}); paraSala(c, {t: 'visual', j: c.estado}); return; }
  if (m.t == 'chat') { const txt2 = limpa(m.txt, 120); if (txt2) paraSala(c, {t: 'chat', id: c.id, txt: txt2}); return; }
  if (REPASSA.has(m.t)) { const o = Object.assign({}, m, {id: c.id}); if (JSON.stringify(o).length < 2048) paraSala(c, o); }
}
function estadoDe(j, id) { j = j || {}; return {id, nome: limpa(j.nome, 16) || 'Herói', cls: limpa(j.cls, 2) || 'G', nivel: num(j.nivel, 999), ap: typeof j.ap == 'object' && j.ap ? j.ap : {}, eq: typeof j.eq == 'object' && j.eq ? j.eq : {}, def: typeof j.def == 'object' && j.def ? j.def : {},
  arma: j.arma == 'd' ? 'd' : 'm', x: num(j.x, 1000), y: num(j.y, 1000), z: num(j.z, 1000), yaw: num(j.yaw, 100), hp: num(j.hp, 1e6), mhp: num(j.mhp, 1e6), casa: num(j.casa, 999), zona: limpa(j.zona, 12)}; }
function sair(c) { clearInterval(c.batida); if (!c.sala) return; const s = SALAS.get(c.sala); const sala = c.sala; c.sala = null; if (!s) return; s.delete(c); for (const o of s) o.enviar({t: 'saiu', id: c.id});
  if (!s.size) SALAS.delete(sala); log(`- ${c.estado ? c.estado.nome : c.id} saiu da sala ${sala} (${s.size})`); }

servidor.listen(PORTA, () => { log(`Masmorra do Rei Goblin: abra http://localhost:${PORTA}  (salas em ws://localhost:${PORTA}/ws)`);
  const rede = Object.values(require('os').networkInterfaces()).flat().filter(i => i && i.family == 'IPv4' && !i.internal).map(i => `http://${i.address}:${PORTA}`);
  if (rede.length) log(`Amigos na mesma rede Wi-Fi abrem: ${rede.join('  ou  ')}`); });
