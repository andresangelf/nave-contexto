// Acomoda mesas y sillas segun la cantidad de personas. Metros sobre la planta. Cada sala describe su planta, hacia donde mira y lo que no se puede tapar.
// u = distancia desde el muro de la TV, v = a lo ancho. f = hacia donde mira la silla, en grados.
const L = 1.20, rad = Math.PI / 180;
const MUEBLE = {                                                         // d: fondo de la mesa; atras: centro de la silla detras del borde; ancho, frente y espalda de la silla
  oficina: { mesa: 'mesa', silla: 'silla', d: .60, atras: .22, ancho: .60, fr: .25, es: .31, rueda: .355, paso: .62, fila: .90, pupitre: 1.24 },
  hangar: { mesa: 'mesa_h', silla: 'silla_h', d: .50, atras: .16, ancho: .54, fr: .27, es: .30, rueda: 0, paso: .55, fila: .80, pupitre: 1.33 },
};
const puerta = (x, y, r, a0, a1) => [[x, y], ...Array.from({ length: 9 }, (_, i) => { const a = (a0 + (a1 - a0) * i / 8) * rad; return [x + r * Math.cos(a), y + r * Math.sin(a)]; })];
const caja = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]], disco = (x, y, r) => Array.from({ length: 12 }, (_, i) => [x + r * Math.cos(i * 30 * rad), y + r * Math.sin(i * 30 * rad)]);
// fijo: lo que estorba siempre. libre: pasillos que cada formato respeta. tv: centro de la TV a lo ancho
export const SALA = {
  atlantis: { m: 'oficina', eje: 'x', tv: 1.51, fijo: [puerta(.73, 0, 1.09, 0, 90), caja(4.33, .05, 4.48, 3)], libre: { auditorio: [caja(1.6, 0, 4.4, .50)], escuela: [caja(0, 1.27, 4.4, 1.78)] }, filas: 2.05, pupitres: 1.84, junta: { c: [2.49, 1.55], eje: 'x' } },
  artemis: { m: 'oficina', eje: 'x', tv: 1.57, fijo: [puerta(.80, 3.07, 1.01, -90, 0), caja(4.35, .05, 4.5, 3.02), disco(.19, .19, .16)], libre: { auditorio: [caja(1.6, 2.55, 4.4, 3.07)], escuela: [caja(0, 1.27, 4.4, 1.80)] }, filas: 2.05, pupitres: 1.84, junta: { c: [2.45, 1.50], eje: 'x' } },
  founders: { m: 'oficina', eje: 'y', tv: 2.45, fijo: [puerta(0, 3.02, .87, -90, 0), caja(4.32, .05, 4.47, 2.78)], libre: { auditorio: [caja(0, 0, .95, 3.05)] }, filas: 1.62, pupitres: 1.20, linea: 2.51, junta: { c: [2.45, 1.36], eje: 'x' } },
  eagle: { m: 'oficina', eje: 'x', tv: 2.155, fijo: [puerta(4.70, 4.80, .94, 180, 270), [[3.74, .45], [3.89, .45], [4.55, 3.78], [4.40, 3.78]], caja(3.12, 0, 3.72, .15), caja(.19, .03, 1.57, .59)], libre: { auditorio: [caja(1.4, 4.22, 4.8, 4.8)], escuela: [caja(1, 4.26, 4.8, 4.8)] }, filas: 1.90, pupitres: 1.32, junta: { c: [2.0, 2.36], eje: 'y' }, u: [2.80, 2.37] },
  voyager: { m: 'oficina', eje: 'x', tv: 1.945, fijo: [puerta(.02, -.905, .92, 0, 90), caja(5.93, 1.44, 6.1, 3.95)], libre: { auditorio: [caja(1.3, 0, 6, .50)], escuela: [caja(0, 1.27, 6, 1.90)] }, filas: 1.75, pupitres: .92, junta: { c: [3.20, 1.72], eje: 'x', min: [[7, 3]] }, u: [4.60, 1.95] },
  // Garage: sus muebles y objetos nunca se mueven ni se quitan; cada formato solo suma. propios: lugares que ya existen (3 en el sofa, 1 en la silla cafe)
  garage: { m: 'hangar', eje: 'x', tv: 4.55, propios: { escuela: 4, auditorio: 4, reunion: 4, coctel: 4 }, firme: true,
    fijo: [[[.50, .05], [1.40, .05], [1.40, 1.2], [.50, 1.2]], disco(2.75, .42, .17), caja(3.10, 2.36, 4.06, 4.24), caja(1.775, 2.35, 2.825, 4.25), caja(.10, 2.20, .70, 4.0), disco(.80, 4.72, .40), caja(.22, 5.88, .94, 6.39), caja(.06, 5.46, .34, 5.78), caja(3.48, 5.88, 3.96, 6.43), caja(1.73, 1.20, 2.17, 1.64), caja(2.16, .90, 2.60, 1.34)],
    libre: { auditorio: [caja(1.4, 5.60, 5.78, 7.55), caja(1.4, 0, 5.78, .55), caja(3.2, 5.13, 4.25, 5.9)], escuela: [caja(2.6, 4.2, 4.1, 6.51), caja(4.0, 5.62, 5.78, 7.55), caja(1.4, 0, 5.4, .55)] }, filas: 3.75, pupitres: 2.85, atrasPrimero: true,
    baja: { x: 2.30, y: 3.30, lx: .525, ly: .95 }, altas: [[4.92, 4.50], [2.55, 5.20], [4.92, 2.75], [3.60, 1.35]] },
  hangar: { m: 'hangar', eje: 'y', tv: -3.37, fijo: [caja(-3.93, 5.22, -3.58, 5.72), disco(-.38, .36, .3), disco(-6.32, .38, .3), caja(-8, 3.95, -6.42, 5.62)], libre: { auditorio: [caja(-4.14, 1, -2.84, 8.2), caja(-.08, 1, 0, 8.2), caja(-7.9, 1, -6.89, 8.2), caja(-6.5, 4.15, -4.1, 4.90)], escuela: [caja(-4.13, 1, -2.87, 8.2)] }, filas: 2.13, pupitres: 1.75, tope: { auditorio: 70 }, junta: { c: [-3.5, 4.2], eje: 'y' }, u: [5.6, -3.45],
    altas: [[-3.23, 2.87], [-6.05, 7.31], [-1.02, 7.2], [-1.9, .98], [-5.18, 1.02], [-1.22, 5.04], [-5.53, 5.44], [-1.02, 2.91], [-6.28, 3.12], [-2.92, 6.55]] },
};
export const MINIMO = { escuela: 2, auditorio: 2, reunion: 2, coctel: 2, herradura: 4 };

