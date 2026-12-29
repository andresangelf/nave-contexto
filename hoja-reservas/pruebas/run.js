const {mk}=require('./harness');
const assert=require('assert');
const d=(s)=>new Date(Date.UTC(...s.split('-').map((x,i)=>i==1?x-1:+x),6));
const iso=(s,h,m)=>{const [y,mo,da]=s.split('-').map(Number);return new Date(Date.UTC(y,mo-1,da,h+6,m)).toISOString()};
const fr=(h,m=0)=>(h*60+m)/1440;

// Escenario completo
let {g,cells,calls,writes,resetWrites}=mk();
g.__formula='=IF(A2="","",IF(AND(I2="Confirmada",COUNTIFS(x)>1),"⚠",""))';
// fila0: Hangar manual; fila1: faltan datos; fila2: rechazada (choque); fila3: vacía; fila4: reserva manual válida
cells[0]=[d('2027-01-12'),'Hangar',fr(9),fr(12),'',50,'Evento',' ','Confirmada','','','','',''];
cells[1]=[d('2027-01-13'),'Voyager',fr(9),'','',4,'',' ','Confirmada','','','','',''];
cells[2]=[d('2027-01-14'),'Eagle',fr(10),fr(11),'',2,'Ana','7777','Confirmada','','','','✗ choque',''];
cells[4]=[d('2027-01-15'),'Artemis',fr(14),fr(16),'',3,'Beto','7000','Confirmada','','','','',''];
let store={};
g.__server=(b)=>{
 if(b.accion==='reservar'){const id='id-'+Object.keys(store).length;store[id]={id,sala:b.datos.sala,inicio:iso(b.datos.fecha,Math.floor(b.datos.hora_inicio),(b.datos.hora_inicio%1)*60),fin:iso(b.datos.fecha,Math.floor(b.datos.hora_inicio+b.datos.horas+0.5),((b.datos.hora_inicio+b.datos.horas+0.5)%1)*60),personas:b.datos.personas,nombre:b.datos.nombre,telefono:b.datos.telefono,estado:'confirmada',origen:'equipo',total:30};return{ok:true,id,total:30}}
 if(b.accion==='cancelar'){store[b.datos.id].estado='cancelada';return{ok:true}}
 if(b.accion==='listar')return{ok:true,reservas:Object.values(store)};
};
// el agente tomó una reserva antes
store['ag-1']={id:'ag-1',sala:'Voyager',inicio:iso('2027-01-20',9,0),fin:iso('2027-01-20',11,30),personas:5,nombre:'Carla',telefono:'8000',estado:'confirmada',origen:'agente',total:40};
g.sincronizar();
console.log('toast',g.__toast);
// 1) filas con contenido no se pisan
assert.equal(cells[0][1],'Hangar'); assert.equal(cells[1][6],''); assert.equal(cells[1][12],'Faltan datos para guardar'); assert.equal(cells[2][6],'Ana'); assert.ok(cells[2][13]);
// agente cayó en la primera fila vacía de verdad (fila 3)
assert.equal(cells[3][6],'Carla'); assert.equal(cells[3][13],'ag-1');
// 2) fecha correcta (El Salvador) y horas exactas
assert.equal(require('./harness').fmt(cells[3][0],'America/El_Salvador','yyyy-MM-dd'),'2027-01-20');
assert.equal(Math.round(cells[3][2]*1440),540); assert.equal(Math.round(cells[3][3]*1440),690);
// manual válida subió y tomó fin con 30 min extra
assert.ok(cells[4][13].startsWith('id-')); assert.equal(Math.round(cells[4][3]*1440),16*60+30); assert.equal(cells[4][10],30); assert.ok(cells[4][12].startsWith('✓'));
assert.equal(cells[4][9],'equipo');
// Hangar marcado
assert.equal(cells[0][12],'Solo en la hoja (Hangar)');
// 3) sin cambios: segunda sincronización no escribe en bloque
resetWrites(); calls.length=0; g.sincronizar(); console.log('writes 2da vez',writes(),'calls',calls.length);
assert.equal(writes(),0);
// 4) edición de reserva guardada: se deshace y se avisa
cells[4][2]=fr(15); g.sincronizar();
assert.equal(Math.round(cells[4][2]*1440),14*60); assert.ok(cells[4][12].startsWith('⚠ Cambio no guardado'),cells[4][12]);
// cancelar desde la hoja
cells[4][8]='Cancelada'; g.sincronizar(); assert.equal(store[cells[4][13]].estado,'cancelada'); assert.ok(cells[4][12].startsWith('✓ Cancelada'),cells[4][12]);
// cancelación hecha en Supabase por el agente
store['ag-1'].estado='cancelada'; g.sincronizar(); assert.equal(cells[3][8],'Cancelada'); assert.ok(cells[3][12].startsWith('✓ Cancelada'));
// borrada en Supabase -> desaparece de la hoja
delete store['ag-1']; g.sincronizar(); assert.equal(cells[3][6],''); assert.equal(cells[3][13],'');
// vencida (>12 meses): se borra
cells[6]=[d('2025-06-01'),'Eagle',fr(9),fr(10),'',2,'Vieja','1','Confirmada','agente','','','✓','old-1'];
store['old-1']={id:'old-1',sala:'Eagle',inicio:iso('2025-06-01',9,0),fin:iso('2025-06-01',10,0),personas:2,nombre:'Vieja',telefono:'1',estado:'confirmada',origen:'agente',total:25};
g.sincronizar(); assert.equal(cells[6][6],'');
// no se duplica la reserva manual tras otra pasada
const n=Object.keys(store).length; g.sincronizar(); assert.equal(Object.keys(store).length,n);
// fallo del servidor al reservar: queda ✗ y no pisa nada
g.__server=(b)=>b.accion==='reservar'?{ok:false,motivo:'Esa sala ya está reservada en ese horario'}:{ok:true,reservas:Object.values(store)};
cells[8]=[d('2027-01-22'),'Eagle',fr(9),fr(10),'',2,'Dani','5','Confirmada','','','','',''];
g.sincronizar(); assert.equal(cells[8][12],'✗ No se guardó: esa sala ya está reservada en ese horario'); assert.equal(cells[8][13],'');
// teléfono sin '+' guardado como número: no es un cambio
store['tel-1']={id:'tel-1',sala:'Garage',inicio:iso('2027-02-03',9,0),fin:iso('2027-02-03',10,0),personas:3,nombre:'Eva',telefono:'+50371000000',estado:'confirmada',origen:'agente',total:30};
g.__server=(b)=>b.accion==='listar'?{ok:true,reservas:Object.values(store)}:{ok:true};
g.sincronizar();
const rt=cells.findIndex(r=>r[13]==='tel-1'); assert.ok(rt>=0);
cells[rt][7]=50371000000; // Sheets lo convirtió en número
g.sincronizar(); assert.ok(cells[rt][12].startsWith('✓'),cells[rt][12]); assert.equal(cells[rt][7],50371000000);
// hora que no se entiende: no se borra aunque la fila quede dentro de un bloque que se escribe
const rn=cells.findIndex((r,i)=>i>10&&r.every(x=>x===''));
cells[rn]=[d('2027-02-10'),'Eagle','9am',fr(10),'',2,'Fer','1','Confirmada','','','','',''];
store['ag-2']={id:'ag-2',sala:'Voyager',inicio:iso('2027-02-11',9,0),fin:iso('2027-02-11',10,0),personas:2,nombre:'Gus',telefono:'2',estado:'confirmada',origen:'agente',total:20};
// forzar que se escriba un bloque que incluya a la fila ilegible: cambia una reserva anterior
store['tel-1'].total=35;
g.sincronizar();
assert.equal(cells[rn][2],'9am'); assert.ok(cells[rn][12].startsWith('Hora no entendida'),cells[rn][12]);
assert.notEqual(cells.findIndex(r=>r[13]==='ag-2'),rn); // la fila con «9am» no se pisó
cells[rn][2]=fr(9); g.__server=(b)=>{if(b.accion==='reservar'){store['n-9']={id:'n-9',sala:'Eagle',inicio:iso('2027-02-10',9,0),fin:iso('2027-02-10',10,30),personas:2,nombre:'Fer',telefono:'1',estado:'confirmada',origen:'equipo',total:25};return{ok:true,id:'n-9',total:25}}return{ok:true,reservas:Object.values(store)}};
g.sincronizar(); assert.equal(cells[rn][13],'n-9');
// v3: Estado vacío = Confirmada, motivo claro, migración una sola vez
assert.deepEqual(g.__width,[9,120]); assert.equal(g.__formulaSet,1); assert.ok(g.__formula.includes('AND(OR(I2="Confirmada",I2="")'));
g.sincronizar(); assert.equal(g.__formulaSet,1);
const re=cells.findIndex((r,i)=>i>10&&r.every(x=>x===''));
cells[re]=[d('2027-11-10'),'Voyager',fr(10),fr(12),'',3,'PRUEBA Choque','','','equipo','','','',''];
g.__server=(b)=>b.accion==='reservar'?{ok:false,motivo:'ocupada'}:{ok:true,reservas:Object.values(store)};
g.sincronizar();
assert.equal(cells[re][8],'Confirmada'); assert.equal(cells[re][12],'✗ No se guardó: Voyager ya está reservada en ese horario');
console.log('TODO OK');
