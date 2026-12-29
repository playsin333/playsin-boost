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
  check(!(await sent('checkUpdate')).length&&!(await text()).includes('BAT'),'opening page performs no network request and requires no BAT');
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
  check(!failures.length,'no script failures '+failures.join(', '));
  console.log('PASS: '+passed+' unified desktop update checks');
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
