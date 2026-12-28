import Foundation
import NaveCore
import CoreGraphics
import ImageIO

// Revisa el motor contra el Meta simulado: swift run Comprobar <carpeta de muestras>
setvbuf(stdout, nil, _IOLBF, 0)
let muestras = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let M = "http://127.0.0.1:8099"
nonisolated(unsafe) var bien = 0, mal = 0
func ver(_ n: String, _ c: Bool, _ d: @autoclosure () -> Any = "") { if c { bien += 1; print("✓ \(n)") } else { mal += 1; print("✗ FALLA \(n)  \(d())") } }
func registro() async -> [[String: Any]] { let (d, _) = try! await URLSession.shared.data(from: URL(string: "\(M)/_registro")!); return (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]] ?? [] }
func limpiar() async { _ = try? await URLSession.shared.data(from: URL(string: "\(M)/_limpiar")!) }
func fallar(_ x: [String: Any]) async { var r = URLRequest(url: URL(string: "\(M)/_fallar")!); r.httpMethod = "POST"; r.httpBody = try! JSONSerialization.data(withJSONObject: x); _ = try? await URLSession.shared.data(for: r) }
func cuenta(_ r: [[String: Any]], _ ruta: String) -> Int { r.filter { $0["ruta"] as? String == ruta && $0["metodo"] as? String == "POST" }.count }
func opcion(_ r: [[String: Any]], _ ruta: String, _ k: String) -> String? { r.last { $0["ruta"] as? String == ruta && ($0["o"] as? [String: Any])?[k] != nil }.flatMap { ($0["o"] as? [String: Any])?[k] as? String } }

// MARK: Reglas
do {
    let foto = Medio(archivo: "a.jpg", nombre: "a", clase: .imagen, ancho: 1080, alto: 1350, peso: 1)
    let video = Medio(archivo: "b.mp4", nombre: "b", clase: .video, ancho: 1080, alto: 1920, peso: 1, duracion: 95)
    let c = CuentaMeta(paginaID: "P", paginaNombre: "P", instagramID: "I", instagramUsuario: "nave")
    let ctx = ContextoRevision(medios: [foto.id: foto, video.id: video], cuenta: c, nubeActiva: true)
    func av(_ p: Publicacion) -> [Aviso] { Validador.revisar(p, ctx) }
    var p = Publicacion(marca: .cafe, texto: "Hola", piezas: [Pieza(medio: foto.id, alt: "Taza")], fecha: Date().addingTimeInterval(3600))
    ver("Una foto correcta pasa sin avisos", av(p).isEmpty, av(p))
    p.texto = String(repeating: "a", count: 2201)
    ver("Texto largo frena Instagram y no Facebook", av(p).filter { $0.nivel == .impide }.map(\.red) == [.instagram])
    p.textosPropios["instagram"] = "corto"; ver("Con texto propio para Instagram ya pasa", Validador.puedeSalir(av(p)))
    p.texto = ""; p.textosPropios = [:]; p.tipo = .reel; p.piezas = [Pieza(medio: video.id)]
    ver("Reel de 95 s: Facebook pide recortar a 90", av(p).contains { $0.arreglo == .recortarVideo(pieza: p.piezas[0].id, segundos: 90) }, av(p))
    p.piezas[0].fin = 90; ver("Recortado, pasa", Validador.puedeSalir(av(p)), av(p))
    p.tipo = .texto; p.piezas = []; p.texto = "x"; ver("Texto solo: ofrece quitar Instagram", av(p).contains { $0.arreglo == .quitarRed(.instagram) })
    p.fecha = Date().addingTimeInterval(-3600); ver("Fecha pasada se frena", !Validador.puedeSalir(av(p)))
    ver("Hashtags con tildes", Reglas.hashtags("#NaveCafé y #ColoniaEscalón, no a&#b").count == 2)
    ver("Emoji cuenta como en la red", Reglas.largo("☕️👩‍🍳") == 7, Reglas.largo("☕️👩‍🍳"))
    p = Publicacion(marca: .cafe, piezas: [Pieza(medio: foto.id)], fecha: Date().addingTimeInterval(3600))
    ver("Motor: Facebook lo programa Meta", Horario.motor(.facebook, p, nube: true) == .meta)
    ver("Motor: Instagram va por la nube", Horario.motor(.instagram, p, nube: true) == .nube && Horario.motor(.instagram, p, nube: false) == .mac)
    p.facebook.primerComentario = "x"; ver("Motor: con primer comentario, la nube", Horario.motor(.facebook, p, nube: true) == .nube)
    p.tipo = .historia; ver("Motor: historia de Facebook por la nube", Horario.motor(.facebook, p, nube: true) == .nube)
    ver("Motor: LinkedIn y TikTok, recordatorio", Horario.motor(.linkedin, p, nube: true) == .recordatorio && Horario.motor(.tiktok, p, nube: true) == .recordatorio)
}

