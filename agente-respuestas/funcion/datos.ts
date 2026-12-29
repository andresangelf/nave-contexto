// Datos sensibles: el modelo nunca los ve (minimizar.ts los tapa); el código los lee del texto original.
export type Datos = { dui?: string; correo?: string };

export function duiValido(ocho: string, verificador: string): boolean {
  const s = [...ocho].reduce((a, d, i) => a + Number(d) * (9 - i), 0);
  return (10 - (s % 10)) % 10 === Number(verificador);
}

export function extraer(mensajes: { autor: string; texto: string }[]): Datos {
  const out: Datos = {};
  for (const m of [...mensajes].reverse()) {
    if (m.autor !== "cliente") continue;
    const t = String(m.texto ?? "");
    if (!out.dui) for (const x of t.matchAll(/(?<!\d)(\d{8})\s*-?\s*(\d)(?!\d)/g)) if (duiValido(x[1], x[2])) { out.dui = `${x[1]}-${x[2]}`; break; }
    if (!out.correo) { const e = /[\w.+-]+@[\w-]+(\.[\w-]+)+/.exec(t); if (e) out.correo = e[0].toLowerCase(); }
  }
  return out;
}
