// Goblins e hobgoblins do exterior de Pedravale (floresta, acampamentos, Ilha do Forte, covil, Acampamento Hobgoblin).
// GUARDADOS À PARTE: na versão 'cidade nova' eles ficam desligados (e.fora = 1 em index.html, antes de INIM0)
// porque o exterior da cidade será refeito. Este arquivo NÃO é carregado pelo jogo: é a referência para recolocá-los.
// O jogo completo de antes da cidade nova está em versoes/mapa-antigo.html.

// linha 2555 de versoes/mapa-antigo.html
const HC = {x: 280, z: -40, r: 24};
// linha 4149 de versoes/mapa-antigo.html
[['g', -34, -44], ['a', -42, -52], ['g', -30, -54], ['x', -40, -40], ['g', 4, -30], ['l', -5, -62], ['a', 10, -72], ['g', 36, -26], ['m', 44, -34], ['l', -8, -92], ['a', 9, -90],
// linha 4150 de versoes/mapa-antigo.html
 ['g', -86, -26], ['g', -96, -36], ['a', -102, -22], ['l', -106, -66], ['g', -116, -74], ['x', -104, -80], ['b', 96, -54], ['g', 90, -50], ['g', 104, -64], ['a', 80, -88], ['m', 72, -80], ['g', -70, -86], ['l', -62, -80],
// linha 4151 de versoes/mapa-antigo.html
 ['g', -20, -115], ['g', 20, -118], ['l', 0, -125], ['m', -30, -130], ['x', 30, -128], ['b', 0, -112], ['a', 40, -110], ['g', -44, -110], ['l', 44, -120],
// linha 4152 de versoes/mapa-antigo.html
 ['g', -40, -150], ['a', 40, -152], ['b', -30, -176], ['m', 30, -178], ['k', 0, -166], ['l', -10, -160], ['l', 10, -160], ['x', 16, -170], ['x', -16, -170]].forEach(a => gob(...a));
// linha 4154 de versoes/mapa-antigo.html
[['g', -146, 304], ['x', -155, 302.5], ['a', -143, 302], ['l', -150, 300.6], ['g', -142, 290], ['g', -158, 291], ['a', -156, 318]].forEach(([t, x, z]) => gob(t, x, z, {zona: 'ilha', pirata: 1}));
// linha 4155 de versoes/mapa-antigo.html
gob('b', -150, 312, {zona: 'ilha', pirata: 1, capitao: 1, nome: 'Capitão Dentefino', yaw: 0});
// linha 4157 de versoes/mapa-antigo.html
[['g', -268, -106], ['m', -255, -118], ['a', -262, -128], ['g', -250, -104]].forEach(a => gob(...a));
// linha 4158 de versoes/mapa-antigo.html
[['g', 280, -106], ['g', 292, -117], ['a', 289, -102], ['l', 281, -119], ['x', 295, -108]].forEach(a => gob(...a));
// linha 4159 de versoes/mapa-antigo.html
const REI = INIM.find(e => e.t == 'k'); REI.nome = 'Grumbar'; REI.esc = 1;
// linha 4160 de versoes/mapa-antigo.html
{ const p = CX.W(-2, 0, -2); gob('f', p[0], p[2], {casa: CX.i, zona: 'casa', yaw: yawFrente(CX)}); }
// linha 4164 de versoes/mapa-antigo.html
[['h', -18, -5], ['h', -18, 5], ['h', -5, -11], ['h', -5, 11], ['h', 9, -12], ['h', 9, 12], ['q', -9, -18], ['q', -9, 18], ['q', 2, -19], ['q', 20, 9], ['g', 3, -5], ['g', 4, 6]].forEach(([t, dx, dz]) => gob(t, HC.x + dx, HC.z + dz, {zona: 'hob', yaw: Math.PI / 2, ac: t == 'g' ? 6 : 2}));
// linha 4165 de versoes/mapa-antigo.html
gob('o', HC.x + 10, HC.z, {zona: 'hob', yaw: Math.PI / 2, ac: 0, nome: 'Centurião Varkos', esc: 1});
