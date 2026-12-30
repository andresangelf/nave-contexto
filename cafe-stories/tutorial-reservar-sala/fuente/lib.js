const {chromium}=require('playwright');
exports.open=async(dsf=2)=>{const b=await chromium.launch();const c=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:dsf,isMobile:true,hasTouch:true,locale:'es-SV',timezoneId:'America/El_Salvador',colorScheme:'light'});
const S='2027-01-05T16:00:00.000Z',E='2027-01-05T18:00:00.000Z';
// Nada que no sea GET sale de esta máquina: apartar y confirmar se responden aquí.
await c.route('**/*',async r=>{const q=r.request(),u=q.url();
 if(q.method()!=='GET'&&q.method()!=='HEAD'){
  if(u.includes('/hold-slot'))return r.fulfill({status:201,json:{holdToken:'demo_tutorial_000000000000000000',spaceId:'ctl5',spaceName:'Sala Voyager',bookingReference:'NV4821',startTime:S,endTime:E,rentalAmount:40,expiresAt:new Date(Date.now()+600000).toISOString(),ttlSeconds:600}});
  if(u.includes('/bookings/checkout'))return r.fulfill({status:201,json:{bookingId:'demo',bookingReference:'NV4821',manageUrl:'/reserva/demo',space:{id:'ctl5',code:'CTL 5',name:'Sala Voyager',location:'Planta baja, pasillo de salas'},bookingTime:{startTime:S,endTime:E,durationHours:2},customer:{fullName:'Valeria Campos',email:'valeria@correo.com',phone:'7000 0000'},financials:{rentalAmount:40}}});
  console.log('BLOQUEADO',q.method(),u);return r.abort()}
 if(/api\/v1\/reserva\/demo/.test(u))return r.fulfill({json:{status:'CONFIRMED',bookingReference:'NV4821',spaceName:'Voyager',startTime:S,endTime:E,durationHours:2,attendeesCount:8,location:'Planta baja, pasillo de salas',rentalAmount:40,canChange:true,canCancel:true}});
 if(/^https:\/\/inaxml.*\/spaces\//.test(u)){return r.fulfill({response:await c.request.get('https://cafe.nave.company/_next/image?w=1080&q=75&url='+encodeURIComponent(u))})}
 return r.continue()});
return {b,c,p:await c.newPage()}};