// MARK: Horario
do {
    var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/El_Salvador")!
    func d(_ s: String) -> Date { ISO8601DateFormatter().date(from: s + ":00-06:00")! }
    let s = Semilla.datos()
    let a = Horario.siguienteFranja(marca: .cafe, franjas: s.franjas, ocupadas: [], cerradas: s.fechas, desde: d("2026-12-23T13:00"), cal: cal)
    ver("Próxima hora salta 24 y 25 de diciembre", a == d("2026-12-26T07:30"), a as Any)
    let b = Horario.siguienteFranja(marca: .cafe, franjas: s.franjas, ocupadas: [d("2026-12-28T12:00")], cerradas: s.fechas, desde: d("2026-12-28T09:00"), cal: cal)
    ver("Próxima hora salta una franja ocupada", b == d("2026-12-29T07:30"), b as Any)
    let m = Horario.fechas(desde: d("2027-01-31T09:00"), .mensual, veces: 3, cal: cal)
    ver("Repetir cada mes desde el 31", m.count == 3 && m[1] == d("2027-02-28T09:00") && m[2] == d("2027-03-31T09:00"), m)
}

// MARK: Medios
let raiz = FileManager.default.temporaryDirectory.appendingPathComponent("nave-prueba-\(UUID().uuidString)")
let almacen = try Almacen(raiz: raiz)
let foto = try await almacen.importar(muestras.appendingPathComponent("foto.jpg"), marca: .cafe)
let foto45 = try await almacen.importar(muestras.appendingPathComponent("foto45.png"), marca: .cafe)
let v916 = try await almacen.importar(muestras.appendingPathComponent("v916.mp4"), marca: .cafe)
let h169 = try await almacen.importar(muestras.appendingPathComponent("h169.mov"), marca: .cafe)
ver("Lee medidas y duración", foto.ancho == 1600 && v916.alto == 1920 && abs((v916.duracion ?? 0) - 5) < 0.1 && v916.tieneAudio, v916)
do {
    let d = raiz.appendingPathComponent("p.jpg")
    let peso = try Medios.prepararImagen(almacen.ruta(foto), proporcion: 0.8, encuadre: Encuadre(), pesoMaximo: 8_000_000, destino: d)
    let i = Medios.imagen(d, maximo: 5000)!
    ver("Foto a 4:5 en JPEG", i.width == 1080 && i.height == 1350 && peso < 8_000_000, "\(i.width)x\(i.height)")
    var e = Encuadre(); e.modo = .ajustar; e.fondo = "E55C41"
    _ = try Medios.prepararImagen(almacen.ruta(foto), proporcion: 9.0/16, encuadre: e, pesoMaximo: 8_000_000, destino: d)
    let j = Medios.imagen(d, maximo: 5000)!
    let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(j, in: CGRect(x: -20, y: -20, width: j.width, height: j.height))
    let px = c.data!.bindMemory(to: UInt8.self, capacity: 4)
    ver("Ajustar usa el fondo de marca", j.height == 1920 && abs(Int(px[0]) - 0xE5) < 4 && abs(Int(px[1]) - 0x5C) < 4, [px[0], px[1], px[2]])
    // El recorte de arriba muestra la parte de arriba
    let r = GeometriaEncuadre.recorte(ancho: 100, alto: 200, proporcion: 1, { var x = Encuadre(); x.y = -1; return x }())
    ver("Mover el encuadre hacia arriba", r.minY == 0 && abs(r.height - 0.5) < 0.001, r)
}
do {
    let d = raiz.appendingPathComponent("v.mp4")
    var p = Pieza(medio: h169.id); p.inicio = 1; p.fin = 5; p.sinAudio = true
    _ = try await Medios.prepararVideo(almacen.ruta(h169), medio: h169, pieza: p, proporcion: 9.0/16, pesoMaximo: 48_000_000, destino: d)
    let m = try await Medios.inspeccionar(d, archivo: "v.mp4", marca: nil)
    ver("Video horizontal a 9:16, 4 s, sin audio", m.ancho == 1080 && m.alto == 1920 && abs((m.duracion ?? 0) - 4) < 0.15 && !m.tieneAudio, m)
    let t0 = Date(); _ = try await Medios.prepararVideo(almacen.ruta(v916), medio: v916, pieza: Pieza(medio: v916.id), proporcion: 9.0/16, pesoMaximo: 48_000_000, destino: d)
    let n = try await Medios.inspeccionar(d, archivo: "v.mp4", marca: nil)
    ver("Video que ya sirve no se recomprime", n.codec == "avc1" && Date().timeIntervalSince(t0) < 2 && abs(Double(n.peso - v916.peso)) < 200_000, n)
    let q = try await Medios.prepararVideo(almacen.ruta(h169), medio: h169, pieza: Pieza(medio: h169.id), proporcion: nil, pesoMaximo: 2_000_000, destino: d)
    let z = try await Medios.inspeccionar(d, archivo: "v.mp4", marca: nil)
    ver("Video baja al peso pedido sin perder duración", q <= 2_000_000 && abs((z.duracion ?? 0) - 8) < 0.3, "\(q) \(z.duracion ?? 0)")
}

