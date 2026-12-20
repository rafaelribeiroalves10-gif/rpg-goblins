// testes da v3: porte das armas, equipamento, loot com PEGAR, colete, infecção, granada, kit, rolamento, dia/noite
const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const p=await b.newPage({viewport:{width:900,height:420},deviceScaleFactor:1});const erros=[];p.on('pageerror',e=>erros.push('PAGE '+e.message+' '+(e.stack||'').split('\n')[1]));
await p.addInitScript(()=>localStorage.setItem('fimdomundo_aparencia_v1','{}'));
await p.goto('file://'+__dirname+'/../dist/index.html');await p.waitForTimeout(2500);
const R=f=>p.evaluate(f);
await R(()=>{const g=window.__jogo;g.DADOS.config.ZUMBIS_MAX=0;g.zumbis.forEach(z=>g.scene.remove(z.h.raiz));g.zumbis.length=0;});
// 1) sobrevivência: só faca; acha fuzil sem mochila/colete -> presa na mão; acha mochila -> vai para as costas
const t1=await R(()=>{const g=window.__jogo;g.modo='sobrevivencia';g.equiparInicio();const ini=[...g.tenho];
 const solta=(tipo,id)=>{const l=g.loot[0];l.tipo=tipo;l.id=id;if(!l.m){l.m={position:g.J.pos.clone()}};l.m.position&&l.m.position.copy(g.J.pos);g.passo(1/60);g.pegar();};
 // usa um loot de verdade perto do jogador
 const usa=(tipo,id)=>{const L=g.loot.find(l=>l.m);L.tipo=tipo;L.id=id;L.m.position.copy(g.J.pos);g.passo(1/60);g.pegar();};
 usa('arma','fuzil');const presa1=g.presa,arma1=g.J.arma;
 usa('arma','escopeta');const tem2=g.tenho.has('escopeta');
 usa('equip','mochila');const presa2=g.presa;usa('arma','escopeta');
 return {morto:g.J.morto,ini,presa1,arma1,pegouSegunda:tem2,presaDepoisMochila:presa2,armas:[...g.tenho],espacos:g.espacosTotal()}});
console.log('1 porte',JSON.stringify(t1));
// 2) colete segura a mordida e quebra; a arma que estava nele cai ou vai para a mão
const t2=await R(()=>{const g=window.__jogo;g.modo='completo';g.equiparInicio();g.J.vida=100;const d=new g.camera.position.constructor(1,0,0);
 g.danoJogador(20,d);const v1=g.J.vida,c1=g.EQ.colete;for(let i=0;i<20;i++){g.J.vida=100;g.danoJogador(20,d);}g.J.vida=100;const inf=g.J.infec;g.J.infec=0;
 return {infec:inf,vidaDepois1:+v1.toFixed(1),colete1:+c1.toFixed(1),coleteFim:g.EQ.colete,capacete:+g.EQ.capacete.toFixed(1),presa:g.presa,armas:[...g.tenho]}});
console.log('2 colete',JSON.stringify(t2));
// 3) infecção e kit (limpa a ferida antes de 15)
const t3=await R(()=>{const g=window.__jogo;g.equiparInicio();g.J.infec=5;g.J.vida=60;g.inv.kit=1;const dbg=[g.J.morto,!!g.J.acao,g.J.rolo,g.J.vida];g.usar('curar');const id=g.J.acao&&g.J.acao.id;for(let i=0;i<60*7;i++)g.passo(1/60);return {dbg,acao:id,infec:g.J.infec,vida:Math.round(g.J.vida)}});
console.log('3 infeccao+kit',JSON.stringify(t3));
// 4) granada: zumbi a 8 studs na frente morre/perde membro
const t4=await R(()=>{const g=window.__jogo;g.J.vida=100;g.J.yaw=0;g.J.pitch=-.3;g.passo(1/60);const z=g.criarZumbi(true);z.pos.set(g.J.pos.x,0,g.J.pos.z+9);z.t={...z.t,vel:0};z.irritado=-1;const hp=z.hp;
 g.lancarGranada();for(let i=0;i<60*4.5;i++)g.passo(1/60);return {hp0:hp,hp:Math.round(z.hp),morto:z.morto,sem:Object.keys(z.sem||{}),granadas:g.J.granadas,vida:Math.round(g.J.vida)}});
console.log('4 granada',JSON.stringify(t4));
// 5) rolamento (poses do AnimCorpo) e horda à noite
const t5=await R(()=>{const g=window.__jogo;g.J.folego=100;g.rolar();let max=0;for(let i=0;i<60;i++){g.passo(1/60);max=Math.max(max,g.corpoJ.corpo.rotation.x)}
 g.DADOS.config.ZUMBIS_MAX=4;g.pularHora();for(let i=0;i<60*4;i++)g.passo(1/60);const n=g.zumbis.filter(z=>!z.morto).length;g.DADOS.config.ZUMBIS_MAX=0;
 return {giroMax:+max.toFixed(2),horda:g.horda,zumbisNoite:n}});
console.log('5 rolo+horda',JSON.stringify(t5));
console.log('erros',erros.slice(0,6));await b.close()})();
