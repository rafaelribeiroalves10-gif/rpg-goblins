const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage({viewport:{width:1260,height:2400},deviceScaleFactor:1});
const erros=[];p.on('pageerror',e=>erros.push(e.message));p.on('console',m=>{if(m.type()==='error')erros.push(m.text())});
await p.goto('file://'+__dirname+'/particulas.html');await p.waitForTimeout(1500);
console.log('pronto',await p.evaluate(()=>window.pronto));
await p.screenshot({path:__dirname+'/particulas.png',fullPage:true});
console.log('erros',erros);await b.close()})();
