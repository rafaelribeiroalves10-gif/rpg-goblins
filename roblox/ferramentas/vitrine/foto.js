const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
const p=await b.newPage({viewport:{width:1100,height:700},deviceScaleFactor:2});
const erros=[];p.on('pageerror',e=>erros.push(e.message));p.on('console',m=>{if(m.type()==='error')erros.push(m.text())});
await p.goto('file://'+__dirname+'/vitrine.html');await p.waitForTimeout(1500);
const ids=process.argv.slice(2);
for(const id of ids){const antes=id.endsWith('_antes');await p.evaluate(([i,a])=>ir(i,a),[antes?id.slice(0,-6):id,antes]);await p.waitForTimeout(1200);await p.screenshot({path:__dirname+'/f_'+id+'.png'});}
console.log('erros',erros);await b.close()})();
