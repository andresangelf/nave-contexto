// Ensayo del servicio real, sin tocar Meta: NAVE_LLAVE=… deno run -A pruebas/probar-servicio.ts <url> <foto.jpg>
const [url, foto] = Deno.args, llave = Deno.env.get("NAVE_LLAVE")!;
let mal = 0; const ver = (n: string, c: boolean, d: unknown = "") => { if (!c) mal++; console.log(`${c ? "✓" : "✗ FALLA"} ${n}`, c ? "" : JSON.stringify(d)); };
const pedir = async (accion: string, x: Record<string, unknown> = {}, k = llave) => { const r = await fetch(`${url}/functions/v1/senal`, { method: "POST", headers: { "Content-Type": "application/json", "x-nave-llave": k }, body: JSON.stringify({ accion, ...x }) }); return { s: r.status, j: await r.json() }; };
ver("Vincular la primera Mac", (await pedir("vincular", { nombre: "Prueba" })).s === 200);
ver("Otra llave no entra", (await pedir("estado", {}, "x".repeat(43))).s === 401);
ver("Otra Mac no se puede vincular", (await pedir("vincular", { nombre: "Intruso" }, "x".repeat(43))).s === 401);
ver("El reloj exige su llave", (await pedir("tick")).s === 401);
const e = await pedir("estado"); ver("Responde el estado y el reloj late", e.s === 200 && !!e.j.ultimo_latido, e);
const bytes = Deno.readFileSync(foto), s = await pedir("subida", { extension: "jpg", peso: bytes.length });
const subir = await fetch(s.j.url, { method: "PUT", headers: { "Content-Type": "image/jpeg" }, body: bytes }); ver("Sube un archivo", subir.ok, await subir.text());
const d = await pedir("direccion", { objeto: s.j.objeto }); const baja = await fetch(d.j.url); ver("El enlace temporal abre la foto", (await baja.arrayBuffer()).byteLength === bytes.length && baja.headers.get("content-type") === "image/jpeg");
const pub = await fetch(`${url}/storage/v1/object/public/senal/${s.j.objeto}`); ver("Sin enlace temporal no se ve", !pub.ok, pub.status); await pub.body?.cancel();
const id = crypto.randomUUID(), q = { red: "instagram", clase: "imagen", texto: "", enlace: "", titulo: "", primerComentario: "", archivos: [{ clase: "imagen", ruta: s.j.objeto, peso: 1, alt: "", etiquetas: [] }], parametros: {} };
const hora = new Date(Date.now() + 20_000);
ver("Programa un ensayo", (await pedir("programar", { id, marca: "cafe", publicar_el: new Date(Date.now() + 3600_000).toISOString(), paquete: q, ensayo: true })).s === 200);
ver("Lo mueve", (await pedir("mover", { id, publicar_el: hora.toISOString() })).s === 200);
const id2 = crypto.randomUUID(); await pedir("programar", { id: id2, marca: "cafe", publicar_el: new Date(Date.now() + 3600_000).toISOString(), paquete: { ...q, archivos: [] }, ensayo: true });
ver("Cancela otro", (await pedir("cancelar", { id: id2 })).s === 200 && (await pedir("consultar", { ids: [id2] })).j.trabajos[0].estado === "cancelado");
ver("No acepta rutas ajenas", (await pedir("programar", { id: id2, marca: "cafe", publicar_el: hora.toISOString(), paquete: { ...q, archivos: [{ ruta: "https://otro.sitio/a.jpg" }] } })).s === 400);
let t: any; for (let i = 0; i < 18; i++) { t = (await pedir("consultar", { ids: [id] })).j.trabajos[0]; if (["publicado", "fallido"].includes(t.estado)) break; await new Promise((r) => setTimeout(r, 5000)); }
const at = (Date.parse(t.publicado_el) - hora.getTime()) / 1000; ver("El reloj lo despacha solo", t.estado === "publicado" && at >= 0 && at < 65, t); console.log(`  salió ${at.toFixed(1)} s después de la hora`);
ver("Borra el archivo al terminar", (await pedir("direccion", { objeto: s.j.objeto })).s !== 200);
Deno.exit(mal ? 1 : 0);
