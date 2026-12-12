// Loaded only inside the Windows application, before the shared interface.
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
  request('windowState').then(syncMaxButton);
 }
 function request(action,data={}){
  return new Promise((resolve,reject)=>{
   const id=++serial;
   requests.set(id,{resolve,reject});
   native.postMessage({id,action,...data});
  });
 }
 native.addEventListener('message',e=>{
  if(e.data.type==='windowState'){syncMaxButton(e.data.maximized);return}
  if(e.data.type==='gameMode'){updateMode(e.data.state);return}
  const {id,result,error}=e.data;
  const job=requests.get(id);
  if(!job)return;
  requests.delete(id);
  error?job.reject(new Error(error)):job.resolve(result);
 });
 const localBtn=(key,text,primary=false,disabled=false)=>'<button type="button" data-local="'+key+'" class="'+(primary?'solid':'btn')+'"'+(disabled?' disabled':'')+'>'+esc(text)+'</button>';
 const name=path=>path.split('\\').pop();
 const gameName=path=>name(path).replace(/\.exe$/i,'');
 const titles={loading:'Проверяем…',off:'Выключен',on:'Включён',starting:'Включается…',stopping:'Выключается…',transition:'Переключается…',missing:'Модуль не установлен',error:'Недоступен',recovery:'Нужно восстановление',recovering:'Восстанавливаем…'};
 const clocks=t=>new Date(t).toLocaleString('ru-RU',{day:'numeric',month:'short',hour:'2-digit',minute:'2-digit'});
 const drafts=new Map(), optionKeys=['enabled','power','downloads','close'];
 let automatic=[],pack=false,hardwareAt=0,reading=false,logData=null,logBusy=false,logError='',filter='all',pageSize=40;
 let scan=null,scanning=false,scanError='',scanAt=0,notice='';
 const enabled=p=>automatic.some(v=>v.toLowerCase()===p.toLowerCase());
 const menu=(n,text,primary=false)=>localBtn('menu-'+n,text,primary,!pack);
 const alert=t=>t?'<div role="alert" class="notice warn">'+esc(t)+'</div>':'';
 const badge=(text,level='info')=>'<span class="badge '+level+'">'+esc(text)+'</span>';
 const modeBadge=()=>badge(titles[gameMode.phase]||'Недоступен',gameMode.phase==='on'?'ok':['recovery','error'].includes(gameMode.phase)?'warn':'info');
 const needPack=()=>pack?'':note('Для консольных функций распакуй ZIP 3.1.0 целиком и открой приложение рядом с BAT.')+
   actions(anchorExternal('https://github.com/playsin333/playsin-boost','Открыть GitHub'));
 function updateMode(value){
  gameMode=value;
  if(['home','mode','mode-options','exit','updates'].includes(current))render();
  if(current==='game'&&!document.activeElement?.matches('#local-fps,select'))render();
 }
 function modeScreen(id){
  const m=gameMode,o=m.options,phase=m.phase,active=phase==='on';
  if(id==='mode-options')return head('Параметры режима','Для каждой игры можно выбрать, какие возможности модуля использовать.')+
    (o?line('Игровая схема питания','Включается только при работе от сети.',tag(o.power?'Готова':'Выключена'))+
     line('Закрываемые программы',o.programs.join(', ')||'Список пуст.')+
     (o.programs.length?line('Способ закрытия вручную','При автоматическом запуске только штатное закрытие.',tag(o.force?'Принудительно':'Штатно')):'')+
     line('Фоновые загрузки Windows','Лимит Delivery Optimization.',tag(o.downloads?o.downloads+'%':'Без ограничения')):note(m.detail||'Читаем настройки…'))+
    actions(menu(10,'Изменить параметры'),menu(16,'Подготовить питание'),link('mode','Назад'))+needPack();
  const controls=[];
  if(active||phase==='off')controls.push(localBtn(active?'modeOff':'modeOn',active?'Выключить режим':'Включить вручную',true));
  if(phase==='recovery')controls.push(localBtn('recover','Восстановить и оставить выключенным',true));
  if(phase==='missing')controls.push(menu(16,'Установить модуль',true));
  if(o&&!m.supportsAuto)controls.push(menu(9,'Обновить модуль'));
  if(o)controls.push(link('mode-options','Параметры режима'));
  return head('Игровой режим','Приложение следит за выбранными играми, пока открыто или свёрнуто в трей.')+
   '<div class="statebar">'+modeBadge()+'<span>'+esc(m.automatic?'Автоматический сеанс':active?'Ручной сеанс':'BOOST')+'</span></div>'+
   (m.detail?note(m.detail):'')+
   (active?line('Активная игра',m.gamePath||m.autoPath||m.processName||'Ждём запуск игры…',m.processId?tag('PID '+m.processId):''):'')+
   actions(...controls,localBtn('hide','Скрыть в трей'))+alert(modeError)+
   section('Автопрофили',line('Включено для игр · '+automatic.length,m.autoDetail||'Настрой запуск в профиле игры.')+
    (m.detected?.length?line('Сейчас запущены',m.detected.map(gameName).join(', ')):'')+
    rowlink('library','Мои игры','Выбрать EXE и действия при запуске.'))+needPack();
 }
 function pc(){
  const h=hardware;
  return head('Мой ПК',h?h.os+' · '+clocks(hardwareAt):reading?'Считываем конфигурацию Windows…':'Нет данных')+
   alert(hardwareError?(h?'Показан предыдущий замер. ':'')+hardwareError:'')+
   (h?stats([['Память',h.ram],['Монитор',h.display],['Системный диск',h.drive]])+
   two(section('Оборудование',line('Процессор',h.cpu)+line('Видеокарта',h.gpu)),section('Система',line('Windows',h.os)+line('Свободное место',h.free))):'')+
   actions(localBtn('reload',reading?'Обновляем…':'Обновить',false,reading),link('selfcheck','Диагностика',true));
 }
 function home(){
  return head('Главная',hardware?[hardware.os,hardware.ram].join(' · '):hardwareError||'Считываем конфигурацию Windows…')+
   alert(hardware&&hardwareError?'Не удалось обновить сведения о ПК. Показаны предыдущие данные.':'')+
   '<a class="statebar highlight" href="#mode">'+icon('mode')+'<span>Игровой режим</span>'+modeBadge()+icon('next')+'</a>'+
   '<div class="homegrid">'+
    '<a href="#library">'+icon('library')+'<h2>Мои игры</h2><p class="sub">'+esc(paths.length?'В библиотеке · '+paths.length+'   /   Автопрофили · '+automatic.length:'Добавь игру и выбери настройки для неё.')+'</p></a>'+
    '<a href="#selfcheck">'+icon('selfcheck')+'<h2>Диагностика</h2><p class="sub">'+esc(scan?'Требуют внимания · '+scan.filter(v=>v.level==='warn').length:'Проверить память, питание, экран и другие параметры.')+'</p></a></div>'+
   rowlink('history','История изменений','Профили, игровые сеансы и действия BOOST.')+
   rowlink('presets','Настройка Windows','Выбрать набор или отдельные параметры в консоли.');
 }
 function library(){
  return head('Мои игры','Для каждой игры выбери её EXE. Запускай игру как обычно.',localBtn('pick','Добавить игру',true,busy))+
   alert(libraryError)+(paths.length?paths.map((p,i)=>'<button type="button" class="linkrow" data-entry="'+i+'"><span><strong>'+esc(gameName(p))+'</strong><span class="sub">'+esc(p)+'</span></span><span class="tail">'+(drafts.has(p)?badge('Черновик'):enabled(p)?badge('Авто','ok'):'')+icon('next')+'</span></button>').join(''):
   '<div class="emptygames">'+icon('library')+'<h2>Добавь первую игру</h2><p class="sub">Выбери EXE самой игры. Для каждого профиля можно задать видеокарту, лимит FPS и автоматический режим.</p></div>');
 }
 function draft(){
  return drafts.get(activePath)||{gpu:live.gpu,fps:live.fps===null?null:String(live.fps),...live.options};
 }
 function payload(){
  const d=draft(),obj={path:activePath};
  if(!live.missing&&live.gpu!==null&&d.gpu!==live.gpu)Object.assign(obj,{GPU:d.gpu,oldGPU:live.gpu});
  if(!live.missing&&live.fps!==null&&Number(d.fps)!==live.fps)Object.assign(obj,{FPS:Number(d.fps),oldFPS:live.fps});
  if(optionKeys.some(k=>d[k]!==live.options[k]))optionKeys.forEach(k=>obj[k]=d[k]);
  return obj;
 }
 function updateApply(){
  if(!live||busy||current!=='game')return;
  const d=draft(),input=document.getElementById('local-fps');
  const ok=!input||(/^\d{1,4}$/.test(d.fps)&&Number(d.fps)<=1000);
  if(input)input.setAttribute('aria-invalid',String(!ok));
  const dirty=Object.keys(payload()).length>1;
  if(!dirty&&ok)drafts.delete(activePath);
  const b=document.querySelector('[data-local="apply"]');
  if(b)b.disabled=!dirty||!ok;
  const h=document.getElementById('hint');
  if(h)h.textContent=!ok?'Введи целое число от 0 до 1000.':dirty?'Есть несохранённые изменения.':'';
 }
 function game(){
  if(!activePath)return head('Профиль игры','Выбери игру в библиотеке.')+actions(link('library','Мои игры',true));
  let html='<a class="back" href="#library">'+icon('back')+'Мои игры</a>'+head(gameName(activePath),activePath);
  const edit=actions(localBtn('relocate','Изменить путь',false,busy),localBtn('forget','Убрать из списка',false,busy));
  if(!live)return html+(status?alert(status):'<p class="sub">Читаем профиль…</p>')+(busy?'':actions(localBtn('read','Обновить'))+edit);
  const d=draft(),opts=gameMode.options,blocked=busy||live.missing;
  const choices=[[-1,'По выбору Windows'],[1,'Энергосбережение'],[2,'Высокая производительность']];
  if(live.gpu===0)choices.unshift([0,'По выбору Windows (явно)']);
  const gpu=live.gpu===null?'':'<select id="local-gpu" aria-label="Видеокарта" '+(blocked?'disabled':'')+'>'+choices.map(([k,v])=>opt(k,v,k===d.gpu)).join('')+'</select>';
  const fps=live.fps===null?'':'<label class="field"><input id="local-fps" aria-label="Лимит FPS" type="number" min="0" max="1000" step="1" class="num" value="'+esc(d.fps)+'" '+(blocked?'disabled':'')+'> FPS</label>';
  const twins=paths.filter(p=>name(p).toLowerCase()===name(activePath).toLowerCase());
  const restore=kind=>localBtn('restore-'+kind,'Вернуть '+kind,false,busy);
  const autoChoices=sw('auto','enabled','Включать режим вместе с игрой','После закрытия игры модуль сам вернёт временные настройки.',d.enabled,busy||(live.missing&&!d.enabled))+
    (d.enabled?'<div class="subchoices">'+
     sw('auto','power','Игровое питание',opts?.power?'Только при работе от сети.':'Сначала подготовь схему в игровом модуле.',d.power,busy||(!opts?.power&&!d.power))+
     sw('auto','downloads','Ограничивать загрузки Windows',opts?.downloads?'До '+opts.downloads+'% для Delivery Optimization.':'Задай ограничение в параметрах режима.',d.downloads,busy||(!opts?.downloads&&!d.downloads))+
     sw('auto','close','Попросить программы закрыться',opts?.programs.length?opts.programs.join(', ')+'. Без принудительного завершения. Обратно не откроются.':'Список программ пока пуст.',d.close,busy||(!opts?.programs.length&&!d.close))+'</div>':'');
  return html+(live.missing?alert('EXE не найден. Можно вернуть GPU по старому пути, затем выбрать новый файл.'):'')+
    line('Видеокарта',live.gpuNote||'Постоянное предпочтение Windows для этого пути.',gpu)+
    line('Лимит кадров',live.fpsNote||(live.rtssRunning?'RTSS запущен. 0 снимает лимит.':'Для действия лимита запусти RTSS. 0 снимает лимит.'),fps)+
    (twins.length>1?alert('Профиль RTSS общий для всех файлов с именем '+name(activePath)+'. Таких игр в библиотеке · '+twins.length):'')+
    section('На время игры',autoChoices)+
    (d.enabled&&!gameMode.supportsAuto?note(gameMode.options?'Для автозапуска обнови игровой модуль.':'Автопрофиль заработает после установки игрового модуля.')+
    actions(gameMode.options?menu(9,'Обновить модуль'):menu(16,'Установить модуль'))+needPack():'')+
    (d.enabled&&gameMode.supportsAuto&&!(d.power&&opts?.power||d.downloads&&opts?.downloads||d.close&&opts?.programs.length)?note('Пока включено только отслеживание игры. Выбери действия выше или подготовь их в параметрах режима.')+actions(link('mode-options','Параметры режима')):'')+
    '<div class="savegroup">'+localBtn('apply','Применить изменения',true,true)+localBtn('discard','Сбросить ввод',false,busy)+
    '<span class="sub" id="hint"></span></div>'+
    (status?'<p role="status" class="notice">'+esc(status)+'</p>':'')+
    actions(...(live.gpuBackup&&gpu?[restore('GPU')]:[]),...(live.fpsBackup&&fps?[restore('FPS')]:[]),link('mode','Игровой режим'),localBtn('read','Обновить',false,busy))+
    '<details><summary>Управление записью</summary>'+edit+'</details>';
 }
 function historyPage(){
  const categories={all:'Все',profile:'Профили',mode:'Режим',system:'Система',error:'Ошибки'};
  const list=(logData?.items||[]).map(r=>r.category==='game'?{...r,category:'mode'}:r).filter(r=>filter==='all'||r.category===filter||r.outcome===filter);
  const tabs='<div class="tabs">'+Object.entries(categories).map(([k,v])=>'<button type="button" data-filter="'+k+'" aria-pressed="'+(k===filter)+'">'+v+'</button>').join('')+'</div>';
  return head('История изменений','События с версии 3.1 сохраняются только на этом компьютере.',localBtn('refresh-log',logBusy?'Читаем…':'Обновить',false,logBusy))+
   alert(logError||logData?.warning)+tabs+
   (list.length?'<div class="timeline">'+list.slice(0,pageSize).map(r=>'<article><div><time>'+esc(clocks(r.at))+'</time>'+badge(categories[r.category]||'BOOST',r.outcome==='error'?'warn':'info')+'</div><div><h3>'+esc(r.title)+'</h3>'+
    (r.game?'<p class="sub">'+esc(r.game)+'</p>':'')+'<p>'+esc(r.detail||'')+'</p></div></article>').join('')+'</div>':
    '<p class="empty">'+(logBusy?'Читаем события…':'Здесь пока нет событий.')+'</p>')+
   actions(...(list.length>pageSize?[localBtn('more','Показать ещё')]:[]),menu(4,'Открыть общий откат в BAT'))+
   '<p class="sub fine">Видеокарту и лимит FPS для отдельной игры можно вернуть в её профиле. Удалённые приложения и файлы общий откат не возвращает.</p>'+needPack();
 }
 function diagnosticPage(){
  const labels={warn:'Проверить',info:'Подсказка',ok:'В порядке',unknown:'Нет данных'};
  const count=kind=>scan.filter(f=>f.level===kind).length;
  return head('Диагностика','Проверка только читает данные Windows. Нагрузку показываем на момент замера.',
    localBtn('scan',scanning?'Проверяем…':scan?'Проверить снова':'Проверить ПК',true,scanning))+
    alert(scanError)+(scanning?'<div class="running" role="status">Проверяем систему и игровые настройки…</div>':'')+
    (scan?stats([['Требуют внимания',count('warn')],['В порядке',count('ok')],['Без данных',count('unknown')]])+
      '<p class="sub fine">Последний замер · '+esc(clocks(scanAt))+'</p>'+
      scan.map(f=>'<div class="finding">'+badge(labels[f.level],f.level)+'<div><h3>'+esc(f.title)+'</h3><p class="sub">'+esc(f.advice)+'</p></div><strong>'+esc(f.value)+'</strong></div>').join(''):
      line('Производительность','Загрузка процессора, доступная память, системный диск и частота монитора.')+
      line('Готовность к игре','Питание, перезагрузка Windows, резервные копии, RTSS и файлы игр.'))+
    actions(link('pc','Мой ПК'),menu(6,'Самопроверка BOOST в BAT'));
 }
 function tools(id){
  if(id==='updates'||id==='tools-update')return head('Обновления','Установлена версия 3.1.0. Обновление комплекта и служебных скриптов выполняется в консоли.')+
   line('Комплект BOOST','Проверить новую версию, скачать ZIP или выбрать локальный архив.',menu(13,'Проверить',true))+
   line('Игровой модуль и откат','Обновить скрипты текущей установки без повторной настройки Windows.',menu(9,'Обновить скрипты'))+needPack();
  return head('Настройка Windows','Выбери действие. В отдельном окне откроется соответствующий раздел BAT с планом и подтверждением.')+
   line('Готовые наборы','Сохранить привычную Windows, облегчить фон, игры и стриминг или расширенный набор.',menu(1,'Выбрать набор',true))+
   line('Ручная настройка','Самостоятельно выбрать нужные блоки и просмотреть изменения.',menu(2,'Выбрать блоки'))+
   line('Только игровой модуль','Добавить переключатель питания и поддержку автопрофилей без общего набора твиков.',menu(16,'Установить'))+
   line('Отчёт после входа','Однократная проверка сохранённых параметров.',menu(12,'Настроить'))+needPack();
 }
 function refresh(){if(['home','pc','game','library','exit','mode','mode-options','updates','presets','history','rollback','selfcheck','after','checker','manual','memory','background','graphics','system','plan','result','tools-update'].includes(current))render()}
 function setLibrary(data){
  paths=data.paths;automatic=data.automatic;pack=data.pack;libraryError=data.warning||'';
 }
 async function loadLibrary(){
  try{setLibrary(await request('library'))}catch(e){libraryError=e.message}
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
  scanning=true;scanError='';render();
  try{scan=await request('diagnostics');scanAt=Date.now()}
  catch(e){scanError=(scan?'Показан предыдущий замер. ':'')+e.message}
  finally{scanning=false;refresh()}
 }
 function accept(data){
  live={...data.values,options:data.options};
  automatic=automatic.filter(p=>p.toLowerCase()!==activePath.toLowerCase());
  if(data.options.enabled)automatic.push(activePath);
 }
 async function readProfile(p){
  busy=true;activePath=p;live=null;status='';
  if(current!=='game')location.hash='game';else render();
  try{accept(await request('profile',{path:p}))}catch(e){status=e.message}
  finally{busy=false;refresh()}
 }
 function edit(e){
  if(!live||busy||current!=='game')return;
  const input=e.target,d=draft(),key=input.dataset.auto;
  if(input.id==='local-gpu')d.gpu=Number(input.value);
  else if(input.id==='local-fps')d.fps=input.value;
  else if(optionKeys.includes(key))d[key]=input.checked;
  else return;
  status='';drafts.set(activePath,d);
  if(key){render();document.querySelector('[data-auto='+key+']')?.focus({preventScroll:true})}
  else {document.querySelector('.stage [role=status]')?.remove();updateApply()}
 }
 document.addEventListener('input',edit);
 document.addEventListener('change',e=>{if(e.target.id==='local-gpu')edit(e)});
 async function apply(action){
  const restore=action.startsWith('restore-'),kind=action.split('-')[1];
  const body=restore?{path:activePath,kind,['old'+kind]:live[kind.toLowerCase()]}:payload();
  busy=true;status='';render();
  try{
   const r=await request(restore?'restore':'apply',body);
   if(!r){status='Отменено. Введённые значения сохранены в черновике.';return}
   accept(r);
   if(restore){
    const field=kind.toLowerCase(),d=drafts.get(activePath);
    if(d)d[field]=field==='fps'?String(live.fps):live.gpu;
   }else drafts.delete(activePath);
   status=r.changes.join('\n')+(restore?'':body.GPU!==undefined||body.FPS!==undefined?'\nПерезапусти игру для применения графических настроек.':'')+(r.warning?'\n'+r.warning:'');
  }catch(e){
   status=e.message;
   try{accept(await request('profile',{path:activePath}))}catch{live=null}
  }finally{busy=false;refresh()}
 }
 document.addEventListener('click',async e=>{
  const el=e.target.closest('[data-local],[data-entry],[data-filter]');if(!el||el.disabled)return;
  const action=el.dataset.local;
  if(el.dataset.filter){filter=el.dataset.filter;pageSize=40;render();return}
  if(action==='refresh-log'){await loadLog();return}
  if(action==='more'){pageSize+=40;render();return}
  if(action==='reload'){await getHardware();return}
  if(action==='scan'){await runScan();return}
  if(action==='hide'){await request('close');return}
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
   el.disabled=true;modeError='';
   try{updateMode(await request(action))}catch(e){modeError=e.message;render()}
   return;
  }
  if(busy)return;
  if(el.hasAttribute('data-entry')){await readProfile(paths[+el.dataset.entry]);return}
  if(action==='read'){await readProfile(activePath);return}
  if(action==='discard'){drafts.delete(activePath);status='';render();return}
  if(['pick','relocate','forget'].includes(action)){
   busy=true;libraryError='';
   try{
    const r=await request(action,{path:activePath});if(!r)return;
    if(action!=='pick')drafts.delete(activePath);
    setLibrary(r.library);
    if(r.path)await readProfile(r.path);
    else{activePath='';live=null;location.hash='library'}
   }catch(e){libraryError=e.message;status=e.message}
   finally{busy=false;refresh()}return;
  }
  if(live&&(action==='apply'||action.startsWith('restore-')))await apply(action);
 });
 window.addEventListener('hashchange',()=>{notice='';if(['#history','#rollback'].includes(location.hash))loadLog()});
 window.addEventListener('DOMContentLoaded',()=>{
  attachWindowControls();
  request('gameMode').then(updateMode).catch(e=>updateMode({phase:'error',detail:e.message,options:null}));
  getHardware();loadLibrary();if(['history','rollback'].includes(current))loadLog();
 });
 return {
  screen(id){
   if(id==='home')return home();
   if(id==='pc')return pc();
   if(id==='library')return library();
   if(id==='game')return game();
   if(id==='mode'||id==='mode-options')return modeScreen(id);
   if(id==='history'||id==='rollback')return historyPage();
   if(['selfcheck','after','checker'].includes(id))return diagnosticPage();
   if(['updates','tools-update','presets','manual','memory','background','graphics','system','plan','result'].includes(id))return tools(id);
   if(id==='exit')return head('Завершить работу?','Скрой окно в трей, чтобы сохранить наблюдение за играми.')+
     actions(localBtn('exit',gameMode.phase==='on'?'Выключить режим и выйти':'Выйти из playsin boost',true,['starting','stopping','recovering','transition'].includes(gameMode.phase)),localBtn('hide','Скрыть в трей'));
  },
  afterRender(id){
   if(id==='game')updateApply();
   if(notice)document.querySelector('main').insertAdjacentHTML('beforeend','<p data-notice role="status" class="notice">'+esc(notice)+'</p>');
   if(id==='about')document.querySelector('main').insertAdjacentHTML('beforeend',actions(localBtn('license','Лицензии компонентов'),link('exit','Выход'))+'<pre class="notices" id="notices"></pre>');
  }
 };
})();
