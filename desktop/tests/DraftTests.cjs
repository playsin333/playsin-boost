// Supply the actual interface.html resource extracted from the compiled application.
// All messages stay inside the page. No system or game data is used.
const {chromium}=require('playwright');
const fs=require('node:fs');
(async()=>{
 const html=fs.readFileSync(process.argv[2]);
 const browser=await chromium.launch({channel:'msedge',headless:true,chromiumSandbox:true,args:['--disable-background-networking']});
 let failed=0;
 try {
  const page=await browser.newPage({viewport:{width:1140,height:800}});
  const errors=[];
  page.on('pageerror',err=>errors.push(err.message));
  const url='https://playsin-boost.invalid/';
  await page.route('**/*',r=>r.request().url()===url?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());
  await page.addInitScript(()=>{
    const file='C:\\Games\\Arena.exe';
    let send;
    window.profile={values:{gpu:1,fps:60,missing:false,rtssRunning:true},options:{enabled:false,power:false,close:false,downloads:false}};
    window.mode={phase:'off',options:{programs:[],power:true,downloads:10},supportsAuto:true};
    window.refreshMode=()=>send({data:{type:'gameMode',state:structuredClone(window.mode)}});
    window.calls=[];
    window.chrome.webview={
     addEventListener:(key,handler)=>send=handler,
     postMessage:m=>{
      calls.push(m);
      const result={library:{paths:[file],automatic:[],pack:!!window.readyPack,warning:''},windowState:false,system:{os:'Windows',ram:'16 GB'},
       gameMode:mode,profile,apply:null,diagnostics:[{level:'info',title:'RTSS',value:'—',advice:'Запусти RTSS'}]}[m.action];
      setTimeout(()=>send({data:{id:m.id,result:structuredClone(result)}}),2);
     }
    };
  });
  const check=(good,msg)=>{console.log((good?'PASS ':'FAIL ')+msg);if(!good)failed++};
  const go=async route=>{await page.evaluate(route=>location.hash=route,route);await page.waitForFunction(route=>current===route,route)};
  const button=id=>'[data-local="'+id+'"]';
  async function open(){
   await go('library');await page.click('[data-entry="0"]');await page.waitForSelector('#local-gpu:enabled');
  }
  async function start(){await page.goto(url);await page.reload();await open()}
  async function submit(){await page.click(button('apply'));await page.waitForSelector('#local-gpu:enabled');return page.evaluate(()=>calls.filter(m=>m.action==='apply').pop())}
  await start();
  await page.fill('#local-fps','144');
  await page.evaluate(()=>{profile.values.gpu=2;profile.options.enabled=true;profile.options.power=true});
  await open();
  check(await page.inputValue('#local-gpu')==='2','untouched GPU follows fresh Windows value');
  const msg=await submit();
  check(!('GPU' in msg)&&!('enabled' in msg)&&msg.FPS===144,'FPS-only draft cannot silently revert GPU or automatic actions');
  await page.click(button('discard'));
  await page.evaluate(()=>profile.values.fps=1200);
  await open();await page.selectOption('#local-gpu','1');
  check(await page.isEnabled(button('apply')),'existing RTSS value >1000 does not block unrelated edit');
  await start();
  await page.fill('#local-fps','144');await page.evaluate(()=>profile.values.fps=90);await open();
  check(await page.isDisabled(button('apply'))&&await page.getByText('90',{exact:false}).count()>0,'same-field external change requires review');
  if(await page.locator(button('keep-draft')).count()){
    await page.click(button('keep-draft'));const r=await submit();
    check(r.FPS===144&&r.oldFPS===90,'explicit confirmation uses latest expected FPS');
  }
  await start();await page.focus('#local-fps');await page.evaluate(()=>{window.mode.supportsAuto=false;refreshMode()});
  check(await page.evaluate(()=>document.activeElement.id==='local-fps'),'mode updates do not steal input focus');
  await page.click('[data-auto=enabled]');
  check(await page.locator('.module-upgrade a[href="#updates"]').count()===1,'module update is shown before the next refresh');
  await page.focus('#local-fps');await page.evaluate(()=>{window.mode.supportsAuto=true;refreshMode()});
  await page.keyboard.press('Tab');await page.waitForTimeout(100);
  check(await page.locator('.module-upgrade a[href="#updates"]').count()===0,'leaving field flushes deferred module refresh');
  await go('about');check(await page.locator('main a[href="#exit"]').count()===1,'one exit link');
  await go('selfcheck');check((await page.innerText('main')).includes('распакуй ZIP'),'standalone EXE explains disabled console check');
  await page.click(button('scan'));await page.waitForSelector('.finding');
  check((await page.innerText('main')).includes('Подсказки'),'diagnostic counts include information rows');
  await page.evaluate(()=>window.readyPack=true);await page.click(button('retry-library'));
  await page.waitForSelector(button('menu-6')+':enabled',{timeout:2000});
  check(await page.isEnabled(button('menu-6')),'recheck after extracting BAT enables the console action');
  await go('updates');await page.click(button('choose-update'));
  check(await page.evaluate(()=>calls.some(c=>c.action==='chooseUpdate')&&!calls.some(c=>c.action==='menu'&&c.item===17)),'local update uses the desktop picker without a console');
  await start();await page.evaluate(()=>profile.values.fps=null);await open();await page.selectOption('#local-gpu','2');
  await page.evaluate(()=>profile.values.fps=120);await open();
  check(await page.inputValue('#local-fps')==='120'&&await page.isEnabled(button('apply')),'RTSS appeared after a GPU-only draft');
  check(errors.length===0,'no uncaught page errors '+errors.join(', '));
 }finally{await browser.close()}
 if(failed)process.exitCode=1;
})().catch(err=>{console.error(err);process.exitCode=1});
