// Loaded inside the existing desktop closure. Search is explicit and read-only.
let findingGames=false,stoppingSearch=false,found=null,findError='',findText='',nextSkips=[],activeSkips=[];
const samePath=(list,path)=>!!path&&list.some(p=>p.toLowerCase()===path.toLowerCase());
const pendingSkip=p=>samePath(nextSkips,p);
const inSkip=p=>samePath(activeSkips,p);
function skipLabel(p){
 return inSkip(p)?'Пропущено сейчас':pendingSkip(p)?'Пропуск включён':'';
}
function skipControl(d){
 if(!live?.options.enabled||!d.enabled)return '';
 const pending=pendingSkip(activePath);
 const help=(inSkip(activePath)?'Сейчас игра открыта без автопрофиля. ':'')+
  (pending?'При следующем запуске временные действия отключены один раз.':'Один раз открыть игру без временных действий.')+
  ' Видеокарта и лимит FPS сохраняются.';
 return line('Пропуск автопрофиля',help,localBtn('skip-next',pending?'Отменить пропуск':'Пропустить один запуск',false,
  busy||modePending||(!pending&&live.missing)));
}
async function toggleSkip(){
 if(busy||!live?.options.enabled)return;
 busy=true;status='';render();
 try{
  const path=activePath,enabled=!pendingSkip(path);
  const revision=packRevision;
  setLibrary(await request('skipNext',{path,enabled}),revision);
  status=enabled?'Следующий запуск пройдёт без временных действий.':'Пропуск отменён.';
 }catch(e){status=e.message}
 finally{busy=false;refresh()}
}
function foundRows(){
 const q=findText.trim().toLowerCase();
 return (found?.items||[]).map((g,i)=>{
  if(q&&!(g.title+' '+g.path+' '+g.source).toLowerCase().includes(q))return '';
  const saved=paths.findIndex(p=>p.toLowerCase()===g.path.toLowerCase());
  return '<button type="button" class="linkrow game-row" '+(saved>=0?'data-entry="'+saved+'"':'data-local="found-'+i+'"')+
   (busy?' disabled':'')+'>'+tile(g.path)+'<span class="game-title"><strong>'+esc(g.title||friendly(g.path))+
   '</strong><span class="sub">'+esc(g.source)+' · '+esc(g.path)+'</span></span><span class="tail">'+
   (saved>=0?badge('В библиотеке'):badge('Добавить'))+icon('next')+'</span></button>';
 }).join('')||'<p class="empty">Совпадений нет.</p>';
}
function searchPanel(){
 if(findingGames)return '<div class="running" role="status">Ищем файлы в библиотеках Steam, Epic Games и Riot Games…'+
  actions(localBtn('cancel-find',stoppingSearch?'Отменяем…':'Отменить поиск',false,stoppingSearch))+'</div>';
 if(findError)return alert(findError);
 if(!found)return '';
 const folders=found.unrecognized||[];
 const hint=found.items.length?'Выбери EXE самой игры. Откроется профиль без применения настроек. Сверь путь, если имена совпадают.':
  folders.length?'Нашлись папки игр. Открой нужную и выбери EXE вручную.':'Подходящих файлов не нашлось. Нажми «Добавить игру» и укажи её EXE вручную.';
 return section('Найдено файлов · '+found.items.length,
  '<p class="sub">'+esc(hint)+'</p>'+
  (found.issues?note('Часть библиотек недоступна или содержит незавершённые установки. Пропущено · '+found.issues+'.'):'')+
  (found.limited?note('Поиск ограничен размером папок. Если игры нет в списке, выбери её вручную.'):'')+
  (found.items.length>5?'<label class="search">'+icon('search')+'<input id="filter-found" type="search" aria-label="Поиск среди найденных" value="'+esc(findText)+'" placeholder="Название, магазин или путь"></label>':'')+
  (found.items.length?'<div id="found-list" class="panel">'+foundRows()+'</div>':'')+
  (folders.length?'<details data-detail="unrecognized" '+(!found.items.length?'open':'')+'><summary>Выбрать EXE в найденной папке · '+folders.length+'</summary>'+
    folders.map((g,i)=>line(g.title,g.source+' · '+g.path,localBtn('folder-'+i,'Выбрать EXE',false,busy))).join('')+'</details>':'')+
  actions(localBtn('dismiss-find','Закрыть результаты')));
}
async function findGames(){
 if(findingGames||busy)return;
 findingGames=true;found=null;findText='';findError='';render();
 try{const data=await request('findGames');if(!stoppingSearch)found=data}
 catch(e){if(!stoppingSearch)findError=e.message}
 finally{findingGames=false;stoppingSearch=false;if(current==='library')render();else refreshUpdateControls()}
}
async function cancelFind(){
 stoppingSearch=findingGames;found=null;findText='';findError='';
 if(current==='library')render();
 try{await request('cancelFind')}catch(e){findError=e.message;stoppingSearch=false;if(current==='library')render()}
}
let repairOutcome='',repairFailed=false;
function moduleUpgrade(m){
 return !!m.options&&(!m.supportsLists||m.supportsBrowserExclusion===false);
}
function repairControl(){
 if(['working','waiting','pending','cancelled','failed'].includes(gameMode.moduleUpdate))return moduleProgress();
 const blocked=modePending||moduleBusy||moduleTouched||!pack||busy||scanning||gameMode.unconfirmedReturn||updatesBlocked();
 const upgrade=moduleUpgrade(gameMode);
 const label=gameMode.phase==='repairing'?'Проверяем модуль…':gameMode.phase==='missing'?'Установить только игровой модуль':'Исправить игровой модуль';
 return (upgrade?note('Не удалось подтвердить поддержку новых функций. Проверь версию модуля в разделе «Обновления».')+actions(link('updates','Обновления')):'')+
  actions(localBtn('repair-mode',label,false,blocked))+
  (moduleTouched?'<p class="sub">Сначала сохрани или сбрось изменения параметров режима.</p>':'')+
  (repairOutcome?repairFailed?alert(repairOutcome):'<p role="status" class="notice">'+esc(repairOutcome)+'</p>':'');
}
async function repair(){
 if(modePending||moduleBusy||moduleTouched||!pack||busy||scanning||updatesBlocked()||gameMode.unconfirmedReturn)return;
 modePending=true;repairOutcome='';repairFailed=false;render();
 try{
  const result=await request('repairMode');
  if(!result||result.cancelled){repairOutcome='Проверка модуля отменена.';return}
  repairFailed=!result.verified;
  repairOutcome=(result.verified?'Игровой модуль проверен. ':'')+result.detail;
  updateMode(await request('gameMode'));
  if(!moduleTouched)await getOptions(true);
  if(scan)await runScan();
 }catch(e){repairOutcome=e.message;repairFailed=true}
 finally{modePending=false;refresh()}
}
let report=null,reportPage='',reportBusy=false,reportNotice='';
function supportPanel(){
 const preview=reportPage===current?report:null;
 return '<div id="support-report">'+(preview?
  section('Отчёт для поддержки','<p class="sub">Перед копированием проверь текст. Boost ничего не отправляет.</p>'+
    '<pre tabindex="0" class="notices">'+esc(preview.text)+'</pre>'+
    actions(localBtn('copy-report','Скопировать отчёт',true,reportBusy),localBtn('close-report','Закрыть',false,reportBusy))):
  actions(localBtn('preview-report','Показать отчёт для поддержки',false,reportBusy||scanning)))+
  (reportPage===current&&reportNotice?'<p class="notice" role="status">'+esc(reportNotice)+'</p>':'')+'</div>';
}
async function supportAction(action){
 if(reportBusy)return;
 const page=current;
 reportBusy=true;reportPage=page;reportNotice='';
 try{
  if(action==='close-report')report=null;
  else if(action==='preview-report')report=await request('previewReport');
  else if(report){await request('copyReport',{token:report.token});reportNotice='Отчёт скопирован.'}
 }catch(e){reportNotice=e.message}
 finally{
  reportBusy=false;
  if(current===page){
   render();
   const panel=document.getElementById('support-report');
   panel?.scrollIntoView({block:'nearest'});
   panel?.querySelector('button')?.focus({preventScroll:true});
  }
 }
}
const actionNames={Power:'Питание',Downloads:'Загрузки',Close:'Программы',Rtss:'RTSS',Memory:'Память',Eco:'EcoQoS',Journal:'Журнал сеанса'};
let lastMatch=null,matchKey='';
function sessionLine(item){
 const s=item.summary;
 if(!s)return item.events?.some(e=>e.category==='game'&&e.stage==='end')?item.detail||item.title:'Нет подтверждения от игрового модуля. Проверь историю.';
 const errors=Object.keys(s.issues||{});
 if(errors.length)return 'Не подтверждён возврат · '+errors.map(k=>actionNames[k]||k).join(', ')+'. '+s.issues[errors[0]];
 const first=Object.values(s.actions||{}).filter(Boolean);
 if(s.partial)return 'Действия выполнены частично. '+(s.note||first[0]||'Подробности в истории.');
 const result=['Power','Downloads','Eco'].filter(k=>s.actions?.[k]&&s.returned?.[k]).map(k=>s.returned[k]);
 if(s.actions?.Close)result.push(s.actions.Close);
 return result.slice(0,3).join(' ')||first[0]||'Дополнительные действия не выбраны.';
}
function matchPanel(){
 if(!lastMatch||!['off','missing','recovery'].includes(gameMode.phase)||gameMode.phase==='recovery'&&!lastMatch.summary)return '';
 const title=lastMatch.game?friendly(lastMatch.game):'Игровой режим';
 const summary=sessionLine(lastMatch);
 return '<div role="status" class="notice'+(lastMatch.outcome==='error'||lastMatch.summary?.partial?' warn':'')+'"><span><strong>'+
  esc(title)+' · итог сеанса</strong><br>'+esc(summary.length>220?summary.slice(0,217)+'…':summary)+'</span>'+
  actions(mini('history','Подробности'),localBtn('dismiss-match','Скрыть'))+'</div>';
}
async function observeFinished(id,interrupted=false){
 const key=id+(interrupted?'/pending':'/end');
 if(!id||key===matchKey)return;
 matchKey=key;lastMatch=null;
 try{
  // Worker history may be committed shortly after the game journal disappears.
  for(let attempt=0;attempt<3;attempt++){
   if(attempt)await new Promise(resolve=>setTimeout(resolve,attempt*500));
   if(key!==matchKey)return;
   const data=await request('history');
   if(key!==matchKey)return;
   const entry=data?.items?.find(r=>r.sessionId===id&&r.stage==='end');
   if(!interrupted&&entry?.summary?.issues&&Object.keys(entry.summary.issues).length&&attempt<2)continue;
   if(entry?.summary||entry?.events?.some(e=>e.category==='game'&&e.stage==='end')||attempt===2){
    lastMatch=entry||{title:'Сеанс завершён',outcome:'error'};
    if(current==='history'&&entry){logData=data;render()}
    break;
   }
  }
 }catch{if(key===matchKey)lastMatch={title:'Проверь историю',outcome:'error'}}
 if(['home','mode'].includes(current))render();
}
function summaryDetails(s){
 if(!s)return '';
 const rows=Object.entries(actionNames).map(([key,title])=>{
  const issue=s.issues?.[key],a=s.actions?.[key],r=s.returned?.[key];
  if(!issue&&!a&&!r)return '';
  return line(title,[...new Set([a,issue||r].filter(Boolean))].join(' '),issue?badge('Проверь','warn'):
    s.skipped?.includes(key)?badge('Не полностью','warn'):'');
 }).join('');
 const keep='После выхода настройки видеокарты и FPS остаются. Закрытые программы не запускаются заново.';
 return section('Итог сеанса',rows+'<p class="sub">'+esc(keep)+'</p>');
}
