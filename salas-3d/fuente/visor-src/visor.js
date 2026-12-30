import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';

const $ = s => document.querySelector(s), SALAS = window.NAVE_SALAS, lienzo = $('#lienzo');
const est = { sala: SALAS[0], dist: SALAS[0].distribuciones[0], vista: 'arriba' };
// AgX con el contraste medio alto que usan los renders
THREE.ShaderChunk.tonemapping_pars_fragment = THREE.ShaderChunk.tonemapping_pars_fragment.replace('vec3 CustomToneMapping( vec3 color ) { return color; }',
  'vec3 CustomToneMapping( vec3 color ) { vec3 c = AgXToneMapping( color ); vec3 g = pow( max( c, 0. ), vec3( 1. / 2.2 ) ); g = mix( vec3( .435 ), g, 1.08 ); float l = dot( g, vec3( .2126, .7152, .0722 ) ); g = mix( vec3( l ), g, 1.02 ); return pow( clamp( g, 0., 1. ), vec3( 2.2 ) ); }');
let ren;
try { ren = new THREE.WebGLRenderer({ canvas: lienzo, antialias: true }); } catch (e) { $('#aviso').textContent = 'Este navegador no pudo iniciar el 3D. Los renders sí se pueden ver.'; }
if (ren) { ren.toneMapping = THREE.CustomToneMapping; ren.setPixelRatio(Math.min(devicePixelRatio, 2)); }
const cam = new THREE.PerspectiveCamera(50, 1, .03, 80), orb = new OrbitControls(cam, lienzo);
orb.maxPolarAngle = 1.45; orb.minDistance = 3; orb.maxDistance = 26; orb.zoomToCursor = true;
const fondoClaro = new THREE.Color('#e6ddcf'), fondoCuarto = new THREE.Color('#10131d');
// desde arriba, lo que cuelga de un muro que da la espalda (cortinas, puertas) se quita junto con el muro
const muros = { nm: { value: 0 }, ma: { value: Array.from({ length: 12 }, () => new THREE.Vector4()) }, mv: { value: new Array(12).fill(0) } };
function recorta(m) {
  m.onBeforeCompile = s => {
    Object.assign(s.uniforms, muros);
    s.vertexShader = s.vertexShader.replace('void main() {', 'varying vec3 vMundo;\nvoid main() {').replace('#include <project_vertex>', '#include <project_vertex>\nvMundo = ( modelMatrix * vec4( transformed, 1. ) ).xyz;');
    s.fragmentShader = s.fragmentShader.replace('void main() {', `varying vec3 vMundo; uniform int nm; uniform vec4 ma[ 12 ]; uniform float mv[ 12 ];
      void main() { if ( nm > 0 && vMundo.y > .06 ) { float cerca = 9.; bool quita = false; vec2 p = vec2( vMundo.x, -vMundo.z );
        for ( int i = 0; i < 12; i ++ ) { if ( i >= nm ) break; vec2 q = ma[ i ].zw - ma[ i ].xy; float l = length( q ); vec2 u = q / l; float s = dot( p - ma[ i ].xy, u ), d = dot( p - ma[ i ].xy, vec2( -u.y, u.x ) );
          if ( s > -.02 && s < l + .02 && abs( d ) < .16 ) { if ( mv[ i ] > .5 ) quita = true; else if ( abs( d ) < .03 ) cerca = 0.; } }
        if ( quita && cerca > .5 ) discard; }`);
  }; return m;
}
function espaldas() {
  if (dentro()) { muros.nm.value = 0; return; } const P = actual.pol, s = Math.sign(P.reduce((r, [a, b], i) => { const [c, d] = P[(i + 1) % P.length]; return r + a * d - c * b; }, 0)); muros.nm.value = Math.min(12, P.length);
  P.slice(0, 12).forEach(([a, b], i) => { let [c, d] = P[(i + 1) % P.length]; if (s < 0) [a, b, c, d] = [c, d, a, b]; muros.ma.value[i].set(a, b, c, d); muros.mv.value[i] = (cam.position.x - a) * -(d - b) + (-cam.position.z - b) * (c - a) < 0 ? 1 : 0; });
}
let actual = null, pedido = 0, pend = false;
const cache = new Map(), llegan = new Map();
const pinta = () => { if (!pend && ren) { pend = true; requestAnimationFrame(t => { pend = false; cuadro(t); }); } };