// ---------- geometria
const giro = (P, x, y, f) => { const c = Math.cos(f * rad), s = Math.sin(f * rad); return P.map(([a, b]) => [x + a * c - b * s, y + a * s + b * c]); };
const enP = (P, x, y) => { let r = false; for (let i = 0; i < P.length; i++) { const [a, b] = P[i], [c, d] = P[(i + 1) % P.length]; if ((b > y) !== (d > y) && x < (c - a) * (y - b) / (d - b) + a) r = !r; } return r; };
const alMuro = (P, x, y) => { let m = 99; for (let i = 0; i < P.length; i++) { const [a, b] = P[i], [c, d] = P[(i + 1) % P.length], k = Math.max(0, Math.min(1, ((x - a) * (c - a) + (y - b) * (d - b)) / ((c - a) ** 2 + (d - b) ** 2))); m = Math.min(m, Math.hypot(x - a - k * (c - a), y - b - k * (d - b))); } return m; };
export function chocan(A, B, t = .012) {                                 // dos figuras convexas que se meten mas de t metros
  for (const Q of [A, B]) for (let i = 0; i < Q.length; i++) { const [a, b] = Q[i], [c, d] = Q[(i + 1) % Q.length], l = Math.hypot(c - a, d - b), n = [(d - b) / l, (a - c) / l], p = P => { let lo = 1e9, hi = -1e9; for (const [x, y] of P) { const v = x * n[0] + y * n[1]; lo = Math.min(lo, v); hi = Math.max(hi, v); } return [lo, hi]; }, [a0, a1] = p(A), [b0, b1] = p(B); if (a1 - b0 < t || b1 - a0 < t) return false; } return true;
}
const adentro = (P, Q) => Q.every(([x, y]) => enP(P, x, y) || alMuro(P, x, y) < .012) && !P.some(([x, y]) => enP(Q, x, y) && alMuro(Q, x, y) > .012);
export const huella = {
  silla: (m, s) => giro(caja(-m.es, -m.ancho / 2, m.fr, m.ancho / 2), ...s), banco: s => disco(s[0], s[1], .25), alta: a => disco(a[0], a[1], .30),
  mesa: (m, [x, y, r]) => giro(caja(-L / 2, -m.d / 2, L / 2, m.d / 2), x, y, r),                    // r: hacia donde corre el lado largo
  extra: e => e.tipo === 'planta' ? disco(e.x, e.y, .16) : giro(caja(-.69, -.275, .69, .275), e.x, e.y, e.r),
};

