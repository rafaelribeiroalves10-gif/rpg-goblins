// testes da v2: desmembramento, machado, comer (sem zumbis por perto), mira e sombras
const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const ctx=await b.newContext({viewport:{width:900,height:420},hasTouch:true,isMobile:true,deviceScaleFactor:1});
const p=await ctx.newPage();const erros=[];p.on('pageerror',e=>erros.push('PAGE '+e.message));p.on('console',m=>{if(m.type()==='error')erros.push(m.text())});
await p.addInitScript(()=>localStorage.setItem('fimdomundo_aparencia_v1','{}'));
await p.goto('file://'+__dirname+'/../dist/index.html');await p.waitForTimeout(2500);
const R=f=>p.evaluate(f);
await R(()=>{const g=window.__jogo;g.zumbis.forEach(z=>g.scene.remove(z.h.raiz));g.zumbis.length=0;g.J.yaw=1.2;g.J.pitch=.05;g.passo(.016);
 window.__z=[];for(let i=0;i<3;i++){const z=g.criarZumbi(true);const c=g.J.pos;const a=g.J.yaw+(i-1)*.35;z.pos.set(c.x+Math.sin(a)*(10+i*3),0,c.z+Math.cos(a)*(10+i*3));z.irritado=-1;window.__z.push(z);}
 g.passo(.016)});
// 1) desmembrar: perna do 1º, braço do 2º, cabeça do 3º
const t1=await R(()=>{const g=window.__jogo,Z=window.__z;const d=new g.camera.position.constructor(1,0,0);
 Z.forEach(z=>{z.hp=z.t.vida=400;z.vidaMembro={Head:60,'Left Arm':50,'Right Arm':50,'Left Leg':50,'Right Leg':50};z.t={...z.t,vel:0};});g.ferirZumbi(Z[0],'Left Leg',60,'bala',d);g.ferirZumbi(Z[1],'Right Arm',60,'bala',d);g.ferirZumbi(Z[2],'Head',50,'bala',d);
 for(let i=0;i<12;i++)g.passo(1/60);
 return {perna:{rastejando:Z[0].rastejando,fatorVel:Z[0].fatorVel,hp:Z[0].hp},braco:{fatorDano:Z[1].fatorDano},cabeca:{morto:Z[2].morto}}});
console.log('1 desmembrar',JSON.stringify(t1));
// 2) machado: combo, corte
const t2=await R(()=>{const g=window.__jogo;g.trocarArma('machado');const Z=window.__z;const z=Z[1];const c=g.J.pos;z.pos.set(c.x+Math.sin(g.J.yaw)*3,0,c.z+Math.cos(g.J.yaw)*3);g.passo(.016);
 const hp0=z.hp;g.IN.fogoBorda=true;g.IN.fogo=true;g.passo(.016);g.IN.fogo=false;for(let i=0;i<40;i++)g.passo(1/60);return {hp0,hp:z.hp,morto:z.morto,mortes:g.J.mortes}});
console.log('2 machado',JSON.stringify(t2));
// 3) comer: lata 5 s, fome +35
const t3=await R(()=>{const g=window.__jogo;g.DADOS.config.ZUMBIS_MAX=0;g.zumbis.forEach(z=>{z.morto=true;g.scene.remove(z.h.raiz)});g.passo(.016);g.J.fome=40;g.inv.comida=1;g.usar('comer');const ac=!!g.J.acao;for(let i=0;i<60*5.2;i++)g.passo(1/60);return {acaoIniciou:ac,fome:+g.J.fome.toFixed(1),lata:g.inv.comida}});
console.log('3 comer',JSON.stringify(t3));
// 4) mira: fov
await R(()=>{const g=window.__jogo;g.trocarArma('fuzil');g.J.mirando=true;for(let i=0;i<30;i++)g.passo(1/60)});
console.log('4 mira fov',await R(()=>window.__jogo.camera.fov.toFixed(1)));
// 5) qualidade alta (sombras)
await R(()=>{const g=window.__jogo;g.J.mirando=false;document.getElementById('bQualidade').dispatchEvent(new PointerEvent('pointerdown',{bubbles:true}));});
console.log('sombras',await R(()=>window.__jogo.renderer.shadowMap.enabled));
console.log('erros',erros.slice(0,6));await b.close()})();
