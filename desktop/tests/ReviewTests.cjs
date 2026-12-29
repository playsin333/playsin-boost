// Real bundled page. The WebView bridge, Windows and all user data stay in this fixture.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path');
(async()=>{
 const html=fs.readFileSync(process.argv[2]);
 const browser=await chromium.launch({channel:'msedge',headless:true,chromiumSandbox:true,args:['--disable-background-networking','--no-first-run']});
 let passed=0,failed=0;
 const check=(ok,name)=>{if(ok)passed++;else failed++;console.log((ok?'PASS ':'FAIL ')+name)};
 try{
  const page=await browser.newPage({viewport:{width:1220,height:820},timezoneId:'Europe/Moscow'});
  const faults=[];
  page.setDefaultTimeout(4000);
  page.on('pageerror',err=>faults.push(err.message));
  const url='https://playsin-boost.invalid/';
  await page.route('**/*',r=>r.request().url()===url?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());
  await page.addInitScript(()=>{
   let receive;
   const paths=[],game='D:\\Games\\Dota 2\\dota2.exe';
   const library={paths,automatic:[],pack:false,packStatus:{state:'missing',detail:'Рядом с приложением нет BAT.'},warning:''};
   const mode={phase:'missing',supportsAuto:false,supportsLists:false,options:null};
   const profile={values:{gpu:1,fps:120,missing:false,rtssRunning:true,fpsBackup:true,
    fpsRestore:{original:60,at:'2026-12-01T10:00:00Z',scope:'RTSS · все EXE с именем dota2.exe',target:'60 FPS'}},
    options:{enabled:false,power:false,close:false,downloads:false,eco:false,closePrograms:null},warning:'Историю не удалось записать.'};
   const devices={displays:[{name:'Экран 1',primary:true,hz:59,maxHz:60,width:1920,height:1080}],bars:[]};
   const rows=[
    {item:{id:'capture',scope:'',value:0,detail:'Запись ограничена политикой Windows.'}},
    {item:{id:'extensions',scope:'',value:0}},
    {item:{id:'nvBackground',scope:'',value:0}}
   ];
   for(let j=1;j<=3;j++)for(const id of ['boost','minCpu','epp']){
    const value=id==='boost'?2:5;
    rows.push({item:{id,scope:'0000000'+j+'-1234-1234-1234-123456789012',value,detail:'Схема '+j+' · от сети'},
     inactive:j!==1,backup:{last:value,original:1,revision:'r'+j,at:'2026-01-02T10:00:00Z'}});
   }
   const settings={state:mode,revision:'rev',ecoSupported:true,choices:[{name:'Telegram',close:true,eco:false}]};
   const diagnostics=[{level:'warn',title:'Частота монитора',value:'60 Гц из 144',advice:'Проверь частоту.'},
    {level:'unknown',title:'Обновления Windows',value:'Нет данных',advice:'Повтори позже.'},
    {level:'warn',title:'Игровой модуль Boost',value:'Проверь модуль',advice:'Автозапуск — отсутствует.'}];
   window.calls=[];
   window.emit=message=>receive({data:structuredClone(message)});
   window.changePack=ready=>{
    library.pack=ready;library.packStatus={state:ready?'ready':'missing',detail:ready?'Комплект проверен.':'Рядом с приложением нет BAT.'};
    emit({type:'packStatus',packStatus:library.packStatus});
   };
   window.phase=p=>{
    mode.phase=p;mode.supportsAuto=mode.supportsLists=true;
    mode.options={programs:[],ecoPrograms:[],power:false,downloads:0};
    emit({type:'gameMode',state:mode});
   };
   window.rows=rows;
   window.chrome.webview={
    addEventListener:(type,fn)=>receive=fn,
    postMessage:msg=>{
     calls.push(msg);
     if(msg.action==='pick'&&!paths.length)paths.push(game);
     const result={library,gameMode:mode,modeSettings:settings,profile,devices,diagnostics,windowState:false,
      pick:{path:game,library},apply:null,restore:null,tuneChange:null,tuneList:{rows,maxHardwareChanges:8},
      pulse:{cpu:16,ram:42,free:9},history:{items:[],warning:''},system:{os:'Windows 11',ram:'16 ГБ',
      drive:'C:',free:'128 ГБ',gpu:'AMD Radeon',cpu:'AMD Ryzen',display:'1920 × 1080'}}[msg.action];
     setTimeout(()=>emit({id:msg.id,result}),10);
    }
   };
  });
  const click=sel=>page.locator(sel).first().click();
  const go=async key=>{await page.evaluate(k=>{location.hash=k},key);await page.waitForFunction(k=>current===k,key)};
  const shot=async label=>{if(process.argv[3])await page.screenshot({path:path.join(process.argv[3],label+'.png'),animations:'disabled'})};
  const getText=()=>page.innerText('main');
  const disabled=sel=>page.locator(sel).first().isDisabled();
  const apply='[data-local=apply-tuning]',num='[data-tune-number="2"]';
  const tab=k=>click('[data-tune-tab="'+k+'"]');
  await page.goto(url);
  await page.waitForSelector('main [data-local=pick]:enabled');
  await page.waitForSelector('.hardware:has-text("Windows 11")');
  await shot('start');
  const quick=await page.locator('.hero [data-local="quick-scan"]').count();
  if(quick){
   await click('[data-local=quick-scan]');await page.waitForSelector('.finding');
   check(await page.evaluate(()=>current==='selfcheck'&&calls.filter(m=>m.action==='diagnostics').length===1&&!calls.some(m=>/tuneChange|apply|menu|modeOn/.test(m.action))),'first visit can start one read-only scan');
  }else check(false,'first visit can start one read-only scan');
  if(!quick){await go('selfcheck');await click('[data-local=scan]');await page.waitForSelector('.finding')}
  check((await getText()).includes('Автозапуск — отсутствует.')&&await page.locator('main a[href="#mode"]').count()>0,'module result has a direct route to mode controls');
  await go('presets');await page.waitForSelector('[data-tune="1"]:enabled');
  check((await getText()).includes('Запись ограничена политикой Windows.'),'capture policy visible in basic settings');
  await click('details.legacy summary');
  await page.evaluate(()=>changePack(true));
  check(!await disabled('[data-local=menu-1]'),'adding matching BAT updates Windows tools without navigation');
  await page.selectOption('[data-tune="1"]','1');
  await tab('advanced');await page.fill(num,'15');
  check(await disabled(apply),'invalid background FPS prevents submission');
  await tab('general');
  check(await disabled(apply),'invalid background FPS still blocks other tabs');
  await tab('advanced');
  check((await page.inputValue(num))==='15'&&await page.getAttribute(num,'aria-invalid')==='true','invalid value survives tab change');
  await page.fill(num,'30');
  check(!await disabled(apply),'correction unlocks plan');
  await click('[data-local=discard-tuning]');
  await page.selectOption('[data-tune="3"]','1');
  await page.evaluate(()=>{rows[3].inactive=true});
  await click('[data-local=refresh-tuning]');
  await page.waitForSelector('[data-local=refresh-tuning]:enabled');
  check(await disabled(apply),'ordinary draft cannot edit an inactive power scheme');
  await click('[data-local=discard-tuning]');
  await tab('saved');
  for(let i=3;i<12;i++)await click('[data-reset-tune="'+i+'"]');
  await click('.tune-plan summary');
  const plan=await page.innerText('.tune-plan');
  check(['Схема 1','Схема 2','Схема 3'].every(s=>plan.includes(s)),'power schemes identifiable in plan');
  check(await disabled(apply)&&/8/.test(await getText()),'nine hardware changes blocked before UAC');
  await click('[data-undo-tune="11"]');
  check(!await disabled(apply),'eight hardware changes allowed');
  await click('[data-local=discard-tuning]');
  await go('pc');await page.waitForSelector('main :text("59 из 60 Гц")');
  check(await page.locator('.badge.warn:has-text("59 из 60 Гц")').count()===0,'59 vs 60 Hz warning agrees with diagnostics');
  await go('updates');
  for(const phase of ['on','recovery','transition','error','starting','stopping','recovering']){
   await page.evaluate(p=>window.phase(p),phase);
   check(await page.locator('main [data-local$="-update"]:disabled').count()===2&&await page.locator('main [data-local^=menu-]').count()===0,'no update actions during '+phase);
  }
  await page.evaluate(()=>phase('off'));
  check(await page.locator('main [data-local$="-update"]:enabled').count()===2&&await page.locator('main [data-local^=menu-]').count()===0,'online and local updates available without a console when idle');
  await go('home');
  await page.evaluate(()=>emit({type:'gameMode',state:{phase:'off',unconfirmedReturn:true,detail:'Возврат не подтверждён.'}}));
  check((await getText()).includes('Проверь прошлый сеанс')&&!await page.locator('main [data-local=quick-scan]').count(),'missing journal takes priority over first visit');
  await page.evaluate(()=>phase('off'));
  await go('library');await click('[data-local=pick]');
  await page.waitForSelector('#local-fps:enabled');
  check((await getText()).includes('Историю не удалось записать.'),'profile warning visible on initial read');
  await click('[data-auto=enabled]');await click('[data-auto=close]');
  check(await disabled('[data-local=apply]'),'empty shared close list cannot be enabled silently');
  await click('[data-list=own]');await click('[data-app-name=Telegram]');
  check(!await disabled('[data-local=apply]'),'personal close list usable without shared programs');
  await click('[data-local=restore-FPS]');await page.waitForSelector('#local-fps:enabled');
  check(await page.evaluate(()=>calls.find(m=>m.action==='restore')?.original===60),'restore carries displayed value for stale-copy check');
  await go('history');await page.waitForSelector('[data-local=refresh-log]:enabled');
  const back='main [data-open-saved]';
  if(await page.locator(back).count()){
   await click(back);await page.waitForSelector('[data-tune-tab=saved][aria-pressed=true]');
   check(await page.evaluate(()=>current==='presets'),'history can open Windows restore directly');
  }else check(false,'history can open Windows restore directly');
  check(!faults.length,'no page error '+faults.join(', '));
  console.log('Passed '+passed+', failed '+failed);
  if(failed)process.exitCode=1;
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
