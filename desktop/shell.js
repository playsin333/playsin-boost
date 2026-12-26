const guides=JSON.parse(document.getElementById('catalog').textContent);
let current='';
const pages={
 home:'Обзор',pc:'Мой ПК',presets:'Windows',manual:'Ручная настройка',memory:'Память и диск',background:'Фон и приложения',graphics:'Игры и устройства',system:'Служебные параметры',plan:'План настройки',result:'Результат',library:'Мои игры',game:'Профиль игры',mode:'Игровой режим','mode-options':'Параметры режима',history:'История',rollback:'Откат',selfcheck:'Диагностика',after:'Отчёт после входа',checker:'Tweak Check',guides:'Программы и гайды'
};
guides.forEach((g,i)=>pages['guide-'+i]=g.name);
Object.assign(pages,{updates:'Обновление BOOST','tools-update':'Служебные скрипты',about:'О приложении',exit:'Выход'});
const icons={
 plus:'<path d="M5 12h14M12 5v14"/>',
 arrow:'<path d="M4 12h16m-7-7 7 7-7 7"/>',
 play:'<path d="M6 4v16l13-8z"/>',
 stop:'<rect x="5" y="5" width="14" height="14" rx="2"/>',
 refresh:'<path d="M20 3v6h-6M4 21v-6h6M4 10a8 8 0 0 1 16-1M4 15a8 8 0 0 0 16-1"/>',
 undo:'<path d="M3 11 8 6M3 11l5 5M3 11h11a6 6 0 0 1 6 6"/>',
 warn:'<path d="M12 3 2 21h20L12 3zm0 6v5m0 3v.1"/>',
 motion:'<path d="M3 6h13a2 2 0 1 0-2-2M2 12h18a2 2 0 1 1-2 2M5 18h6a2 2 0 1 1-2 2"/>',
 search:'<circle cx="10" cy="10" r="7"/><path d="m15 15 6 6"/>',
 exit:'<path d="M10 3H4v18h6m-2-9h13m-5-5 5 5-5 5"/>',
 time:'<circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/>',
 chip:'<rect x="5" y="5" width="14" height="14" rx="2"/><path d="M9 9h6v6H9zM9 2v3m6-3v3M9 19v3m6-3v3M2 9h3m-3 6h3m14-6h3m-3 6h3"/>',
 drive:'<path d="M3 13 6 4h12l3 9v6H3z M3 13h18m-4 3h.1M7 16h.1"/>',
 save:'<path d="m4 12 5 5L20 6"/>',
 shield:'<path d="M12 2 3 6v5q1 7 9 11 8-4 9-11V6z M8 12l3 3 5-6"/>',
 home:'<path d="m2.8 10.5 8-7a1.8 1.8 0 0 1 2.4 0l8 7M5 9v10.5a1 1 0 0 0 1 1h3.5v-6.8h5v6.8H18a1 1 0 0 0 1-1V9"/>',
 pc:'<rect x="2.5" y="4" width="19" height="13" rx="2"/><path d="M12 17v3.5M8 20.5h8"/>',
 presets:'<path d="M3 7h4m5 0h9M3 17h10m5 0h3"/><circle cx="9.5" cy="7" r="2.5"/><circle cx="15.5" cy="17" r="2.5"/>',
 library:'<path d="M7.5 6.4h9c2.2 0 3.4 1.6 4 4.5l1 5.1c.6 3.3-1.7 4.6-3.8 2.5l-2.3-2.3H8.6l-2.3 2.3c-2.1 2.1-4.4.8-3.8-2.5l1-5.1c.6-2.9 1.8-4.5 4-4.5Z"/><path d="M5.7 11.2h4.4M7.9 9v4.4"/><circle cx="15.4" cy="12" r=".9" fill="currentColor" stroke="none"/><circle cx="18" cy="10" r=".9" fill="currentColor" stroke="none"/>',
 mode:'<path d="m13.9 2.7-10 11.1h6.8l-.8 7.5 10.2-12h-7.2l1-6.6Z"/>',
 history:'<path d="M3.2 10a8.8 8.8 0 1 1 1.4 7.3M3 4.5V10h5.5M12 7v5.3l3.5 2"/>',
 selfcheck:'<path d="M2.3 12h4.3l2.8-7.3 4.7 14.6 3.2-9.1 1 1.8h3.4"/>',
 guides:'<path d="M12 6c-2.7-2-5.6-2.5-9-1.7v14.4c3.4-.8 6.3-.3 9 1.5 2.7-1.8 5.6-2.3 9-1.5V4.3c-3.4-.8-6.3-.3-9 1.7Zm0 0v14.2"/>',
 updates:'<path d="M12 3v11.5m-4.4-4.4 4.4 4.4 4.4-4.4M4 15v4a1.5 1.5 0 0 0 1.5 1.5h13A1.5 1.5 0 0 0 20 19v-4"/>',
 about:'<circle cx="12" cy="7.5" r="3.7"/><path d="M4.6 20c0-3.6 3.1-6.2 7.4-6.2s7.4 2.6 7.4 6.2"/>',
 menu:'<path d="M3.5 6.5h17M3.5 12h17M3.5 17.5h17"/>',
 close:'<path d="m5.5 5.5 13 13m0-13-13 13"/>',
 next:'<path d="m9 5.5 6.5 6.5L9 18.5"/>',
 back:'<path d="M20 12H4m6.5-6.5L4 12l6.5 6.5"/>',
 external:'<path d="M6 18 18 6M7.5 6H18v10.5"/>'
};
function icon(name){
 return '<svg class="icon" viewBox="0 0 24 24" aria-hidden="true" focusable="false">'+icons[name]+'</svg>';
}
const $=s=>document.querySelector(s);
const esc=v=>String(v).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const link=(id,label,primary=false)=>'<a class="'+(primary?'solid':'btn')+'" href="#'+id+'">'+esc(label)+'</a>';
const actions=(...items)=>'<div class="actions">'+items.join('')+'</div>';
const line=(title,desc,end='')=>'<div class="row"><div><h3>'+esc(title)+'</h3>'+(desc?'<p class="sub">'+esc(desc)+'</p>':'')+'</div>'+end+'</div>';
const rowlink=(id,title,desc)=>'<a class="linkrow" href="#'+id+'"><div><h3>'+esc(title)+'</h3><p class="sub">'+esc(desc)+'</p></div><span class="tail">'+icon('next')+'</span></a>';
const section=(title,html)=>'<section class="section"><h2>'+esc(title)+'</h2>'+html+'</section>';
const stats=items=>'<div class="stats">'+items.map(([label,value])=>'<div class="metric"><small>'+esc(label)+'</small><strong>'+esc(value)+'</strong></div>').join('')+'</div>';
const tag=t=>'<span class="tag">'+esc(t)+'</span>';
const head=(title,desc='',right='')=>'<div class="headline"><div><h1>'+esc(title)+'</h1>'+(desc?'<p class="sub">'+esc(desc)+'</p>':'')+'</div>'+right+'</div>';
const two=(a,b)=>'<div class="two">'+a+b+'</div>';
const note=t=>'<div class="log">'+esc(t)+'</div>';
const sw=(type,id,label,desc,on,off=false)=>'<label class="choice"><input type="checkbox" data-'+type+'="'+esc(id)+'"'+(on?' checked':'')+(off?' disabled':'')+'><span><h3>'+esc(label)+'</h3><span class="sub">'+esc(desc)+'</span></span></label>';
const opt=(v,label,chosen)=>'<option value="'+esc(v)+'"'+(chosen?' selected':'')+'>'+esc(label)+'</option>';
function anchorExternal(url,txt){return '<a class="btn" href="'+esc(url)+'" target="_blank" rel="noreferrer">'+esc(txt)+icon('external')+'</a>'}
const groups=[
 ['',['home','library','mode']],
 ['Система',['selfcheck','pc','presets','history']],
 ['Ещё',['guides','updates','about']]
];
const navLabels={guides:'Гайды',about:'О приложении',presets:'Windows',updates:'Обновления'};
const parents={game:'library','mode-options':'mode',rollback:'history',after:'selfcheck',checker:'selfcheck','tools-update':'updates',exit:'about'};
const navRoute=id=>id.startsWith('guide-')?'guides':['manual','memory','background','graphics','system','plan','result'].includes(id)?'presets':parents[id]||id;
const saved=(k,def='')=>{try{return localStorage.getItem('boost.'+k)??def}catch{return def}};
const remember=(k,value)=>{try{localStorage.setItem('boost.'+k,value)}catch{}};
const small=matchMedia('(max-width:680px)');
const quiet=matchMedia('(prefers-reduced-motion: reduce)');
let motion=saved('motion','yes')==='yes';