// MARK: Publicar contra el Meta simulado
let caja = CajaEnMemoria()
let central = Central(almacen: almacen, caja: caja, hacerGraph: { t, v in Graph(token: t, version: v, base: M, baseVideo: M, baseSubida: M) })
central.pausa = 0.05; central.cambiar { $0.medios = [foto, foto45, v916, h169] }
await central.buscarPaginas(token: " token ")
if case .paginas(let ps) = central.conexion {
    ver("Conectar: lista páginas y detecta la que solo se puede leer", ps.count == 2 && ps[0].instagramUsuario == "nave.cafesv" && !ps[1].puedePublicar)
    await central.asignar(ps[0], a: .cafe)
} else { ver("Conectar", false, central.conexion) }
let enDisco = (try? String(contentsOf: raiz.appendingPathComponent("datos.json"), encoding: .utf8)) ?? ""
almacen.esperarEscritura()
ver("El permiso no toca el disco", !((try? String(contentsOf: raiz.appendingPathComponent("datos.json"), encoding: .utf8)) ?? enDisco).contains("tok-pagina") && caja.leer("meta.cafe") == "tok-pagina")

@MainActor func ahora(_ n: String, _ p: Publicacion, _ extra: (Publicacion, [[String: Any]]) -> Bool = { _, _ in true }) async {
    await limpiar(); await central.publicarAhora(p)
    let r = central.publicacion(p.id), g = await registro()
    ver(n, r?.estado == .publicada && r!.envios.allSatisfy { !$0.idsRemotos.isEmpty && $0.nota == nil } && extra(r!, g), r?.envios.map { "\($0.red) \($0.estado) \($0.error ?? "") \($0.nota ?? "")" } as Any)
}
var p = Publicacion(marca: .cafe, texto: "Café de hoy #NaveCafé", piezas: [Pieza(medio: foto45.id, alt: "Una taza")])
p.instagram.primerComentario = "#SanSalvador"; p.instagram.colaboradores = ["@nave.company", ""]; p.piezas[0].etiquetados = [.init(usuario: "@angel", x: 0.2, y: 0.3)]
await ahora("Foto a Instagram y Facebook con extras", p) { _, g in opcion(g, "IG1/media", "collaborators") == "[\"nave.company\"]" && opcion(g, "IG1/media", "alt_text") == "Una taza" && opcion(g, "IG1/media", "user_tags")?.contains("\"angel\"") == true }
p = Publicacion(marca: .cafe, tipo: .carrusel, texto: "Tres", piezas: [Pieza(medio: foto.id), Pieza(medio: foto45.id), Pieza(medio: foto.id)])
await ahora("Carrusel a las dos redes", p) { _, g in opcion(g, "IG1/media", "children")?.split(separator: ",").count == 3 }
p = Publicacion(marca: .cafe, tipo: .carrusel, texto: "Mixto", redes: [.instagram], piezas: [Pieza(medio: foto.id), Pieza(medio: v916.id)]); await ahora("Carrusel mixto en Instagram", p)
p = Publicacion(marca: .cafe, tipo: .reel, texto: "Reel", piezas: [Pieza(medio: v916.id, portada: 2)]); p.piezas[0].portadaMedio = foto45.id
await ahora("Reel con portada propia", p) { _, g in opcion(g, "IG1/media", "cover_url") != nil && cuenta(g, "PAG1/video_reels") == 2 }
p = Publicacion(marca: .cafe, tipo: .historia, piezas: [Pieza(medio: foto.id), Pieza(medio: v916.id)]); await ahora("Dos historias en cada red", p) { r, g in r.envios.allSatisfy { $0.idsRemotos.count == 2 } && cuenta(g, "IG1/media_publish") == 2 }
p = Publicacion(marca: .cafe, tipo: .post, texto: "Video", piezas: [Pieza(medio: h169.id)]); p.proporcion = .cuadrado; await ahora("Video en el feed", p)
p = Publicacion(marca: .cafe, tipo: .texto, texto: "Aviso", redes: [.facebook]); p.facebook.enlace = "https://nave.company"; await ahora("Texto con enlace en Facebook", p) { _, g in opcion(g, "PAG1/feed", "link") == "https://nave.company" }

