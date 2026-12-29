// Full desktop HTML, mock only the WebView2 calls. Never execute a real change.
const {chromium}=require('playwright');
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path');
(async()=>{
 const browser=await chromium.launch({headless:true,channel:'msedge',chromiumSandbox:true,args:['--disable-background-networking','--no-first-run']});
 try{
  const page=await browser.newPage({viewport:{width:1240,height:920},timezoneId:'Europe/Moscow'});
  const html=fs.readFileSync(process.argv[2]),url='https://playsin-boost.invalid/',errors=[];
  page.setDefaultTimeout(5000);
  page.on('pageerror',err=>errors.push(err.message));
  await page.route('**/*',r=>r.request().url()===url?r.fulfill({body:html,contentType:'text/html; charset=utf-8'}):r.abort());
  await page.addInitScript(()=>{
   let receive;
   const paths=['C:\\Games\\Counter-Strike 2\\cs2.exe'];
   const library={paths,automatic:paths,pack:true,warning:''};
   const mode={phase:'off',supportsLists:true,supportsAuto:true,detail:'',options:{
    version:'3.3.0',power:true,force:false,programs:['Telegram'],ecoPrograms:['OneDrive'],downloads:10,purge:false}};
   const profile={options:{enabled:true,close:true,power:true,downloads:false,eco:true,closePrograms:['Spotify']},
       values:{gpu:2,fps:144,rtssRunning:true,missing:false},changes:['Сохранено']};
   const programs=['OneDrive','Spotify','Telegram','chrome','Dropbox','GoogleDriveFS','msedge','Teams','WhatsApp','Zoom'];
   const settings={state:mode,revision:'old',ecoSupported:true,choices:programs.map((name,i)=>({name,running:i<4,close:!['chrome','msedge'].includes(name),eco:[0,3,4,5,6].includes(i)}))};
   const cpu={name:'AMD Ryzen 9 7950X3D',x3d:true,modes:[0,1,2,3,4,5,6],detail:'Сохранена штатная парковка ядер. Параметры питания действуют только от сети.'};
   const values={gameMode:1,capture:0,extensions:1,suggestions:-1,welcome:0,animations:1,minimize:1,fadeMenus:1,drag:1,taskbar:1,transparency:-1,thumbnails:0,repeatDelay:1,repeatSpeed:31,menuDelay:400,nvBackground:0,boost:2,minCpu:5,epp:33};
   const rows=Object.entries(values).map(([id,value],i)=>({item:{id,value,scope:i>15?'active':'',detail:i>15?'Сбалансированная · от сети':'',error:''},backup:null}));
   const devices={cpu,displays:[{name:'Display 1',primary:true,width:1920,height:1080,hz:144,maxHz:144},{name:'Display 2',width:2560,height:1440,hz:60,maxHz:165}],bars:[{name:'GPU',state:'unknown',detail:'Драйвер не подтвердил состояние.'}]};
   window.calls=[];window.rows=rows;window.settings=settings;
   window.phase=p=>{mode.phase=p;receive({data:{type:'gameMode',state:structuredClone(mode)}})};
   window.chrome.webview={
    addEventListener:(k,f)=>receive=f,
    postMessage:m=>{
     const {id,action}=m;calls.push(structuredClone(m));
     let result={library,gameMode:mode,modeSettings:settings,profile,tuneList:{rows,cpu},windowState:false,devices,
      system:{os:'Windows 11',display:'1920 × 1080',ram:'32 ГБ',drive:'C:',free:'123 ГБ',gpu:'NVIDIA GeForce',cpu:cpu.name}}[action];
     if(action==='startupUpdate'){
      window.offerUpdate=()=>receive({data:{id,result:{version:'3.4.99',source:'updates.example.org',token:'settings',local:false}}});
      return;
     }
     if(action==='saveModeSettings'){
      if(window.cancel)result=null;
      else{
       for(const k of ['programs','ecoPrograms','downloads','force','purge'])mode.options[k]=m[k];
       settings.revision='new';result=settings;
      }
     }
     if(action==='apply'){
      for(const key of Object.keys(profile.options))if(key in m)profile.options[key]=m[key];
      result=profile;
     }
     if(action==='tuneChange'){
      result=window.cancel?null:m.changes.map(c=>{
       const row=rows.find(r=>r.item.id===c.id);
       if(row.item.value!==c.expected||c.id===window.failed)return {...c,ok:false,message:'Запись не подтверждена'};
       row.item.value=c.target;
       row.backup=c.restore?null:{original:row.backup?.original??c.expected,last:c.target,at:new Date().toISOString(),revision:String(id)};
       return {...c,ok:true,message:'Сохранено'};
      });
     }
     setTimeout(()=>receive({data:structuredClone({id,result})}),15);
    }
   };
  });
  const click=sel=>page.locator(sel).first().click();
  const nav=async key=>{await click('#main-nav a[href="#'+key+'"]');await page.waitForFunction(k=>current===k,key)};
  const local=id=>click('[data-local="'+id+'"]'),tab=key=>click('[data-tune-tab="'+key+'"]');
  const has=s=>page.locator('main').getByText(s,{exact:false}).first().waitFor();
  const shot=async name=>{
   if(!process.argv[3])return;
   await page.evaluate(()=>document.activeElement?.blur());
   await page.mouse.move(1,1);
   await page.screenshot({path:path.join(process.argv[3],name+'-'+await page.evaluate(()=>appVersion)+'.png'),animations:'disabled'});
  };
  const select=(name,v)=>page.getByLabel(name,{exact:true}).selectOption(v);
  const number=async(name,v)=>{
   const el=page.getByLabel(name,{exact:true});
   await el.fill(v);await el.press('Tab');
  };
  await page.goto(url);await has('В библиотеке');
  await nav('presets');await has('Проводнике');
  assert.equal(await page.locator('.tune-row').count(),5);
  await select('Скрывать расширения файлов','0');
  await tab('effects');await select('Прозрачность','0');
  await tab('advanced');await number('Фоновый FPS NVIDIA','15');await has('Укажи 0');
  assert(await page.isDisabled('[data-local=apply-tuning]'));
  const fpsField=page.getByLabel('Фоновый FPS NVIDIA',{exact:true});
  await fpsField.fill('');await fpsField.pressSequentially('30');
  assert(await fpsField.evaluate(el=>el===document.activeElement&&el.value==='30'));
  await page.evaluate(()=>window.offerUpdate());
  const install=page.locator('[data-local=accept-update]');
  await install.waitFor();
  assert(await install.isDisabled()&&await fpsField.evaluate(el=>el===document.activeElement&&el.value==='30'),'Windows drafts protected without stealing focus');
  assert((await page.innerText('.release-offer')).includes('updates.example.org'),'custom source remains visible');
  await has('Применить · 3');
  await page.evaluate(()=>window.cancel=true);await local('apply-tuning');await has('Отменено.');
  await fpsField.fill('31');await fpsField.fill('30');await fpsField.press('Tab');
  await shot('settings');
  await page.evaluate(()=>{window.cancel=false;window.failed='nvBackground'});
  await local('apply-tuning');await has('Запись не подтверждена');await has('Применить · 1');
  await page.evaluate(()=>window.failed='');await local('apply-tuning');await has('Применено · 1 из 1');
  await page.waitForSelector('[data-local=accept-update]:enabled');
  assert(await install.isEnabled(),'saving all changes restores one-click update');
  await tab('saved');await has('Исходно');
  assert.equal(await page.locator('.tune-row').count(),3);
  await click('[data-reset-tune="10"]');await local('apply-tuning');
  await page.waitForFunction(()=>rows[10].item.value===-1);
  await page.waitForSelector('[data-tune-tab=saved]:has-text("2")');
  assert.equal(await page.evaluate(()=>rows[15].item.value),30);
  await tab('advanced');await select('CPU Boost','1');
  await page.evaluate(()=>{rows[16].item.value=0;rows[15].item.value=null;rows[15].item.error='Требуется драйвер';});
  await local('refresh-tuning');await has('Проверь значение');await has('Не поддерживается');
  assert(await page.isDisabled('[data-local=apply-tuning]'));
  await local('discard-tuning');
  await nav('pc');await has('60 из 165 Гц');await has('144 из 144 Гц');await has('Драйвер не подтвердил');
  await nav('mode');await click('a[href="#mode-options"]');await has('Закрытые программы');
  await shot('mode');
  const scroll=await page.locator('.programs').evaluate(el=>{el.scrollTop=el.scrollHeight;return el.scrollTop});
  await select('Zoom','close');
  assert(await install.isDisabled(),'game module draft blocks restart');
  assert(scroll>0&&await page.locator('.programs').evaluate(el=>el.scrollTop)===scroll);
  await local('reset-options');
  assert(await install.isEnabled(),'resetting game module draft unblocks restart');
  await local('defer-update');
  assert(!await page.locator('.release-offer').isVisible(),'Later works without leaving module settings');
  await page.locator('.programs').evaluate(el=>el.scrollTop=0);
  await page.evaluate(()=>{settings.downloadsSupported=false;settings.purgeSupported=false});
  await local('refresh-options');await has('Перед сохранением выключи');
  assert(await page.isDisabled('[data-module=purge]'));
  assert(!(await page.isDisabled('[data-module=downloads]')));
  await select('OneDrive','close');
  await select('chrome','eco');
  assert(await page.isDisabled('[data-local=save-options]'));
  await page.click('[data-module=downloads]');
  assert(await page.isDisabled('[data-module=downloads]'));
  await page.evaluate(()=>window.cancel=true);await local('save-options');await has('Отменено.');
  await page.evaluate(()=>window.cancel=false);await local('save-options');await has('Параметры модуля сохранены');
  const saved=await page.evaluate(()=>calls.filter(c=>c.action==='saveModeSettings').pop());
  assert.deepEqual(saved.programs,['Telegram','OneDrive']);assert.deepEqual(saved.ecoPrograms,['chrome']);assert.equal(saved.downloads,0);
  await page.evaluate(()=>phase('on'));await has('Заверши сеанс');assert(await page.isDisabled('[data-program="1"]'));
  await page.evaluate(()=>phase('off'));await nav('library');await click('[data-entry="0"]');
  await page.waitForSelector('[data-app-name=Telegram]');
  await page.click('[data-app-name=Telegram]');
  await page.click('[data-auto=eco]');
  await nav('library');await click('[data-entry="0"]');await page.waitForSelector('#local-fps');
  assert.equal(await page.getAttribute('[data-app-name=Telegram]','aria-pressed'),'true');
  await local('apply');await has('Сохранено');
  const choice=await page.evaluate(()=>calls.filter(c=>c.action==='apply').pop());
  assert.deepEqual(choice.closePrograms,['Spotify','Telegram']);assert.equal(choice.eco,false);
  assert(!('GPU' in choice)&&!('FPS' in choice));
  await page.click('[data-list=shared]');await local('apply');await has('Сохранено');
  assert.equal(await page.evaluate(()=>calls.filter(c=>c.action==='apply').pop().closePrograms),null);
  for(const width of [360,720,1024]){
   await page.setViewportSize({width,height:620});
   for(const hash of ['presets','mode-options','game','pc']){
    await page.evaluate(s=>location.hash=s,hash);await page.waitForFunction(s=>current===s,hash);
    await page.waitForTimeout(75);
    assert(await page.evaluate(()=>document.querySelector('.stage').scrollWidth<=document.querySelector('.stage').clientWidth+1),hash+' '+width);
   }
  }
  assert.deepEqual(errors,[]);
  console.log('PASS: 3.3 settings, cross-tab drafts, rollback, stale plans, partial saves, displays, per-game lists, EcoQoS and responsive layout');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