function setMenu(open){
 const b=$('.mobile-menu');
 b.setAttribute('aria-expanded',String(open));
 b.innerHTML=icon(open?'close':'menu');
 $('.side').classList.toggle('open',open);
}
function infoScreen(id){
 if(id==='guides'){
  return head('Гайды','Выбери инструмент, чтобы открыть инструкцию.')+
   '<div class="guide-grid">'+guides.map((g,i)=>rowlink('guide-'+i,g.name,g.purpose)).join('')+'</div>';
 }
 if(id.startsWith('guide-')){
  const g=guides[Number(id.slice(6))];
  const body=g.text.split(/\r?\n/).slice(4).map(s=>s.trim()).filter(Boolean).map(s=>
   s===s.toUpperCase()&&/[А-ЯЁ]/.test(s)?'<h2>'+esc(s.slice(0,1)+s.slice(1).toLowerCase())+'</h2>':'<p>'+esc(s)+'</p>').join('');
  return '<a class="back" href="#guides">'+icon('back')+'Гайды</a>'+head(g.name,g.purpose)+
    '<article class="article">'+body+'</article>'+actions(anchorExternal(g.url,'Сайт программы'),link('guides','Все гайды'));
 }
 if(id==='about')return head('О приложении','playsin boost · '+appVersion,link('updates','Обновления'))+
  section('Окно приложения',sw('pref','motion','Эффекты движения',quiet.matches?'Сейчас движение отключено в Windows.':'Переходы между экранами и движение пейзажа.',motion&&!quiet.matches,quiet.matches)+
  line('Работа в трее','Крестик скрывает окно. Чтобы закрыть Boost полностью, выбери «Выход».',link('exit','Выход')))+
  section('Связь с автором',actions(anchorExternal('https://t.me/playsin333tgk','Telegram'),anchorExternal('https://discord.gg/brMD3VYUAu','Discord'),anchorExternal('https://www.youtube.com/@plays1n','YouTube'),anchorExternal('https://github.com/playsin333/playsin-boost','GitHub')));
 throw new Error('Неизвестный экран '+id);
}

