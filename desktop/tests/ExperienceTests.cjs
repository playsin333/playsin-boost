// Edge against the actual resource extracted by verify_payload.py.
// The entire bridge, telemetry and session history below are test fixtures.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');

(async()=>{
 const html=fs.readFileSync(process.argv[2]);
 const browser=await chromium.launch({channel:'msedge',headless:true,chromiumSandbox:true,
  args:['--disable-background-networking','--no-first-run']});
 try{
  const page=await browser.newPage({viewport:{width:1240,height:850},timezoneId:'Europe/Moscow'});
  page.setDefaultTimeout(4500);
  const errors=[];
  page.on('pageerror',err=>errors.push(err.message));
  const url='https://playsin-boost.invalid/';
  await page.route('**/*',r=>r.request().url()===url?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());
  await page.addInitScript(()=>{
   let send;
   const paths=['C:\\Games\\Counter-Strike 2\\cs2.exe','D:\\Games\\Dota 2\\dota2.exe','D:\\Games\\Cyberpunk 2077\\Cyberpunk2077.exe'];
   const packStatus={state:'ready',folder:'C:\\Boost',detail:''};
   const library={paths,automatic:paths.slice(0,2),pack:true,packStatus,warning:''};
   const mode={phase:'off',detail:'',supportsAuto:true,supportsLists:true,options:{version:'3.3.0',programs:['Telegram'],ecoPrograms:['OneDrive'],power:true,downloads:10,force:false}};
   const modeSettings={state:mode,revision:'old',ecoSupported:true,choices:[{name:'Telegram',close:true},{name:'OneDrive',close:true,eco:true}]};
   const profile={values:{gpu:2,fps:240,gpuBackup:false,fpsBackup:true,rtssRunning:true,missing:false,
      fpsRestore:{original:120,target:'120 FPS',scope:'RTSS · все EXE с именем cs2.exe',at:'2026-12-24T11:30:00Z'}},
      options:{enabled:true,power:true,downloads:true,close:false,eco:true},changes:[],warning:''};
   const history={items:[{at:Date.now(),category:'game',title:'Сеанс завершён',game:paths[0],sessionId:'s1',
     durationSeconds:153,events:[{at:Date.now(),title:'Вернули питание',detail:'Сбалансированная'}]}]};
   const next=window.setTimeout.bind(window);
   window.setTimeout=(fn,ms,...args)=>next(fn,fn.name==='tick'?12:ms,...args);
   window.ticks=0;window.sent=[];
   window.emit=payload=>send({data:structuredClone(payload)});
   window.phase=props=>emit({type:'gameMode',state:{...mode,...props}});
   window.chrome.webview={
    addEventListener:(key,handler)=>send=handler,
    postMessage:msg=>{
     window.sent.push(msg);
     let error='';
     const id=msg.id;
     let result={library,gameMode:mode,modeOff:mode,recover:mode,modeSettings,profile,history,windowState:false,
      system:{os:'Windows 11',ram:'32 ГБ',gpu:'AMD Radeon',cpu:'AMD Ryzen',display:'2560 × 1440',drive:'C:',free:'247 ГБ'}}[msg.action];
     if(msg.action==='pulse'){
      const i=Math.min(31,++window.ticks);
      result=window.unavailable?null:{cpu:Math.round(32+11*Math.sin(i)+7*Math.cos(i*3)+23*(i%9===0)),
       ram:Math.round(44+5*Math.sin(i/3)+2*Math.cos(i)),free:18};
     }
     if(msg.action==='apply'){
      if('GPU' in msg){
       profile.values.gpu=msg.GPU;
       result={partial:true,applied:['GPU'],changes:['GPU сохранён'],warning:'Не удалось записать FPS.'};
       window.failRead=true;
      }else{
       profile.values.fps=msg.FPS;
       result={...profile,changes:['Лимит сохранён']};
      }
     }
     if(msg.action==='profile'&&window.failRead){error='Ошибка чтения';window.failRead=false}
     next(()=>emit({id,result,error}),2);
    }
   };
  });
  const click=sel=>page.locator(sel).click();
  const local=id=>click('[data-local="'+id+'"]');
  const nav=async id=>{await click('#main-nav a[href="#'+id+'"]');await page.waitForFunction(id=>current===id,id)};
  const has=text=>page.locator('main').getByText(text,{exact:false}).first().waitFor();
  const shot=async label=>{
   if(!process.argv[3])return;
   await page.mouse.move(1,1);
   await page.screenshot({path:path.join(process.argv[3],label+'-'+await page.evaluate(()=>appVersion)+'.png'),animations:'disabled'});
  };
  await page.goto(url);
  await page.waitForFunction(()=>window.ticks>=32);
  assert.match(await page.textContent('[data-pulse=cpu] strong'),/^\d+%$/);
  for(const key of ['cpu','ram']){
   assert.equal((await page.getAttribute('[data-pulse='+key+'] .trend path','d')).split('L').length,31);
  }
  assert(await page.evaluate(()=>document.querySelector('.side').scrollHeight<=innerHeight));
  await has('Cyberpunk 2077');
  await shot('overview');
  await page.evaluate(()=>window.unavailable=true);
  await page.waitForFunction(()=>document.querySelector('[data-pulse=cpu] strong').textContent==='—');
  await nav('library');
  const count=await page.evaluate(()=>window.ticks);
  await page.fill('input[type=search]','DOTA');
  assert.equal(await page.locator('#game-list button').count(),1);
  await has('Dota 2');
  await page.fill('input[type=search]','E:\\');
  await has('Совпадений нет');
  await page.fill('input[type=search]','');
  await click('[data-entry="0"]');
  await has('FPS → 120 FPS');
  await click('[data-limit="144"]');
  assert.equal(await page.inputValue('#local-fps'),'144');
  await has('6,94 мс');
  if(process.argv[3])await page.setViewportSize({width:1240,height:1040});
  await shot('profile');
  assert.equal(await page.evaluate(()=>window.ticks),count);
  await page.selectOption('#local-gpu','1');
  await local('apply');
  await has('Повторное чтение недоступно');
  await has('GPU сохранён');
  await has('Не удалось записать FPS');
  await local('read');
  await page.waitForSelector('#local-fps');
  assert.equal(await page.inputValue('#local-fps'),'144');
  await local('apply');
  await has('Лимит сохранён');
  const requests=await page.evaluate(()=>window.sent.filter(m=>m.action==='apply'));
  assert.equal(requests.length,2);
  assert.equal(requests[1].FPS,144);
  assert(!('GPU' in requests[1]));
  await nav('mode');
  await page.evaluate(()=>phase({phase:'on',canStop:true,partial:true,startedAt:new Date(Date.now()-3730000).toISOString(),actions:{Downloads:'Не удалось ограничить загрузки'}}));
  await has('Включён частично');
  await has('Не удалось ограничить загрузки');
  const clock=await page.textContent('.session-clock');
  assert.match(clock,/^01:02:1\d$/);
  await page.waitForFunction(first=>document.querySelector('.session-clock').textContent!==first,clock);
  await page.evaluate(()=>phase({phase:'error',canStop:true,detail:'Журнал не читается'}));
  assert.equal(await page.locator('.session-clock').count(),0);
  await nav('home');
  await has('Проверь сеанс');
  await local('modeOff');
  await nav('mode');
  await has('Включить вручную');
  await page.evaluate(()=>phase({phase:'recovery'}));
  await local('recover');
  await has('Включить вручную');
  assert.deepEqual(await page.evaluate(()=>window.sent.map(m=>m.action).filter(a=>['modeOff','recover'].includes(a))),['modeOff','recover']);
  await nav('history');
  await has('2 мин 33 с');
  await click('.timeline summary');
  await has('Вернули питание');
  await nav('updates');
  await page.evaluate(()=>emit({type:'packStatus',packStatus:{state:'mismatch',detail:'Другая версия BAT'}}));
  await has('Другая версия BAT');
  assert(await page.isEnabled('[data-local=choose-update]'));
  assert.equal(await page.locator('[data-local=menu-17]').count(),0);
  await page.evaluate(()=>emit({type:'packStatus',packStatus:{state:'ready'}}));
  assert(await page.isEnabled('[data-local=choose-update]'));
  assert(!(await page.innerText('main')).includes('Другая версия BAT'));
  await nav('about');
  await click('label:has([data-pref=motion])');
  assert(await page.evaluate(()=>document.documentElement.classList.contains('still')));
  await page.setViewportSize({width:390,height:640});
  await click('.mobile-menu');
  await nav('home');
  assert.equal(await page.getAttribute('.mobile-menu','aria-expanded'),'false');
  assert(await page.evaluate(()=>document.querySelector('main').scrollWidth<=innerWidth));
  await page.reload();
  await has('Counter-Strike 2');
  assert(await page.evaluate(()=>document.documentElement.classList.contains('still')));
  assert.deepEqual(errors,[]);
  console.log('PASS: live samples and pause, search, FPS, partial save and retry, mode recovery, session history, pack changes, mobile menu and motion');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