// ---------- cada formato
export function acomodo(id, pol) {
  const S = SALA[id], m = MUEBLE[S.m], X = S.eje === 'x', a = (u, v) => X ? [u, v] : [v, u], haciaTV = X ? 180 : -90, latV = X ? 90 : 0, U0 = Math.max(...pol.map(p => p[X ? 0 : 1])), vs = pol.map(p => p[X ? 1 : 0]), V0 = Math.min(...vs), V1 = Math.max(...vs);
  const cabe = (Q, libre) => adentro(pol, Q) && !S.fijo.some(o => chocan(Q, o)) && !libre.some(o => chocan(Q, o)), silla = (s, libre = []) => cabe(huella.silla(m, s), libre) && (!m.rueda || enP(pol, s[0], s[1]) && alMuro(pol, s[0], s[1]) >= m.rueda - .012);
  const tramos = ok => { const T = []; let i0 = null; for (let v = V0; v <= V1 + .005; v += .01) { if (ok(v)) i0 ??= v; else if (i0 !== null) { T.push([i0, v - .01]); i0 = null; } } if (i0 !== null) T.push([i0, V1]); return T; };
  const cupo = ([p, q], paso) => Math.floor((q - p) / paso + 1.001);
  function enFila(T, k, paso, suelto) {                                  // reparte k lugares entre los tramos libres de una fila, lo mas cerca posible de la TV
    const C = T.map(t => cupo(t, paso)), n = T.map(() => 0), lejos = T.map(([p, q]) => Math.max(0, p - S.tv, S.tv - q));
    for (let i = 0; i < k; i++) { let b = -1; T.forEach((_, j) => { if (n[j] < C[j] && (b < 0 || n[j] + lejos[j] < n[b] + lejos[b] - .001)) b = j; }); if (b < 0) return null; n[b]++; }
    return T.flatMap(([p, q], j) => { if (!n[j]) return []; const e = n[j] > 1 ? Math.min(paso + suelto, (q - p) / (n[j] - 1)) : 0, w = e * (n[j] - 1), c = Math.max(p + w / 2, Math.min(q - w / 2, S.tv)); return Array.from({ length: n[j] }, (_, i) => c - w / 2 + e * i); });
  }
  const memo = new Map(), tramosDe = (cl, u, ok) => { const q = cl + u.toFixed(3); if (!memo.has(q)) memo.set(q, tramos(v => ok(u, v))); return memo.get(q); };
  function filas(cl, k, u0, paso, pasoFila, ok, fin, suelto) {               // las menos filas posibles, parejas; si sobra fondo, mas aire entre ellas
    for (const [du, dp] of S.firme ? [[0, 0]] : [[.30, .20], [.15, .10], [0, 0]]) { const us = []; for (let u = u0 + du; u <= fin + .001; u += pasoFila + dp) us.push(u); if (S.atrasPrimero && cl !== 'a') us.reverse(); const T = us.map(u => tramosDe(cl, u, ok)), C = T.map(t => t.reduce((s, x) => s + cupo(x, paso), 0));
      for (let r = 1; r <= us.length; r++) { if (C.slice(0, r).reduce((s, x) => s + x, 0) < k) continue; if (r === us.length && du) break; const n = new Array(r).fill(0); for (let i = 0; i < k; i++) { let b = -1; for (let j = 0; j < r; j++) if (n[j] < C[j] && (b < 0 || n[j] < n[b])) b = j; n[b]++; } return n.flatMap((q, j) => q ? enFila(T[j], q, paso, suelto).map(v => [us[j], v]) : []); } } return null;
  }
  const nada = () => ({ mesas: [], sillas: [], altas: [], bancos: [] });
  const F = {
    auditorio(n) { const lib = S.libre.auditorio ?? [], p = filas('a', n, S.filas, m.paso, m.fila, (u, v) => silla([...a(u, v), haciaTV], lib), U0 - .3, .06); return p && { ...nada(), sillas: p.map(q => [...a(...q), haciaTV]) }; },
    escuela(n) {
      const k = Math.ceil(n / 2), lib = k > 1 || S.firme ? S.libre.escuela ?? [] : [], du = m.d + m.atras; const r = nada();
      if (S.linea) { const u = S.pupitres, w = Math.min(.70, L * k / n); if (n > 5) return null; for (let i = 0; i < k; i++) r.mesas.push([...a(u + m.d / 2, S.linea + (i - (k - 1) / 2) * L), latV]); for (let i = 0; i < n; i++) r.sillas.push([...a(u + du, S.linea + .055 + (i - (n - 1) / 2) * w), haciaTV]); return r.mesas.every(q => cabe(huella.mesa(m, q), [])) && r.sillas.every(q => silla(q)) ? r : null; }
      const p = filas(k > 1 ? 'e' : 'e1', k, S.pupitres, L + .01, m.pupitre, (u, v) => cabe(huella.mesa(m, [...a(u + m.d / 2, v), latV]), lib) && [-.30, .30].every(d => silla([...a(u + du, v + d), haciaTV], lib)), U0 - m.d - m.atras - m.es, .08); if (!p) return null;
      p.forEach(([u, v], i) => { r.mesas.push([...a(u + m.d / 2, v), latV]); for (const d of i === k - 1 && n % 2 ? [0] : [-.30, .30]) r.sillas.push([...a(u + du, v + d), haciaTV]); }); return r;
    },
    reunion(n) {
      if (S.baja) {                                                      // alrededor de la mesa baja que ya existe, frente al sofa
        const { x, y, lx, ly } = S.baja, r = nada(), [o, p, q] = [[0, 0, 0], [1, 0, 0], [2, 0, 0], [3, 0, 0], [2, 1, 1], [3, 1, 1], [4, 1, 1], [3, 2, 2], [4, 2, 2]][n] ?? []; if (o === undefined) return null; const w = [0, 0, .8, .62, .55][o];
        for (let i = 0; i < o; i++) r.sillas.push([x - lx - .34, y + (i - (o - 1) / 2) * w, 0]); for (const [k, t] of [[p, 1], [q, -1]]) for (let i = 0; i < k; i++) r.sillas.push([x + (i - (k - 1) / 2) * .58, y + t * (ly + .34), -90 * t]); return r.sillas.every(z => silla(z)) ? r : null;
      }
      const J = S.junta, x = J.eje === 'x', g = x ? 0 : 90, pon = (s, t) => x ? [s, t] : [t, s], cs = x ? J.c : [J.c[1], J.c[0]], min = (J.min ?? []).reduce((q, [d, c]) => n >= d ? c : q, 1);
      for (const paso of [.74, .60]) for (let c = min; c <= 6; c++) { const q = Math.floor(L * c / paso + .001);
        for (const e of n % 2 ? [1, 2] : [0, 2, 1]) { const A = Math.ceil((n - e) / 2), B = n - e - A; if (n < e || A > q || (A === 0 && e < n)) continue;
          for (const dt of [0, .05, -.05, .1, -.1, .15, -.15]) for (const ds of [0, .1, -.1, .2, -.2, .3, -.3, .45, -.45, .6, -.6]) { const s0 = cs[0] + ds, t0 = cs[1] + dt, r = nada();
            for (let i = 0; i < c; i++) for (const t of [-1, 1]) r.mesas.push([...pon(s0 + (i - (c - 1) / 2) * (L + .004), t0 + t * (m.d / 2 + .002)), g]);
            [[A, 1], [B, -1]].forEach(([k, t]) => { const w = Math.min(.80, L * c / k); for (let i = 0; i < k; i++) r.sillas.push([...pon(s0 + (i - (k - 1) / 2) * w, t0 + t * (m.d + m.atras)), g + (x ? -90 : 90) * t]); });
            for (let i = 0; i < e; i++) { const t = i ? -1 : 1; r.sillas.push([...pon(s0 + t * (L * c / 2 + m.atras), t0), g + (t > 0 ? 180 : 0)]); }
            if (r.mesas.every(z => cabe(huella.mesa(m, z), [])) && r.sillas.every(z => silla(z))) return r; } } } return null;
    },
    herradura(n) {                                                       // mesas en U, abiertas hacia la TV, con la gente por fuera
      if (!S.u) return null; const O = []; for (let b = 2; b <= 4; b++) for (let c = 1; c <= 4; c++) O.push([b, c, 2 * b + 4 * c]); O.sort((p, q) => p[2] - q[2] || p[1] - q[1]);
      for (const [b, c, tot] of O) { if (tot < n) continue; const lado = Math.min(2 * c, Math.max(Math.round(n * c / (b + 2 * c)), Math.ceil((n - 2 * b) / 2))), base = n - 2 * lado; if (base < 0) continue;
        for (const du of [0, .1, -.1, .2, -.2, .3, -.3, .5, -.5, .7, .9, 1.1, 1.3]) for (const dv of [0, .05, -.05, .1, -.1, .2, -.2, .3]) { const ub = S.u[0] + du, vc = S.u[1] + dv, r = nada();
          for (let i = 0; i < b; i++) r.mesas.push([...a(ub, vc + (i - (b - 1) / 2) * (L + .004)), latV]); for (const t of [-1, 1]) for (let i = 0; i < c; i++) r.mesas.push([...a(ub - m.d / 2 - .004 - L / 2 - i * (L + .004), vc + t * (L * b / 2 - m.d / 2)), latV + 90]);
          const wb = Math.min(.75, L * b / base); for (let i = 0; i < base; i++) r.sillas.push([...a(ub + m.d / 2 + m.atras, vc + (i - (base - 1) / 2) * wb), haciaTV]);
          const wl = Math.min(.75, L * c / lado); for (const t of [-1, 1]) for (let i = 0; i < lado; i++) r.sillas.push([...a(ub - m.d / 2 - L * c / 2 + (i - (lado - 1) / 2) * wl, vc + t * (L * b / 2 + m.atras)), X ? -90 * t : t > 0 ? 180 : 0]);
          if (Math.min(...r.mesas.map(q => q[X ? 0 : 1])) - L / 2 > 1.05 && r.mesas.every(z => cabe(huella.mesa(m, z), [])) && r.sillas.every(z => silla(z))) return r; } } return null;
    },
    coctel(n) { const k = Math.ceil(n / 4), r = nada(); if (k > S.altas.length) return null; for (let i = 0; i < k; i++) { const [x, y] = S.altas[i], q = Math.floor(n / k) + (i < n % k), a0 = q === 4 ? 45 : i * 77; r.altas.push([x, y]); for (let j = 0; j < q; j++) { const g = (a0 + j * 360 / q) * rad; r.bancos.push([x + .56 * Math.cos(g), y + .56 * Math.sin(g), g / rad + 180]); } } return r; },
  };
  const topes = {}; const propios = f => S.propios?.[f] ?? 0, hace = (f, n) => n > (S.tope?.[f] ?? 999) ? null : n <= propios(f) ? nada() : F[f](n - propios(f));
  return { m, hace, propios, maximo(f) { if (!topes[f]) { let n = MINIMO[f]; while (hace(f, n + 1)) n++; topes[f] = n; } return topes[f]; }, extras: (r, E) => { const Q = [...r.mesas.map(q => huella.mesa(m, q)), ...r.sillas.map(q => huella.silla(m, q)), ...S.fijo], v = []; for (const e of E) { const h = huella.extra(e), ok = !E.some((o, i) => v[i] && o.tipo === e.tipo) && !Q.some(q => chocan(q, h)); if (ok) Q.push(h); v.push(ok); } return v; } };
}