// ---------- carga: cada distribucion es un <script>, porque un archivo local no puede usar fetch
window.NAVE_LISTO = (id, d) => llegan.get(id)?.(d);
const guion = id => new Promise((ok, mal) => { const s = document.createElement('script'); llegan.set(id, ok); s.src = `visor/datos/${id}.js`; s.onerror = () => mal(new Error('falta ' + s.src)); s.onload = () => s.remove(); document.head.append(s); });
const imagen = u => new Promise((ok, mal) => { const i = new Image(); i.onload = () => ok(i); i.onerror = mal; i.src = u; });
async function carga(id) {
  const d = await guion(id), bin = Uint8Array.from(atob(d.glb), c => c.charCodeAt(0)); d.glb = null;
  const g = await new GLTFLoader().parseAsync(bin.buffer, ''), esc = new THREE.Scene(), ext = new THREE.Group(), cuarto = new THREE.Group(), alto = new THREE.Group(), muebles = new THREE.Group(); esc.add(cuarto, alto, ext, muebles); const sol = new THREE.DirectionalLight('#fff3e2', est.sala.cenital ?? 1.5); sol.position.set(.25, 1, .15); esc.add(sol);
  g.scene.updateMatrixWorld(true); const lotes = new Map(), mats = {};
  for (const [n, l] of Object.entries(d.luz)) {
    const t = new THREE.Texture(await imagen(l.img)); t.colorSpace = THREE.SRGBColorSpace; t.flipY = false; t.anisotropy = 8; t.needsUpdate = true;
    mats[n] = recorta(new THREE.MeshBasicMaterial({ map: t })); mats[n].color.setScalar(l.escala);
  }
  g.scene.traverse(o => {
    if (!o.isMesh) return;
    let p = o; while (p.parent && p.parent !== g.scene) p = p.parent;
    const nm = o.material.name;
    if (nm.startsWith('LM')) { const m = new THREE.Mesh(o.geometry, mats[nm.split(/[ _]/)[1]]); m.applyMatrix4(o.matrixWorld); (nm.includes('exterior') ? ext : nm.endsWith('alto') ? alto : cuarto).add(m); return; }
    if (p.name.startsWith('MUEBLE')) { const k = o.geometry.uuid + o.material.uuid; if (!lotes.has(k)) lotes.set(k, { o, ms: [] }); lotes.get(k).ms.push(o.matrixWorld.clone()); return; }
    const m = new THREE.Mesh(o.geometry, o.material); m.applyMatrix4(o.matrixWorld); if (o.material.transparent) { o.material.depthWrite = false; m.userData.vidrio = 1; } const ex = p.name.startsWith('EXT'); if (!ex && !o.material.userData.r) { recorta(o.material); o.material.userData.r = 1; } if (!ex && !o.material.name.startsWith('pantalla') && !m.userData.vidrio && !o.material.metalness) o.material.side = THREE.FrontSide; (ex ? ext : p.name.startsWith('ALTO') ? alto : cuarto).add(m);
  });
  for (const { o, ms } of lotes.values()) { const m = new THREE.InstancedMesh(o.geometry, o.material, ms.length); ms.forEach((x, i) => m.setMatrixAt(i, x)); m.frustumCulled = false; if (/hoja|pasto/i.test(o.material.name)) o.material.side = THREE.DoubleSide; muebles.add(m); }
  const caja = new THREE.Box2(); d.poligono.forEach(([x, y]) => caja.expandByPoint(new THREE.Vector2(x, y))); const c = caja.getCenter(new THREE.Vector2()), t = caja.getSize(new THREE.Vector2());
  // la luz de los muebles sale del propio cuarto ya iluminado
  const rt = new THREE.WebGLCubeRenderTarget(256, { type: THREE.HalfFloatType }), cc = new THREE.CubeCamera(.05, 60, rt); cc.position.set(c.x, 1.25, -c.y); muebles.visible = false; esc.background = fondoCuarto; ren.clippingPlanes = []; cc.update(ren, esc); muebles.visible = true;
  if (est.sala.afuera) { const a = new THREE.Mesh(new THREE.CylinderGeometry(14, 14, 6, 48, 1, true), new THREE.MeshBasicMaterial({ color: '#a69d8f', side: THREE.BackSide })); a.position.set(c.x, 0, -c.y); ext.add(a); }      // lo que se ve por una puerta abierta
  const pm = new THREE.PMREMGenerator(ren); esc.environment = pm.fromCubemap(rt.texture).texture; rt.dispose(); pm.dispose();
  return { esc, ext, alto, c, t, corte: new THREE.Plane(new THREE.Vector3(0, -1, 0), d.corte), pol: d.poligono };
}

