const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const p=await b.newPage({viewport:{width:900,height:480},deviceScaleFactor:1});
const erros=[];p.on('pageerror',e=>erros.push('PAGE '+e.message));
await p.addInitScript(()=>localStorage.setItem('fimdomundo_aparencia_v1','{}'));
await p.goto('file://'+__dirname+'/../dist/index.html');await p.waitForTimeout(2000);
const R=async(f)=>p.evaluate(f);
// 1) matar um zumbi mirando nele (no raio da câmera)
const t1=await R(()=>{const g=window.__jogo;g.zumbis.forEach(z=>g.scene.remove(z.h.raiz));g.zumbis.length=0;g.J.yaw=0.3;g.J.pitch=0;g.passo(.016);
 g.criarZumbi(true);const z=g.zumbis[0];const c=g.camera;const d=new g.camera.position.constructor(Math.sin(g.J.yaw),0,Math.cos(g.J.yaw));
 z.pos.set(c.position.x+d.x*30,0,c.position.z+d.z*30);z.t={...z.t,vel:0};z.irritado=0;z.faroFixo=1;g.passo(.016);
 g.trocarArma('pistola');const antes=z.hp;let tiros=0;for(let i=0;i<40&&!z.morto;i++){g.estado.pistola.prox=0;g.estado.pistola.recarga=0;g.estado.pistola.mag=15;g.J.rolo=-1;g.IN.fogoBorda=true;g.disparar();tiros++;g.passo(.02);}
 return {antes,hp:z.hp,morto:z.morto,tiros,mortes:g.J.mortes}});
console.log('1 tiro->zumbi',JSON.stringify(t1));
// 2) rolar: custo de fôlego, deslocamento ~11 studs, invencibilidade
const t2=await R(()=>{const g=window.__jogo;g.J.folego=100;g.J.deitado=false;g.J.deitadoF=0;g.IN.joyY=1;g.IN.joyX=0;g.passo(.016);const p0=g.J.pos.clone();g.rolar();const f1=g.J.folego;let inv=false;
 for(let i=0;i<60;i++){g.passo(1/60);if(g.J.rolo>=.06&&g.J.rolo<=.4)inv=true;}
 const d=g.J.pos.distanceTo(p0);g.IN.joyY=0;return {folegoDepois:f1,distancia:+d.toFixed(1),rolando:g.J.rolo,invenc:inv}});
console.log('2 rolar',JSON.stringify(t2));
// 3) deitar: velocidade 3,5 e zumbi percebe menos
const t3=await R(()=>{const g=window.__jogo;g.J.rolo=-1;g.alternarDeitar();g.IN.joyY=1;for(let i=0;i<90;i++)g.passo(1/60);const v=g.J.vel;const f=g.J.deitadoF;g.IN.joyY=0;g.alternarDeitar();for(let i=0;i<60;i++)g.passo(1/60);return {vel:v,deitadoF:+f.toFixed(2),levantou:g.J.deitadoF}});
console.log('3 deitado',JSON.stringify(t3));
// 4) correr gasta fôlego, andar não; cansar
const t4=await R(()=>{const g=window.__jogo;g.J.folego=100;g.IN.joyY=1;g.IN.correrBotao=true;g.passo(.016);for(let i=0;i<60;i++)g.passo(1/60);const f=g.J.folego,v=g.J.vel;for(let i=0;i<400;i++)g.passo(1/60);const c=g.J.cansado,vv=g.J.vel;g.IN.joyY=0;g.IN.correrBotao=false;return {folego1s:+f.toFixed(1),vel:v,aposTempoCansado:c,vel2:vv}});
console.log('4 correr',JSON.stringify(t4));
// 5) zumbis perseguem e mordem; dano e morte
const t5=await R(()=>{const g=window.__jogo;g.J.vida=100;g.J.rolo=-1;g.zumbis.forEach(z=>g.scene.remove(z.h.raiz));g.zumbis.length=0;g.criarZumbi(true);const z=g.zumbis[0];z.pos.set(g.J.pos.x+12,0,g.J.pos.z);z.irritado=performance.now()/1000+99;
 let t=0;for(let i=0;i<600&&g.J.vida>0;i++){g.passo(1/60);t+=1/60}
 return {vidaFinal:g.J.vida,tipo:z.tipoId,dano:z.t.dano,segundos:+t.toFixed(1),morto:g.J.morto}});
console.log('5 zumbi',JSON.stringify(t5));
// 6) escopeta: 8 chumbos, recarga cartucho a cartucho
const t6=await R(()=>{const g=window.__jogo;g.trocarArma('escopeta');const e=g.estado.escopeta;e.mag=2;e.recarga=0;e.prox=0;g.recarregar();let t=0;for(let i=0;i<400&&e.mag<6;i++){g.passo(1/60);t+=1/60}return {mag:e.mag,segundos:+t.toFixed(2)}});
console.log('6 escopeta recarga',JSON.stringify(t6));
console.log('erros',erros);await b.close()})();
