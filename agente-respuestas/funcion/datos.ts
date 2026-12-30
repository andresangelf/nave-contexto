// Datos sensibles: el modelo nunca los ve (minimizar.ts los tapa); el código los lee del texto original.
export type Datos = { dui?: string; correo?: string; telefono?: string; duiMalo?: boolean };

export function duiValido(ocho: string, verificador: string): boolean {
  const s = [...ocho].reduce((a, d, i) => a + Number(d) * (9 - i), 0);
  return (10 - (s % 10)) % 10 === Number(verificador);
}

const RE_DUI = /(?<!\d)(\d{8})\s*-?\s*(\d)(?!\d)/g;

export function extraer(mensajes: { autor: string; texto: string }[]): Datos {
  const out: Datos = {};
  const clientes = mensajes.filter((m) => m.autor === "cliente");
  const ultimo = clientes[clientes.length - 1];
  for (const m of [...clientes].reverse()) {
    const t = String(m.texto ?? "");
    let duiEnEste = false;
    for (const x of t.matchAll(RE_DUI)) if (duiValido(x[1], x[2])) { duiEnEste = true; if (!out.dui) out.dui = `${x[1]}-${x[2]}`; break; }
    // Un número con forma de DUI que no valida, en el mensaje más reciente: se le pide revisarlo.
    if (m === ultimo && !duiEnEste && !out.dui && /(?<!\d)\d{8}\s*-\s*\d(?!\d)|(?<!\d)\d{9}(?!\d)/.test(t)) out.duiMalo = true;
    if (!out.correo) { const e = /[\w.+-]+@[\w-]+(\.[\w-]+)+/.exec(t); if (e) out.correo = e[0].toLowerCase(); }
    if (!out.telefono) {
      const sinDui = t.replace(RE_DUI, " ");
      const tel = /(?<!\d)(?:\+?503[\s-]?)?([267]\d{3})[\s-]?(\d{4})(?!\d)/.exec(sinDui);
      if (tel) out.telefono = `${tel[1]}${tel[2]}`;
    }
  }
  return out;
}
