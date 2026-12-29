const fs=require('fs'), vm=require('vm');
const code=fs.readFileSync('../Sincronizar_Apps_Script.gs','utf8');
const ZONA='America/El_Salvador';
function fmt(d,tz,p){ // minimal formatDate
  const parts=new Intl.DateTimeFormat('en-US',{timeZone:tz,hourCycle:'h23',year:'numeric',month:'2-digit',day:'2-digit',hour:'numeric',minute:'2-digit'}).formatToParts(d).reduce((o,x)=>(o[x.type]=x.value,o),{});
  const H=+parts.hour, h12=H%12||12;
  return p.replace('yyyy',parts.year).replace('MM',parts.month).replace('dd',parts.day).replace('H:mm',H+':'+parts.minute).replace('h:mm a',h12+':'+parts.minute+' '+(H<12?'AM':'PM'));
}
function mk(){
 const N=999, cells=Array.from({length:N},()=>Array(14).fill(''));
 let writes=0, calls=[], tz=ZONA;
 const props={HOJA_TOKEN:'tok'};
 const sheet={
  getRange(r,c,nr=1,nc=1){return{
   getValues(){return cells.slice(r-2,r-2+nr).map(row=>row.slice(c-1,c-1+nc).map((x,k)=>{const col=c-1+k;if((col==2||col==3)&&x!==''&&typeof x!=='string')return new Date(1899,11,30,3,3);return x;}))},
   getDisplayValues(){return cells.slice(r-2,r-2+nr).map(row=>row.slice(c-1,c-1+nc).map((x,k)=>{const col=c-1+k;if((col==2||col==3)&&x!==''&&typeof x!=='string'){const m=Math.round(x*1440),H=Math.floor(m/60),mi=m%60;return (H%12||12)+':'+String(mi).padStart(2,'0')+' '+(H<12?'AM':'PM');}return String(x)}))},
   setValue(x){writes++;cells[r-2][c-1]=x}, setValues(a){writes++;a.forEach((row,i)=>row.forEach((x,j)=>cells[r-2+i][c-1+j]=x))}, setNote(){}, getFormula(){return g.__formula||''}, setFormula(f){g.__formula=f;g.__formulaSet=(g.__formulaSet||0)+1}, copyTo(){g.__copied=(g.__copied||0)+1}
  }}, getMaxRows(){return 1000}, setColumnWidth(c,w){g.__width=[c,w]}};
 const g={
  Utilities:{formatDate:fmt,parseDate:(s,z,p)=>{const [y,m,d]=s.split('-').map(Number);return new Date(Date.UTC(y,m-1,d,6,0,0))},getUuid:()=>'x'},
  SpreadsheetApp:{CopyPasteType:{PASTE_FORMULA:1},getActive:()=>({getSpreadsheetTimeZone:()=>tz,setSpreadsheetTimeZone:t=>tz=t,getSheetByName:()=>sheet,toast:(m)=>g.__toast=m}),getUi:()=>({})},
  LockService:{getScriptLock:()=>({tryLock:()=>true,releaseLock(){}})},
  PropertiesService:{getScriptProperties:()=>({getProperty:k=>props[k],setProperty:(k,v)=>props[k]=v})},
  UrlFetchApp:{fetch:(u,o)=>{const body=JSON.parse(o.payload);calls.push(body);const r=g.__server(body);return{getResponseCode:()=>200,getContentText:()=>JSON.stringify(r)}}},
  ScriptApp:{}, HtmlService:{}, Date, Math, JSON, Number, String, Object, Intl, console, Error
 };
 vm.createContext(g); vm.runInContext(code,g);
 return {g,cells,calls,writes:()=>writes,resetWrites:()=>writes=0};
}
module.exports={mk,fmt};
