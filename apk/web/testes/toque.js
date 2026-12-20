const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const ctx=await b.newContext({viewport:{width:850,height:400},hasTouch:true,isMobile:true,deviceScaleFactor:1});
const p=await ctx.newPage();const erros=[];p.on('pageerror',e=>erros.push('PAGE '+e.message));
await p.addInitScript(()=>localStorage.setItem('fimdomundo_aparencia_v1','{}'));
await p.goto('file://'+__dirname+'/../dist/index.html');await p.waitForTimeout(2000);
const cdp=await ctx.newCDPSession(p);
const toque=(tipo,pts)=>cdp.send('Input.dispatchTouchEvent',{type:tipo,touchPoints:pts.map((q,i)=>({x:q[0],y:q[1],id:q[2]??i}))});
const est=()=>p.evaluate(()=>{const g=window.__jogo;return {pos:g.J.pos.toArray().map(v=>+v.toFixed(1)),yaw:+g.J.yaw.toFixed(2),pitch:+g.J.pitch.toFixed(2),vel:g.J.vel,mag:g.estado[g.J.arma].mag,deitado:g.J.deitado,folego:+g.J.folego.toFixed(0)}});
await p.evaluate(()=>{const g=window.__jogo;g.zumbis.forEach(z=>g.scene.remove(z.h.raiz));g.zumbis.length=0;});
const a0=await est();console.log('inicio',JSON.stringify(a0));
// joystick: toca em (100,300) e arrasta p/ cima 40px (andar)
await toque('touchStart',[[100,300,1]]);await toque('touchMove',[[100,255,1]]);await p.waitForTimeout(700);
const a1=await est();console.log('andando',JSON.stringify(a1));
// arrasta p/ a borda (correr)
await toque('touchMove',[[100,215,1]]);await p.waitForTimeout(500);const a2=await est();console.log('correndo',JSON.stringify(a2));
await toque('touchEnd',[]);await p.waitForTimeout(200);
// olhar: arrasta na direita
await toque('touchStart',[[500,200,2]]);for(let i=1;i<=6;i++)await toque('touchMove',[[500+i*20,200-i*6,2]]);await toque('touchEnd',[]);
const a3=await est();console.log('olhou',JSON.stringify(a3));
// botão ATIRAR (toque simples) e RECARREGAR
const box=async id=>p.evaluate(id=>{const r=document.getElementById(id).getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]},id);
let [fx,fy]=await box('bFogo');await toque('touchStart',[[fx,fy,3]]);await p.waitForTimeout(120);await toque('touchEnd',[]);await p.waitForTimeout(200);
console.log('depois do toque em ATIRAR',JSON.stringify(await est()));
let [rx,ry]=await box('bRecarga');await toque('touchStart',[[rx,ry,4]]);await toque('touchEnd',[]);
let [dx,dy]=await box('bDeitar');await toque('touchStart',[[dx,dy,5]]);await toque('touchEnd',[]);await p.waitForTimeout(300);
console.log('depois de RECAR e DEITAR',JSON.stringify(await est()));
await p.screenshot({path:__dirname+'/h_toque.png'});
console.log('erros',erros);await b.close()})();
