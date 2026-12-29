// Settings and devices are loaded only on their own pages. Switching tabs
// preserves the draft. Every write carries the value seen before editing.
const switches=[[0,'Выкл.'],[1,'Вкл.']];
const fields={
 gameMode:['general','Игровой режим Windows','Даёт приоритет игре. При записи и трансляции проверь, хватает ли ресурсов другим программам.',switches,1],
 capture:['general','Фоновая запись Xbox','Позволяет сохранить недавний момент. Отключение разгружает фон, но клипы за прошедшее время станут недоступны.',switches],
 extensions:['general','Скрывать расширения файлов','При отключении видно полное имя файла. В Проводнике названия станут длиннее.',switches,0],
 suggestions:['general','Подсказки в Проводнике','Показывает уведомления поставщиков синхронизации. При отключении можно пропустить их советы.',switches],
 welcome:['general','Приветствие после обновлений','Показывает новые возможности Windows. При отключении подсказки о новинках могут не появиться.',switches],
 animations:['effects','Анимации Windows','Убирает часть переходов в приложениях, которые учитывают эту настройку. Смена состояния будет резче.',switches],
 minimize:['effects','Анимация окон','Сглаживает сворачивание и восстановление. Без анимации окна меняют размер сразу.',switches],
 transparency:['effects','Прозрачность','Сплошной фон может облегчить чтение. Меню и панели потеряют эффект стекла.',switches],
 taskbar:['effects','Анимации панели задач','Отключение упрощает переходы. Эффект зависит от версии Проводника.',switches],
 fadeMenus:['effects','Анимация меню','Классические меню открываются без переходов при отключении эффекта.',switches],
 drag:['effects','Содержимое окна при перемещении','Отключи для более лёгкой перерисовки. Вместо окна при перетаскивании будет видна рамка.',switches],
 thumbnails:['effects','Значки вместо эскизов','Упрощает просмотр больших папок с медиа. Превью изображений в Проводнике исчезнут.',switches],
 menuDelay:['input','Задержка подменю','Меньше пауза при наведении, но соседнее меню легче раскрыть случайно.',[[0,'Сразу'],[100,'100 мс'],[200,'200 мс'],[400,'400 мс'],[600,'600 мс']]],
 repeatDelay:['input','Задержка повтора клавиш','Время до первого повтора при удержании. Слишком короткая пауза мешает набору текста.',[[0,'Короткая'],[1,'Средняя'],[2,'Длинная'],[3,'Максимальная']]],
 repeatSpeed:['input','Скорость повтора клавиш','Чем выше значение, тем чаще повторяется символ. На скорость первого нажатия не влияет.',[[0,'0 · Медленно'],[8,'8'],[16,'16'],[24,'24'],[31,'31 · Быстро']]],
 nvBackground:['advanced','Фоновый FPS NVIDIA','Ограничивает частоту кадров в фоновых играх и 3D-приложениях. Снижает нагрузку после Alt+Tab, но захват свёрнутой игры может стать менее плавным. Значения от 20 до 200 FPS или 0, чтобы снять лимит.',[[0,'Без лимита'],[20,'20 FPS'],[30,'30 FPS'],[40,'40 FPS'],[60,'60 FPS'],[90,'90 FPS'],[120,'120 FPS'],[144,'144 FPS'],[200,'200 FPS']]],
 boost:['advanced','CPU Boost','Повышает частоту при нагрузке. Более агрессивные режимы могут увеличить нагрев и шум. Эффект зависит от процессора.',[[0,'Выключен'],[1,'Включён'],[2,'Агрессивный'],[3,'Эффективный'],[4,'Эффективный +'],[5,'До гарантированной частоты'],[6,'Эффективный до гарантии']]],
 minCpu:['advanced','Минимальное состояние CPU','Нижняя граница производительности в схеме питания. Высокий минимум может увеличить расход энергии в простое.',[0,5,10,25,50,75,100].map(v=>[v,v+'%'])],
 epp:['advanced','Баланс энергии процессора','Ближе к 0 — выше приоритет скорости. Ближе к 100 — больше экономия, возможен более медленный отклик.',[0,10,20,25,33,50,75,100].map(v=>[v,v+'%'])]
};
const tuneTabs={general:'Основные',effects:'Эффекты',input:'Ввод',advanced:'Расширенные',saved:'Возврат'};
let tuning=null,tuneError='',tuneBusy=false,tuneFeedback='',tuneTab='general',devices=null,devicesBusy=false,deviceError='';
const tuneDraft=new Map(),tuneInvalid=new Map();
const slot=item=>JSON.stringify([item.id,item.scope]);
const powerFields=['boost','minCpu','epp'];
function tuneTitle(d){
 const title=fields[d.id]?.[1]||d.id;
 if(!powerFields.includes(d.id)||!d.scope)return title;
 const item=tuning?.rows.find(r=>slot(r.item)===slot(d))?.item;
 return title+' · '+(item?.detail||d.scope.slice(0,8));
}
function planProblem(){
 if(tuneInvalid.size)return 'Проверь ввод во вкладке «Расширенные» или сбрось выбор. '+[...tuneInvalid.values()].map(d=>tuneTitle(d)+' · '+d.message).join(' ');
 if(tuneDraft.size>40)return 'За один раз можно изменить до 40 настроек. Раздели план на части.';
 const limit=tuning?.maxHardwareChanges;
 if(limit&&[...tuneDraft.values()].filter(d=>powerFields.includes(d.id)||d.id==='nvBackground').length>limit)
  return 'За один раз можно изменить до '+limit+' параметров питания и драйвера. Отмени часть выбора и верни оставшиеся параметры вторым шагом.';
 return '';
}
function discardTuning(){tuneDraft.clear();tuneInvalid.clear();tuneFeedback='';tuneError=''}
const isTunePage=()=>['presets','manual','memory','background','graphics','system','plan','result'].includes(current);
function tuneLabel(id,v){
 if(v==null)return 'Нет данных';
 if(v===-1)return 'По умолчанию';
 const label=fields[id]?.[3].find(x=>x[0]===v)?.[1];
 return label||v+({menuDelay:' мс',epp:'%',minCpu:'%',nvBackground:' FPS'}[id]||'');
}
function staleTune(row,change){
 return change&&((row.inactive&&!change.restore)||change.expected!==row.item.value||change.revision!==(row.backup?.revision||''));
}
function selectedTune(row,index){
 const {item:t,backup:b,inactive}=row,meta=fields[t.id],key=slot(t),d=tuneDraft.get(key);
 if(!meta)return '';
 const [group,title,desc,options,recommended]=meta;
 const stale=staleTune(row,d),invalid=tuneInvalid.get(key),unsupported=t.value==null,changed=b&&t.value!==b.last;
 const disabled=tuneBusy||unsupported||inactive;
 const enabled=disabled?' disabled':'';
 const value=d?d.target:t.value;
 const choices=options.filter(([v])=>t.id!=='boost'||!Array.isArray(tuning.cpu?.modes)||tuning.cpu.modes.includes(v));
 for(const candidate of [t.value,value])if(candidate!=null&&!choices.some(([k])=>k===candidate))choices.push([candidate,tuneLabel(t.id,candidate)]);
 let control=unsupported?'':inactive?tag(tuneLabel(t.id,t.value)):
  '<select data-tune="'+index+'" aria-label="'+title+'"'+enabled+'>'+choices.map(([v,name])=>opt(v,name,value===v)).join('')+'</select>';
 if(!disabled&&['nvBackground','minCpu','epp'].includes(t.id)){
  const fps=t.id==='nvBackground';
  const raw=invalid?invalid.raw:value===-1?'':value;
  control='<label class="compact-number"><input type="number" min="0" max="'+(fps?200:100)+'" step="1" data-tune-number="'+index+'" aria-label="'+title+'" placeholder="Авто" value="'+esc(raw)+'"'+(invalid?' aria-invalid="true"':'')+'><span>'+(fps?'FPS':'%')+'</span></label>';
 }
 const status=unsupported?badge('Не поддерживается','unknown'):invalid||stale?badge('Проверь значение','warn'):d?badge(d.restore?'К возврату':'В плане','ok'):
    b?.pending?badge('Проверь запись','warn'):changed?badge('Изменено извне','warn'):b?badge('Уже применено','ok'):
    recommended!==undefined?badge(t.value===recommended?'Уже настроено':'Рекомендуется '+tuneLabel(t.id,recommended).toLowerCase(),t.value===recommended?'ok':'info'):'';
 const extra=unsupported?t.error:t.detail;
 const baseline=b?'<div class="baseline">Исходно · '+esc(tuneLabel(t.id,b.original))+' · '+esc(clocks(b.at))+
    (changed?' · Текущее значение отличается от последней записи Boost. При возврате оно будет заменено.':'')+'</div>':'';
 const note=extra&&(group==='advanced'||unsupported||t.id==='capture')?'<div class="fine sub">'+esc(extra)+'</div>':'';
 return '<article class="tune-row'+(d?' planned':'')+'"><div><div class="tune-title"><h3>'+esc(title)+'</h3>'+status+'</div><p class="sub">'+esc(desc)+'</p>'+
   note+baseline+(d?'<p class="proposal">'+esc(tuneLabel(t.id,t.value))+' → '+esc(tuneLabel(t.id,d.target))+'</p>':'')+'</div>'+
   '<div class="tune-actions">'+control+
   (invalid?'<span role="alert" class="number-error">'+esc(invalid.message)+'</span>':'')+
   (d||invalid?'<button class="mini" data-undo-tune="'+index+'" '+(tuneBusy?'disabled':'')+'>Отменить выбор</button>':
    b&&!unsupported?'<button class="mini" data-reset-tune="'+index+'" '+(tuneBusy?'disabled':'')+'>'+icon('undo')+'Вернуть</button>':'')+
   '</div></article>';
}
function stageTune(index,target,restore=false,numberInput=null){
 const row=tuning.rows[index],t=row.item;
 if(tuneBusy||t.value===null||(row.inactive&&!restore))return;
 const key=slot(t);
 if(target===null&&numberInput){
  const message=t.id==='nvBackground'?'Укажи 0 или от 20 до 200 FPS.':'Укажи целое число от 0 до 100.';
  tuneInvalid.set(key,{id:t.id,scope:t.scope,raw:numberInput.value,message});
 }else tuneInvalid.delete(key);
 if(target===null||target===t.value&&!restore)tuneDraft.delete(key);
 else tuneDraft.set(key,{id:t.id,scope:t.scope,expected:t.value,revision:row.backup?.revision||'',target,restore});
 tuneFeedback='';tuneError='';
 if(!numberInput){render();return}
 syncUpdateOffer();
 // Keep the actual field mounted. Replacing it on blur consumes the first
 // click on Apply, and doing so while typing moves the caret.
 const article=numberInput.closest('.tune-row'),template=document.createElement('template');
 template.innerHTML=selectedTune(row,index);
 const updated=template.content.firstElementChild,actions=article.lastElementChild;
 article.className=updated.className;
 article.firstElementChild.replaceWith(updated.firstElementChild);
 for(const child of actions.querySelectorAll('button,.number-error'))child.remove();
 if(target===null)numberInput.setAttribute('aria-invalid','true');
 else numberInput.removeAttribute('aria-invalid');
 for(const child of updated.querySelectorAll('button,.number-error'))actions.append(child);
 const summary=$('.tune-summary'),open=summary.querySelector('details')?.open;
 summary.innerHTML=tuneSummary();
 if(open&&summary.querySelector('details'))summary.querySelector('details').open=true;
 $('.tune-notices').innerHTML=tuneNotices();
}
async function loadTuning(clear=false){
 if(tuneBusy)return;
 tuneBusy=true;tuneError='';
 if(clear)discardTuning();
 if(isTunePage())render();
 try{
  const snapshot=await request('tuneList');
  if(!Array.isArray(snapshot?.rows))throw new Error('Не удалось прочитать параметры Windows.');
  tuning=snapshot;
 }catch(e){tuneError=e.message;tuning=null}
 finally{tuneBusy=false;if(isTunePage())render();else refreshUpdateControls()}
}
function tuneConflict(){
 return [...tuneDraft].some(([key,d])=>{const row=tuning?.rows.find(r=>slot(r.item)===key);return !row||staleTune(row,d)});
}
async function saveTuning(){
 if(tuneBusy||!tuning||!tuneDraft.size||tuneConflict()||planProblem())return;
 tuneBusy=true;tuneError='';tuneFeedback='';render();
 try{
  const results=await request('tuneChange',{changes:[...tuneDraft.values()]});
  if(!results){tuneFeedback='Отменено. Выбор сохранён.';return}
  const ok=results.filter(r=>r.ok);
  for(const r of ok)tuneDraft.delete(slot(r));
  tuneFeedback='Применено · '+ok.length+' из '+results.length+'. Изменения Проводника могут потребовать повторного входа в Windows.';
  tuneError=results.filter(r=>!r.ok).map(r=>tuneTitle(r)+' · '+r.message).join('\n');
 }catch(e){tuneError=e.message}
 finally{
  const error=tuneError;
  tuneBusy=false;
  if(error||!tuneFeedback.startsWith('Отменено')){
   await loadTuning();
   tuneError=[error,tuneError].filter(Boolean).join('\n');
  }
  if(isTunePage())render();else refreshUpdateControls();
 }
}
function tuneSummary(){
 const problem=planProblem();
 const plan=tuneDraft.size||tuneInvalid.size?'<div class="savegroup">'+localBtn('apply-tuning','Применить · '+tuneDraft.size,true,tuneBusy||tuneConflict()||!!problem)+localBtn('discard-tuning','Сбросить выбор',false,tuneBusy)+
   (tuneDraft.size?'<details class="tune-plan" data-detail="plan"><summary>План изменений</summary>'+[...tuneDraft.values()].map(d=>{
    const policy=d.id==='capture'&&d.target===1?tuning?.rows.find(r=>r.item.id===d.id)?.item.detail:'';
    return '<p class="sub">'+esc((d.restore?'Вернуть · ':'')+tuneTitle(d)+' · '+tuneLabel(d.id,d.expected)+' → '+tuneLabel(d.id,d.target)+(policy?' · '+policy:''))+'</p>';
   }).join('')+'</details>':'')+(problem?'<span class="sub" role="status">'+esc(problem)+'</span>':'')+'</div>':'';
 const info=tuneTab==='saved'?'Здесь хранятся первые значения параметров, изменённых в этом окне. Общий откат BAT хранится отдельно.':
   tuneTab==='advanced'?'Питание меняется только от сети. Для изменения схемы или драйвера Windows может запросить подтверждение.':'Параметры текущего пользователя. Изменения Проводника могут потребовать повторного входа.';
 return plan||(tuning?'<p class="sub fine">'+info+'</p>':'');
}
function tuneNotices(){
 return alert(tuneError)+(tuneFeedback?'<p class="notice" role="status">'+esc(tuneFeedback)+'</p>':'')+
   (tuneConflict()?alert('Некоторые значения изменились или схема недоступна. Сбрось выбор и проверь данные заново.'):'');
}
function windowsScreen(){
 const intro=head('Windows','Выбери параметры и проверь изменения перед применением.',localBtn('refresh-tuning','Обновить',false,tuneBusy));
 const rows=tuning?.rows||[],count=rows.filter(r=>r.backup).length;
 const tabs='<div class="tabs tunes">'+Object.entries(tuneTabs).map(([k,v])=>'<button data-tune-tab="'+k+'" aria-pressed="'+(tuneTab===k)+'">'+v+(k==='saved'&&count?' · '+count:'')+'</button>').join('')+'</div>';
 const visible=rows.map((r,i)=>tuneTab==='saved'?r.backup&&selectedTune(r,i):!r.inactive&&fields[r.item.id]?.[0]===tuneTab&&selectedTune(r,i)).filter(Boolean).join('');
 const cpu=tuning?.cpu;
 const advisory=tuneTab==='advanced'?'<div class="cpu-advice">'+icon('chip')+'<div><h3>'+esc(cpu?.name||'Процессор')+'</h3><span class="sub">'+esc(cpu?.detail||'Изменения питания действуют от сети для текущей схемы.')+'</span></div></div>':'';
 return intro+tabs+'<div class="tune-notices">'+tuneNotices()+'</div>'+
   (tuning?advisory+'<section class="panel tune-panel">'+(visible||'<p class="empty">Пока нет настроек для возврата.</p>')+'</section>':
    tuneBusy?'<div class="running" role="status">Читаем текущие значения…</div>':'')+'<div class="tune-summary">'+tuneSummary()+'</div>'+
   '<details class="legacy" data-detail="tools"><summary>Модуль и инструменты Boost</summary>'+
   rowlink('mode-options','Игровой модуль','Установить или настроить программы и питание.')+
   '<div class="pack-tools">'+consoleTools()+'</div></details>';
}
function consoleTools(){
 return line('Консольные наборы','Массовая настройка Windows со своим планом и откатом.',actions(menu(1,'Готовые наборы'),menu(2,'Выбор блоков')))+
   line('Отчёт после входа','Однократная проверка сохранённых параметров.',menu(12,'Настроить'))+
   rowlink('history','История и общий откат','Проверить результат предыдущего запуска.')+needPack();
}
async function loadDevices(){
 if(devicesBusy)return;
 devicesBusy=true;deviceError='';
 try{devices=await request('devices');if(!devices)throw new Error('Данные экранов и видеокарт недоступны.')}
 catch(e){deviceError=e.message}
 finally{devicesBusy=false;if(current==='pc')render()}
}
function devicesPanel(){
 const info=devices;
 const bars={on:'Включён',off:'Выключен',unknown:'Нет данных',unsupported:'Неприменимо',indirect:'Косвенный признак'};
 const displays=(info?.displays||[]).map(m=>{
  const known=m.hz>1&&m.maxHz>1;
  const detail=[m.device,m.primary?'Основной экран':'',m.width&&m.height?m.width+' × '+m.height:'',
   known&&m.rates?.length?'Доступно '+m.rates.join(', ')+' Гц':''].filter(Boolean).join(' · ');
  return line(m.name||m.device,detail,known?badge(m.hz+' из '+m.maxHz+' Гц',m.maxHz-m.hz>=5?'warn':'ok'):tag(m.hz>1?m.hz+' Гц':'Нет данных'));
 }).join('');
 return alert(deviceError||info?.warnings?.join('\n'))+(!info?(devicesBusy?'<div class="running">Определяем экраны и видеокарты…</div>':''):
  section('Подключённые мониторы',(displays||note('Активные экраны не определены.'))+
   (displays?actions(localBtn('screen-settings','Открыть параметры экрана Windows')):''))+
  section('Resizable BAR',(info.bars||[]).map(g=>line(g.name,g.detail,badge(bars[g.state]||bars.unknown,g.state==='on'?'ok':'info'))).join('')||note('Нет информации о поддержке.'))+
  (info.cpu?.detail?section('Питание процессора',line(info.cpu.name,info.cpu.detail,mini('presets','Настроить'))):''));
}
document.addEventListener('click',e=>{
 if(e.target.closest('[data-open-saved]')){tuneTab='saved';return}
 const el=e.target.closest('[data-tune-tab],[data-undo-tune],[data-reset-tune]');
 if(!el||el.disabled)return;
 if(el.dataset.tuneTab){tuneTab=el.dataset.tuneTab;render();$('.stage').scrollTop=0;return}
 const undo=el.hasAttribute('data-undo-tune');
 const i=+(undo?el.dataset.undoTune:el.dataset.resetTune),row=tuning.rows[i];
 if(undo){tuneDraft.delete(slot(row.item));tuneInvalid.delete(slot(row.item));tuneError='';render()}
 else stageTune(i,row.backup.original,true);
});
document.addEventListener('change',e=>{
 const el=e.target;
 if(el.matches('[data-tune]')&&!el.disabled&&tuning)stageTune(+el.dataset.tune,Number(el.value));
});
document.addEventListener('input',e=>{
 const el=e.target;
 if(!el.matches('[data-tune-number]')||el.disabled||!tuning)return;
 const i=+el.dataset.tuneNumber,t=tuning.rows[i].item,v=el.valueAsNumber;
 const ok=Number.isInteger(v)&&v>=0&&v<=+el.max&&(t.id!=='nvBackground'||v===0||v>=20);
 stageTune(i,ok?v:null,false,el);
});