function render(){
 const hash=location.hash.slice(1),id=Object.hasOwn(pages,hash)?hash:'home',changed=current!==id;
 const stage=$('.stage'),pos=changed?0:stage.scrollTop;
  const lists=changed?[]:['.programs','.program-picks'].map(selector=>[selector,stage.querySelector(selector)?.scrollTop]);
 const old=document.activeElement, focus=stage.contains(old)?['local','auto','entry','filter','program','module','tune','tuneNumber','list','appName','tuneTab'].find(k=>old.dataset[k]!==undefined):null;
 const opened=changed?[]:[...stage.querySelectorAll('details[open]')].map(e=>e.dataset.detail).filter(Boolean);
 current=id;
 const active=navRoute(id);
 for(const a of document.querySelectorAll('#main-nav a')){
  const selected=a.hash==='#'+active;
  a.classList.toggle('active',selected);
  if(selected)a.setAttribute('aria-current',active===id?'page':'location');else a.removeAttribute('aria-current');
 }
 document.documentElement.classList.toggle('still',quiet.matches||!motion);
 const content=window.playsinDesktop.screen(id)??infoScreen(id);
 stage.dataset.page=id;
 stage.innerHTML='<div class="sheet'+(changed?' enter':'')+'">'+content+'</div>';
 window.playsinDesktop.afterRender(id);
 if(changed)stage.focus({preventScroll:true});
 else if(focus){
  const next=stage.querySelector('[data-'+focus.replace(/[A-Z]/g,m=>'-'+m.toLowerCase())+'="'+CSS.escape(old.dataset[focus])+'"]');
  if(next)next.focus({preventScroll:true});
 }
 for(const e of stage.querySelectorAll('details[data-detail]'))if(opened.includes(e.dataset.detail))e.open=true;
  for(const [selector,top] of lists){
   const list=stage.querySelector(selector);
   if(list&&top)list.scrollTop=top;
  }
 stage.scrollTop=pos;
 document.title=pages[id]+' — playsin boost';
}
function start(){
 $('#main-nav').innerHTML=groups.map(([label,ids])=>'<div class="navgroup">'+(label?'<small>'+label+'</small>':'')+ids.map(id=>
  '<a href="#'+id+'" title="'+pages[id]+'" aria-label="'+pages[id]+'">'+icon(id)+'<span>'+(navLabels[id]||pages[id])+(id==='mode'?'<em id="mode-label"></em>':'')+'</span></a>').join('')+'</div>').join('');
 const toggle=$('.mobile-menu');
 setMenu(false);
 toggle.addEventListener('click',e=>{
  // Replacing the icon detaches the clicked path before the document handler.
  e.stopPropagation();
  setMenu(toggle.getAttribute('aria-expanded')!=='true');
 });
 document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&toggle.getAttribute('aria-expanded')==='true'){setMenu(false);toggle.focus()}
 });
 document.addEventListener('click',e=>{
  if(toggle.getAttribute('aria-expanded')==='true'&&(e.target.closest('.side a')||!e.target.closest('.side')))setMenu(false);
 });
 document.addEventListener('change',e=>{
  if(e.target.dataset.pref==='motion'){
   motion=e.target.checked;remember('motion',motion?'yes':'no');
   document.documentElement.classList.toggle('still',!motion||quiet.matches);
  }
 });
 small.addEventListener('change',()=>setMenu(false));
 quiet.addEventListener('change',render);
 window.addEventListener('hashchange',()=>{setMenu(false);render()});
 render();
}
