// Check the real embedded client. All WebView responses are simulated, including
// the profile chooser, devices, clipboard, administrator prompt and game session.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path');
(async()=>{
 const html=fs.readFileSync(process.argv[2]);
 const browser=await chromium.launch({channel:'msedge',headless:true,chromiumSandbox:true,args:['--disable-background-networking','--no-first-run']});
 let passed=0;
 const check=(v,name)=>{assert.ok(v,name);passed++;console.log('PASS '+name)};
 try{
  const page=await browser.newPage({viewport:{width:1220,height:820}});
  const faults=[];
  page.on('pageerror',e=>faults.push(e.message));
  page.setDefaultTimeout(4500);
  const url='https://playsin-boost.invalid/';
  await page.route('**/*',r=>r.request().url()===url?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());
  await page.addInitScript(()=>{
   let receive,activeSearch,searchCount=0;
   const items=['D:\\Games\\Dota 2\\dota2.exe','E:\\Steam library\\Dota 2\\dota2.exe',
    'C:\\Epic\\Spell\\Spell.exe','D:\\Games\\Counter-Strike Global Offensive\\game\\bin\\win64\\cs2.exe',
    'C:\\Riot Games\\VALORANT\\live\\ShooterGame\\Binaries\\Win64\\VALORANT-Win64-Shipping.exe',
    'D:\\Steam\\common\\Racer\\Racer.exe'].map((path,i)=>({
     path,title:['Dota 2','Dota 2','Spell','Counter-Strike 2','VALORANT','Racer'][i],source:['Steam','Steam','Epic','Steam','Riot','Steam'][i]
    }));
   const library={paths:[],automatic:[],pack:true,packStatus:{state:'ready'},skipNext:[]};
   const mode={phase:'off',options:{version:'3.4.0',power:true,downloads:10,programs:['Telegram'],ecoPrograms:['chrome','OneDrive']},
    supportsAuto:true,supportsLists:true,supportsBrowserExclusion:true,skipNext:[],skipActive:[]};
   const profile={values:{gpu:2,fps:120,missing:false,rtssRunning:true},options:{enabled:false,power:false,downloads:false,close:false,eco:false,keepBrowsers:false,closePrograms:null}};
   const settings={state:mode,revision:'r1',choices:[{name:'chrome',eco:true},{name:'Telegram',close:true},{name:'OneDrive',eco:true,close:true}],ecoSupported:true};
   const system={os:'Windows 11',ram:'16 ГБ',drive:'C:',free:'128 ГБ',gpu:'AMD Radeon',cpu:'AMD Ryzen',display:'1920 × 1080'};
   const devices={displays:[{name:'Экран 1',primary:true,hz:60,maxHz:144,width:1920,height:1080,rates:[60,120,144]},
    {name:'Экран 2',hz:60,maxHz:0,width:1920,height:1080,rates:[]}],bars:[]};
   const scan=[{title:'Процессор',value:'24% занято',level:'ok',advice:'Нагрузка уже снизилась.'},
    {title:'Частота монитора',value:'Экран 1 · 60 Гц из 144',level:'warn',advice:'Проверь частоту дисплея.'},
    {title:'Игровой модуль Boost',value:'Проверь модуль',level:'warn',advice:'Автозапуск — отсутствует.'}];
   const sessionId='f1d2310b0fb74fc2961f4655431c14e0';
   const history={items:[],warning:''};
   window.calls=[];
   const emit=data=>receive({data:structuredClone(data)});
   window.change=fields=>{Object.assign(mode,fields);emit({type:'gameMode',state:mode})};
   window.session=(on,fail)=>{
    const game=items[1].path;
    if(on){change({phase:'on',sessionId,gamePath:game,canStop:true,finishedSessionId:null});return}
    const summary={partial:!!fail,note:'',skipped:[],actions:{Power:'Игровая схема включена.',Close:'Закрыто процессов 1 из 1.'},
       returned:{Downloads:'Ограничение загрузок не применялось.',Power:fail?'':'Исходная схема питания восстановлена.'},
       issues:fail?{Power:'Не удалось вернуть питание.'}:{}};
    history.items=[{at:Date.now(),sessionId,stage:'end',category:'mode',outcome:fail?'error':'ok',game,
      title:'Итог игрового режима',durationSeconds:123,summary,events:[
      {at:Date.now()-123000,title:'Запуск',stage:'start',category:'mode'},
      {at:Date.now(),title:'Завершение',stage:'end',category:'game'}]}];
    change({phase:fail?'recovery':'off',gamePath:null,canStop:false,sessionId:fail?sessionId:null,finishedSessionId:fail?null:sessionId});
   };
   window.repairResult='cancel';window.busyClipboard=false;
   window.chrome.webview={
    addEventListener:(type,fn)=>receive=fn,
    postMessage:msg=>{
     window.calls.push(msg);
     const done=(result,error)=>setTimeout(()=>emit({id:msg.id,result,error}),8);
     switch(msg.action){
      case 'findGames':
       if(++searchCount===1){activeSearch=msg.id;return}
       return done({items,issues:1,folders:7,limited:false,unrecognized:[{title:'Other game',path:'D:\\Steam\\common\\Other game',source:'Steam'}]});
      case 'pickFolder':
       // The native picker is modal. Keep it open until the test cancels it,
       // so returning to the library cannot replace the field during fill().
       window.cancelFolder=()=>{delete window.cancelFolder;emit({id:msg.id,result:null})};
       return;
      case 'cancelFind':if(activeSearch){emit({id:activeSearch,result:null});activeSearch=null}return done(true);
      case 'addFound':library.paths.push(msg.path);return done({path:msg.path,library});
      case 'apply':
       if('enabled' in msg)for(const k of Object.keys(profile.options))profile.options[k]=msg[k];
       if('FPS' in msg)profile.values.fps=msg.FPS;
       library.automatic=profile.options.enabled?[msg.path]:[];
       return done({...profile,applied:['options'],changes:['Профиль сохранён.'],partial:false});
      case 'skipNext':
       library.skipNext=msg.enabled?[msg.path]:[];change({skipNext:library.skipNext});return done(library);
      case 'previewReport':return done({token:'view-1',text:'Playsin Boost 3.4.0\nПитание — нет данных'});
      case 'copyReport':return window.busyClipboard?done(null,'Буфер обмена занят. Выдели текст отчёта и нажми Ctrl+C.'):done(true);
      case 'repairMode':
       if(window.repairResult==='cancel')return done({cancelled:true});
       if(window.repairResult==='unverified')return done({verified:false,detail:'Готовность не подтверждена.'});
       scan[2]={...scan[2],level:'ok',advice:'Три задания включены.',value:'Компоненты найдены'};
       return done({verified:true,detail:'Три задания включены.'});
      default:return done({library,gameMode:mode,profile,modeSettings:settings,system,devices,diagnostics:scan,
       windowState:false,pulse:{cpu:25,ram:30,free:12},history,screenSettings:true}[msg.action]);
     }
    }
   };
  });
  const button=key=>page.locator('[data-local="'+key+'"]').first();
  const click=key=>button(key).click();
  const wait=async s=>page.waitForFunction(t=>document.querySelector('main').innerText.includes(t),s);
  const text=()=>page.innerText('main');
  const go=async key=>{await page.evaluate(k=>{location.hash=k},key);await page.waitForFunction(k=>current===k,key)};
  const calls=action=>page.evaluate(a=>window.calls.filter(m=>m.action===a),action);
  const shot=async label=>{if(process.env.BOOST_SCREENS)await page.screenshot({path:path.join(process.env.BOOST_SCREENS,label+'.png'),animations:'disabled'})};
  const fit=async name=>{
   for(const width of [1220,760,360]){
    await page.setViewportSize({width,height:820});
    const over=await page.evaluate(()=>[document.documentElement,document.querySelector('main'),document.querySelector('.sheet')].filter(el=>el.scrollWidth>el.clientWidth+2).map(el=>[el.className,el.scrollWidth,el.clientWidth]));
    check(!over.length,name+' fits '+width+' '+JSON.stringify(over));
   }
   await page.setViewportSize({width:1220,height:820});
  };
  await page.goto(url);
  await page.waitForSelector('main [data-local=pick]:enabled');
  await go('library');await click('find-games');await click('cancel-find');
  await page.waitForSelector('[data-local=find-games]:enabled');
  check((await calls('cancelFind')).length===1&&!await page.locator('#found-list').count(),'cancel search discards results');
  await click('find-games');await wait('Пропущено · 1');
  check(await page.locator('#found-list .game-row').count()===6&&!(await calls('addFound')).length&&!(await calls('apply')).length,'search is opt-in and read-only');
  if(process.env.BOOST_SCREENS)await page.setViewportSize({width:1280,height:1040});
  await shot('search');await fit('search');
  await page.locator('[data-detail=unrecognized] summary').click();await click('folder-0');
  await page.evaluate(()=>window.cancelFolder());
  check((await calls('pickFolder'))[0].path.endsWith('Other game')&&!(await calls('addFound')).length,'manual folder selection can be cancelled without saving a game');
  await page.fill('#filter-found','E:\\Steam');
  const filtered=await page.locator('#found-list .game-row').evaluateAll(rows=>rows.map(row=>row.dataset.local));
  check(filtered.length===1&&filtered[0]==='found-1','filter matching EXE by library path '+JSON.stringify(filtered));
  await click('found-1');await page.waitForSelector('#local-fps');
  check((await calls('addFound'))[0].path.startsWith('E:')&&!await button('skip-next').count(),'selected path only, no automatic profile');
  const toggle=key=>page.locator('[data-auto="'+key+'"]').evaluate(el=>el.click());
  await toggle('enabled');await toggle('eco');await toggle('keepBrowsers');
  check((await text()).includes('замедлить OneDrive')&&!(await text()).includes('замедлить chrome'),'browser exemption changes only EcoQoS targets');
  await click('apply');await page.waitForSelector('[data-local=skip-next]:enabled');
  const save=(await calls('apply'))[0];
  check(save.eco&&save.keepBrowsers&&save.enabled&&!('GPU' in save)&&!('FPS' in save),'settings write preserves untargeted options');
  await page.fill('#local-fps','165');await click('skip-next');await wait('Отменить пропуск');
  check((await calls('skipNext'))[0].path===save.path&&await page.inputValue('#local-fps')==='165'&&(await calls('apply')).length===1,'skip uses full saved path and preserves FPS draft');
  await shot('profile');await fit('game');
  await click('skip-next');await wait('Пропустить один запуск');
  check(!(await calls('skipNext'))[1].enabled,'cancel next skip');
  await page.evaluate(()=>change({skipNext:[],skipActive:['E:\\Steam library\\Dota 2\\dota2.exe']}));
  await wait('Сейчас игра открыта без автопрофиля');
  await page.evaluate(()=>change({supportsBrowserExclusion:false,skipActive:[],moduleUpdate:'pending',moduleMessage:'Игровой модуль обновится автоматически.'}));
  await wait('Игровой модуль обновится автоматически.');
  await go('mode');await wait('Игровой модуль обновится автоматически.');
  check(!await button('repair-mode').count()&&!(await calls('menu')).length,'legacy upgrade requires no console or manual repair');
  await page.evaluate(()=>change({supportsBrowserExclusion:true,moduleUpdate:'',moduleMessage:''}));
  await go('selfcheck');await click('scan');await wait('Нагрузка уже снизилась');
  check((await calls('repairMode')).length===0,'diagnostics never launch repair');
  await click('preview-report');await wait('Питание — нет данных');
  check(!(await calls('copyReport')).length,'report preview does not touch clipboard');
  await page.evaluate(()=>{window.busyClipboard=true});await click('copy-report');await wait('Буфер обмена занят');
  check((await text()).includes('Питание — нет данных'),'busy clipboard leaves selectable preview');
  await page.evaluate(()=>{window.busyClipboard=false});await click('copy-report');await wait('Отчёт скопирован');
  const copy=(await calls('copyReport'))[1];
  check(copy.token==='view-1'&&!copy.text&&Object.keys(copy).length===3,'clipboard action can only use preview token');
  await shot('support');await fit('support');await click('close-report');
  await click('repair-mode');await wait('Проверка модуля отменена');
  check((await calls('diagnostics')).length===1,'cancelled repair never claims success');
  await page.evaluate(()=>{window.repairResult='unverified'});await click('repair-mode');await wait('Готовность не подтверждена');
  await page.waitForSelector('[data-local=repair-mode]:enabled');
  await page.evaluate(()=>{window.repairResult='ok'});await click('repair-mode');await wait('Игровой модуль проверен');
  await wait('Компоненты найдены');
  check((await calls('diagnostics')).length===3&&!(await calls('menu')).length&&!(await calls('saveModeSettings')).length,'module-only action rechecks diagnostics');
  await go('mode-options');await page.waitForSelector('[data-local=repair-mode]:enabled');
  await page.evaluate(()=>change({phase:'on',canStop:true}));
  check(await button('repair-mode').isDisabled(),'repair is blocked during a session');
  await page.evaluate(()=>change({phase:'off',canStop:false,unconfirmedReturn:true}));
  check(await button('repair-mode').isDisabled(),'unconfirmed session blocks repair');
  await page.evaluate(()=>change({unconfirmedReturn:false}));
  await go('pc');await wait('Доступно 60, 120, 144 Гц');await click('screen-settings');
  check((await calls('screenSettings')).length===1,'screen rates and explicit Windows route');
  await go('home');await page.evaluate(()=>session(true));await page.evaluate(()=>session(false,true));await wait('Не подтверждён возврат · Питание');
  await shot('summary-error');await fit('summary');
  await go('history');await page.waitForSelector('.timeline details');await page.locator('.timeline summary').first().click();
  check(await page.locator('.timeline article').count()===1&&(await text()).includes('Закрытые программы не запускаются заново.'),'one match with persistent settings explained');
  await shot('session');await fit('history');
  await go('home');await page.evaluate(()=>session(false,false));await wait('Исходная схема питания восстановлена');
  check(!(await text()).includes('Не подтверждён возврат'),'successful retry replaces the failure for the same session ID');
  await click('dismiss-match');check(!(await text()).includes('итог сеанса'),'success summary can be dismissed');
  check(!faults.length,'no script failures '+JSON.stringify(faults));
  console.log('PASS: '+passed+' feature and layout checks');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