// Fallas
await limpiar(); await fallar(["ruta": "media_publish", "code": 2, "mensaje": "corte", "despues": true, "status": 500])
p = Publicacion(marca: .cafe, texto: "Una vez", redes: [.instagram], piezas: [Pieza(medio: foto45.id)]); await central.publicarAhora(p)
var e = central.publicacion(p.id)!.envios[0]
ver("Falla pasajera: queda para reintentar", e.estado == .programado && e.proximoIntento != nil && e.contenedores.count == 1, e)
await central.reintentar(p.id, .instagram); e = central.publicacion(p.id)!.envios[0]
var reg = await registro()
ver("Al reintentar no publica dos veces", e.estado == .publicado && cuenta(reg, "IG1/media_publish") == 1, e)

await limpiar(); await fallar(["ruta": "media_publish", "code": 2, "mensaje": "corte", "despues": true, "status": 500])
p = Publicacion(marca: .cafe, tipo: .historia, redes: [.instagram], piezas: [Pieza(medio: foto.id), Pieza(medio: foto45.id)]); await central.publicarAhora(p); await central.reintentar(p.id, .instagram)
e = central.publicacion(p.id)!.envios[0]; reg = await registro()
ver("Historias cortadas a la mitad siguen donde quedaron", e.estado == .publicado && e.idsRemotos.count == 2 && cuenta(reg, "IG1/media_publish") == 2, e)

