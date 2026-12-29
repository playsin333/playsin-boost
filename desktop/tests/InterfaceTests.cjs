// Pass the extracted interface.html from the Windows binary, optionally a screenshot directory.
// Requires Playwright and Edge. No native settings, processes or registry edits are performed.
const { chromium } = require('playwright');
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');

(async () => {
 const html = fs.readFileSync(process.argv[2]);
 const browser = await chromium.launch({channel:'msedge',headless:true,chromiumSandbox:true,
    args:['--disable-background-networking','--no-first-run']});
 try {
  const page = await browser.newPage({viewport:{width:1140,height:800}});
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  page.setDefaultTimeout(4500);
  const url = 'https://playsin-boost.invalid/';
  await page.route('**/*',r => r.request().url() === url ? r.fulfill({contentType:'text/html; charset=utf-8',body:html}) : r.abort());
  await page.addInitScript(() => {
    let send;
    const paths = ['C:\\Игры\\cs2.exe','D:\\Games\\'+'long'.repeat(32)+'\\game.exe','C:\\Games\\Old\\game.exe'];
    const library = {paths,automatic:[],pack:true,warning:''};
    const mode = {phase:'off',detail:'',supportsAuto:true,options:{programs:['Telegram'],power:true,downloads:10,force:false}};
    const profile = {values:{gpu:1,fps:60,gpuBackup:false,fpsBackup:false,gpuNote:'',fpsNote:'',rtssRunning:true,missing:false},
        options:{enabled:false,power:false,downloads:false,close:false},changes:['Сохранено'],warning:''};
    const diagnostics = [
       {title:'Частота монитора',value:'60 Гц из 144',level:'warn',advice:'При этом разрешении доступна более высокая частота. Проверь «Дисплей → Расширенный дисплей».'},
       {title:'Процессор',value:'Нет данных',level:'unknown',advice:'Повтори позже.'},
       {title:'Оперативная память',level:'ok',value:'42% занято · 9 ГБ доступно',advice:'Память системы в момент проверки.'}
    ];
    const history = {items:['mode','game','profile','system'].map((category,i)=>({
       at:Date.now(),category,title:['Режим включён','Автосеанс завершён','Профиль обновлён','Сбой отката'][i],
       detail:'Событие '+i,outcome:i===3?'error':'ok',game:paths[1]})),warning:''};
    window.steps=[]; window.cancel=true;
    window.testMode=phase=>{mode.phase=phase;send({data:{type:'gameMode',state:structuredClone(mode)}})};
    window.chrome.webview={
      addEventListener:(key,handler)=>send=handler,
      postMessage:msg=>{
        const {action,id,kind,path}=msg;
        window.steps.push(msg);
        if(['modeOff','modeOn','recover'].includes(action))mode.phase=action==='modeOn'?'on':'off';
        if(action==='apply'&&!window.cancel) {
          for(const k of ['GPU','FPS'])if(k in msg) {
             profile.values[k.toLowerCase()+'Restore']={original:profile.values[k.toLowerCase()]};
             profile.values[k.toLowerCase()]=msg[k];
             profile.values[k.toLowerCase()+'Backup']=true;
          }
          for(const k in profile.options)if(k in msg)profile.options[k]=msg[k];
        }
        if(action==='restore'){
          profile.values[kind.toLowerCase()]=kind==='FPS'?60:1;
          profile.values[kind.toLowerCase()+'Backup']=false;
        }
        if(action==='profile'){
          profile.values.missing=path===paths[2];
          if(profile.values.missing){profile.values.gpuBackup=true;profile.values.gpuRestore={original:1};profile.values.fps=null;}
        }
        const result={system:{os:'Windows 11',ram:'16 ГБ',gpu:'AMD',cpu:'CPU',display:'1920 × 1080',drive:'C:',free:'15 ГБ'},
          library,windowState:false,profile,apply:window.cancel?null:profile,restore:profile,history,diagnostics,
          gameMode:mode,modeOn:mode,modeOff:mode,recover:mode,pick:null,license:'test',menu:true}[action];
        const error=action==='system'&&window.failReload?'Ошибка чтения':'';
        setTimeout(()=>send({data:{id,result:structuredClone(result),error}}),12);
      }
    };
  });
  const click=selector=>page.locator(selector).click();
  const nav=async id=>{await click('#main-nav a[href="#'+id+'"]'); await page.waitForFunction(id=>current===id,id)};
  const local=id=>click('[data-local="'+id+'"]');
  const has=text=>page.locator('main').getByText(text,{exact:false}).first().waitFor();
  const shot=async label=>{if(process.argv[3])await page.screenshot({path:path.join(process.argv[3],label+'.png')})};
  await page.goto(url);
  await has('Windows 11');
  await has('В библиотеке');
  await shot('home');
  await nav('library');
  await local('pick');
  await page.waitForFunction(()=>window.steps.some(m=>m.action==='pick'));
  await page.waitForTimeout(50);
  await click('[data-entry="0"]');
  await page.waitForSelector('#local-fps');
  const apply='[data-local="apply"]';
  for(const fps of ['-2','1.2','1001','','0','144']) {
    await page.fill('#local-fps',fps);
    assert.equal(await page.isDisabled(apply),!['0','144'].includes(fps),fps);
  }
  await page.selectOption('#local-gpu','2');
  await click('[data-auto=enabled]');
  await click('[data-auto=power]');
  await click('[data-auto=downloads]');
  assert(!(await page.innerText('main')).includes('Пока включено только отслеживание'));
  await shot('profile');
  await local('apply');
  await has('Отменено');
  await nav('library');
  await has('Черновик');
  await click('[data-entry="0"]');
  await page.waitForSelector('#local-fps');
  assert.equal(await page.inputValue('#local-gpu'),'2');
  assert.equal(await page.inputValue('#local-fps'),'144');
  await page.evaluate(()=>window.cancel=false);
  await local('apply');
  await has('Перезапусти');
  const req=await page.evaluate(()=>steps.filter(m=>m.action==='apply').pop());
  assert.deepEqual([req.oldGPU,req.GPU,req.oldFPS,req.FPS,req.enabled,req.power,req.downloads,req.close],[1,2,60,144,true,true,true,false]);
  assert(await page.isDisabled(apply));
  await local('restore-GPU');
  await page.waitForFunction(()=>document.querySelector('#local-gpu')?.value==='1');
  await local('restore-FPS');
  await page.waitForFunction(()=>document.querySelector('#local-fps')?.value==='60');
  await nav('mode');
  await local('modeOn');
  await local('modeOff');
  await page.waitForSelector('[data-local="modeOn"]');
  await page.evaluate(()=>testMode('recovery'));
  await local('recover');
  await page.waitForSelector('[data-local="modeOn"]');
  await page.evaluate(()=>testMode('missing'));
  await click('main a[href="#mode-options"]');
  await has('Параметры режима');
  assert.equal(await page.evaluate(()=>steps.some(m=>m.action==='menu'&&m.item===16)),false);
  await page.waitForFunction(()=>steps.some(m=>m.action==='modeSettings'));
  await nav('pc');
  await page.evaluate(()=>window.failReload=true);
  await local('reload');
  await has('Показан предыдущий замер');
  await nav('history');
  await has('Автосеанс завершён');
  await click('[data-filter=mode]');
  assert.equal(await page.locator('.timeline article').count(),2);
  await click('[data-filter=error]');
  assert.equal(await page.locator('.timeline article').count(),1);
  await click('[data-filter=all]');
  await shot('history');
  await nav('selfcheck');
  await local('scan');
  await has('60 Гц из 144');
  await shot('scan');
  assert.equal(await page.locator('.finding').count(),3);
  await nav('library');
  await click('[data-entry="2"]');
  await has('EXE не найден');
  await has('Профиль RTSS общий');
  assert(await page.isDisabled('#local-gpu'));
  assert(await page.isEnabled('[data-local=restore-GPU]'));
  const routes=await page.evaluate(()=>Object.keys(pages));
  const issues=[];
  for(const width of [1220,640,360]) {
    await page.setViewportSize({width,height:width<640?400:720});
    for(const id of routes) {
      await page.evaluate(id=>{location.hash=id;render()},id);
      const result=await page.evaluate(()=>{
        const el=document.querySelector('main');
        return [Math.max(el.scrollWidth-el.clientWidth,document.documentElement.scrollWidth-innerWidth),!!el.querySelector('h1'),el.innerText.includes('undefined')];
      });
      if(result[0]>2||!result[1]||result[2])issues.push([width,id,result]);
    }
  }
  assert.deepEqual(errors,[]);
  assert.deepEqual(issues,[]);
  console.log('PASS: desktop actions, validation, drafts, recovery, diagnostics, history and '+routes.length+' routes at 3 widths');
 } finally {await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
