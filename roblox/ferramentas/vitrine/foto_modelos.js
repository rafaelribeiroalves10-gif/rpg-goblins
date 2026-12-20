// Fotos da vitrine de modelos. Uso: node foto_modelos.js modelos.json pasta_saida id[:tex][:-grupo,-grupo] ...
// (o modelos.json sai de: python3 empacotar.py modelos.luau <módulos> && luau bundle.luau > modelos.json)
const fs=require('fs'),path=require('path');const {chromium}=require('playwright');
(async()=>{const[json,saida,...ids]=process.argv.slice(2);
 const html=fs.readFileSync(path.join(__dirname,'modelos.html'),'utf8').replace('/*DADOS*/','const D='+fs.readFileSync(json,'utf8')+';');
 const tmp=path.join(saida,'_vitrine_modelos.html');fs.writeFileSync(tmp,html);
 const b=await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
 const p=await b.newPage({viewport:{width:1200,height:800},deviceScaleFactor:1.5});const erros=[];
 p.on('pageerror',e=>erros.push(e.message));p.on('console',m=>{if(m.type()==='error')erros.push(m.text())});
 await p.goto('file://'+path.resolve(tmp));await p.waitForTimeout(300);
 for(const a of ids){const[id,...op]=a.split(':');const modo=op.includes('tex')?'tex':'cor';const esc=op.filter(x=>x.startsWith('-')).flatMap(x=>x.slice(1).split(','));
  await p.evaluate(([i,m,e])=>ir(i,m,e),[id,modo,esc]);await p.waitForTimeout(150);
  await p.screenshot({path:path.join(saida,id+(modo==='tex'?'_tex':'')+(esc.length?'_sem_'+esc.join('_'):'')+'.png')})}
 fs.unlinkSync(tmp);if(erros.length)console.log('erros',erros);await b.close()})();
