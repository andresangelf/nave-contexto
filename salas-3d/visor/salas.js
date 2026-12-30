// Catalogo del visor. Para sumar una sala: agrega aqui su ficha y su archivo en visor/datos/ (ver LEEME.md)
// giro y lado: 1 o -1, desde que esquina se ve la sala desde arriba
// ojo: puntos de vista por dentro, en metros sobre la planta: [x, y, hacia_x, hacia_y]
window.NAVE_SALAS = [
  { id: 'hangar', nombre: 'Hangar', giro: -1, cenital: 3.2, brillo: 1.25, brilloArriba: 1.9, ojo: { entrada: [-6.9, 4.9, -1.5, 1.6], fondo: [-0.6, 7.7, -4.6, 1.2] },
    distribuciones: [
      { id: 'hangar_coctel', nombre: 'Cóctel', personas: '40 sentadas', detalle: '10 mesas altas y 40 sillas altas', renders: ['Hangar/1_Coctel/Hangar_1_coctel_desde_arriba.jpg', 'Hangar/1_Coctel/Hangar_1_coctel_desde_la_entrada.jpg', 'Hangar/1_Coctel/Hangar_1_coctel_desde_el_fondo.jpg'] },
      { id: 'hangar_escuela', nombre: 'Escuela', personas: '32 personas', detalle: '16 mesas, dos sillas por mesa', renders: ['Hangar/2_Escuela/Hangar_2_escuela_desde_arriba.jpg', 'Hangar/2_Escuela/Hangar_2_escuela_desde_la_entrada.jpg', 'Hangar/2_Escuela/Hangar_2_escuela_desde_el_fondo.jpg'] },
      { id: 'hangar_auditorio', nombre: 'Auditorio', personas: '70 personas', detalle: '70 sillas hacia la TV', renders: ['Hangar/3_Auditorio/Hangar_3_auditorio_desde_arriba.jpg', 'Hangar/3_Auditorio/Hangar_3_auditorio_desde_la_entrada.jpg', 'Hangar/3_Auditorio/Hangar_3_auditorio_desde_el_fondo.jpg'] },
    ] },
  { id: 'voyager', nombre: 'Voyager', giro: 1, cenital: 3.6, brilloArriba: 1.15, ojo: { entrada: [0.4, 0.55, 5.0, 2.1], fondo: [5.6, 0.45, 0.6, 2.0] },
    distribuciones: [
      { id: 'voyager_reunion', nombre: 'Reunión', personas: '8 sillas', detalle: '6 mesas juntas, como en las fotos', fotos: true, renders: ['Voyager/Reunion_fotos/Voyager_1_5x4.jpg', 'Voyager/Reunion_fotos/Voyager_2_5x4.jpg'] },
      { id: 'voyager_escuela12', nombre: 'Escuela 12', personas: '12 personas', detalle: '6 mesas, dos sillas por mesa', renders: ['Voyager/Escuela_12_personas/Voyager_escuela_12_desde_arriba.jpg', 'Voyager/Escuela_12_personas/Voyager_escuela_12_desde_la_entrada.jpg', 'Voyager/Escuela_12_personas/Voyager_escuela_12_desde_el_fondo.jpg'] },
      { id: 'voyager_escuela16', nombre: 'Escuela 16', personas: '16 personas, justas', detalle: '8 mesas, dos sillas por mesa', renders: ['Voyager/Escuela_16_personas/Voyager_escuela_16_desde_arriba.jpg', 'Voyager/Escuela_16_personas/Voyager_escuela_16_desde_la_entrada.jpg', 'Voyager/Escuela_16_personas/Voyager_escuela_16_desde_el_fondo.jpg'] },
    ] },
  { id: 'atlantis', nombre: 'Atlantis', giro: 1, afuera: true, cenital: 5.5, brillo: 1.25, brilloArriba: 1.4, ojo: { entrada: [1.2, 0.35, 3.9, 2.4], fondo: [4.1, 0.45, 0.6, 2.0] },
    distribuciones: [
      { id: 'atlantis_reunion', nombre: 'Reunión', personas: '6 personas', detalle: '4 mesas juntas, como en las fotos', renders: ['Atlantis/Atlantis_reunion_desde_arriba.jpg', 'Atlantis/Atlantis_reunion_desde_la_entrada.jpg', 'Atlantis/Atlantis_reunion_desde_el_fondo.jpg'] },
      { id: 'atlantis_escuela', nombre: 'Escuela', personas: '8 personas', detalle: '4 mesas, dos sillas por mesa', renders: ['Atlantis/Atlantis_escuela_desde_arriba.jpg', 'Atlantis/Atlantis_escuela_desde_la_entrada.jpg', 'Atlantis/Atlantis_escuela_desde_el_fondo.jpg'] },
      { id: 'atlantis_auditorio', nombre: 'Auditorio', personas: '12 personas', detalle: '12 sillas hacia la TV', renders: ['Atlantis/Atlantis_auditorio_desde_arriba.jpg', 'Atlantis/Atlantis_auditorio_desde_la_entrada.jpg', 'Atlantis/Atlantis_auditorio_desde_el_fondo.jpg'] },
    ] },
  { id: 'artemis', nombre: 'Artemis', giro: 1, afuera: true, cenital: 5.5, brillo: 1.25, brilloArriba: 1.4, ojo: { entrada: [1.3, 2.7, 3.9, 0.9], fondo: [4.15, 1.53, 0.4, 1.53] },
    distribuciones: [
      { id: 'artemis_escuela', nombre: 'Escuela', personas: '8 personas', detalle: '4 mesas, dos sillas por mesa, como en las fotos', renders: ['Artemis/Artemis_escuela_desde_arriba.jpg', 'Artemis/Artemis_escuela_desde_la_entrada.jpg', 'Artemis/Artemis_escuela_desde_el_fondo.jpg'] },
      { id: 'artemis_reunion', nombre: 'Reunión', personas: '6 personas', detalle: '4 mesas juntas', renders: ['Artemis/Artemis_reunion_desde_arriba.jpg', 'Artemis/Artemis_reunion_desde_la_entrada.jpg', 'Artemis/Artemis_reunion_desde_el_fondo.jpg'] },
      { id: 'artemis_auditorio', nombre: 'Auditorio', personas: '12 personas', detalle: '12 sillas hacia la TV', renders: ['Artemis/Artemis_auditorio_desde_arriba.jpg', 'Artemis/Artemis_auditorio_desde_la_entrada.jpg', 'Artemis/Artemis_auditorio_desde_el_fondo.jpg'] },
    ] },
  { id: 'founders', nombre: 'Founders', giro: 1, lado: -1, afuera: true, cenital: 5.5, brillo: 1.25, brilloArriba: 1.4, ojo: { entrada: [1.15, 2.7, 3.5, 0.8], fondo: [4.12, 1.4, 0.6, 0.9] },
    distribuciones: [
      { id: 'founders_reunion', nombre: 'Reunión', personas: '6 personas', detalle: '4 mesas juntas, como en las fotos', renders: ['Founders/Founders_reunion_desde_arriba.jpg', 'Founders/Founders_reunion_desde_la_entrada.jpg', 'Founders/Founders_reunion_desde_el_fondo.jpg'] },
      { id: 'founders_escuela', nombre: 'Escuela', personas: '5 personas', detalle: '3 mesas en línea hacia la TV', renders: ['Founders/Founders_escuela_desde_arriba.jpg', 'Founders/Founders_escuela_desde_la_entrada.jpg', 'Founders/Founders_escuela_desde_el_fondo.jpg'] },
      { id: 'founders_auditorio', nombre: 'Auditorio', personas: '10 personas', detalle: '10 sillas hacia la TV', renders: ['Founders/Founders_auditorio_desde_arriba.jpg', 'Founders/Founders_auditorio_desde_la_entrada.jpg', 'Founders/Founders_auditorio_desde_el_fondo.jpg'] },
    ] },
  { id: 'eagle', nombre: 'Eagle', giro: 1, afuera: true, cenital: 5.5, brillo: 1.25, brilloArriba: 1.4, ojo: { entrada: [4.0, 4.4, 1.0, 1.4], fondo: [2.4, 0.35, 3.0, 4.0] },
    distribuciones: [
      { id: 'eagle_reunion', nombre: 'Reunión', personas: '8 personas', detalle: '4 mesas juntas, como en las fotos', renders: ['Eagle/Eagle_reunion_desde_arriba.jpg', 'Eagle/Eagle_reunion_desde_la_entrada.jpg', 'Eagle/Eagle_reunion_desde_el_fondo.jpg'] },
      { id: 'eagle_u', nombre: 'En U', personas: '8 personas', detalle: '4 mesas en U, como en el plano', renders: ['Eagle/Eagle_u_desde_arriba.jpg', 'Eagle/Eagle_u_desde_la_entrada.jpg', 'Eagle/Eagle_u_desde_el_fondo.jpg'] },
      { id: 'eagle_escuela', nombre: 'Escuela', personas: '12 personas', detalle: '6 mesas, dos sillas por mesa', renders: ['Eagle/Eagle_escuela_desde_arriba.jpg', 'Eagle/Eagle_escuela_desde_la_entrada.jpg', 'Eagle/Eagle_escuela_desde_el_fondo.jpg'] },
    ] },
  { id: 'garage', nombre: 'Garage', giro: 1, afuera: true, cenital: 5.5, brillo: 1.0, brilloArriba: 1.15, ojo: { entrada: [4.9, 6.1, 1.0, 1.8], fondo: [5.0, 0.5, 1.4, 4.6] },
    distribuciones: [
      { id: 'garage_sala', nombre: 'Sala', personas: 'Sofá, mesa baja y TV', detalle: 'Como en las fotos', renders: ['Garage/Garage_sala_desde_arriba.jpg', 'Garage/Garage_sala_desde_la_entrada.jpg', 'Garage/Garage_sala_desde_el_fondo.jpg'] },
      { id: 'garage_coctel', nombre: 'Cóctel', personas: '20 sentadas', detalle: '5 mesas altas y 20 sillas altas', renders: ['Garage/Garage_coctel_desde_arriba.jpg', 'Garage/Garage_coctel_desde_la_entrada.jpg', 'Garage/Garage_coctel_desde_el_fondo.jpg'] },
      { id: 'garage_auditorio', nombre: 'Auditorio', personas: '24 personas', detalle: '24 sillas hacia la TV', renders: ['Garage/Garage_auditorio_desde_arriba.jpg', 'Garage/Garage_auditorio_desde_la_entrada.jpg', 'Garage/Garage_auditorio_desde_el_fondo.jpg'] },
    ] },
];
