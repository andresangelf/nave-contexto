// Catalogo del visor. Para sumar una sala: agrega aqui su ficha y su archivo en visor/datos/ (ver LEEME.md)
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
];
