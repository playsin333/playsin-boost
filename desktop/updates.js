// The same native flow handles a checked online release or a file picked by
// the user. Installation requires the identifier of the preview just shown.
let nextRelease=null,updateAction='',updateProblem='',updateNotice='';
const installingBoost=()=>updateAction==='install-update'||gameMode.phase==='updating-app';
// The banner lives outside the current page. A late reply must not replace
// the user's text field, selection, scroll position or active manual preview.
let startupOffer=false,manualLookup=false;
const onUpdatePage=()=>current==='updates'||current==='tools-update';
const updateBusy=()=>busy||modePending||moduleBusy||tuneBusy||scanning||findingGames;
async function checkAtStartup(){
 let release;
 try{release=await request('startupUpdate')}catch{return}
 if(manualLookup||!release?.token||!release.version||release.local)return;
 nextRelease=release;
 startupOffer=true;
 refreshUpdateControls();
}
function refreshUpdateControls(){
 if(onUpdatePage())render();
 else syncUpdateOffer();
}
function syncUpdateOffer(){
 const banner=$('.release-offer');
 banner.hidden=!startupOffer||!nextRelease||onUpdatePage()||installingBoost();
 if(banner.hidden)return;
 const issue=gameMode.phase==='loading'?'Проверяем состояние игрового режима…':
  gameMode.phase==='updating-module'?'Обновляем игровой модуль…':
  gameMode.phase==='error'?'Проверь состояние игрового режима перед обновлением.':
  updatesBlocked()?'Сначала заверши игровой сеанс и проверь возврат настроек.':
  pendingEdits().length?'Сохрани или сбрось изменения перед обновлением.':
  updateBusy()||updateAction?'Дождись завершения текущего действия.':'';
 const put=(selector,value)=>{
  const el=banner.querySelector(selector);
  if(el.textContent!==value)el.textContent=value;
 };
 put('h2','Доступен Boost '+nextRelease.version);
 const source=nextRelease.source==='raw.githubusercontent.com'?'GitHub':nextRelease.source;
 put('.sub','После обновления Boost перезапустится. Источник — '+source+'.');
 banner.querySelector('.sub').title=nextRelease.source;
 put('.release-issue',issue||updateProblem);
 banner.querySelector('.release-issue').hidden=!issue&&!updateProblem;
 banner.querySelector('[data-local=accept-update]').disabled=!!issue;
}
function pendingEdits(){
 const links=[];
 if(drafts.size)links.push(link('library','Черновики игр'));
 if(moduleTouched)links.push(link('mode-options','Параметры режима'));
 if(tuneDraft.size||tuneInvalid.size)links.push(link('presets','Настройки Windows'));
 return links;
}
function moduleProgress(){
 const m=gameMode;
 if(!m.moduleMessage)return '';
 const retry=['cancelled','failed'].includes(m.moduleUpdate);
 const label=m.moduleUpdate==='cancelled'?'Продолжить обновление':'Повторить обновление';
 const blocked=!!updateAction||updateBusy()||updatesBlocked();
 return '<div class="module-progress" role="status">'+
  (retry?alert(m.moduleMessage)+actions(localBtn('retry-module',label,true,blocked),
   m.moduleUpdate==='failed'&&current!=='selfcheck'?link('selfcheck','Диагностика'):''):note(m.moduleMessage))+'</div>';
}
function updateSummary(){
 const m=gameMode;
 if(m.moduleMessage)return moduleProgress();
 if(m.appUpdated)return note('Boost обновлён до '+appVersion+'.');
 return '';
}
function updatesPage(){
 const m=gameMode,version=m.options?.version,edits=pendingEdits();
 const blocked=updatesBlocked()||!!updateAction||updateBusy();
 const checking=updateAction==='check-update',choosing=updateAction==='choose-update';
 const preparing=installingBoost(),syncing=m.phase==='updating-module';
 const intro=head('Обновления','Приложение '+appVersion+(version?'   /   Игровой модуль '+version:''));
 const description=version?'Установленный игровой модуль обновится вместе с Boost. Windows может запросить разрешение.':
  'Если игровой модуль не установлен, Boost не будет его добавлять.';
 const versionLine=version?'Игровой модуль · '+version:m.phase==='missing'?'Игровой модуль не установлен':'Игровой модуль';
 const next=nextRelease;
 return intro+
  (packInfo?.folder?'<p class="sub folder">'+esc(packInfo.folder)+'</p>':'')+
  (preparing?'<div role="status" class="running">Проверяем файлы и готовим перезапуск Boost…</div>':
   (updatesBlocked()&&!syncing?(m.phase==='loading'?note('Проверяем состояние игрового режима…'):
    alert('Сначала заверши игровой сеанс и проверь возврат временных настроек.')+actions(link('mode','Игровой режим'))):'')+
   (next?section('Доступен Boost '+next.version,
    line(next.local?'Выбранный архив':'Источник обновления',next.source)+
    note('Boost сохранит старую папку и настройки. Если запись рядом с программой запрещена, новая версия откроется из папки пользователя. '+description)+
    (next.local?note('Устанавливай только архив, которому доверяешь.'):'')+
    (edits.length?alert('Перед перезапуском сохрани или сбрось изменения.')+actions(...edits):'')+
    actions(localBtn('install-update','Обновить и перезапустить',true,blocked||!!edits.length),
     localBtn('cancel-update','Отмена',false,!!updateAction))):
    section('Обновить Boost',
     line('Онлайн-обновление','Проверить версию без установки.',localBtn('check-update',checking?'Проверяем…':'Проверить',true,blocked))+
     line('Обновить из файла','Выбери скачанный ZIP. Интернет не нужен.',localBtn('choose-update',choosing?'Проверяем…':'Выбрать ZIP',false,blocked))))+
   alert(updateProblem)+(updateNotice?'<p role="status" class="notice">'+esc(updateNotice)+'</p>':'')+
   section(versionLine,moduleProgress()||note(version&&version===appVersion?'Модуль соответствует версии Boost. Следующее обновление будет общим.':description))+
   (packInfo?.state==='mismatch'?note(packInfo.detail+' Обновление из этого окна доступно.'):''));
}
async function updateCommand(action){
 if(action==='cancel-update'){
  if(installingBoost())return;
  nextRelease=null;startupOffer=false;updateProblem=updateNotice='';
  refreshUpdateControls();
  return;
 }
 if(updateAction||updatesBlocked()||updateBusy())return;
 if(action==='install-update'&&(!nextRelease||pendingEdits().length))return;
 if(action==='choose-update'||action==='check-update')manualLookup=true;
 updateAction=action;updateProblem=updateNotice='';render();
 try{
  if(action==='retry-module'){
   updateMode(await request('syncModule'));
   if(!moduleTouched&&moduleInfo)await getOptions(true);
  }else if(action==='install-update'){
   await request('installUpdate',{token:nextRelease.token});
  }else{
   const result=await request(action==='check-update'?'checkUpdate':'chooseUpdate');
   if(result?.current)updateNotice='Установлена последняя версия Boost · '+appVersion+'.';
   else if(result&&!result.cancelled)nextRelease=result;
  }
 }catch(e){
  if(action==='retry-module')notice=e.message;
  else updateProblem=e.message;
 }finally{updateAction='';if(action==='install-update')render();else refresh()}
}
