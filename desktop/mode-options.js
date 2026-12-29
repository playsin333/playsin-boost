let moduleInfo=null,moduleDraft=null,moduleBusy=false,moduleProblem='',moduleMessage='',moduleTouched=false;
const sameField=(a,b)=>Array.isArray(a)&&Array.isArray(b)?a.length===b.length&&a.every(p=>b.includes(p)):a===b;
function newOptions(info){
 const o=info.state.options;
 return {revision:info.revision,programs:o?.programs?.slice()||[],ecoPrograms:o?.ecoPrograms?.slice()||[],
  force:!!o?.force,purge:!!o?.purge,downloads:o?.downloads?10:0,preparePower:false};
}
function hasName(list,name){return list.some(n=>n.toLowerCase()===name.toLowerCase())}
function omitName(list,name){return list.filter(n=>n.toLowerCase()!==name.toLowerCase())}
async function getOptions(force=false){
 if(moduleBusy||(!force&&moduleInfo))return;
 moduleBusy=true;moduleProblem='';moduleMessage='';syncUpdateOffer();
 try{
  const info=await request('modeSettings');
  if(!info?.state||!Array.isArray(info.choices))throw new Error('Не удалось прочитать параметры модуля.');
  moduleInfo=info;
  moduleDraft=newOptions(info);moduleTouched=false;
 }catch(e){moduleProblem=e.message}
 finally{
  moduleBusy=false;
  refreshUpdateControls();
  if(current==='mode-options')render();
  if(current==='game'&&live&&draft().enabled){
   if(document.activeElement?.matches('#local-fps,#local-gpu'))modeDeferred=true;
   else render();
  }
 }
}
async function saveOptions(){
 if(!moduleDraft||moduleBusy||!pack)return;
 moduleBusy=true;moduleProblem='';moduleMessage='';render();
 try{
  const result=await request('saveModeSettings',moduleDraft);
  if(!result){moduleMessage='Отменено. Введённые параметры сохранены в окне.';return}
  moduleInfo=result;moduleDraft=newOptions(result);moduleTouched=false;
  moduleMessage='Параметры модуля сохранены.';gameMode=result.state;
 }catch(e){moduleProblem=e.message}
 finally{moduleBusy=false;footer();refresh()}
}
function optionsScreen(){
 const intro=head('Параметры режима','Общие действия при запуске. Для каждой игры можно выбрать свой набор.',localBtn('refresh-options','Обновить',false,moduleBusy||moduleTouched));
 if(!moduleInfo)return intro+alert(moduleProblem)+(moduleBusy?'<div class="running">Читаем настройки…</div>':repairControl())+actions(link('mode','Назад'))+needPack();
 const info=moduleInfo,d=moduleDraft,o=info.state.options,blocked=updatesBlocked();
 const locked=moduleBusy||modePending||!pack||blocked||!info.revision;
 const noLimit=info.downloadsSupported===false,noPurge=info.purgeSupported===false;
 const incompatible=(noLimit&&d.downloads>0)||(noPurge&&d.purge)||(!info.ecoSupported&&d.ecoPrograms.length>0);
 const programs=info.choices.map((p,i)=>{
  const value=hasName(d.programs,p.name)?'close':hasName(d.ecoPrograms,p.name)?'eco':'leave';
  return '<label class="app-choice"><span>'+esc(p.name)+(p.running?'<span class="running-dot" title="Запущено" aria-label="Запущено"></span>':'')+'</span><select data-program="'+i+'" aria-label="'+esc(p.name)+'" '+(locked?'disabled':'')+'>'+
   opt('leave','Оставить',value==='leave')+(p.close?opt('close','Закрыть',value==='close'):'')+(p.eco&&(info.ecoSupported||value==='eco')?opt('eco','EcoQoS',value==='eco'):'')+'</select></label>';
 }).join('');
 const power=o?.power?line('Игровое питание','Схема подготовлена. Работает от сети, при завершении вернётся прежнее питание.',tag('Готово')):
   sw('module','preparePower','Подготовить игровое питание','Отдельная схема от сети. Возможны нагрев и шум. Текущая схема останется активной до игры.',d.preparePower,locked);
 return '<a class="back" href="#mode">'+icon('back')+'Игровой режим</a>'+intro+
   alert(moduleProblem||info.warning)+(moduleMessage?'<p role="status" class="notice">'+esc(moduleMessage)+'</p>':'')+
   (blocked?note('Заверши сеанс и проверь восстановление перед настройкой.'):'')+needPack()+
   (incompatible?note('Перед сохранением выключи неподдерживаемые параметры и убери EcoQoS, если он недоступен.'):'')+
   '<div class="two options-grid">'+section('На время игры',power+
    sw('module','downloads','Лимит загрузок Windows',noLimit?'Не поддерживается в этой конфигурации Windows.':'До 10% для Delivery Optimization. Обновления могут скачиваться дольше. Другие программы сохранят скорость.',d.downloads>0,locked||(noLimit&&!d.downloads))+
    sw('module','purge','Освобождать резервную память',noPurge?'Не поддерживается. Доступно при подтверждённом объёме ОЗУ до 16 ГБ.':'Только при нехватке на ПК с ОЗУ до 16 ГБ. Очистка кэша может вызвать повторное чтение с диска.',d.purge,locked||(noPurge&&!d.purge))+
    sw('module','force','Принудительное закрытие','Только при включении вручную. Несохранённые данные могут пропасть. Автопрофили запрашивают штатный выход.',d.force,locked||!d.programs.length))+
    section('Программы','<p class="sub">'+(info.ecoSupported?'EcoQoS переводит фоновые программы в экономичный режим. Они могут работать медленнее.':'EcoQoS не поддерживается. Нужна совместимая Windows 11.')+' Закрытые программы не откроются сами.</p>'+
     '<div class="programs">'+(programs||note('Нет подходящих программ.'))+'</div>')+'</div>'+
   '<div class="savegroup">'+localBtn('save-options',moduleBusy?'Подожди…':!o?'Установить и сохранить':!info.state.supportsLists?'Обновить и сохранить':'Сохранить',true,locked||incompatible||!!(o&&info.state.supportsLists&&!moduleTouched))+
    localBtn('reset-options','Сбросить ввод',false,moduleBusy||!moduleTouched)+'<span class="sub">Служебные скрипты и задачи · потребуется подтверждение Windows</span></div>'+
   section('Проверка игрового модуля','<p class="sub">Проверить служебные файлы и задания, сохранив параметры Windows. Boost покажет список действий до записи.</p>'+repairControl());
}
function profilePrograms(d,opts,blocked){
 const info=moduleInfo,custom=d.closePrograms!=null,available=info?.choices.filter(p=>p.close)||[];
 const selected=custom?d.closePrograms:(opts?.programs||[]);
 const eco=opts?.ecoPrograms||[];
 const browser=n=>/^(chrome|msedge|firefox|brave|opera|vivaldi|yandex)$/i.test(n);
 const effective=eco.filter(n=>!(d.keepBrowsers&&browser(n))&&!(d.close&&hasName(selected,n)));
 return sw('auto','close','Попросить программы закрыться',d.close?(selected.join(', ')||(custom?'Выбери программы ниже.':'Общий список пуст. Нажми «Для этой игры» и выбери программы.')):'Штатное закрытие без повторного запуска.',d.close,blocked)+
 (d.close?'<div class="profile-programs">'+
   '<div class="tabs"><button data-list="shared" aria-pressed="'+!custom+'" '+(blocked?'disabled':'')+'>Общий список</button>'+
   '<button data-list="own" aria-pressed="'+custom+'" '+(blocked?'disabled':'')+'>Для этой игры</button></div>'+
   (custom?'<div class="program-picks">'+available.map(p=>'<button data-app-name="'+esc(p.name)+'" aria-pressed="'+hasName(selected,p.name)+'" '+(blocked?'disabled':'')+'>'+esc(p.name)+'</button>').join('')+'</div>':'')+
   (moduleProblem?alert(moduleProblem)+actions(localBtn('refresh-options','Повторить',false,moduleBusy)):'')+
   (custom&&!selected.length&&!moduleBusy?'<p class="sub">Выбери хотя бы одну программу.</p>':'')+'</div>':'')+
 sw('auto','eco','Экономичный фон · EcoQoS',effective.length?'Временно замедлить '+effective.join(', ')+'. Закрытие имеет приоритет.':
  eco.length?'После исключений подходящих программ нет.':'Сначала выбери программы в параметрах режима.',d.eco,blocked||(!d.eco&&(!eco.length||!info?.ecoSupported)))+
 (d.eco&&(eco.some(browser)||d.keepBrowsers)?sw('auto','keepBrowsers','Не замедлять браузеры','Для трансляций, музыки или звонка в браузере во время этой игры.',d.keepBrowsers,blocked):'');
}
document.addEventListener('change',e=>{
 const el=e.target;
 if(moduleBusy||!moduleDraft||el.disabled||current!=='mode-options')return;
 const d=moduleDraft,key=el.dataset.module;
 if(key)d[key]=key==='downloads'?(el.checked?10:0):el.checked;
 else if(el.hasAttribute('data-program')){
  const p=moduleInfo.choices[+el.dataset.program];
  d.programs=omitName(d.programs,p.name);d.ecoPrograms=omitName(d.ecoPrograms,p.name);
  if(el.value==='close')d.programs.push(p.name);
  if(el.value==='eco')d.ecoPrograms.push(p.name);
  if(!d.programs.length)d.force=false;
 }else return;
 moduleTouched=true;moduleMessage='';moduleProblem='';render();
});
document.addEventListener('click',e=>{
 const el=e.target.closest('[data-list],[data-app-name]');
 if(!el||busy||!live||current!=='game'||el.disabled)return;
 const d=draft(),name=el.dataset.appName;
 if(name){
  const list=d.closePrograms||[];
  d.closePrograms=hasName(list,name)?omitName(list,name):[...list,name];
 }else if(el.dataset.list==='own')d.closePrograms=d.closePrograms??[...(gameMode.options?.programs||[])];
 else d.closePrograms=null;
 setField('closePrograms',d);
 render();
});
