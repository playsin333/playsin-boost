// Real release UI with simulated picker, transport and restart.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path');
const assert=require('node:assert/strict');
(async()=>{
 const html=fs.readFileSync(process.argv[2]);
 const browser=await chromium.launch({channel:'msedge',headless:true,chromiumSandbox:true,args:['--disable-background-networking']});
 let passed=0;
 const check=(v,label)=>{assert.ok(v,label);passed++;console.log('PASS '+label)};
 try{
  const page=await browser.newPage({viewport:{width:1080,height:800}});
  const failures=[];
  page.on('pageerror',err=>failures.push(err.message));
  page.setDefaultTimeout(5000);
  const url='https://playsin-boost.invalid/';
  await page.route('**/*',r=>r.request().url()===url?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());
  await page.addInitScript(()=>{
   let onMessage;
   const mode={phase:'missing',options:null};
   window.change=fields=>{Object.assign(mode,fields);onMessage({data:{type:'gameMode',state:structuredClone(mode)}})};
   window.calls=[];
   window.remote='current';window.zip=false;
   const file='C:\\Games\\Arena.exe';
   const library={paths:[file],automatic:[],pack:false,packStatus:{state:'missing',folder:'C:\\Downloads'}};
   const profile={values:{gpu:1,fps:60,missing:false,rtssRunning:true},options:{enabled:false,power:false,close:false,downloads:false}};
   window.chrome.webview={
    addEventListener:(key,handler)=>onMessage=handler,
    postMessage:m=>{
     calls.push(m);
     const finish=(result,error)=>setTimeout(()=>onMessage({data:{id:m.id,result:structuredClone(result),error}}),5);
     switch(m.action){
      case 'startupUpdate':
       window.finishStartup=(state='available')=>setTimeout(()=>{
        const result=state==='available'?{version:'3.4.99',source:'raw.githubusercontent.com',token:'startup',local:false}:null;
        onMessage({data:{id:m.id,result,error:state==='offline'?'Нет подключения.':null}});
        window.replied=true;
       },1);
       return;
      case 'checkUpdate':return remote==='current'?finish({current:true}):remote==='failure'?finish(null,'Нет подключения.'):
       finish({version:'3.4.99',source:'raw.githubusercontent.com',token:'online',local:false});
      case 'chooseUpdate':return zip?finish({version:'3.4.99',source:'Local <Boost> & ZIP.zip',token:'offline',local:true}):finish({cancelled:true});
      case 'installUpdate':window.failInstall=()=>finish(null,'Архив изменился.');return;
      case 'syncModule':
       change({moduleUpdate:'updated',moduleMessage:'Игровой модуль обновлён.',options:{version:appVersion,programs:[]}});
       return finish(mode);
      default:return finish({library,gameMode:mode,profile,windowState:false,system:{os:'Windows'},devices:{},pulse:{cpu:22}}[m.action]);
     }
    }
   };
  });
  const control=id=>page.locator('[data-local="'+id+'"]').first();
  const click=key=>control(key).click();
  const go=async name=>{await page.evaluate(n=>{location.hash=n},name);await page.waitForFunction(n=>current===n,name)};
  const has=t=>page.waitForFunction(x=>document.querySelector('main').innerText.includes(x),t);
  const text=()=>page.innerText('main');
  const sent=action=>page.evaluate(a=>calls.filter(m=>m.action===a),action);
  const resize=async label=>{
   for(const width of [1220,760,360]){
    await page.setViewportSize({width,height:820});
    check(await page.evaluate(()=>[document.documentElement,document.querySelector('main'),document.querySelector('.sheet')].every(e=>e.scrollWidth<=e.clientWidth+2)),label+' fits '+width);
   }
   await page.setViewportSize({width:1150,height:760});
  };
  await page.goto(url);await page.waitForSelector('[data-local=pick]:enabled');
  await go('updates');await has('Игровой модуль не установлен');
  check(await control('check-update').isEnabled()&&await control('choose-update').isEnabled(),'standalone EXE can use both update paths');
  check((await sent('startupUpdate')).length===1&&!(await sent('checkUpdate')).length&&!(await text()).includes('BAT'),'only one startup lookup, opening the updates page does not repeat it');
  await click('check-update');await has('последняя версия');
  check(!(await sent('installUpdate')).length,'current version does not start installation');
  await page.evaluate(()=>window.remote='failure');await click('check-update');await has('Нет подключения.');
  check(await control('choose-update').isEnabled(),'local picker available after network failure');
  await click('choose-update');await page.waitForSelector('[data-local=choose-update]:enabled');
  check(!await control('install-update').count(),'cancelled picker leaves no stale preview');
  await page.evaluate(()=>{window.zip=true;change({phase:'off',options:{version:'3.4.0',programs:[]},moduleUpdate:'cancelled',moduleMessage:'Обновление отложено.'})});
  await has('Продолжить обновление');await click('retry-module');await has('Игровой модуль обновлён.');
  check((await sent('syncModule')).length===1&&!await control('retry-module').count(),'native module retry with no duplicate action');
  await click('choose-update');await has('Local <Boost> & ZIP.zip');
  check(!(await sent('installUpdate')).length&&!(await page.locator('boost').count()),'local preview is text and requires explicit confirmation');
  await resize('local preview');
  await page.evaluate(()=>change({phase:'on',canStop:true}));
  check(await control('install-update').isDisabled(),'starting a game after preview blocks installation');
  await page.evaluate(()=>change({phase:'off',canStop:false,unconfirmedReturn:true}));
  check(await control('install-update').isDisabled(),'unconfirmed session blocks update');
  await page.evaluate(()=>change({unconfirmedReturn:false}));
  await click('cancel-update');
  check(!(await sent('installUpdate')).length,'cancellation does not install');
  await go('library');await page.click('[data-entry]');await page.fill('#local-fps','120');
  await go('updates');await page.evaluate(()=>window.remote='available');await click('check-update');
  await has('Перед перезапуском сохрани');
  check(await control('install-update').isDisabled(),'game draft protected across navigation');
  await go('library');await page.click('[data-entry]');await page.waitForSelector('#local-fps:enabled');
  check(await page.inputValue('#local-fps')==='120','checking updates never clears the draft');
  await click('discard');await go('updates');await has('raw.githubusercontent.com');
  await resize('online preview');
  if(process.env.BOOST_SCREENS)await page.screenshot({path:path.join(process.env.BOOST_SCREENS,'update-planned.png'),animations:'disabled'});
  await click('install-update');await has('готовим перезапуск');
  const install=await sent('installUpdate');
  check(install.length===1&&install[0].token==='online'&&Object.keys(install[0]).length===3,'only native preview token sent');
  check(!await control('install-update').count(),'no repeat click while installing');
  await page.evaluate(()=>window.failInstall());await has('Архив изменился.');
  check(await control('cancel-update').isEnabled(),'stage failure keeps original interface usable');
  await click('cancel-update');
  await page.evaluate(()=>change({phase:'updating-module',moduleUpdate:'working',moduleMessage:'Обновляем игровой модуль.'}));
  check(await control('check-update').isDisabled()&&await control('choose-update').isDisabled(),'parallel update blocked');
  await page.evaluate(()=>change({phase:'off',moduleUpdate:'failed',moduleMessage:'Нужна повторная попытка.'}));
  await go('home');await has('Повторить обновление');
  check(await control('retry-module').isEnabled(),'retry also reachable on overview');
  check(!(await sent('menu')).length&&!(await sent('repairMode')).length&&!(await sent('saveModeSettings')).length,'normal update never opens a console or runs setup');
  // Slow startup response, with the user already typing on a different screen.
  const offer=page.locator('.release-offer');
  const accept=control('accept-update');
  const startup=()=>page.evaluate(()=>window.finishStartup());
  const restart=async()=>{
   await page.reload();
   await page.waitForSelector('[data-local=pick]:enabled');
   await page.waitForFunction(()=>typeof window.finishStartup==='function');
  };
  await restart();
  check((await sent('startupUpdate')).length===1&&!await offer.isVisible(),'initial read neither blocks navigation nor shows a loading banner');
  await go('library');await page.click('[data-entry]');await page.fill('#local-fps','123');
  await page.evaluate(()=>window.editing=document.querySelector('#local-fps'));
  await startup();await offer.waitFor();
  check(await page.evaluate(()=>document.activeElement===window.editing&&window.editing.value==='123'),'late offer preserves focused field and draft');
  check(await accept.isDisabled()&&(await offer.innerText()).includes('Сохрани'),'offer protects game edits');
  await go('home');check(await accept.isDisabled(),'draft remains protected on overview');
  await go('library');await page.click('[data-entry]');await page.waitForSelector('#local-fps:enabled');
  await click('discard');await go('home');
  await page.waitForSelector('[data-local=accept-update]:enabled');
  check((await sent('startupUpdate')).length===1&&!(await sent('installUpdate')).length,'navigation does not repeat lookup or auto-install');
  await page.evaluate(()=>window.change({phase:'on',canStop:true}));
  check(await accept.isDisabled(),'game blocks the one-click action');
  await page.evaluate(()=>window.change({phase:'off',canStop:false,unconfirmedReturn:true}));
  check(await accept.isDisabled(),'unconfirmed session blocks the one-click action');
  await page.evaluate(()=>window.change({phase:'updating-module',unconfirmedReturn:false}));
  check(await accept.isDisabled(),'module update takes priority');
  await page.evaluate(()=>window.change({phase:'off'}));
  await page.waitForSelector('[data-local=accept-update]:enabled');
  if(process.env.BOOST_SCREENS)await page.screenshot({path:path.join(process.env.BOOST_SCREENS,'startup-update.png'),animations:'disabled'});
  for(const width of [1220,760,360]){
   await page.setViewportSize({width,height:720});
   check(await offer.evaluate(e=>{
    const r=e.getBoundingClientRect(),b=e.querySelector('.solid').getBoundingClientRect();
    return e.scrollWidth<=e.clientWidth+1&&r.bottom<=document.querySelector('main').getBoundingClientRect().top+1&&
     b.right<=r.right&&b.left>=r.left&&b.bottom<=r.bottom+1;
   }),'startup offer and actions fit '+width);
  }
  if(process.env.BOOST_SCREENS)await page.screenshot({path:path.join(process.env.BOOST_SCREENS,'startup-narrow.png'),animations:'disabled'});
  await page.setViewportSize({width:1150,height:760});
  await click('defer-update');await go('pc');await go('home');
  await page.evaluate(()=>window.change({phase:'off'}));
  check(!await offer.isVisible()&&!(await sent('installUpdate')).length&&(await sent('startupUpdate')).length===1,'Later defers for the session, including new mode snapshots');
  await go('updates');check(await control('check-update').isEnabled(),'manual checks remain available after Later');
  await go('home');await restart();await startup();await offer.waitFor();
  check((await offer.innerText()).includes('3.4.99')&&(await offer.innerText()).includes('GitHub')&&await offer.locator('.sub').getAttribute('title')==='raw.githubusercontent.com','new run shows release and source');
  await page.evaluate(()=>{const b=document.querySelector('[data-local=accept-update]');b.click();b.click()});
  await has('готовим перезапуск');
  const one=await sent('installUpdate');
  check(one.length===1&&one[0].token==='startup'&&Object.keys(one[0]).length===3&&
    await page.evaluate(()=>current==='home')&&!(await sent('checkUpdate')).length,'one click starts exactly one verified plan from home');
  await page.evaluate(()=>window.failInstall());
  await offer.getByText('Архив изменился.').waitFor();
  check(await accept.isEnabled()&&await control('pick').isVisible(),'install error is shown inline with retry and original page');
  await click('accept-update');await has('готовим перезапуск');
  check((await sent('installUpdate')).length===2,'retry after interrupted staging');
  await page.evaluate(()=>window.failInstall());await offer.waitFor();
  for(const result of ['offline','current']){
   await restart();await page.evaluate(x=>window.finishStartup(x),result);
   await page.waitForFunction(()=>window.replied);
   check(!await offer.isVisible()&&!(await text()).includes('Нет подключения')&&!(await sent('installUpdate')).length,'silent startup when '+result);
   await go('updates');await click('check-update');await has('последняя версия');await go('home');
  }
  await restart();
  await go('updates');await page.evaluate(()=>window.zip=true);await click('choose-update');await has('Local <Boost>');
  await startup();await page.waitForFunction(()=>window.replied);
  check((await text()).includes('Local <Boost>')&&!await offer.isVisible(),'late automatic reply never overwrites a manual ZIP');
  await click('install-update');await has('готовим перезапуск');
  check((await sent('installUpdate'))[0]?.token==='offline','selected ZIP token wins the race');
  await page.evaluate(()=>window.failInstall());await has('Архив изменился.');
  check(!failures.length,'no script failures '+failures.join(', '));
  console.log('PASS: '+passed+' unified desktop update checks');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
