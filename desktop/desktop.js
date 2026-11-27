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
 function updateMode(value){
  gameMode=value;
  if(['mode','mode-options','exit'].includes(current))render();
 }
 function modeScreen(id){
  const options=gameMode.options;
  if(id==='mode-options'){
   return head('Параметры режима','Текущие настройки установленного игрового модуля BOOST.')+
    (options?line('Игровая схема питания','Переключение при подключении к сети.',tag(options.power?'Настроена':'Выключена'))+
     line('Закрываемые приложения',options.programs.join(', ')||'Список пуст.')+
     (options.programs.length?line('Способ закрытия','',tag(options.force?'Возможно принудительное':'Штатное')):'')+
     line('Фоновые загрузки Windows','Лимит Delivery Optimization.',tag(options.downloads?options.downloads+'%':'Без ограничения')):note(gameMode.detail||'Читаем настройки…'))+
    actions(link('mode','К игровому режиму'));
  }
  const names={loading:'Проверяем…',off:'Выключен',on:'Включён',starting:'Включается…',stopping:'Выключается…',transition:'Переключается…',missing:'Модуль не установлен',error:'Недоступен',recovery:'Требуется восстановление'};
  const phase=gameMode.phase,canToggle=['off','on'].includes(phase);
  return head('Игровой режим','Крестик скрывает окно. Управление режимом остаётся в меню значка рядом с часами.')+
   '<h2 role="status">'+esc(names[phase]||'Недоступен')+'</h2>'+
   (gameMode.detail?note(gameMode.detail):'')+
   actions(...(canToggle?[localBtn(phase==='on'?'modeOff':'modeOn',phase==='on'?'Выключить режим':'Включить режим',true)]:[]),
     localBtn('hide','Скрыть в трей'),...(options?[link('mode-options','Параметры режима')]:[]))+
   (modeError?'<p class="log" role="alert">'+esc(modeError)+'</p>':'');
 }
 const gameName=path=>name(path).replace(/\.exe$/i,'');
 function refresh(){if(['home','pc','game','library','about','exit'].includes(current))render()}
 function pc(){
  if(!hardware)return head('Мой ПК',hardwareError||'Считываем конфигурацию Windows…')+actions(localBtn('reload','Обновить',false,!hardwareError));
  const h=hardware;
  return head('Мой ПК',h.os)+stats([['Память',h.ram],['Монитор',h.display],['Системный диск',h.drive]])+
   two(section('Оборудование',line('Процессор',h.cpu)+line('Видеокарта',h.gpu)),section('Система',line('Windows',h.os)+line('Свободное место',h.free)))+actions(localBtn('reload','Обновить'));
 }
 function home(){
  return head('Главная',hardware?[hardware.os,hardware.ram].join(' · '):hardwareError||'Считываем конфигурацию Windows…')+
   rowlink('library','Настроить одну игру','Выбрать EXE, видеокарту и лимит FPS.')+
   rowlink('pc','Мой ПК','Оборудование и версия Windows.')+
   rowlink('presets','Посмотреть настройки Windows','Наборы и план в демонстрационном режиме.');
 }
 function library(){
  return head('Мои игры','Профили привязаны к выбранным файлам на этом компьютере.')+
   (paths.length?paths.map((p,i)=>'<button type="button" class="linkrow" data-entry="'+i+'"><span><strong>'+esc(gameName(p))+'</strong><span class="sub">'+esc(p)+'</span></span>'+icon('next')+'</button>').join(''):'<p class="empty">Выбери EXE игры, чтобы открыть её профиль.</p>')+
   actions(localBtn('pick','Выбрать EXE игры',true,busy))+(libraryError?note(libraryError):'');
 }
 function game(){
  if(!activePath)return head('Профиль игры','Выбери игру в библиотеке.')+actions(link('library','Мои игры',true));
  let html='<a class="back" href="#library">'+icon('back')+'Мои игры</a>'+head(gameName(activePath),activePath);
  if(!live)return html+(status?note(status):'<p class="sub">Читаем профиль…</p>')+(busy?'':actions(localBtn('read','Обновить')));
  const gpuOptions=[[-1,'По выбору Windows'],[1,'Энергосбережение'],[2,'Высокая производительность']];
  if(live.gpu===0)gpuOptions.unshift([0,'По выбору Windows (явно)']);
  const gpu=live.gpu===null?'':'<select id="local-gpu" aria-label="Видеокарта" '+(busy?'disabled':'')+'>'+gpuOptions.map(([k,v])=>opt(k,v,k===live.gpu)).join('')+'</select>';
  const fps=live.fps===null?'':'<label class="field"><input id="local-fps" aria-label="Лимит FPS" type="number" min="0" max="1000" step="1" class="num" value="'+esc(live.fps)+'" '+(busy?'disabled':'')+'> FPS</label>';
  function buttons(kind,backup){return actions(localBtn('save-'+kind,'Применить',true,true),...(backup?[localBtn('restore-'+kind,'Вернуть исходное',false,busy)]:[]))}
  return html+line('Видеокарта',live.gpuNote||'Предпочтение Windows для этой игры.',gpu)+(gpu?buttons('GPU',live.gpuBackup):'')+
   line('Лимит кадров',live.fpsNote||'Личный профиль RTSS по имени EXE. 0 снимает лимит.',fps)+(fps?buttons('FPS',live.fpsBackup):'')+
   (status?'<p role="status" class="log">'+esc(status)+'</p>':'');
 }
 async function getHardware(){
  hardwareError='';
  try{hardware=await request('system')}catch(e){hardwareError=e.message}
  if(current==='home'||current==='pc')render();
 }
 async function readProfile(p){
  busy=true;activePath=p;live=null;status='';
  if(current!=='game')location.hash='game';else render();
  try{live=await request('profile',{path:p})}catch(e){status=e.message}
  finally{busy=false;refresh()}
 }
 function updateButton(input){
  if(!live||busy)return;
  const gpu=input.id==='local-gpu',v=Number(input.value);
  const ok=gpu?[-1,0,1,2].includes(v):input.value!==''&&Number.isInteger(v)&&v>=0&&v<=1000;
  input.setAttribute('aria-invalid',String(!ok));
  const b=document.querySelector('[data-local="save-'+(gpu?'GPU':'FPS')+'"]');
  if(b)b.disabled=!ok||v===live[gpu?'gpu':'fps'];
 }
 document.addEventListener('input',e=>{if(['local-gpu','local-fps'].includes(e.target.id))updateButton(e.target)});
 document.addEventListener('change',e=>{if(e.target.id==='local-gpu')updateButton(e.target)});
 document.addEventListener('click',async e=>{
  const el=e.target.closest('[data-local],[data-entry]');if(!el||busy)return;
  const action=el.dataset.local;
  if(el.hasAttribute('data-entry')){await readProfile(paths[+el.dataset.entry]);return}
  if(action==='reload'){await getHardware();return}
  if(action==='read'){await readProfile(activePath);return}
  if(action==='hide'){await request('close');return}
  if(action==='exit'){native.postMessage({id:++serial,action:'exit'});return}
  if(action==='modeOn'||action==='modeOff'){
   el.disabled=true;modeError='';
   try{updateMode(await request(action))}catch(e){modeError=e.message;render()}
   return;
  }
  if(action==='license'){
   const notices=document.querySelector('#notices');
   try{notices.textContent=await request('license')}catch(e){notices.textContent=e.message}
   return;
  }
  if(action==='pick'){
   busy=true;libraryError='';
   try{const result=await request('pick');if(result){paths=result.paths;await readProfile(result.path)}}catch(e){libraryError=e.message}
   finally{busy=false;refresh()}return;
  }
  const [operation,kind]=action.split('-');
  if(!['save','restore'].includes(operation)||!['GPU','FPS'].includes(kind)||!live)return;
  const value=Number(document.querySelector(kind==='GPU'?'#local-gpu':'#local-fps').value);
  const expected=live[kind.toLowerCase()];
  busy=true;status='';render();
  try{
   const r=await request(operation,{path:activePath,kind,expected,target:value});
   if(r){live=r;status=operation==='restore'?'Исходное значение восстановлено.':'Сохранено. Перезапусти игру.'}
  }catch(e){
   status=e.message;
   try{live=await request('profile',{path:activePath})}catch{live=null}
  }finally{busy=false;refresh()}
 });
 window.addEventListener('DOMContentLoaded',async()=>{
  attachWindowControls();
  request('gameMode').then(updateMode).catch(e=>updateMode({phase:'error',detail:e.message,options:null}));
  getHardware();
  try{paths=await request('library');if(current==='library')render()}catch(e){libraryError=e.message;if(current==='library')render()}
 });
 const previews=new Set(['presets','manual','memory','background','graphics','system','plan','result','history','rollback','selfcheck','after','checker','updates','tools-update']);
 return {
  screen(id){if(id==='home')return home();if(id==='pc')return pc();if(id==='library')return library();if(id==='game')return game();
   if(id==='mode'||id==='mode-options')return modeScreen(id);
   if(id==='exit')return head('Завершить работу?','Чтобы оставить режим работать в фоне, скрой окно в трей.')+
    actions(localBtn('exit',gameMode.phase==='on'?'Выключить режим и выйти':'Выйти из playsin boost',true,['starting','stopping','transition'].includes(gameMode.phase)),localBtn('hide','Скрыть в трей'))},
  afterRender(id){
   if(previews.has(id)){
    const info=document.createElement('p');info.className='build-note';info.textContent='Демонстрация раздела · системные изменения отключены';document.querySelector('main').prepend(info);
   }
   if(id==='about')document.querySelector('main').insertAdjacentHTML('beforeend',actions(localBtn('license','Лицензии компонентов'))+'<pre class="notices" id="notices"></pre>');
  }
 };
})();