// Programar
await limpiar()
p = Publicacion(marca: .cafe, texto: "Mañana", piezas: [Pieza(medio: foto45.id)], fecha: Date().addingTimeInterval(86400)); await central.programar(p)
var q = central.publicacion(p.id)!; reg = await registro()
ver("Programar: Facebook en Meta, Instagram en esta Mac", q.estado == .programada && q.envios.first { $0.red == .facebook }?.motor == .meta && q.envios.first { $0.red == .instagram }?.motor == .mac && opcion(reg, "PAG1/feed", "scheduled_publish_time") != nil && cuenta(reg, "IG1/media") == 0, q.envios)
let idFB = q.envios.first { $0.red == .facebook }!.idsRemotos[0]
await central.mover(p.id, a: Date().addingTimeInterval(2 * 86400)); reg = await registro()
ver("Mover también la mueve en Meta", opcion(reg, idFB, "scheduled_publish_time") != nil)
await central.eliminar(p.id); reg = await registro()
ver("Eliminar la quita de Meta", reg.contains { $0["metodo"] as? String == "DELETE" && $0["ruta"] as? String == idFB } && central.publicacion(p.id) == nil)

p = Publicacion(marca: .cafe, tipo: .historia, redes: [.instagram], piezas: [Pieza(medio: foto.id)], fecha: Date().addingTimeInterval(2)); await central.programar(p)
await central.latido(); ver("Antes de la hora no sale", central.publicacion(p.id)!.estado == .programada)
try await Task.sleep(for: .seconds(2.2)); await central.latido(); ver("A la hora sale sola", central.publicacion(p.id)!.estado == .publicada)

p = Publicacion(marca: .systems, texto: "Sin cuenta", piezas: [Pieza(medio: foto45.id)], fecha: Date().addingTimeInterval(86400)); await central.programar(p)
ver("Sin cuenta queda en el calendario", central.publicacion(p.id)!.estado == .planificada)

p = Publicacion(marca: .cafe, texto: "Tarde", redes: [.instagram], piezas: [Pieza(medio: foto45.id)], fecha: Date().addingTimeInterval(5)); await central.programar(p)
central.ahora = { Date().addingTimeInterval(3 * 3600) }
await central.latido(); q = central.publicacion(p.id)!
ver("Si la Mac durmió, pregunta antes de publicar tarde", q.estado == .conError && q.envios[0].error?.contains("apagada") == true, q.envios)
central.ahora = { Date() }

// Persistencia
almacen.esperarEscritura()
let otra = Central(almacen: almacen, caja: caja); let n1 = otra.publicaciones.count, n2 = central.publicaciones.count
ver("Al reabrir está todo", n1 == n2 && n1 > 8)
try Data("{roto".utf8).write(to: raiz.appendingPathComponent("datos.json"))
let rota = almacen.leer(); ver("Si el archivo se daña, usa el respaldo", rota.datos != nil && rota.aviso != nil, rota.aviso as Any)
let csv = Exportar.csv([{ var x = Publicacion(marca: .cafe, texto: "=SUMA(1)"); x.fecha = Date(); return x }()])
let horas: [(String, Int, Int)] = [("9", 9, 0), ("9:30 pm", 21, 30), ("930", 9, 30), ("6 p. m.", 18, 0), ("18:45", 18, 45), ("12:00 a. m.", 0, 0), ("12", 12, 0), ("3", 15, 0), ("03:15", 3, 15)]
ver("Lee la hora como salga", horas.allSatisfy { let r = Formato.leerHora($0.0); return r?.0 == $0.1 && r?.1 == $0.2 } && Formato.leerHora("25:10") == nil && Formato.leerHora("x") == nil && Formato.leerHora(Formato.hora(Date(timeIntervalSince1970: 1_798_480_800))) != nil)
ver("CSV sin fórmulas escondidas", csv.contains("\"'=SUMA(1)\""))
try? FileManager.default.removeItem(at: raiz)
print("\n\(bien) bien, \(mal) mal"); exit(mal == 0 ? 0 : 1)
