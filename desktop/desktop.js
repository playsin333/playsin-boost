// Loaded only inside the Windows application, with the native WebView2 bridge.
window.playsinDesktop=(()=>{
 const requests=new Map();
 let serial=0, paths=[], activePath='', live=null, hardware=null, busy=false, status='', libraryError='', hardwareError='';
 let gameMode={phase:'loading',detail:'',options:null},modeError='';
 const native=window.chrome.webview;
 const glyphs={
  minimize:'<path d="M2 7h10"/>',
  maximize:'<rect x="2.5" y="2.5" width="9" height="9"/>',
  restore:'<path d="M5 4V2h7v7h-2"/><rect x="2.5" y="4.5" width="7" height="7"/>',
  close:'<path d="m2.5 2.5 9 9m0-9-9 9"/>'
 };
 function windowGlyph(key){
  return '<svg aria-hidden="true" viewBox="0 0 14 14">'+glyphs[key]+'</svg>';
 }
 function syncMaxButton(maximized){
  const button=document.querySelector('[data-window="toggleMaximize"]');
  if(!button)return;
  button.innerHTML=windowGlyph(maximized?'restore':'maximize');
  button.title=maximized?'Восстановить размер':'Развернуть';
  button.setAttribute('aria-label',button.title);
 }
 function attachWindowControls(){
  const controls=document.createElement('div');
  controls.className='window-tools';
  controls.setAttribute('role','group');
  controls.setAttribute('aria-label','Управление окном');
  for(const [action,label,key] of [['minimize','Свернуть','minimize'],['toggleMaximize','Развернуть','maximize'],['close','Скрыть в трей','close']]){
   const button=document.createElement('button');
   button.type='button';
   button.dataset.window=action;
   button.title=label;
   button.setAttribute('aria-label',label);
   button.innerHTML=windowGlyph(key);
   button.addEventListener('click',()=>{native.postMessage({id:++serial,action})});
   controls.append(button);
  }
  document.querySelector('.shell').prepend(controls);
  request('windowState').then(syncMaxButton).catch(()=>syncMaxButton(false));
 }
 function request(action,data={}){
  return new Promise((resolve,reject)=>{
   const id=++serial;
   requests.set(id,{resolve,reject});
   try{native.postMessage({id,action,...data})}catch(e){requests.delete(id);reject(e)}
  });
 }
 native.addEventListener('message',e=>{
  if(e.data.type==='windowState'){syncMaxButton(e.data.maximized);return}
  if(e.data.type==='packStatus'){updatePack(e.data.packStatus);return}
  if(e.data.type==='gameMode'){updateMode(e.data.state);return}
  const {id,result,error}=e.data;
  const job=requests.get(id);
  if(!job)return;
  requests.delete(id);
  error?job.reject(new Error(error)):job.resolve(result);
 });
 const buttonIcons={pick:'plus',apply:'save',read:'refresh',reload:'refresh',scan:'selfcheck','quick-scan':'selfcheck','refresh-log':'refresh',modeOn:'play',modeOff:'stop',recover:'undo','restore-GPU':'undo','restore-FPS':'undo'};
 const localBtn=(key,text,primary=false,disabled=false)=>'<button type="button" data-local="'+key+'" class="'+(primary?'solid':'btn')+'"'+(disabled?' disabled':'')+'>'+(buttonIcons[key]?icon(buttonIcons[key]):'')+esc(text)+'</button>';
 const name=path=>path.split('\\').pop();
 const gameName=path=>name(path).replace(/\.exe$/i,'');
 const aliases={cs2:'Counter-Strike 2',dota2:'Dota 2',gta5:'Grand Theft Auto V',gta5_enhanced:'Grand Theft Auto V Enhanced',r5apex:'Apex Legends',cyberpunk2077:'Cyberpunk 2077',valorant:'VALORANT','valorant-win64-shipping':'VALORANT','fortniteclient-win64-shipping':'Fortnite',tslgame:'PUBG',eldenring:'Elden Ring'};
 const friendly=path=>{const key=gameName(path).toLowerCase();return Object.hasOwn(aliases,key)?aliases[key]:gameName(path)};
 const titles={loading:'Проверяем…',off:'Выключен',on:'Включён',starting:'Включается…',stopping:'Выключается…',transition:'Переключается…',missing:'Нужен модуль',error:'Недоступен',recovery:'Нужно восстановление',recovering:'Восстанавливаем…',repairing:'Проверяем модуль…','updating-module':'Обновляем модуль…','updating-app':'Обновляем Boost…'};
 const clocks=t=>{
  const date=new Date(t);
  return Number.isFinite(date.getTime())?date.toLocaleString('ru-RU',{day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'}):'Дата неизвестна';
 };
 const drafts=new Map(), optionKeys=['enabled','power','downloads','close','eco','keepBrowsers','closePrograms'];
 let automatic=[],pack=false,hardwareAt=0,reading=false,logData=null,logBusy=false,logError='',filter='all',pageSize=40;
 let scan=null,scanning=false,scanError='',scanAt=0,notice='',packInfo=null,loaded=false;
 let lastGame=saved('lastGame'),search='',modePending=false,packRevision=0;
 const enabled=p=>automatic.some(v=>v.toLowerCase()===p.toLowerCase());
 const updatesBlocked=()=>gameMode.canStop||gameMode.unconfirmedReturn||!['off','missing'].includes(gameMode.phase);
 const menu=(n,text,primary=false)=>localBtn('menu-'+n,text,primary,!pack||installingBoost());
 const alert=t=>t?'<div role="alert" class="notice warn">'+icon('warn')+'<span>'+esc(t)+'</span></div>':'';
 const badge=(text,level='info')=>'<span class="badge '+level+'">'+esc(text)+'</span>';
 const modeTitle=()=>gameMode.unconfirmedReturn?'Возврат не подтверждён':gameMode.phase==='on'&&gameMode.partial?'Включён частично':titles[gameMode.phase]||'Недоступен';
 const modeBadge=()=>badge(modeTitle(),gameMode.unconfirmedReturn||gameMode.partial?'warn':gameMode.phase==='on'?'ok':['recovery','error'].includes(gameMode.phase)?'warn':'info');
 const needPack=()=>pack||!loaded?'':note((packInfo?.detail?packInfo.detail+' ':'')+'Для консольных функций распакуй ZIP '+appVersion+' целиком и открой приложение рядом с BAT.')+
   actions(localBtn('retry-library','Проверить комплект снова',false,busy),anchorExternal('https://github.com/playsin333/playsin-boost','Открыть GitHub'));
 function updatePack(info){
  if(!info)return;
  packRevision++;
  if(packInfo&&['state','detail','folder','version'].every(key=>packInfo[key]===info[key]))return;
  packInfo=info;pack=info.state==='ready';
  if(current==='game'&&document.activeElement?.matches('#local-fps,select')){modeDeferred=true;return}
  if(isTunePage()){
   // A file check on activation must not interrupt typing or close the plan.
   const tools=$('.legacy .pack-tools');
   if(tools)tools.innerHTML=consoleTools();
   return;
  }
  if(['mode','mode-options','game','history','rollback','updates','tools-update','selfcheck','after','checker'].includes(current))render();
 }
 function footer(){
  const label=$('#mode-label');
  if(label){
   label.textContent=modeTitle();
   const link=label.closest('a');
   link.title='Игровой режим · '+modeTitle();link.setAttribute('aria-label',link.title);
  }
  if(!$('.footline'))$('.foot').innerHTML='<div class="footline"><a href="#updates">v'+esc(appVersion)+'</a><a href="#exit" title="Выйти из Boost" aria-label="Выйти из Boost">'+icon('exit')+'</a></div>';
 }
 const mini=(id,title)=>'<a class="mini" href="#'+id+'">'+esc(title)+icon('next')+'</a>';
 const card=(title,end,body)=>'<section class="panel"><div class="bar"><h2>'+esc(title)+'</h2>'+end+'</div>'+body+'</section>';
 function tile(path){
  const n=gameName(path),id=n.toLowerCase(),label=({cs2:'CS',dota2:'D2',r5apex:'AP',gta5:'V'})[id];
  const chars=Array.from(n.trim()).slice(0,2).join('').toUpperCase();
  const pattern=Array.from(id).reduce((a,c)=>(a+c.codePointAt(0))%4,0);
  return '<span class="tile t'+pattern+'" aria-hidden="true">'+esc(typeof label==='string'?label:chars)+'</span>';
 }
 function entry(p,compact=false){
  const index=paths.indexOf(p);
  return '<button type="button" class="linkrow game-row" data-entry="'+index+'" '+(busy?'disabled':'')+'>'+tile(p)+
    '<span class="game-title"><strong>'+esc(friendly(p))+'</strong><span class="sub">'+esc(compact?name(p):p)+'</span></span>'+
    '<span class="tail">'+(drafts.has(p)?badge('Черновик'):skipLabel(p)?badge(skipLabel(p)):enabled(p)?badge('Авто','ok'):compact?'':badge('Вручную'))+icon('next')+'</span></button>';
 }
 function listGames(){
  const q=search.toLowerCase().trim();
  return paths.filter(p=>!q||(friendly(p)+' '+p).toLowerCase().includes(q)).map(p=>entry(p)).join('')||'<p class="empty">Совпадений нет. Попробуй другое имя или путь.</p>';
 }
 function library(){
  return head('Мои игры',loaded&&paths.length?'В библиотеке · '+paths.length+'   /   Автопрофили · '+automatic.length:'',
    actions(localBtn('find-games','Найти мои игры',false,busy||!loaded||findingGames),localBtn('pick','Добавить игру',true,busy||!loaded)))+
   searchPanel()+
   alert(libraryError)+(libraryError?actions(localBtn('retry-library','Прочитать снова',false,busy)):'')+
   (!loaded?note('Читаем библиотеку…'):paths.length?
    '<label class="search">'+icon('search')+'<input type="search" aria-label="Поиск игр" placeholder="Поиск по названию или пути" value="'+esc(search)+'"></label><div id="game-list" class="panel">'+listGames()+'</div>':
    libraryError||found||findingGames?'':'<div class="emptygames">'+icon('library')+'<h2>Добавь первую игру</h2><p class="sub">Найди игру в Steam, Epic Games или Riot Games либо укажи её EXE. Здесь можно настроить видеокарту, лимит FPS и автоматический режим.</p></div>');
 }
 // A sample is tied to the visible page. Never synthesize missing points.
 let samples=[],pulseTimer=0,pulseBusy=false,lastStamp=0;
 function pulseRow(key,title,ic){
  return '<div class="meter" data-pulse="'+key+'">'+icon(ic)+'<span>'+title+'</span><svg class="trend" viewBox="0 0 124 32" aria-hidden="true"><path/></svg><strong>—</strong></div>';
 }
 function pulsePanel(){
  return card('Состояние ПК',current==='pc'?'':mini('pc','Подробнее'),pulseRow('cpu','Процессор','chip')+pulseRow('ram','Память','selfcheck')+
   '<div class="meter"><i>'+icon('drive')+'</i><span>Свободно '+esc(hardware?.drive||'на диске')+'</span><strong>'+esc(hardware?.free||'—')+'</strong></div>');
 }
 function paintPulse(){
  const sample=samples[samples.length-1];
  for(const el of document.querySelectorAll('[data-pulse]')){
   const key=el.dataset.pulse,value=sample?.[key],num=el.querySelector('strong');
   num.textContent=Number.isFinite(value)?value+'%':'—';
   if(key==='ram')el.title=Number.isFinite(sample?.free)?'Свободно '+sample.free.toLocaleString('ru')+' ГБ':'';
   const path=[];let start=true;
   samples.forEach((s,i)=>{
    const y=s?.[key];if(!Number.isFinite(y)){start=true;return}
    const x=122-4*(samples.length-i-1);
    path.push((start?'M':'L')+x+' '+(29-.26*y).toFixed(2));start=false;
   });
   el.querySelector('.trend path').setAttribute('d',path.join(' '));
  }
 }
 const wantsPulse=()=>!document.hidden&&!!document.querySelector('[data-pulse]');
 async function tick(){
  pulseTimer=0;
  if(!wantsPulse()||pulseBusy)return;
  pulseBusy=true;
  try{
   const data=await request('pulse');
   const now=Date.now();
   if(now-lastStamp>7500||!data)samples=[];
   lastStamp=now;
   if(data)samples=[...samples.slice(-30),data];
  }catch{samples=[]}
  finally{
   pulseBusy=false;
   if(wantsPulse()){paintPulse();pulseTimer=setTimeout(tick,gameMode.phase==='on'?4000:1800)}
  }
 }
 function resumePulse(){
  if(!wantsPulse()){clearTimeout(pulseTimer);pulseTimer=0;return}
  if(Date.now()-lastStamp>7500)samples=[];
  paintPulse();
  if(!pulseBusy&&!pulseTimer)tick();
 }
 let clockTimer;
 const sessionClock=()=>gameMode.phase==='on'&&Number.isFinite(Date.parse(gameMode.startedAt))?
   '<time class="session-clock" aria-label="Время в игровом режиме"></time>':'';
 function syncClock(){
  clearTimeout(clockTimer);
  const display=$('.session-clock');
  if(document.hidden||!display)return;
  const elapsed=Date.now()-Date.parse(gameMode.startedAt);
  if(!Number.isFinite(elapsed)||elapsed<0){display.textContent='';return}
  const s=Math.floor(elapsed/1000);
  display.textContent=[Math.floor(s/3600),Math.floor(s/60)%60,s%60].map(n=>String(n).padStart(2,'0')).join(':');
  clockTimer=setTimeout(syncClock,1000-elapsed%1000);
 }
 document.addEventListener('visibilitychange',()=>{resumePulse();syncClock()});
 function overview(){
  const m=gameMode,on=m.phase==='on',lost=m.phase==='recovery',failed=m.phase==='error'&&m.canStop;
  const owner=m.gamePath||m.autoPath||'';
  if(m.unconfirmedReturn)return '<section class="hero"><div class="over">'+icon('warn')+'Игровой режим</div><h2>Проверь прошлый сеанс</h2><p>'+esc(m.detail)+'</p>'+
   actions(link('mode','Игровой режим',true),link('history','История'))+'</section>';
  const selected=paths.find(p=>p.toLowerCase()===owner.toLowerCase())||paths.find(p=>p===lastGame)||paths[0];
  if(loaded&&!libraryError&&!selected&&!on&&!failed&&!lost&&['missing','off'].includes(m.phase)){
   const checked=scan&&!scanError,attention=scan?.filter(f=>f.level==='warn')||[];
   const unknown=scan?.filter(f=>f.level==='unknown').length||0;
   const title=checked?(attention.length?'Проверь рекомендации':unknown?'Есть непроверенные пункты':'Проверка завершена'):'Проверь ПК перед игрой';
   const message=checked?(attention[0]?attention[0].title+' · '+attention[0].value:unknown?'Не удалось проверить пунктов · '+unknown:'По проверенным пунктам замечаний нет.'):'Boost проверит экран, питание и нагрузку. Настройки Windows останутся прежними.';
   return '<section class="hero"><canvas class="landscape" aria-hidden="true"></canvas><div class="sky" aria-hidden="true"></div>'+
    '<div class="over">'+icon('selfcheck')+(checked?'Диагностика · '+esc(clocks(scanAt)):'Первый шаг')+'</div><h2>'+esc(title)+'</h2><p>'+esc(message)+'</p>'+
    actions(checked?link('selfcheck','Результаты проверки',true):localBtn('quick-scan',scanning?'Проверяем…':'Проверить ПК',true,scanning),localBtn('pick','Добавить игру',false,busy))+'</section>';
  }
  const title=failed?'Проверь сеанс':lost?'Сеанс прерван':on?(owner?friendly(owner):m.processName||'Игровой режим'):selected?friendly(selected):!loaded?'Открываем Boost':libraryError?'Проверь библиотеку':'Добавь первую игру';
  const ready=m.phase==='off'&&m.supportsAuto;
  const eyebrow=failed?'Ошибка режима':lost?'Восстановление':on?(m.partial?'Включён частично':'Режим включён'):selected?(skipLabel(selected)||(ready&&enabled(selected)?'Автопрофиль включён':'Профиль игры')):'Мои игры';
  const values=selected===activePath&&live&&!live.missing?live:null;
  const desc=failed?'Модуль работает, но не подтвердил состояние настроек.':lost?'Верни временные настройки перед следующей игрой.':on?(m.detail||'После сеанса Boost вернёт временные настройки.'):
    selected?[name(selected),values&&values.fps!==null?(values.fps?values.fps+' FPS':'Без лимита'):'',values?.gpu===2?'Производительный GPU':''].filter(Boolean).join('   ·   '):
    !loaded?'Загружаем библиотеку…':libraryError?'Повтори чтение списка игр.':'Выбери EXE игры, чтобы настроить видеокарту, FPS и игровой режим.';
  const edit=selected?'<button class="solid" data-entry="'+paths.indexOf(selected)+'" '+(busy?'disabled':'')+'>'+icon('presets')+'Настроить профиль</button>':
    libraryError?localBtn('retry-library','Повторить',true,busy):localBtn('pick','Добавить игру',true,busy||!loaded);
  const primary=lost?localBtn('recover','Восстановить',true,modePending):on||failed?localBtn('modeOff','Выключить режим',true,modePending):edit;
  const secondary=lost||on||failed?link('mode','Подробнее'):selected&&m.phase==='off'?localBtn('modeOn','Включить режим',false,modePending):link('mode','Игровой режим');
  return '<section class="hero"><canvas class="landscape" aria-hidden="true"></canvas><div class="sky" aria-hidden="true"></div>'+
    '<div class="over">'+icon(lost||failed?'warn':on?'mode':'library')+eyebrow+sessionClock()+'</div><h2>'+esc(title)+'</h2><p>'+esc(desc)+'</p>'+actions(primary,secondary)+'</section>';
 }
 /* SETTINGS */
 let lastScreen='';
 function home(){
  const title='<div class="headline"><h1>Обзор</h1><a class="hardware" href="#pc">'+icon('pc')+esc(hardware?[hardware.os,hardware.ram].join(' · '):hardwareError?'Мой ПК':'Читаем параметры ПК…')+'</a></div>';
  const list=paths.length?card('Мои игры',mini('library','В библиотеке · '+paths.length),paths.slice(0,3).map(p=>entry(p,true)).join('')+
   (paths.length<3?'<button class="add-row" data-local="pick" '+(busy?'disabled':'')+'>'+icon('plus')+'Добавить игру</button>':'')):
   card('Быстрые действия','',rowlink('library','Настроить игру','Выбрать видеокарту и лимит кадров')+rowlink('presets','Настройка Windows','Игровой режим Windows, эффекты и ввод')+rowlink('history','История и возврат','Посмотреть изменения и вернуть настройки'));
  const warnings=scan?.filter(f=>f.level==='warn')||[];
  const unknown=scan?.filter(f=>f.level==='unknown').length||0;
  const statusLine=scan?((scanError?'Предыдущий замер · ':'')+'Требуют внимания · '+warnings.length+(unknown?'   /   Без данных · '+unknown:'')+'   /   '+clocks(scanAt)):'Проверить питание, экран и готовность к игре';
  return title+updateSummary()+overview()+matchPanel()+alert(libraryError||modeError||hardwareError)+
    '<div class="homegrid">'+list+pulsePanel()+'</div>'+
    (paths.length?'<div class="strip">'+rowlink('selfcheck','Диагностика',statusLine)+rowlink('history','История и откат','Проверить последние изменения')+'</div>':'');
 }
 function pc(){
  const h=hardware;
  return head('Мой ПК',h?h.os+' · '+clocks(hardwareAt):reading?'Считываем конфигурацию Windows…':'Нет данных',localBtn('reload',reading?'Обновляем…':'Обновить',false,reading))+
   alert(hardwareError?(h?'Показан предыдущий замер. ':'')+hardwareError:'')+
   '<div class="two">'+pulsePanel()+card('Оборудование','',h?line('Процессор',h.cpu)+line('Видеокарта',h.gpu):note('Конфигурация недоступна'))+'</div>'+
   (h?stats([['Память',h.ram],['Монитор',h.display],['Системный диск',h.drive]]):'')+
   devicesPanel()+actions(link('selfcheck','Диагностика',true),link('presets','Настройка Windows'));
 }
 let modeDeferred=false;
 function updateMode(value){
  const before=gameMode;
  if(Array.isArray(value.skipNext))nextSkips=value.skipNext;
  activeSkips=Array.isArray(value.skipActive)?value.skipActive:[];
  gameMode=value;footer();syncUpdateOffer();
  if(value.moduleUpdate==='updated'&&before.moduleUpdate!=='updated'&&!moduleTouched&&moduleInfo&&!moduleBusy)getOptions(true);
  if(value.phase==='on'){matchKey='';lastMatch=null}
  if(value.phase==='recovery')observeFinished(value.sessionId,true);
  if(['off','missing'].includes(value.phase))observeFinished(value.finishedSessionId||before.sessionId);
  if(current==='library'&&!document.activeElement?.matches('.search input'))render();
  if(['home','mode','mode-options','exit','updates','tools-update'].includes(current))render();
  if(current==='game'){
   if(document.activeElement?.matches('#local-fps,#local-gpu'))modeDeferred=true;
   else render();
  }
 }
 function flushMode(){
  if(!modeDeferred||current!=='game'||document.activeElement?.matches('#local-fps,#local-gpu')||document.querySelector(':active:is(button,a,label)'))return;
  const active=document.activeElement, key=active?.dataset?.auto, action=active?.dataset?.local;
  const details=document.querySelector('main details')?.open;
  render();
  if(details&&document.querySelector('main details'))document.querySelector('main details').open=true;
  if(key||action)document.querySelector(key?'[data-auto="'+key+'"]':'[data-local="'+action+'"]')?.focus({preventScroll:true});
 }
 document.addEventListener('focusout',()=>{if(modeDeferred)setTimeout(flushMode,0)});
 document.addEventListener('click',()=>{if(modeDeferred)setTimeout(flushMode,0)});
 function modeScreen(id){
  const m=gameMode,o=m.options,phase=m.phase,active=phase==='on';
  if(id==='mode-options')return optionsScreen();
  const controls=[];
  if(active||m.canStop)controls.push(localBtn('modeOff','Выключить режим',true,modePending));
  else if(phase==='off'&&!m.unconfirmedReturn)controls.push(localBtn('modeOn','Включить вручную',true,modePending));
  if(phase==='recovery')controls.push(localBtn('recover','Восстановить и оставить выключенным',true,modePending));
  controls.push(link('mode-options',phase==='missing'?'Установить модуль':'Параметры режима',phase==='missing'));
  return head('Игровой режим','Приложение следит за выбранными играми, пока открыто или свёрнуто в трей.')+
   '<div class="statebar">'+modeBadge()+sessionClock()+'<span>'+esc(m.automatic?'Автоматический сеанс':active?'Ручной сеанс':'BOOST')+'</span></div>'+
   (m.detail?note(m.detail):'')+
   (active?line('Активная игра',m.gamePath||m.autoPath||m.processName||'Ждём запуск игры…',m.processId?tag('PID '+m.processId):''):'')+
   actions(...controls,localBtn('hide','Скрыть в трей'))+alert(modeError)+matchPanel()+actionDetails(m)+
   (m.moduleMessage?moduleProgress():modeError||repairOutcome||moduleUpgrade(m)?repairControl():'')+
   section('Автопрофили',line('Включено для игр · '+automatic.length,m.autoDetail||'Настрой запуск в профиле игры.')+
    (m.detected?.length?line('Сейчас запущены',m.detected.map(gameName).join(', ')):'')+
    rowlink('library','Мои игры','Выбрать EXE и действия при запуске.'))+needPack();
 }
 function observed(){
  return {gpu:live.gpu,fps:live.fps===null?null:String(live.fps),...live.options,eco:!!live.options.eco,keepBrowsers:!!live.options.keepBrowsers,closePrograms:live.options.closePrograms??null};
 }
 // Only fields actually edited belong to a draft. Reloading a profile must
 // never turn a stale copy of an untouched field into a new write.
 function draft(){return {...observed(),...drafts.get(activePath)?.patch}}
 function conflicts(){
  const d=drafts.get(activePath),now=observed();
  return d?Object.keys(d.patch).filter(k=>!sameField(now[k],d.before[k])&&!sameField(now[k],d.patch[k])):[];
 }
 function review(){
  const keys=conflicts(),now=observed();
  if(!keys.length)return '';
  const labels={gpu:'GPU',fps:'FPS',enabled:'Автопрофиль',close:'Закрытие программ',power:'Питание',downloads:'Загрузки',closePrograms:'Список программ',eco:'EcoQoS',keepBrowsers:'Исключение браузеров'};
  const value=v=>Array.isArray(v)?v.join(', '):v===null?'общий список или нет данных':typeof v==='boolean'?(v?'вкл.':'выкл.'):String(v);
  return alert('Профиль изменился после ввода. Текущие значения · '+keys.map(k=>labels[k]+' '+value(now[k])).join(', ')+'. Проверь ввод или сбрось черновик.')+
   (keys.some(k=>now[k]===null)?'':actions(localBtn('keep-draft','Оставить мой ввод',false,busy)));
 }
 function payload(){
  const d=draft(),obj={path:activePath};
  if(!live.missing&&live.gpu!==null&&d.gpu!==live.gpu)Object.assign(obj,{GPU:d.gpu,oldGPU:live.gpu});
  if(!live.missing&&live.fps!==null&&Number(d.fps)!==live.fps)Object.assign(obj,{FPS:Number(d.fps),oldFPS:live.fps});
  const before=observed();
  if(optionKeys.some(k=>!sameField(d[k],before[k])))optionKeys.forEach(k=>obj[k]=d[k]);
  return obj;
 }
 function updateApply(){
  if(!live||busy||current!=='game')return;
  const d=draft(),input=document.getElementById('local-fps');
  const ok=!input||d.fps===String(live.fps)||(/^\d{1,4}$/.test(d.fps)&&Number(d.fps)<=1000);
  showBudget(input,ok);
  if(input)input.setAttribute('aria-invalid',String(!ok));
  const body=payload(),dirty=Object.keys(body).length>1;
  const conflict=conflicts().length>0;
  const emptyList=body.enabled&&d.close&&!(d.closePrograms??gameMode.options?.programs)?.length;
  if(!dirty&&ok&&!conflict&&!live.missing)drafts.delete(activePath);
  syncUpdateOffer();
  const b=document.querySelector('[data-local="apply"]');
  if(b)b.disabled=!dirty||!ok||conflict||emptyList;
  const panel=document.getElementById('draft-review');
  if(panel)panel.innerHTML=review();
  const h=document.getElementById('hint');
  if(h)h.textContent=emptyList?'Выбери программы в списке «Для этой игры» или отключи закрытие.':!ok?'Введи целое число от 0 до 1000.':dirty?'Есть несохранённые изменения.':'';
 }
 function game(){
  if(!activePath)return head('Профиль игры','Выбери игру в библиотеке.')+actions(link('library','Мои игры',true));
  let html='<a class="back" href="#library">'+icon('back')+'Мои игры</a>'+head(friendly(activePath),activePath,localBtn('read','Обновить',false,busy));
  const edit=actions(localBtn('relocate','Изменить путь',false,busy),localBtn('forget','Убрать из списка',false,busy));
  if(!live)return html+(status?alert(status):'<p class="sub">Читаем профиль…</p>')+(busy?'':edit);
  const d=draft(),opts=gameMode.options,blocked=busy||live.missing;
  const choices=[[-1,'По выбору Windows'],[1,'Энергосбережение'],[2,'Высокая производительность']];
  if(live.gpu===0)choices.unshift([0,'По выбору Windows (явно)']);
  const gpu=live.gpu===null?'':'<select id="local-gpu" aria-label="Видеокарта" '+(blocked?'disabled':'')+'>'+choices.map(([k,v])=>opt(k,v,k===d.gpu)).join('')+'</select>';
  const fps=live.fps===null?'':'<label class="field"><input id="local-fps" aria-label="Лимит FPS" type="number" min="0" max="1000" step="1" class="num" value="'+esc(d.fps)+'" '+(blocked?'disabled':'')+'> FPS</label>';
  const twins=paths.filter(p=>name(p).toLowerCase()===name(activePath).toLowerCase());
  const autoChoices=sw('auto','enabled','Включать режим вместе с игрой','После закрытия игры модуль сам вернёт временные настройки.',d.enabled,busy||(live.missing&&!d.enabled))+
    (d.enabled?'<div class="subchoices">'+
     sw('auto','power','Игровое питание',opts?.power?'Только при работе от сети.':'Сначала подготовь схему в игровом модуле.',d.power,busy||(!opts?.power&&!d.power))+
     sw('auto','downloads','Ограничивать загрузки Windows',opts?.downloads?'До '+opts.downloads+'% для Delivery Optimization.':'Задай ограничение в параметрах режима.',d.downloads,busy||(!opts?.downloads&&!d.downloads))+
     profilePrograms(d,opts,busy)+'</div>':'');
  return html+(live.missing?alert('EXE не найден. Можно вернуть GPU по старому пути, затем выбрать новый файл.'):'')+
    '<div class="two editor">'+section('Постоянные настройки',
      line('Видеокарта',live.gpuNote||'Предпочтение Windows для этого EXE.',gpu)+fpsControls(fps,d,blocked)+
      (twins.length>1?alert('Профиль RTSS общий для всех файлов с именем '+name(activePath)+'. Таких игр в библиотеке · '+twins.length):''))+
     section('На время игры',autoChoices+skipControl(d)+mini('mode-options','Параметры режима'))+'</div>'+
    (d.enabled&&(!gameMode.supportsAuto||((d.eco||d.close&&d.closePrograms!=null)&&!gameMode.supportsLists)||(d.eco&&d.keepBrowsers&&!gameMode.supportsBrowserExclusion))?note(gameMode.options?(gameMode.moduleMessage||'Для новых действий проверь игровой модуль в разделе «Обновления».'):'Автопрофиль заработает после установки игрового модуля.')+
    '<div class="actions module-upgrade">'+(gameMode.options?link('updates','Обновления'):link('mode-options','Установить модуль'))+'</div>'+(gameMode.options?'':needPack()):'')+
    (d.enabled&&gameMode.supportsAuto&&!(d.power&&opts?.power||d.downloads&&opts?.downloads||d.close&&(d.closePrograms??opts?.programs)?.length||d.eco&&opts?.ecoPrograms?.length)?note('Пока включено только отслеживание игры. Выбери действия выше или подготовь их в параметрах режима.')+actions(link('mode-options','Параметры режима')):'')+
    '<div id="draft-review"></div><div class="savegroup">'+localBtn('apply','Применить изменения',true,true)+localBtn('discard','Сбросить ввод',false,busy)+
    '<span class="sub" id="hint"></span></div>'+
    (status?'<p role="status" class="notice">'+esc(status)+'</p>':'')+
    restorePanel()+
    '<details data-detail="manage"><summary>Управление записью</summary>'+edit+'</details>';
 }
 function historyPage(){
  const categories={all:'Все',profile:'Профили',mode:'Режим',system:'Система',error:'Ошибки'};
  const list=(logData?.items||[]).map(r=>r.category==='game'?{...r,category:'mode'}:r).filter(r=>filter==='all'||r.category===filter||r.outcome===filter);
  const tabs='<div class="tabs">'+Object.entries(categories).map(([k,v])=>'<button type="button" data-filter="'+k+'" aria-pressed="'+(k===filter)+'">'+v+'</button>').join('')+'</div>';
  return head('История изменений','Профили, сеансы и системные изменения на этом ПК.',localBtn('refresh-log',logBusy?'Читаем…':'Обновить',false,logBusy))+
   alert(logError||logData?.warning)+
   '<section class="section return-paths"><h2>Что хочешь вернуть?</h2>'+
    '<a class="linkrow" href="#presets" data-open-saved><div><h3>Настройки Windows</h3><p class="sub">Отдельные изменения из раздела Windows, включая питание.</p></div>'+icon('next')+'</a>'+
    rowlink('library','Видеокарту или лимит кадров','Открой игру и найди «Возврат профиля».')+
    line('Настройки из консоли','Только для наборов из BAT. Удалённые приложения и файлы не вернутся.',menu(4,'Общий откат в BAT'))+needPack()+'</section>'+tabs+
   (list.length?'<div class="timeline">'+list.slice(0,pageSize).map(r=>'<article><div><time>'+esc(clocks(r.at))+'</time>'+badge(categories[r.category]||'BOOST',r.outcome==='error'?'warn':'info')+'</div><div><h3>'+esc(r.title)+'</h3>'+
    (r.game?'<p class="sub">'+esc(r.game)+'</p>':'')+'<p>'+esc(r.summary?sessionLine(r):r.detail||'')+'</p>'+sessionExtra(r)+'</div></article>').join('')+'</div>':
    '<p class="empty">'+(logBusy?'Читаем события…':'Здесь пока нет событий.')+'</p>')+
   (list.length>pageSize?actions(localBtn('more','Показать ещё')):'');
 }
 function diagnosticPage(){
  const labels={warn:'Проверить',info:'Подсказка',ok:'В порядке',unknown:'Нет данных'};
  const count=kind=>scan.filter(f=>f.level===kind).length;
  return head('Диагностика','Проверка только читает данные Windows. Нагрузку показываем на момент замера.',
    localBtn('scan',scanning?'Проверяем…':scan?'Проверить снова':'Проверить ПК',true,scanning))+
    alert(scanError)+(scanning?'<div class="running" role="status">Проверяем систему и игровые настройки…</div>':'')+
    (scan?stats([['Требуют внимания',count('warn')],['В порядке',count('ok')],['Без данных',count('unknown')],['Подсказки',count('info')]])+
      '<p class="sub fine">Последний замер · '+esc(clocks(scanAt))+'</p>'+
      scan.map(f=>'<div class="finding">'+badge(labels[f.level],f.level)+'<div><h3>'+esc(f.title)+'</h3><p class="sub">'+esc(f.advice)+'</p>'+
       (f.title==='Игровой модуль Boost'&&f.level!=='unknown'&&(f.level!=='ok'||moduleUpgrade(gameMode)||repairOutcome)?repairControl():'')+
       (f.title==='Частота монитора'&&f.level==='warn'?mini('pc','Частоты мониторов'):'')+'</div><strong>'+esc(f.value)+'</strong></div>').join(''):
      line('Производительность','Загрузка процессора, доступная память, системный диск и частота монитора.')+
      line('Готовность к игре','Питание, перезагрузка Windows, резервные копии, игровой модуль Boost, RTSS и файлы игр.'))+
    actions(link('pc','Мой ПК'),link('mode','Игровой режим'),menu(6,'Самопроверка BOOST в BAT'))+needPack()+supportPanel();
 }
 function actionDetails(m){
  const labels=actionNames;
  const items=Object.entries(m.actions||{});
  return items.length?section('Действия сеанса',items.map(([k,v])=>line(labels[k]||k,v)).join('')):'';
 }
 function sessionExtra(r){
  const t=Number(r.durationSeconds);
  const dur=Number.isFinite(t)&&t>=0&&r.durationSeconds!=null?'<p class="sub">Длительность · '+Math.floor(t/60)+' мин '+Math.floor(t%60)+' с</p>':'';
  const i=paths.findIndex(p=>p.toLowerCase()===r.game?.toLowerCase());
  return dur+(r.events?.length?'<details data-detail="'+esc(r.sessionId)+'"><summary>Подробности сеанса</summary>'+summaryDetails(r.summary)+r.events.map(e=>line(e.title,clocks(e.at)+(e.detail?' · '+e.detail:''))).join('')+'</details>':'')+
    (i>=0?'<button class="mini" data-entry="'+i+'">Профиль игры'+icon('next')+'</button>':'');
 }
 function backupRow(kind,available){
  const field=kind.toLowerCase(),info=live[field+'Restore'],warning=live[field+'RestoreNote'];
  if(warning)return alert(warning);
  if(!live[field+'Backup'])return '';
  const dated=info?.at?clocks(info.at):'';
  const title=info?.target?kind+' → '+info.target:'Исходное значение '+kind;
  const desc=[info?.scope,dated].filter(Boolean).join(' · ');
  return line(title,desc,localBtn('restore-'+kind,'Вернуть '+kind,false,busy||!available));
 }
 function restorePanel(){
  const rows=backupRow('GPU',live.gpu!==null)+backupRow('FPS',live.fps!==null);
  return rows?section('Возврат профиля',rows+'<p class="sub fine">Общий откат Windows использует отдельную копию всей строки GPU. Её дата и значения могут отличаться.</p>'):'';
 }
 function fpsControls(fps,d,blocked){
  if(!fps)return line('Лимит кадров',live.fpsNote||'RTSS недоступен.');
  return line('Лимит кадров',live.rtssRunning?'RTSS запущен':'Для лимита запусти RTSS.',fps)+
   '<div class="tabs shortcuts">'+[0,60,120,144,165,240].map(v=>'<button type="button" data-limit="'+v+'" aria-pressed="'+(d.fps!==''&&+d.fps===v)+'" '+(blocked?'disabled':'')+'>'+(v||'Без лимита')+'</button>').join('')+
   '</div><p class="sub fine" id="budget"></p>';
 }
 function showBudget(input,ok){
  if(!input)return;
  const num=Number(input.value);
  for(const btn of document.querySelectorAll('[data-limit]'))btn.setAttribute('aria-pressed',String(ok&&num===+btn.dataset.limit));
  const help=$('#budget');
  if(help)help.textContent=!ok?'':num>0?(1000/num).toLocaleString('ru-RU',{maximumFractionDigits:2})+' мс на кадр при достижении лимита.':'0 снимает ограничение кадров RTSS.';
 }
 function tools(id){
  if(id==='updates'||id==='tools-update')return updatesPage();
  return windowsScreen();
 }
 function refresh(){
  if(['home','pc','game','library','exit','mode','mode-options','updates','presets','history','rollback','selfcheck','after','checker','manual','memory','background','graphics','system','plan','result','tools-update'].includes(current))render();
  else syncUpdateOffer();
 }
 function setLibrary(data,revision=packRevision){
  loaded=true;paths=data.paths;automatic=data.automatic;libraryError=data.warning||'';
  if(Array.isArray(data.skipNext))nextSkips=data.skipNext;
  if(revision===packRevision){pack=data.pack;packInfo=data.packStatus||null}
  if(lastGame&&!paths.includes(lastGame)){lastGame='';remember('lastGame','')}
 }
 async function loadLibrary(){
  const revision=packRevision;
  try{setLibrary(await request('library'),revision)}catch(e){loaded=true;libraryError=e.message}
  refresh();
 }
 async function loadLog(){
  if(logBusy)return;
  logBusy=true;logError='';if(['history','rollback'].includes(current))render();
  try{logData=await request('history')}catch(e){logError=e.message}
  finally{logBusy=false;if(['history','rollback'].includes(current))render()}
 }
 async function getHardware(){
  reading=true;hardwareError='';
  if(current==='pc')render();
  try{hardware=await request('system');hardwareAt=Date.now()}catch(e){hardwareError=e.message}
  reading=false;if(current==='home'||current==='pc')render();
 }
 async function runScan(){
  if(scanning)return;
  scanning=true;scanError='';report=null;reportNotice='';render();
  try{scan=await request('diagnostics');scanAt=Date.now()}
  catch(e){scanError=(scan?'Показан предыдущий замер. ':'')+e.message}
  finally{scanning=false;refresh()}
 }
 function accept(data){
  live={...data.values,options:data.options};
  automatic=automatic.filter(p=>p.toLowerCase()!==activePath.toLowerCase());
  if(data.options.enabled)automatic.push(activePath);
  else {
   nextSkips=nextSkips.filter(p=>p.toLowerCase()!==activePath.toLowerCase());
   activeSkips=activeSkips.filter(p=>p.toLowerCase()!==activePath.toLowerCase());
  }
 }
 async function readProfile(p){
  busy=true;syncUpdateOffer();activePath=p;lastGame=p;remember('lastGame',p);live=null;status='';
  if(current!=='game')location.hash='game';else render();
  try{const data=await request('profile',{path:p});accept(data);status=data.warning||''}catch(e){status=e.message}
  finally{busy=false;refresh()}
 }
 function edit(e){
  if(e.target.id==='filter-found'){findText=e.target.value;$('#found-list').innerHTML=foundRows();return}
  if(e.target.matches('.search input')){search=e.target.value;$('#game-list').innerHTML=listGames();return}
  if(!live||busy||current!=='game')return;
  const input=e.target,d=draft(),key=input.dataset.auto;
  if(input.id==='local-gpu')d.gpu=Number(input.value);
  else if(input.id==='local-fps')d.fps=input.value;
  else if(optionKeys.includes(key))d[key]=input.checked;
  else return;
  const field=key||(input.id==='local-fps'?'fps':'gpu');
  setField(field,d);
  if(key){render();document.querySelector('[data-auto='+key+']')?.focus({preventScroll:true})}
  else {document.querySelector('.stage [role=status]')?.remove();updateApply()}
 }
 function setField(field,d){
  const record=drafts.get(activePath)||{patch:{},before:{}},now=observed();
  if(sameField(d[field],now[field])){delete record.patch[field];delete record.before[field]}
  else {
   if(!(field in record.before))record.before[field]=now[field];
   record.patch[field]=d[field];
  }
  status='';drafts.set(activePath,record);
 }
 document.addEventListener('input',edit);
 document.addEventListener('change',e=>{if(e.target.id==='local-gpu')edit(e)});
 async function apply(action){
  const restore=action.startsWith('restore-'),kind=action.split('-')[1];
  const body=restore?{path:activePath,kind,['old'+kind]:live[kind.toLowerCase()],original:live[kind.toLowerCase()+'Restore']?.original}:payload();
  busy=true;status='';render();
  try{
   const r=await request(restore?'restore':'apply',body);
   if(!r){status='Отменено. Введённые значения сохранены в черновике.';return}
   const applied=r.applied||[];
   if(restore||r.partial){
    const d=drafts.get(activePath);
    const fields=restore?[kind.toLowerCase()]:applied.flatMap(k=>k==='options'?optionKeys:[k.toLowerCase()]);
    if(d){
     for(const field of fields){delete d.patch[field];delete d.before[field]}
     if(!Object.keys(d.patch).length)drafts.delete(activePath);
    }
   }else drafts.delete(activePath);
   const graphics=r.partial?applied.some(k=>k==='GPU'||k==='FPS'):body.GPU!==undefined||body.FPS!==undefined;
   status=(r.changes||[]).join('\n')+(!restore&&graphics?'\nПерезапусти игру для применения графических настроек.':'')+(r.warning?'\n'+r.warning:'');
   if(r.values&&r.options)accept(r);
   else {
    live=null;
    try{accept(await request('profile',{path:activePath}))}
    catch(e){status+='\nПовторное чтение недоступно. '+e.message}
   }
  }catch(e){
   status=e.message;
   try{accept(await request('profile',{path:activePath}))}catch{live=null}
  }finally{busy=false;refresh()}
 }
 document.addEventListener('click',async e=>{
  const preset=e.target.closest('[data-limit]');
  if(preset&&!preset.disabled&&!busy){
   const fps=$('#local-fps');
   if(fps&&!fps.disabled){fps.value=preset.dataset.limit;edit({target:fps})}
   return;
  }
  const el=e.target.closest('[data-local],[data-entry],[data-filter]');if(!el||el.disabled)return;
  const action=el.dataset.local;
  if(action==='accept-update'||action==='defer-update'){
   if(startupOffer)await updateCommand(action==='accept-update'?'install-update':'cancel-update');
   return;
  }
  if(['check-update','choose-update','install-update','cancel-update','retry-module'].includes(action)){await updateCommand(action);return}
  if(action==='find-games'){await findGames();return}
  if(action==='cancel-find'||action==='dismiss-find'){await cancelFind();return}
  if(action==='skip-next'){await toggleSkip();return}
  if(action==='repair-mode'){await repair();return}
  if(action==='dismiss-match'){lastMatch=null;render();return}
  if(['preview-report','copy-report','close-report'].includes(action)){await supportAction(action);return}
  if(action==='screen-settings'){
   try{await request('screenSettings')}catch{notice='В Windows открой «Система → Дисплей → Расширенный дисплей».';render()}
   return;
  }
  if(el.dataset.filter){filter=el.dataset.filter;pageSize=40;render();return}
  if(action==='refresh-log'){await loadLog();return}
  if(action==='more'){pageSize+=40;render();return}
  if(action==='reload'){await Promise.all([getHardware(),loadDevices()]);return}
  if(action==='save-options'){await saveOptions();return}
  if(action==='refresh-options'){await getOptions(true);return}
  if(action==='reset-options'){moduleTouched=false;moduleDraft=newOptions(moduleInfo);moduleProblem='';moduleMessage='';render();return}
  if(action==='refresh-tuning'){await loadTuning();return}
  if(action==='discard-tuning'){discardTuning();render();return}
  if(action==='apply-tuning'){await saveTuning();return}
  if(action==='quick-scan')location.hash='selfcheck';
  if(action==='scan'||action==='quick-scan'){await runScan();return}
  if(action==='hide'){try{await request('close')}catch(e){notice=e.message;render()}return}
  if(action==='exit'){native.postMessage({id:++serial,action:'exit'});return}
  if(action==='license'){
   const notices=document.querySelector('#notices');
   try{notices.textContent=await request('license')}catch(e){notices.textContent=e.message}
   return;
  }
  if(action?.startsWith('menu-')){
   notice='';
   try{await request('menu',{item:Number(action.slice(5))});notice='Открылось консольное меню BOOST. Заверши действие в нём.'}catch(e){notice=e.message}
   refresh();return;
  }
  if(['modeOn','modeOff','recover'].includes(action)){
   if(modePending)return;
   el.disabled=true;modePending=true;modeError='';syncUpdateOffer();
   try{updateMode(await request(action))}catch(e){modeError=e.message}
   finally{modePending=false;footer();refresh()}
   return;
  }
  if(busy)return;
  if(action==='retry-library'){await loadLibrary();return}
  if(action==='keep-draft'){
   const d=drafts.get(activePath);
   if(d)d.before=observed();
   render();return;
  }
  if(el.hasAttribute('data-entry')){await readProfile(paths[+el.dataset.entry]);return}
  if(action==='read'){await readProfile(activePath);return}
  if(action==='discard'){drafts.delete(activePath);status='';render();return}
  if(['pick','relocate','forget'].includes(action)||action?.startsWith('found-')||action?.startsWith('folder-')){
   busy=true;libraryError='';syncUpdateOffer();
   try{
    const folder=action.startsWith('folder-'),added=folder||action.startsWith('found-');
    const path=added?(folder?found?.unrecognized:found?.items)?.[Number(action.split('-')[1])]?.path:activePath;
    if(added&&!path)throw new Error('Обнови результаты поиска.');
    const r=await request(folder?'pickFolder':added?'addFound':action,{path});if(!r)return;
    if(!added&&action!=='pick')drafts.delete(activePath);
    search='';
    setLibrary(r.library);
    if(r.path)await readProfile(r.path);
    else{activePath='';live=null;location.hash='library'}
   }catch(e){libraryError=e.message;status=e.message}
   finally{busy=false;refresh()}return;
  }
  if(live&&(action==='apply'||action?.startsWith('restore-')))await apply(action);
 });
 window.addEventListener('hashchange',()=>{
  notice='';report=null;reportNotice='';
  if(findingGames&&location.hash!=='#library')cancelFind();
  if(['#history','#rollback'].includes(location.hash))loadLog();
 });
 window.addEventListener('DOMContentLoaded',()=>{
  attachWindowControls();
  checkAtStartup();
  request('gameMode').then(updateMode).catch(e=>updateMode({phase:'error',detail:e.message,options:null}));
  getHardware();loadLibrary();if(['history','rollback'].includes(current))loadLog();
 });
 return {
  screen(id){
   if(installingBoost())return startupOffer?head('Обновляем Boost')+'<div role="status" class="running">Проверяем файлы и готовим перезапуск Boost…</div>':updatesPage();
   if(id==='home')return home();
   if(id==='pc')return pc();
   if(id==='library')return library();
   if(id==='game')return game();
   if(id==='mode'||id==='mode-options')return modeScreen(id);
   if(id==='history'||id==='rollback')return historyPage();
   if(['selfcheck','after','checker'].includes(id))return diagnosticPage();
   if(['updates','tools-update','presets','manual','memory','background','graphics','system','plan','result'].includes(id))return tools(id);
   if(id==='exit')return head('Завершить работу?','Скрой окно в трей, чтобы сохранить наблюдение за играми.')+
     actions(localBtn('exit',gameMode.canStop||gameMode.phase==='on'?'Выключить режим и выйти':'Выйти из playsin boost',true,['starting','stopping','recovering','transition','repairing','updating-module','updating-app'].includes(gameMode.phase)),localBtn('hide','Скрыть в трей'));
  },
  afterRender(id){
   modeDeferred=false;
   syncUpdateOffer();
   if(installingBoost()){footer();return}
   const arrived=lastScreen!==id;lastScreen=id;
   if(id==='game')updateApply();
   if(arrived){
    if(id==='pc')loadDevices();
    if(isTunePage())queueMicrotask(()=>{if(isTunePage())loadTuning()});
    if(id==='mode-options'&&!moduleTouched&&!moduleBusy){
     getOptions(true);
     queueMicrotask(()=>{if(current==='mode-options'&&moduleBusy)render()});
    }
    if(id==='game'&&!moduleInfo)getOptions();
   }
   document.documentElement.classList.toggle('playing',gameMode.phase==='on');
   footer();resumePulse();syncClock();landscape();
   if(notice)document.querySelector('.sheet').insertAdjacentHTML('afterbegin','<p data-notice role="status" class="notice">'+esc(notice)+'</p>');
   if(!document.getElementById('support-report')&&(document.querySelector('.sheet .notice[role="alert"]')||id==='game'&&status||id==='mode'&&gameMode.phase==='error'))
    document.querySelector('.sheet').insertAdjacentHTML('beforeend',supportPanel());
   if(id==='about')document.querySelector('.sheet').insertAdjacentHTML('beforeend',actions(localBtn('license','Лицензии компонентов'))+'<pre class="notices" id="notices"></pre>');
  }
 };
})();