// ---------- camara
const ojo = { yaw: 0, pit: 0, va: null }, teclas = new Set(), dentro = () => est.vista === 'entrada' || est.vista === 'fondo';
function enPiso(x, y) {
  let r = false, m = 9; const P = actual.pol;
  P.forEach(([a, b], i) => { const [c, d] = P[(i + 1) % P.length]; if ((b > y) !== (d > y) && x < (c - a) * (y - b) / (d - b) + a) r = !r; const k = Math.max(0, Math.min(1, ((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2))); m = Math.min(m, Math.hypot(x - a - k * (c - a), y - b - k * (d - b))); });
  return r && m > .28;
}
function mira() { cam.rotation.set(ojo.pit, ojo.yaw, 0, 'YXZ'); }
function encuadra() {
  if (!actual) return; const { c, t } = actual; ojo.va = null;
  if (dentro()) { const [x, y, hx, hy] = est.sala.ojo[est.vista]; cam.position.set(x, 1.6, -y); ojo.yaw = Math.atan2(-(hx - x), (hy - y)); ojo.pit = -.12; mira(); }
  else { const r = (Math.max(t.x, t.y * 1.15) + .9) * Math.max(1, 1.25 / cam.aspect); orb.target.set(c.x, .75, -c.y); const s = est.sala.giro ?? 1; cam.position.set(c.x + r * .62 * s, r * 1.12, -c.y + r * .95 * (est.sala.lado ?? 1)); orb.update(); }
  cam.updateMatrixWorld();
}
function talla() { if (!ren) return; const w = $('#escena').clientWidth, h = $('#escena').clientHeight; ren.setSize(w, h, false); cam.aspect = w / h; lente(); }
function lente() { const h = dentro() ? 78 : 36; cam.fov = dentro() ? Math.min(75, 2 * Math.atan(Math.tan(h * Math.PI / 360) / cam.aspect) * 180 / Math.PI) : h; cam.updateProjectionMatrix(); pinta(); }
let ta = 0;
function mueve(x, z) { if (enPiso(x, -z)) { cam.position.x = x; cam.position.z = z; return true; } if (enPiso(x, -cam.position.z)) { cam.position.x = x; return true; } if (enPiso(cam.position.x, -z)) { cam.position.z = z; return true; } return false; }
function cuadro(t) {
  const dt = Math.min(.05, (t - ta) / 1000); ta = t; if (!actual || est.vista === 'renders') return; let sigue = false;
  if (dentro()) {
    const f = (teclas.has('w') || teclas.has('arrowup')) - (teclas.has('s') || teclas.has('arrowdown')), l = teclas.has('d') - teclas.has('a'), g = teclas.has('arrowleft') - teclas.has('arrowright');
    if (g) ojo.yaw += g * dt * 1.6;
    if (f || l) { ojo.va = null; const v = 1.7 * dt, s = Math.sin(ojo.yaw), c = Math.cos(ojo.yaw); mueve(cam.position.x + (-s * f + c * l) * v, cam.position.z + (-c * f - s * l) * v); }
    if (ojo.va) { const dx = ojo.va.x - cam.position.x, dz = ojo.va.z - cam.position.z, q = Math.hypot(dx, dz), v = Math.min(q, 2.4 * dt); if (q < .02 || !mueve(cam.position.x + dx / q * v, cam.position.z + dz / q * v)) ojo.va = null; }
    sigue = f || l || g || ojo.va; mira();
  }
  actual.ext.visible = actual.alto.visible = dentro(); actual.esc.background = dentro() ? fondoCuarto : fondoClaro; espaldas(); ren.clippingPlanes = dentro() ? [] : [actual.corte]; ren.toneMappingExposure = dentro() ? (est.sala.brillo ?? 1) : (est.sala.brilloArriba ?? 1.5); ren.render(actual.esc, cam); if (sigue) pinta();
}
orb.addEventListener('change', pinta);
let ini = null;
lienzo.addEventListener('pointerdown', e => { if (dentro()) { ini = { x: e.clientX, y: e.clientY, ux: e.clientX, uy: e.clientY }; lienzo.setPointerCapture(e.pointerId); } });
lienzo.addEventListener('pointermove', e => { if (!ini || !dentro()) return; ojo.yaw += (e.clientX - ini.ux) * .0035; ojo.pit = Math.max(-1.2, Math.min(1.1, ojo.pit + (e.clientY - ini.uy) * .0035)); ini.ux = e.clientX; ini.uy = e.clientY; pinta(); });
lienzo.addEventListener('pointerup', e => {
  if (ini && dentro() && Math.hypot(e.clientX - ini.x, e.clientY - ini.y) < 5) {
    const b = lienzo.getBoundingClientRect(), r = new THREE.Raycaster(); r.setFromCamera(new THREE.Vector2((e.clientX - b.left) / b.width * 2 - 1, 1 - (e.clientY - b.top) / b.height * 2), cam);
    const p = r.ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0, 1, 0), 0), new THREE.Vector3()); if (p && enPiso(p.x, -p.z)) { ojo.va = p; pinta(); }
  } ini = null;
});
lienzo.addEventListener('pointercancel', () => ini = null);
const MUEVEN = ['w', 'a', 's', 'd', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'];
addEventListener('keydown', e => { const k = e.key.toLowerCase(); if (k === 'escape') $('#grande').hidden = true; if (dentro() && MUEVEN.includes(k) && !e.metaKey && !e.ctrlKey) { teclas.add(k); e.preventDefault(); pinta(); } });
addEventListener('keyup', e => teclas.delete(e.key.toLowerCase())); addEventListener('blur', () => teclas.clear());

// ---------- botones
function boton(txt, on, fn) { const b = document.createElement('button'); b.textContent = txt; b.setAttribute('aria-pressed', on); b.onclick = fn; return b; }
function pantalla() {
  $('#salas').replaceChildren(...SALAS.map(s => boton(s.nombre, s === est.sala, () => { est.sala = s; est.dist = s.distribuciones[0]; muestra(true); })));
  $('#distribuciones').replaceChildren(...est.sala.distribuciones.map(d => boton(d.nombre, d === est.dist, () => { est.dist = d; muestra(false); })));
  document.querySelectorAll('#vistas button').forEach(b => { b.setAttribute('aria-pressed', b.dataset.v === est.vista); if (b.dataset.v === 'renders') b.textContent = est.dist.fotos ? 'Fotos' : 'Renders'; });
  const b = document.createElement('b'); b.textContent = est.dist.personas; $('#ficha').replaceChildren(b, '. ' + est.dist.detalle + '.');
  $('#ayuda').textContent = est.vista === 'renders' ? '' : dentro() ? 'Arrastra para mirar. Haz clic en el piso o usa las flechas para caminar.' : 'Arrastra para girar. Acerca con la rueda o con dos dedos.';
  const g = $('#galeria'); g.hidden = est.vista !== 'renders'; orb.enabled = est.vista === 'arriba';
  if (!g.hidden) g.replaceChildren(...est.dist.renders.map(u => { const x = document.createElement('button'), i = new Image(); i.src = 'renders/' + u; i.alt = u.split('/').pop().replace(/_/g, ' ').replace('.jpg', ''); x.append(i); x.onclick = () => { $('#grande img').src = i.src; $('#grande img').alt = i.alt; $('#grande').hidden = false; }; return x; }));
  history.replaceState(null, '', '#' + est.dist.id + '/' + est.vista);
}
$('#grande').onclick = () => $('#grande').hidden = true;
document.querySelectorAll('#vistas button').forEach(b => b.onclick = () => { est.vista = b.dataset.v; pantalla(); lente(); encuadra(); pinta(); });
async function muestra(reencuadra) {
  pantalla(); if (!ren) return; const id = est.dist.id, n = ++pedido;
  if (!cache.has(id)) { $('#aviso').textContent = actual ? '' : 'Cargando la sala…'; const p = carga(id); cache.set(id, p); p.catch(() => cache.delete(id)); }
  try { const r = await cache.get(id); if (n !== pedido) return; actual = r; $('#aviso').textContent = ''; lente(); if (reencuadra) encuadra(); pinta(); document.body.dataset.lista = id; }
  catch (e) { console.error(e); if (n === pedido) { actual = null; ren.clear(); $('#aviso').textContent = 'No se pudo cargar esta sala. Revisa que la carpeta «visor» esté completa junto a este archivo.'; } }
}
const [h1, h2] = location.hash.slice(1).split('/'); for (const s of SALAS) for (const d of s.distribuciones) if (d.id === h1) { est.sala = s; est.dist = d; }
if (['arriba', 'entrada', 'fondo', 'renders'].includes(h2)) est.vista = h2;
new ResizeObserver(talla).observe($('#escena')); talla(); muestra(true);
window.NAVE_VISOR = { est, cam, ren, cuadro, get actual() { return actual; } };
