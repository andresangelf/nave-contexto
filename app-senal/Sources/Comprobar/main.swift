import Foundation
import NaveCore
import CoreGraphics
import ImageIO

// Cada tramo va en su función: como un solo bloque, el compilador pasa de 10 GB de memoria.
// Revisa el motor contra el Meta simulado: swift run Comprobar <carpeta de muestras>
setvbuf(stdout, nil, _IOLBF, 0)
let muestras = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
let M = "http://127.0.0.1:8099"
nonisolated(unsafe) var bien = 0, mal = 0
@MainActor func fueraDePlazo(_ b: Buzon, _ vieja: Conversacion) async throws {
    let no = await b.responder(vieja.id, "No se pierde"); ver("Mensajes: si ya no se puede responder, el texto vuelve a la caja", !no && b.borradores[vieja.id] == "No se pierde"); b.borradores = [:]
}
func pintar(_ u: URL, _ w: Int, _ h: Int) throws {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    for i in 0..<40 { c.setFillColor(CGColor(srgbRed: Double(i % 5) / 5, green: Double(i % 7) / 7, blue: Double(i % 3) / 3, alpha: 1)); c.fill(CGRect(x: i * w / 40, y: i * h / 60, width: w / 9, height: h / 3)) }
    let d = CGImageDestinationCreateWithURL(u as CFURL, "public.png" as CFString, 1, nil)!; CGImageDestinationAddImage(d, c.makeImage()!, nil); if !CGImageDestinationFinalize(d) { throw ErrorNave("no pintó") }
}
func ver(_ n: String, _ c: Bool, _ d: @autoclosure () -> Any = "") { if c { bien += 1; print("✓ \(n)") } else { mal += 1; print("✗ FALLA \(n)  \(d())") } }
func registro() async -> [[String: Any]] { let (d, _) = try! await URLSession.shared.data(from: URL(string: "\(M)/_registro")!); return (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]] ?? [] }
func limpiar() async { _ = try? await URLSession.shared.data(from: URL(string: "\(M)/_limpiar")!) }
func fallar(_ x: [String: Any]) async { var r = URLRequest(url: URL(string: "\(M)/_fallar")!); r.httpMethod = "POST"; r.httpBody = try! JSONSerialization.data(withJSONObject: x); _ = try? await URLSession.shared.data(for: r) }
func cuenta(_ r: [[String: Any]], _ ruta: String) -> Int { r.filter { $0["ruta"] as? String == ruta && $0["metodo"] as? String == "POST" }.count }
func opcion(_ r: [[String: Any]], _ ruta: String, _ k: String) -> String? { r.last { $0["ruta"] as? String == ruta && ($0["o"] as? [String: Any])?[k] != nil }.flatMap { ($0["o"] as? [String: Any])?[k] as? String } }

// MARK: Reglas
@MainActor func tramo1() async throws {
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
try await tramo1()

// MARK: Horario
@MainActor func tramo2() async throws {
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
try await tramo2()

// MARK: Mensajes sin contenido
@MainActor func tramo3() async throws {
    let viejo = Adjunto(clase: .otro), nuevo = Adjunto(clase: .otro, nombre: "Lo que diga la nube"), m = Mensaje(id: "x", autor: .cliente, texto: "", fecha: Date(), adjuntos: [viejo])
    ver("Un mensaje de WhatsApp sin texto dice dónde leerlo", viejo.titulo(.whatsapp).contains("Léelo en el celular") && nuevo.titulo(.whatsapp) == "Lo que diga la nube" && m.resumen(.whatsapp) == "Sin texto. Léelo en el celular")
    ver("En Instagram y Facebook y en los archivos no cambia", viejo.titulo(.instagram) == Adjunto.Clase.otro.nombre && m.resumen(.facebook) == m.resumen && Adjunto(clase: .archivo).titulo(.whatsapp) == "Archivo" && Mensaje(id: "y", autor: .cliente, texto: "Hola", fecha: Date(), adjuntos: [viejo]).resumen(.whatsapp) == "Hola")
}
try await tramo3()

// MARK: Lo que agrega cada versión
@MainActor func tramo4() async throws {
    let r = FileManager.default.temporaryDirectory.appendingPathComponent("nave-prueba-\(UUID().uuidString)"), a = try Almacen(raiz: r); defer { try? FileManager.default.removeItem(at: r) }
    var d = Datos(); d.textos = [.init(nombre: "Horario", contenido: "h", clase: .texto, marca: .cafe), .init(nombre: "/salas · Primer contacto", contenido: "s", clase: .respuesta, marca: .cafe), .init(nombre: "Mía", contenido: "m", clase: .respuesta, marca: .cafe)]
    let ids = d.textos.map(\.id); a.guardar(d); a.esperarEscritura()
    let c = Central(almacen: a, caja: CajaEnMemoria()), t = c.datos.textos
    ver("Agrega /distribucion a las respuestas de Café sin mover ni cambiar las demás", t.count == 4 && t[2].nombre.hasPrefix("/distribucion") && t[2].clase == .respuesta && t[2].marca == .cafe && t.map(\.id).filter { ids.contains($0) } == ids, t.map(\.nombre))
    ver("El texto queda completo, con tú y sin sangría", t[2].contenido.hasPrefix("¿Qué tipo de distribución te gustaría?\n\nTenemos:\n\n1. *Formato auditorio*") && t[2].contenido.components(separatedBy: "\n").count == 7 && !t[2].contenido.contains("le gustaría") && !t[2].contenido.contains("  "), t[2].contenido)
    a.esperarEscritura(); ver("Se guarda y no se repite al abrir otra vez", Central(almacen: a, caja: CajaEnMemoria()).datos.textos.count == 4)
    c.cambiar { $0.textos.removeAll { $0.nombre.hasPrefix("/distribucion") } }; try await Task.sleep(for: .seconds(1.5)); a.esperarEscritura()
    ver("Si se quita, no vuelve a aparecer", Central(almacen: a, caja: CajaEnMemoria()).datos.textos.count == 3)
    var x = Datos(); x.textos = [.init(nombre: "/distribucion", contenido: "la suya", clase: .respuesta, marca: .cafe)]; a.guardar(x); a.esperarEscritura()
    ver("Si ya había una con ese comando, se respeta", Central(almacen: a, caja: CajaEnMemoria()).datos.textos.map(\.contenido) == ["la suya"])
}
try await tramo4()

// MARK: Medios
let raiz = FileManager.default.temporaryDirectory.appendingPathComponent("nave-prueba-\(UUID().uuidString)")
let almacen = try Almacen(raiz: raiz)
let foto = try await almacen.importar(muestras.appendingPathComponent("foto.jpg"), marca: .cafe)
let foto45 = try await almacen.importar(muestras.appendingPathComponent("foto45.png"), marca: .cafe)
let v916 = try await almacen.importar(muestras.appendingPathComponent("v916.mp4"), marca: .cafe)
let h169 = try await almacen.importar(muestras.appendingPathComponent("h169.mov"), marca: .cafe)
ver("Lee medidas y duración", foto.ancho == 1600 && v916.alto == 1920 && abs((v916.duracion ?? 0) - 5) < 0.1 && v916.tieneAudio, v916)
@MainActor func tramo5() async throws {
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
try await tramo5()
@MainActor func tramo6() async throws {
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
try await tramo6()

// MARK: Publicar contra el Meta simulado
let caja = CajaEnMemoria()
let central = Central(almacen: almacen, caja: caja, hacerGraph: { t, v in Graph(token: t, version: v, base: M, baseVideo: M, baseSubida: M) })
central.pausa = 0.05; central.cambiar { $0.medios = [foto, foto45, v916, h169] }
await central.buscarPaginas(token: " token ")
if case .paginas(let ps) = central.conexion {
    ver("Conectar: lista páginas y detecta la que solo se puede leer", ps.count == 3 && ps[0].instagramUsuario == "nave.cafesv" && !ps[1].puedePublicar)
    await central.asignar(ps[0], a: .cafe)
} else { ver("Conectar", false, central.conexion) }
ver("Conectar: anota los permisos aceptados y guarda el de la persona en el Llavero", central.datos.permisos == ["ads_read", "pages_manage_posts", "pages_messaging", "pages_show_list"] && caja.leer("meta.usuario") != nil && central.datos.permisoVence != nil)
@MainActor func tramo7() async throws {
    let viejo = #"{"version":1,"publicaciones":[],"medios":[],"textos":[],"plantillas":[],"fechas":[],"franjas":[],"cuentas":{},"preferencias":{"marcaActiva":"systems"}}"#
    let d = try? Almacen.decodificador().decode(Datos.self, from: Data(viejo.utf8))
    ver("Un archivo de la versión anterior se abre igual", d?.preferencias.marcaActiva == .systems && d?.permisos == [])
}
try await tramo7()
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

// Leer los datos mientras se cambian, como hacen «Guardar lo escrito», «Agregar» y «Listo», cerraba la app.
@MainActor func tramo8() async throws {
    let n = central.datos.textos.count; central.cambiar { $0.textos.append(.init(nombre: "Prueba", contenido: "a\n\nb", clase: .respuesta, marca: central.marca)) }
    ver("Cambiar los datos permite leerlos a la vez", central.datos.textos.count == n + 1 && central.datos.textos.last?.marca == central.marca); central.cambiar { $0.textos.removeLast() }
}
try await tramo8()

// MARK: Mensajes
func llega(_ x: [String: Any]) async { var r = URLRequest(url: URL(string: "\(M)/_llega")!); r.httpMethod = "POST"; r.httpBody = try! JSONSerialization.data(withJSONObject: x); _ = try? await URLSession.shared.data(for: r) }
@MainActor func tramo9() async throws {
    let b = central.buzon; var avisos: [(String, String, String)] = []; b.avisar = { avisos.append(($0, $1, $2)) }
    b.borrarTodo(); await b.latido(forzar: true)
    let cs = b.de(.cafe), l = cs.first { $0.nombre == "Lucía Prado" }, i = cs.first { $0.canal == .instagram }
    ver("Mensajes: junta Facebook e Instagram, lo más nuevo primero", cs.count == 4 && cs[0].nombre == "Lucía Prado" && i?.usuario == "@sofi.cafe", cs.map(\.nombre))
    ver("Mensajes: al conectar solo queda pendiente lo reciente sin responder", b.sinLeer(.cafe) == 2 && l?.sinLeer == 1 && avisos.isEmpty, b.sinLeer(.cafe))
    ver("Mensajes: reconoce una foto y quién respondió", i?.mensajes.first?.adjuntos.first?.clase == .imagen && cs.first { $0.nombre == "Mario Cea" }?.ultimo?.autor == .otro)
    await limpiar(); await b.latido(forzar: true); var g = await registro()
    ver("Mensajes: sin novedades no vuelve a descargar", !g.contains { ($0["ruta"] as? String)?.hasPrefix("t_") == true }, g.map { $0["ruta"] ?? "" })
    await limpiar(); let salio = await b.responder(l!.id, "Sí, la Sala 2 es para seis."); g = await registro()
    var c = b.conversacion(l!.id)!
    ver("Mensajes: responde por Facebook dentro de las 24 horas", salio && opcion(g, "PAG1/messages", "messaging_type") == "RESPONSE" && c.ultimo?.estado == .enviado && c.ultimo?.autor == .app && c.sinLeer == 0, c.ultimo as Any)
    try await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": "Perfecto, gracias"]); await b.latido(forzar: true); c = b.conversacion(l!.id)!
    ver("Mensajes: lo nuevo avisa una vez y no repite lo enviado", c.mensajes.count == 3 && c.mensajes[1].autor == .app && c.sinLeer == 1 && avisos.count == 1 && avisos[0].2 == c.id, c.mensajes)
    b.marcarLeida(c.id); ver("Mensajes: marcar como leída", b.conversacion(c.id)!.sinLeer == 0)
    try await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": "A las 7", "de": "PAG1"]); await b.latido(forzar: true)
    ver("Mensajes: avisa si alguien más acaba de responder", b.respondieronHacePoco(b.conversacion(c.id)!)?.texto == "A las 7")
    let vieja = cs.first { $0.nombre == "Ana Ruiz" }!, no = await b.responder(vieja.id, "Hola")
    ver("Mensajes: pasados 7 días no intenta responder", !no && vieja.ventana(Date()) == .cerrada)
    central.ahora = { Date().addingTimeInterval(2 * 86400) }; await limpiar(); await b.responder(i!.id, "Gracias por venir"); g = await registro(); central.ahora = { Date() }
    ver("Mensajes: entre 1 y 7 días usa la etiqueta de atención personal", opcion(g, "PAG1/messages", "tag") == "HUMAN_AGENT")
    await fallar(["ruta": "messages", "code": 10, "sub": 2018278, "mensaje": "x"]); let f = await b.responder(c.id, "Otro"); c = b.conversacion(c.id)!
    ver("Mensajes: si Meta lo rechaza, se ve por qué", !f && c.ultimo?.estado == .fallido && c.ultimo?.error?.contains("Pasó el tiempo") == true, c.ultimo as Any)
    // Fotos: una por mensaje y el texto al final
    let cruda = raiz.appendingPathComponent("prueba.png"); try pintar(cruda, 3000, 2000); let carpetaFotos = FileManager.default.temporaryDirectory.appendingPathComponent("nave-fotos-\(UUID().uuidString)")
    let f1 = try Buzon.prepararFoto(cruda, en: carpetaFotos), f2 = try Buzon.prepararFoto(cruda, en: carpetaFotos), lista = Medios.imagen(f1, maximo: 9000)
    ver("Fotos: quedan en JPEG, con un lado de hasta 2048", f1.pathExtension == "jpg" && lista?.width == 2048 && abs((lista?.height ?? 0) - 1366) < 3, [lista?.width, lista?.height])
    b.descartar(c.ultimo!.id, de: c.id); await limpiar(); let conFotos = await b.responder(c.id, "Este es el menú", imagenes: [f1, f2]); g = await registro(); c = b.conversacion(c.id)!
    let envios = g.filter { $0["ruta"] as? String == "PAG1/messages" }
    ver("Fotos: Facebook recibe cada foto y después el texto", conFotos && envios.count == 3 && ((envios[0]["archivos"] as? [String: Any])?["filedata"] as? Int ?? 0) > 1000 && (envios[2]["archivos"] as? [String: Any])?.isEmpty == true && c.mensajes.suffix(3).map(\.adjuntos.count) == [1, 1, 0] && c.ultimo?.texto == "Este es el menú", envios.map { $0["archivos"] ?? "" })
    let vista = try await b.adjunto(c.mensajes[c.mensajes.count - 2].adjuntos[0], marca: .cafe); ver("Fotos: la enviada se ve desde la copia de esta Mac", vista == (try Data(contentsOf: f2)))
    await fallar(["ruta": "messages", "code": 100, "sub": 1, "mensaje": "x"]); let media = await b.responder(c.id, "Y el texto", imagenes: [f1, f2]); c = b.conversacion(c.id)!
    ver("Fotos: si una falla, lo que faltaba vuelve a la caja", !media && c.ultimo?.estado == .fallido && b.imagenes[c.id] == [f2] && b.borradores[c.id] == "Y el texto", b.imagenes)
    b.imagenes = [:]; b.borradores = [:]
    ver("Fotos: un archivo de fuera de la carpeta temporal no se abre", Adjunto(clase: .imagen, url: "file:///etc/hosts").local == nil && Adjunto(clase: .imagen, url: "file://" + FileManager.default.temporaryDirectory.path + "/../../../etc/hosts").local == nil)
    try await fueraDePlazo(b, vieja)
    b.descartar(c.ultimo!.id, de: c.id); ver("Mensajes: descartar uno que no salió", b.conversacion(c.id)!.ultimo?.estado != .fallido)
    ver("Mensajes: Instagram mide el largo en bytes", Canal.instagram.largo("ñandú") == 7 && Canal.facebook.largo("ñandú") == 5)
    await b.borrar(c.id); await b.latido(forzar: true)
    ver("Mensajes: una conversación borrada no vuelve sola", b.conversacion(c.id) == nil)
    try await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": "Una consulta más"]); await b.latido(forzar: true)
    ver("Mensajes: si la persona escribe otra vez, llega solo lo nuevo", b.conversacion(c.id)?.mensajes.map(\.texto) == ["Una consulta más"], b.conversacion(c.id)?.mensajes as Any)
}
try await tramo9()

// MARK: Comandos, datos y formato
@MainActor func tramo10() async throws {
    let hoy = ISO8601DateFormatter().date(from: "2026-12-29T18:00:00Z")!
    func chat(_ n: String, _ canal: Canal = .whatsapp, _ u: String? = "+50370000001") -> Conversacion { .init(canal: canal, marca: .cafe, remoto: "1", persona: "1", nombre: n, usuario: u, actualizada: hoy) }
    func b(_ t: String) -> String? { Atajos.buscar(t, cursor: (t as NSString).length).map { "\($0.signo)\($0.consulta)" } }
    ver("Comandos: se abren al inicio, tras un espacio o en otra línea", b("/") == "/" && b("Hola /pre") == "/pre" && b("Hola\n@nom") == "@nom" && b("¡@") == "@" && b("👋 /pre") == "/pre" && b("@mañ") == "@mañ")
    ver("Comandos: no saltan en fechas, enlaces ni correos", b("1/2") == nil && b("y/o") == nil && b("https://nave") == nil && b("ana@nave") == nil && b("/pre ") == nil && b("") == nil && Atajos.buscar("/pre", cursor: 2) == nil)
    ver("Comandos: el rango cubre lo que se reemplaza", Atajos.buscar("👋 /pre", cursor: 7)?.rango == NSRange(location: 3, length: 4))
    let l = [TextoGuardado(nombre: "/precios · Salas y precios", contenido: "A", clase: .respuesta, marca: .cafe), .init(nombre: "/pago · Pago y factura", contenido: "B", clase: .respuesta, marca: .cafe), .init(nombre: "/ubicacion · Dirección y horario", contenido: "C", clase: .respuesta, marca: .cafe), .init(nombre: "Gracias por venir", contenido: "D", clase: .respuesta, marca: nil)]
    func r(_ q: String) -> [String] { Atajos.respuestas(l, consulta: q, para: chat("Ana"), ahora: hoy).map(\.texto) }
    ver("Comandos: filtra por comando y después por título, sin importar tildes", r("") == ["A", "B", "C", "D"] && r("p") == ["A", "B", "D"] && r("direccion") == ["C"] && r("PRE") == ["A"] && r("venir") == ["D"] && r("xyz").isEmpty && r("sa") == ["A"], r("p"))
    let ops = Atajos.respuestas(l, consulta: "", para: chat("Ana"), ahora: hoy); ver("Comandos: reconoce el comando completo", Atajos.exacta(ops, "pago")?.texto == "B" && Atajos.exacta(ops, "ubicación")?.texto == "C" && Atajos.exacta(ops, "pag") == nil && Atajos.exacta(ops, "") == nil)
    ver("Comandos: separa comando y título", ops[0].clave == "/precios" && ops[0].titulo == "Salas y precios" && ops[3].clave == "" && Atajos.partes("/solo").titulo == "Solo")
    func n(_ x: String, _ canal: Canal = .whatsapp, _ u: String? = "+50370000001") -> String? { Atajos.nombres(chat(x, canal, u)).map { "\($0.primero)|\($0.completo)" } }
    ver("Datos: el nombre sale limpio", n("María José López") == "María|María José López" && n("CARLOS") == "Carlos|Carlos" && n("ana ruiz") == "Ana|Ana Ruiz" && n("Lu 🌸✨") == "Lu|Lu" && n("J. Pérez") == "J. Pérez|J. Pérez", [n("María José López"), n("CARLOS"), n("ana ruiz"), n("Lu 🌸✨"), n("J. Pérez")])
    ver("Datos: si solo hay usuario o teléfono, no inventa un nombre", n("+50370000001") == nil && n("sofi.cafe", .instagram, "@sofi.cafe") == nil && n("@carla.sv") == nil && n("Sin nombre", .whatsapp, nil) == nil && n("🌸") == nil)
    let d = Atajos.datos(chat("María López"), ahora: hoy); ver("Datos: nombre, teléfono y fechas", d.map(\.clave) == ["@nombre", "@completo", "@telefono", "@hoy", "@mañana"] && d[3].texto == "martes 29 de diciembre" && d[4].texto == "miércoles 30 de diciembre" && Atajos.exacta(d, "teléfono")?.texto == "+50370000001", d.map(\.texto))
    ver("Datos: @nombre y [nombre] se llenan solos en una respuesta guardada", Atajos.preparar("Hola, [nombre]. @nombre, el @hoy.\nA nombre de: [nombre]\n[fecha] @nombre.apellido", para: chat("María López"), ahora: hoy) == "Hola, María. María, el martes 29 de diciembre.\nA nombre de: María López\n[fecha] @nombre.apellido", Atajos.preparar("Hola, [nombre]. @nombre, el @hoy.\nA nombre de: [nombre]", para: chat("María López"), ahora: hoy))
    ver("Datos: un nombre con signos raros no rompe el texto", Atajos.preparar("A nombre de: [nombre]", para: chat("Ana $1 \\ Ruiz"), ahora: hoy) == "A nombre de: Ana Ruiz" && Atajos.preparar("Hola, [nombre]", para: chat("+50370000001"), ahora: hoy) == "Hola, [nombre]")
    ver("Datos: encuentra lo que falta llenar", Atajos.huecos("Sala [sala], el [fecha]. [1] []").map(\.location) == [5, 16])
    let f = FormatoWhatsApp.tramos("*Hola* _tú_ ~no~ `cod *x*` a*b*c * no* 2*3 *_doble_*")
    ver("Formato: reconoce lo mismo que WhatsApp", f.map(\.estilo.rawValue) == ["negrita", "cursiva", "tachado", "codigo", "negrita", "cursiva"], f.map { ($0.estilo.rawValue, $0.todo) })
    ver("Formato: fuera de WhatsApp se quitan los signos", Atajos.preparar("Sala *Uno* a _$5_\n- a_b_c", para: chat("Ana", .facebook, nil), ahora: hoy) == "Sala Uno a $5\n- a_b_c" && Atajos.preparar("*Uno*", para: chat("Ana"), ahora: hoy) == "*Uno*" && FormatoWhatsApp.limpio("*_doble_*") == "doble")
    func alt(_ e: FormatoWhatsApp.Estilo, _ t: String, _ a: Int, _ k: Int) -> (String, NSRange) { let c = FormatoWhatsApp.alternar(e, en: t, seleccion: NSRange(location: a, length: k)); return ((t as NSString).replacingCharacters(in: c.rango, with: c.texto), c.seleccion) }
    let x1 = alt(.negrita, "Hola Ana hoy", 5, 3), x2 = alt(.negrita, x1.0, x1.1.location, x1.1.length), x3 = alt(.negrita, "Hola Ana", 6, 0), x4 = alt(.negrita, x3.0, 7, 0)
    ver("Formato: pone y quita la negrita", x1.0 == "Hola *Ana* hoy" && x2.0 == "Hola Ana hoy" && x2.1 == NSRange(location: 5, length: 3) && x3.0 == "Hola *Ana*" && x4.0 == "Hola Ana", [x1.0, x2.0, x3.0, x4.0])
    let y1 = alt(.cursiva, "Sala *mañana*", 6, 6), y2 = alt(.negrita, y1.0, y1.1.location, y1.1.length)
    ver("Formato: negrita y cursiva se suman y se quitan por separado", y1.0 == "Sala *_mañana_*" && y2.0 == "Sala _mañana_", [y1.0, y2.0])
    let z1 = alt(.negrita, "_*uno*_", 0, 7), z2 = alt(.negrita, "a\nb", 0, 3), z3 = alt(.negrita, z2.0, z2.1.location, z2.1.length)
    ver("Formato: no repite signos si la selección ya los incluye", z1.0 == "_uno_" && z2.0 == "*a*\n*b*" && z3.0 == "a\nb" && alt(.negrita, "*uno*", 0, 5).0 == "uno" && alt(.cursiva, "*uno*", 0, 5).0 == "*_uno_*", [z1.0, z2.0, z3.0])
    ver("Formato: respeta espacios, líneas y viñetas", alt(.negrita, "a  b ", 0, 5).0 == "*a  b* " && alt(.cursiva, "- uno\n- dos", 0, 11).0 == "- _uno_\n- _dos_" && alt(.tachado, "", 0, 0) == ("~~", NSRange(location: 1, length: 0)))
    ver("Formato: listas, números y citas van por línea", alt(.lista, "uno\ndos", 0, 7).0 == "- uno\n- dos" && alt(.lista, "- uno\n- dos", 0, 11).0 == "uno\ndos" && alt(.numeros, "- uno\n\n- dos", 0, 12).0 == "1. uno\n\n2. dos" && alt(.cita, "Hola\nuno", 6, 0).0 == "Hola\n> uno" && alt(.lista, "", 0, 0).0 == "- ")
}
try await tramo10()

// MARK: WhatsApp
@MainActor func tramo11() async throws {
    let b = central.buzon, g = Graph(token: "t", base: M)
    let ns = try await ConexionMeta.numerosWhatsApp(g)
    ver("WhatsApp: encuentra el número", ns == [CuentaWhatsApp(id: "111", cuenta: "WABA1", numero: "+503 2501 5032", nombre: "NAVE Café")], ns)
    let sinNube = await b.activarWhatsApp(ns[0], .cafe); ver("WhatsApp: pide la nube antes de activarse", !sinNube && central.datos.whatsapp.isEmpty)
    try caja.guardar("nube.llave", String(repeating: "k", count: 40)); central.preferir { $0.nubeURL = M; $0.nubeActiva = true }
    let sinClave = await b.activarWhatsApp(ns[0], .cafe); ver("WhatsApp: pide la clave secreta", !sinClave && central.toast?.texto.contains("clave secreta") == true)
    try caja.guardar("meta.secreto", "clave"); await limpiar(); let si = await b.activarWhatsApp(ns[0], .cafe); var r = await registro()
    ver("WhatsApp: se activa y entrega la dirección para Meta", si && b.situacion?.aviso.isEmpty == false && b.situacion?.verificacion == "palabra" && opcion(r, "nube/whatsapp_guardar", "numero_id") == "111")
    ver("WhatsApp: activar no toca la cuenta en Meta", !r.contains { ($0["ruta"] as? String)?.contains("subscribed_apps") == true })
    await limpiar(); _ = await b.recibirWhatsApp(.cafe); r = await registro(); ver("WhatsApp: pide los avisos solo para esta app", cuenta(r, "WABA1/subscribed_apps") == 1)
    await b.latido(forzar: true); let carla = b.de(.cafe).first { $0.nombre == "Carla" }
    ver("WhatsApp: llegan los mensajes con teléfono y nombre", carla?.usuario == "+50370000001" && carla?.sinLeer == 1 && b.de(.cafe).first { $0.nombre == "Diego" }?.sinLeer == 0)
    let ok = await b.responder(carla!.id, "Sí, hasta las 5"); await b.latido(forzar: true); let c = b.conversacion(carla!.id)!
    ver("WhatsApp: responde por la nube y no se duplica al leer", ok && c.mensajes.count == 2 && c.ultimo?.autor == .app && c.ultimo?.estado == .entregado, c.mensajes)
    let lista = "¡Hola! ¿Nos compartes estos datos?\n\n• Fecha\n• *Sala*\n\nGracias."; await limpiar(); _ = await b.responder(carla!.id, lista); r = await registro()
    ver("WhatsApp: conserva los saltos de línea y las negritas", opcion(r, "nube/whatsapp_responder", "texto") == lista && b.conversacion(carla!.id)?.ultimo?.texto == lista, r.map { $0["ruta"] ?? "" })
    let cruda = raiz.appendingPathComponent("prueba.png"), carpetaFotos = FileManager.default.temporaryDirectory.appendingPathComponent("nave-fotos-wa"), foto = try Buzon.prepararFoto(cruda, en: carpetaFotos)
    // El simulador contesta al principio como una nube sin actualizar.
    await limpiar(); let antigua = await b.responder(carla!.id, "La *Sala 2*", imagenes: [foto]); r = await registro()
    ver("WhatsApp: si la nube aún no envía fotos, no sale nada y todo sigue en la caja", !antigua && cuenta(r, "nube/whatsapp_responder") == 0 && b.imagenes[carla!.id] == [foto] && b.borradores[carla!.id] == "La *Sala 2*"); b.imagenes = [:]; b.borradores = [:]
    await limpiar(); let conFoto = await b.responder(carla!.id, "La *Sala 2*", imagenes: [foto]); r = await registro(); var w = b.conversacion(carla!.id)!
    ver("WhatsApp: una foto sale con el texto al pie, en un solo mensaje", conFoto && cuenta(r, "nube/whatsapp_responder") == 1 && opcion(r, "nube/whatsapp_responder", "texto") == "La *Sala 2*" && (opcion(r, "nube/whatsapp_responder", "imagen") ?? "").hasPrefix("/9j/") && w.ultimo?.adjuntos.first?.referencia?.hasPrefix("Mwamid") == true, w.ultimo as Any)
    let cuantos = w.mensajes.count; await b.latido(forzar: true); w = b.conversacion(carla!.id)!; ver("WhatsApp: la foto no se duplica al leer", w.mensajes.count == cuantos && w.ultimo?.adjuntos.count == 1, w.mensajes.count)
    await limpiar(); _ = await b.responder(carla!.id, String(repeating: "a", count: 1100), imagenes: [foto]); r = await registro(); ver("WhatsApp: un texto muy largo para el pie va aparte", cuenta(r, "nube/whatsapp_responder") == 2)
    // Un corte de Meta no da error al leer. La app lo pregunta aparte.
    var cortados: [String] = []; let antesAvisar = b.avisar; b.avisar = { t, _, _ in cortados.append(t) }
    await limpiar(); await b.latido(); await b.latido(); r = await registro(); ver("Corte: no se pregunta en cada lectura", cuenta(r, "nube/whatsapp_conexion") == 0 && b.cortes.isEmpty)
    await llega(["conectado": false]); await b.latido(forzar: true); ver("Corte: la app lo muestra y dice desde cuándo", b.cortes[.cafe]?.conectado == false && b.cortes[.cafe]?.desde != nil && b.problemas[.whatsapp] == nil, b.cortes)
    await b.revisarConexion(); await b.revisarConexion(); ver("Corte: avisa una sola vez", cortados == ["WhatsApp de NAVE Café se desconectó"], cortados)
    await fallar(["ruta": "whatsapp_conexion", "status": 500, "mensaje": "corte"]); await b.revisarConexion(); ver("Corte: si la nube no contesta, no se da por resuelto", b.cortes[.cafe] != nil)
    await llega(["conectado": true]); await b.revisarConexion(); ver("Corte: al reconectar se quita y lo dice", b.cortes.isEmpty && central.toast?.texto == "WhatsApp de NAVE Café está conectado otra vez.", central.toast as Any)
    await fallar(["ruta": "whatsapp_conexion", "status": 400, "mensaje": "Acción desconocida"]); await b.revisarConexion(); ver("Corte: con una nube sin actualizar no inventa un corte", b.cortes.isEmpty); b.avisar = antesAvisar
    // Respuestas sugeridas. Todo con mensajes inventados y contra el servicio de mentira.
    typealias A = AgenteRespuestas
    let id = carla!.id; func chat() -> Conversacion { b.conversacion(id)! }
    func escribe(_ n: String, _ t: String, _ mas: [String: Any] = [:]) async { await llega(["wa": "SV.1", "id": n, "texto": t].merging(mas) { $1 }); await b.latido(forzar: true) }
    await limpiar(); await b.latido(forzar: true); r = await registro()
    ver("Sugerencias: nacen apagadas y no se piden mientras lo estén", b.agente == A() && b.sugerencias.isEmpty && cuenta(r, "nube/whatsapp_agente") == 1 && cuenta(r, "nube/whatsapp_sugerencias") == 0, b.agente as Any)
    ver("IA: 17 tipos, y ocho no ofrecen el modo automático", A.tipos.count == 17 && Set(A.tipos.filter { !$0.modos.contains(.automatico) }.map(\.comando)) == ["/disponible", "/ocupada", "/confirmada", "/pago", "/recordatorio", "/cancelada", "/evento", "/cotizacion"] && !A.permite("/pago", .automatico) && A.permite("/info", .automatico) && !A.permite("/otra", .sugerir))
    await limpiar(); async let c1: Void = b.cambiarAgente(modos: ["/info": .sugerir]); async let c2: Void = b.cambiarAgente(modos: ["/precios": .sugerir]); async let c3: Void = b.cambiarAgente(modos: ["/pago": .sugerir]); _ = await (c1, c2, c3); await b.revisarAgente()
    ver("Sugerencias: tres cambios seguidos no se pisan", b.agente?.modos == ["/info": .sugerir, "/precios": .sugerir, "/pago": .sugerir] && b.agente?.encendido == false, b.agente as Any)
    await limpiar(); await b.cambiarAgente(modos: ["/info": .automatico, "/pago": .automatico]); r = await registro(); ver("IA: la información fija puede quedar en automático y el pago no", b.agente?.modo("/info") == .automatico && b.agente?.modo("/pago") == .sugerir && r.allSatisfy { let x = "\($0)"; return !x.contains("pago") || !x.contains("automatico") }, b.agente as Any)
    do { _ = try await Nube(url: M, llave: String(repeating: "k", count: 40)).cambiarAgente(encendido: nil, modos: ["/pago": .automatico]); ver("IA: la nube también rechaza un pago en automático", false) } catch { ver("IA: la nube también rechaza un pago en automático", ErrorNave.de(error).mensaje == "Ese cambio no está permitido.", error) }
    await b.cambiarAgente(modos: ["/info": .sugerir])
    await fallar(["ruta": "whatsapp_agente_cambiar", "status": 500, "mensaje": "corte"]); await b.cambiarAgente(encendido: true); ver("Sugerencias: si no se pudo encender, lo dice y se ve apagado", b.agente?.encendido == false && central.toast?.esError == true, b.agente as Any)
    // La conversación ya tiene respuesta después de ese mensaje.
    await limpiar(); await b.cambiarAgente(encendido: true); r = await registro(); let pedido = r.first { $0["ruta"] as? String == "nube/whatsapp_agente_cambiar" }?["o"] as? [String: Any] ?? [:]
    ver("Sugerencias: encender cambia solo el interruptor", b.agente?.encendido == true && b.agente?.modos.count == 3 && Set(pedido.keys) == ["accion", "encendido"], pedido)
    await b.latido(forzar: true); ver("Sugerencias: no se muestra si ya hubo respuesta", b.sugerencias.count == 1 && b.sugerencia(chat()) == nil)
    let modelo = "¡Hola, [nombre]! Tenemos *cuatro salas*."; await escribe("wamid.10", "¿Precios?", ["propuesta": modelo, "plantilla": "/precios"])
    let s1 = b.sugerencia(chat()); ver("Sugerencias: aparece en la conversación del mensaje", s1?.comando == "/precios" && s1?.paraPersona == false && b.de(.cafe).filter { b.sugerencia($0) != nil }.count == 1, b.sugerencias)
    let lista1 = Atajos.preparar(s1!.texto, para: chat(), ahora: Date()); ver("Sugerencias: pone el nombre del contacto", lista1 == "¡Hola, Carla! Tenemos *cuatro salas*.", lista1)
    await limpiar(); b.tomar(s1!, en: id, texto: lista1); b.borradores[id] = lista1; await b.latido(forzar: true); r = await registro()
    ver("Sugerencias: usarla la deja en la caja sin enviar nada", b.sugerencia(chat()) == nil && cuenta(r, "nube/whatsapp_responder") == 0 && cuenta(r, "nube/whatsapp_cerrar_sugerencia") == 0 && b.borradores[id] == lista1)
    b.borradores[id] = ""; ver("Sugerencias: si se vacía la caja, se ofrece otra vez", b.sugerencia(chat()) == s1 && b.enCaja.isEmpty)
    b.tomar(s1!, en: id, texto: lista1); b.borradores[id] = lista1; let p1 = b.enCaja[id]; b.borradores[id] = ""; await limpiar(); _ = await b.responder(id, lista1, sugerencia: p1); r = await registro()
    ver("Sugerencias: enviada tal cual queda como usada", opcion(r, "nube/whatsapp_cerrar_sugerencia", "estado") == "usada" && opcion(r, "nube/whatsapp_cerrar_sugerencia", "mensaje_id") == "wamid.10" && b.sugerencia(chat()) == nil && b.enCaja.isEmpty)
    await escribe("wamid.11", "¿Y parqueo?", ["propuesta": "Sí, hay parqueo."]); let s2 = b.sugerencia(chat())!; ver("Sugerencias: distingue un borrador propio del agente", s2.comando.isEmpty && !s2.paraPersona)
    b.tomar(s2, en: id, texto: s2.texto); await fallar(["ruta": "whatsapp_responder", "mensaje": "WhatsApp no lo aceptó."]); let noSalio = await b.responder(id, s2.texto + " Es interno.", sugerencia: b.enCaja[id]); ver("Sugerencias: si el envío falla, no se cierra", !noSalio && b.enCaja[id]?.sugerencia == s2)
    b.descartar(chat().ultimo!.id, de: id); await limpiar(); _ = await b.responder(id, s2.texto + " Es interno.", sugerencia: b.enCaja[id]); r = await registro(); ver("Sugerencias: enviada con cambios queda como editada", opcion(r, "nube/whatsapp_cerrar_sugerencia", "estado") == "editada")
    await escribe("wamid.12", "¿Hacen bodas?", ["propuesta": "", "accion": "avisar", "razon": "Pide una cotización."]); let s3 = b.sugerencia(chat())!; ver("Sugerencias: avisa cuando el agente la deja para una persona", s3.paraPersona && s3.razon == "Pide una cotización.")
    await fallar(["ruta": "whatsapp_cerrar_sugerencia", "status": 503, "mensaje": "corte"]); await b.descartar(s3); let fuera = b.sugerencia(chat()) == nil; await limpiar(); await b.latido(forzar: true); r = await registro()
    ver("Sugerencias: descartar la quita y, sin conexión, avisa a la nube después", fuera && opcion(r, "nube/whatsapp_cerrar_sugerencia", "estado") == "descartada" && b.sugerencia(chat()) == nil && !b.sugerencias.contains(s3))
    await escribe("wamid.13", "Gracias", ["propuesta": "Con gusto."]); let antes13 = b.sugerencia(chat()) != nil; try await Task.sleep(for: .milliseconds(20)); await escribe("wamid.14", "Con gusto, Carla", ["autor": "telefono"]); ver("Sugerencias: si alguien responde desde el celular, desaparece", antes13 && b.sugerencia(chat()) == nil)
    await b.cambiarAgente(encendido: false); await limpiar(); await b.latido(forzar: true); r = await registro(); ver("Sugerencias: al apagar se quitan todas y se dejan de pedir", b.agente?.encendido == false && b.sugerencias.isEmpty && cuenta(r, "nube/whatsapp_sugerencias") == 0)
    // Quién lleva cada conversación.
    func lleva(_ x: [String: Any], activo: Bool = true, vieja: Bool = false) async { await llega(["lleva": ["contacto": "SV.1"].merging(x) { $1 }, "activo": activo, "vieja": vieja]); await b.latido(forzar: true) }
    ver("IA: sin datos de la nube no afirma quién la lleva", b.atencion(chat()) == nil && b.iaActiva == false && b.turno(chat()) == .persona, b.turno(chat()))
    await escribe("wamid.60", "¿Dónde están?"); ver("IA: un mensaje sin respuesta se ve pendiente", b.turno(chat()) == .pendiente)
    await lleva(["lleva": "ia"]); ver("IA: si la lleva, dice que está respondiendo", b.turno(chat()) == .respondiendo && b.iaActiva == true, b.turno(chat()))
    await lleva(["lleva": "ia"], activo: false); ver("IA: con lo automático apagado, queda pendiente", b.turno(chat()) == .pendiente && b.iaActiva == false)
    let suyo = UUID(); await llega(["wa": "SV.1", "id": "wamid.61", "texto": "Estamos en San Benito.", "autor": "app", "envio": suyo.uuidString.lowercased()]); await lleva(["lleva": "ia", "envios": [suyo.uuidString.lowercased()]])
    ver("IA: al contestar, la sigue llevando y se sabe cuál mensaje es suyo", b.turno(chat()) == .ia && b.esDeIA(chat().ultimo!, chat()) && chat().mensajes.filter { b.esDeIA($0, chat()) }.count == 1, b.turno(chat()))
    await lleva(["lleva": "persona", "motivo": "escalo", "escalo": "2026-12-29T21:20:05.447461+00:00", "razon": "Pide un descuento.", "envios": [suyo.uuidString.lowercased()]])
    if case let .escalada(d, z) = b.turno(chat()) { ver("IA: avisa que la pasó a una persona, con la hora y el porqué", z == "Pide un descuento." && abs(d.timeIntervalSince1970 - 1798579205.447) < 0.01, d.timeIntervalSince1970) } else { ver("IA: avisa que la pasó a una persona, con la hora y el porqué", false, b.turno(chat())) }
    await escribe("wamid.62", "¿Hola?"); if case .escalada = b.turno(chat()) { ver("IA: sigue pidiendo una persona aunque el cliente insista", true) } else { ver("IA: sigue pidiendo una persona aunque el cliente insista", false) }
    await limpiar(); _ = await b.responder(id, "Hola, soy Ángel."); await llega(["lleva": ["contacto": "SV.1", "lleva": "persona", "motivo": "respondio_persona"]]); try? await Task.sleep(for: .milliseconds(20)); await b.latido(); r = await registro()
    ver("IA: al responder una persona se vuelve a preguntar quién la lleva", cuenta(r, "nube/whatsapp_conversaciones") == 1 && b.turno(chat()) == .persona && b.atencion(chat())?.motivo == .respondio, b.turno(chat()))
    await escribe("wamid.63", "¿Y el sábado?"); await lleva(["lleva": "persona", "motivo": "respondio_persona"]); ver("IA: si la lleva una persona, lo nuevo queda pendiente", b.turno(chat()) == .pendiente)
    await llega(["wa": "SV.9", "id": "wamid.90", "texto": "Hola", "hace": 240]); await llega(["lleva": ["contacto": "SV.9", "lleva": "ia"]]); await b.latido(forzar: true); ver("IA: si no contesta en tres minutos, deja de decir que está respondiendo", b.conversacion("whatsapp:SV.9").map(b.turno) == .pendiente)
    await lleva(["lleva": "ia", "reserva": ["estado": "confirmada", "sala": "Atlantis", "inicio": "2027-01-02T16:00:00+00:00", "fin": "2027-01-02T18:00:00+00:00"]]); let res = b.atencion(chat())?.reserva
    ver("IA: trae la reserva hecha", res?.hecha == true && res?.sala == "Atlantis" && res?.fin.map { $0.timeIntervalSince(res!.inicio) } == 7200, res as Any)
    await lleva(["lleva": "ia", "reserva": ["estado": "apartada", "inicio": "2027-01-02T16:00:00+00:00"]]); ver("IA: un estado de reserva que no conoce no se muestra", b.atencion(chat()) != nil && b.atencion(chat())?.reserva == nil)
    await lleva(["lleva": "ia"], vieja: true); ver("IA: un fallo pasajero no borra lo que ya se sabía", b.atencion(chat())?.ia == true)
    await lleva(["lleva": "ia"]); await b.borrar("whatsapp:SV.9")
    // Devolverle la conversación a la IA.
    let dv = "nube/whatsapp_reactivar_ia"; func toca(_ t: Turno) -> Bool { b.turno(chat()) == t }
    _ = await b.responder(id, "Listo, Carla."); await lleva(["lleva": "persona", "motivo": "respondio_persona", "envios": [suyo.uuidString.lowercased()]]); await limpiar(); central.toast = nil
    let podia = b.puedeDevolver(chat()); await b.devolverIA(chat()); r = await registro()
    ver("Devolver: la conversación pasa a la IA y lo dice", podia && toca(.ia) && b.atencion(chat())?.devuelta != nil && b.atencion(chat())?.motivo == nil && !b.puedeDevolver(chat()) && b.devolviendo.isEmpty && central.toast?.deshacer != nil && central.toast?.esError == false, b.turno(chat()))
    ver("Devolver: la nube recibe cuál y nada más", opcion(r, dv, "marca") == "cafe" && opcion(r, dv, "contacto") == "SV.1" && opcion(r, dv, "activa") == "true" && cuenta(r, dv) == 1 && cuenta(r, "nube/whatsapp_responder") == 0, r.last as Any)
    ver("Devolver: se sigue sabiendo qué escribió la IA antes", b.atencion(chat())?.envios == [suyo])
    await b.latido(forzar: true); ver("Devolver: queda igual al volver a leer la nube", toca(.ia) && b.atencion(chat())?.devuelta != nil)
    await escribe("wamid.64", "¿Y tienen parqueo?"); ver("Devolver: lo que llega después lo contesta la IA", toca(.respondiendo), b.turno(chat()))
    central.toast?.deshacer?(); try? await Task.sleep(for: .milliseconds(200)); r = await registro(); ver("Devolver: deshacer la deja como estaba", opcion(r, dv, "activa") == "false" && b.atencion(chat())?.ia == false && b.atencion(chat())?.motivo == .respondio && toca(.pendiente), b.turno(chat()))
    await b.latido(forzar: true); ver("Devolver: deshacer también vale al volver a leer", b.atencion(chat())?.motivo == .respondio && b.puedeDevolver(chat()))
    await b.devolverIA(chat()); ver("Devolver: lo que estaba sin responder sigue pendiente de una persona", b.atencion(chat())?.ia == true && toca(.pendiente), b.turno(chat())); await b.latido(forzar: true); ver("Devolver: y sigue pendiente después de leer", toca(.pendiente))
    await lleva(["lleva": "persona", "motivo": "escalo", "escalo": "2026-12-29T21:20:05+00:00", "razon": "Pide un descuento."]); await b.devolverIA(chat()); if case .escalada = b.turno(chat()) { ver("Devolver: quita el aviso de que necesita una persona", false) } else { ver("Devolver: quita el aviso de que necesita una persona", b.atencion(chat())?.escalo == nil && b.atencion(chat())?.razon == "") }
    await lleva(["lleva": "persona", "motivo": "respondio_persona"]); await fallar(["ruta": "whatsapp_reactivar_ia", "status": 503, "mensaje": "corte"]); central.toast = nil; await b.devolverIA(chat())
    ver("Devolver: si la nube falla, no cambia nada y avisa", b.atencion(chat())?.ia == false && b.atencion(chat())?.motivo == .respondio && central.toast?.esError == true && b.puedeDevolver(chat()), central.toast?.texto as Any)
    await fallar(["ruta": "whatsapp_conversaciones", "espera": 400]); let lenta = Task { await b.latido(forzar: true) }; try? await Task.sleep(for: .milliseconds(150)); await b.devolverIA(chat()); let tras = b.atencion(chat())?.ia; await lenta.value
    ver("Devolver: una lectura que venía en camino no lo revierte", tras == true && b.atencion(chat())?.ia == true)
    await lleva(["lleva": "persona", "motivo": "respondio_persona"]); await limpiar(); let u1 = Task { await b.devolverIA(chat()) }, u2 = Task { await b.devolverIA(chat()) }; await u1.value; await u2.value; r = await registro(); ver("Devolver: dos clics cuentan como uno", cuenta(r, dv) == 1)
    await lleva(["lleva": "persona", "motivo": "anterior"], activo: false); ver("Devolver: con la IA apagada no se ofrece", !b.puedeDevolver(chat()))
    await llega(["lleva": ["contacto": "SV.1", "lleva": "persona", "motivo": "anterior"], "reactivable": false]); await b.latido(forzar: true); await limpiar(); await b.devolverIA(chat()); r = await registro(); ver("Devolver: con una nube sin actualizar no se ofrece ni se pide", b.iaActiva == true && !b.puedeDevolver(chat()) && cuenta(r, dv) == 0)
    await lleva(["lleva": "ia"])
    // Lo mismo en Facebook, donde la conversación se llama por su hilo y la nube la conoce por la persona.
    func fb() -> Conversacion { b.conversacion("facebook:t_fb1")! }
    func llevaFB(_ x: [String: Any], redes: Bool = true, activo: Bool = true) async { await llega(["lleva": ["canal": "facebook", "contacto": "P1"].merging(x) { $1 }, "redes": redes, "activo": activo]); await b.latido(forzar: true) }
    func escribeFB(_ t: String, de: String = "P1") async { try? await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": t, "de": de]); await b.latido(forzar: true) }
    await escribeFB("Hola, quiero reservar"); ver("Facebook: sin datos de la nube no afirma quién la lleva", b.atencion(fb()) == nil && b.turno(fb()) == .pendiente && !b.puedeDevolver(fb()), b.turno(fb()))
    await llevaFB(["lleva": "ia"]); ver("Facebook: dice que la IA está respondiendo", b.turno(fb()) == .respondiendo && b.atencion(chat())?.ia == true, b.turno(fb()))

    await escribeFB("Soy el asistente de NAVE Café.", de: "PAG1"); let ajeno = fb().ultimo!
    ver("Facebook: si contesta otro fuera de la app, avisa", b.respondieronHacePoco(fb())?.id == ajeno.id && !b.esDeIA(ajeno, fb()), ajeno)
    await llevaFB(["lleva": "ia", "suyos": [ajeno.id]]); ver("Facebook: lo que escribió la IA se marca como suyo y no avisa", b.esDeIA(ajeno, fb()) && b.respondieronHacePoco(fb()) == nil && b.turno(fb()) == .ia && fb().mensajes.filter { b.esDeIA($0, fb()) }.count == 1, ajeno.id)
    await llevaFB(["lleva": "persona", "motivo": "escalo", "escalo": "2026-12-30T23:36:00+00:00", "razon": "Quiere reservar.", "suyos": [ajeno.id]])
    if case let .escalada(_, z) = b.turno(fb()) { ver("Facebook: avisa que necesita una persona", z == "Quiere reservar." && b.puedeDevolver(fb())) } else { ver("Facebook: avisa que necesita una persona", false, b.turno(fb())) }
    await limpiar(); central.toast = nil; await b.devolverIA(fb()); r = await registro()
    ver("Facebook: devolver la pasa a la IA, con su canal y su persona", opcion(r, dv, "canal") == "facebook" && opcion(r, dv, "contacto") == "P1" && opcion(r, dv, "activa") == "true" && cuenta(r, dv) == 1 && b.turno(fb()) == .ia && b.esDeIA(ajeno, fb()) && central.toast?.esError == false, r.last as Any)
    ver("Facebook: devolverla no toca la de WhatsApp", b.atencion(chat())?.ia == true && b.atencion(chat())?.devuelta == nil)
    await b.latido(forzar: true); ver("Facebook: queda igual al volver a leer la nube", b.turno(fb()) == .ia && b.atencion(fb())?.devuelta != nil)
    await escribeFB("¿Cuánto cuesta?"); ver("Facebook: lo que llega después lo contesta la IA", b.turno(fb()) == .respondiendo, b.turno(fb()))
    central.toast?.deshacer?(); try? await Task.sleep(for: .milliseconds(200)); r = await registro(); ver("Facebook: deshacer la deja como estaba", opcion(r, dv, "activa") == "false" && opcion(r, dv, "canal") == "facebook" && b.atencion(fb())?.motivo == .escalo)
    await llevaFB(["lleva": "persona", "motivo": "escalo"], redes: false); ver("Facebook: con la nube anterior no ofrece el botón, y en WhatsApp sigue", b.atencion(fb()) == nil && !b.puedeDevolver(fb()) && b.sabeDevolver == [.whatsapp])
    await lleva(["lleva": "persona", "motivo": "respondio_persona"]); await limpiar(); await b.devolverIA(chat()); r = await registro(); ver("Devolver: en WhatsApp la nube recibe su canal", opcion(r, dv, "canal") == "whatsapp" && opcion(r, dv, "contacto") == "SV.1" && b.atencion(chat())?.ia == true)
    await lleva(["lleva": "ia"])
    // Los tipos van escritos: sin ellos, el compilador se queda sin memoria con tantos diccionarios anidados.
    let tarjeta: [String: Any] = ["title": "Sala 2", "subtitle": "hasta 6 personas · $15 la hora", "media_url": "https://ejemplo.test/sala2.jpg"]
    let anexo: [String: Any] = ["id": "a1", "generic_template": tarjeta], anexos: [String: Any] = ["data": [anexo]], conTarjeta: [String: Any] = ["attachments": anexos]
    try? await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": "", "de": "PAG1", "extra": conTarjeta]); await b.latido(forzar: true)
    let fotoSala: Mensaje? = fb().ultimo, pieSala: String = "Sala 2 · hasta 6 personas · $15 la hora", adjuntoSala: Adjunto = Adjunto(clase: .imagen, url: "https://ejemplo.test/sala2.jpg")
    ver("Facebook: la tarjeta de una sala se ve como foto con su descripción", fotoSala?.texto == pieSala && fotoSala?.adjuntos.count == 1 && fotoSala?.adjuntos.first == adjuntoSala, fotoSala as Any)
    // Sincronizar a mano.
    await limpiar(); central.toast = nil; await b.sincronizar(); r = await registro()
    ver("Sincronizar: lee los tres canales y quién lleva cada chat", cuenta(r, "nube/whatsapp_leer") == 1 && cuenta(r, "nube/whatsapp_conversaciones") == 1 && r.filter { ($0["ruta"] as? String)?.hasSuffix("conversations") == true }.count == 2 && central.toast?.texto == "Todo está al día. No hay mensajes nuevos.", (central.toast?.texto as Any, r.map { $0["ruta"] ?? "" }))
    try? await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": "¿Sigue libre?"]); await llega(["wa": "SV.1", "id": "wamid.99", "texto": "¿Y mañana?"]); await b.sincronizar()
    ver("Sincronizar: trae lo nuevo y lo cuenta", central.toast?.texto == "Llegaron 2 mensajes nuevos." && fb().ultimo?.texto == "¿Sigue libre?" && chat().ultimo?.texto == "¿Y mañana?", central.toast?.texto as Any)
    await fallar(["ruta": "whatsapp_leer", "status": 503, "mensaje": "corte"]); await b.sincronizar(); ver("Sincronizar: si un canal falla, lo dice", central.toast?.esError == true && central.toast?.texto == "No se pudo leer WhatsApp." && !b.sincronizando, central.toast?.texto as Any)
    await limpiar(); await fallar(["ruta": "whatsapp_leer", "espera": 300]); let encurso = Task { await b.latido(forzar: true) }; try? await Task.sleep(for: .milliseconds(80)); let s4 = Task { await b.sincronizar() }, s5 = Task { await b.sincronizar() }; await encurso.value; await s4.value; await s5.value; r = await registro()
    ver("Sincronizar: espera la lectura en curso y dos clics cuentan como uno", cuenta(r, "nube/whatsapp_leer") == 2 && b.problemas.isEmpty, cuenta(r, "nube/whatsapp_leer"))
    // Las notas de voz de Instagram.
    func ig() -> Conversacion { b.conversacion("instagram:t_ig1")! }
    func anula(_ id: String, de: String = "I1", quita: String? = nil) async {
        let x: [String: Any] = ["canal": "instagram", "contacto": de, "id": id]; var o: [String: Any] = ["anula": x]
        if let quita { o["hilo"] = "t_ig1"; o["quita"] = quita }
        await llega(o)
    }
    let noAdmitido: [String: Any] = ["is_unsupported": true]
    func voz() async { try? await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_ig1", "texto": "", "extra": noAdmitido]); await b.latido(forzar: true) }
    await voz(); let v0: Mensaje? = ig().ultimo; ver("Nota de voz: con una nube sin actualizar dice que se ve en la app original", v0?.adjuntos == [Adjunto(clase: .otro)] && b.problemas.isEmpty, v0 as Any)
    let audio: [String: Any] = ["clase": "audio", "url": "https://ejemplo.test/voz.m4a"], m4: String = "t_ig1_m4", sabe: [String: Any] = [m4: audio]
    await llega(["medios": sabe]); await limpiar(); await voz(); r = await registro(); let v1: Mensaje? = ig().ultimo, esperada: [Adjunto] = [Adjunto(clase: .audio, url: "https://ejemplo.test/voz.m4a")]
    ver("Nota de voz: se muestra con el archivo que llegó en el aviso", v1?.id == m4 && v1?.adjuntos == esperada && v1?.adjuntos.first?.titulo(.instagram) == "Nota de voz", (v1 as Any, cuenta(r, "nube/whatsapp_medios_redes")))
    await limpiar(); try? await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_ig1", "texto": "¿La escuchaste?"]); await b.latido(forzar: true); r = await registro(); let v2: Mensaje? = ig().mensajes.first { $0.id == m4 }, otraVez: String = opcion(r, "nube/whatsapp_medios_redes", "ids") ?? ""
    ver("Nota de voz: sigue ahí en la próxima lectura, sin volver a preguntar por ella", v2?.adjuntos == esperada && !otraVez.contains(m4), (v2 as Any, otraVez))
    // Lo que la persona anula en Instagram.
    let teniaFoto: Bool = ig().mensajes.first?.adjuntos.count == 1; let antesFB: [Mensaje] = fb().mensajes
    await anula("t_ig1_m0"); await b.latido(forzar: true); let primero: Mensaje? = ig().mensajes.first
    ver("Anulado: se borran el texto y la foto, y el resto queda igual", teniaFoto && primero?.id == "t_ig1_m0" && primero?.texto == "Mensaje eliminado" && primero?.adjuntos.isEmpty == true && ig().mensajes.dropFirst().map(\.texto) == ["Qué bonito lugar", "Gracias por venir", "", "", "¿La escuchaste?"] && fb().mensajes == antesFB, ig().mensajes)
    try? await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_ig1", "texto": "Mi número es secreto"]); await b.latido(forzar: true)
    let sigue: Mensaje? = ig().mensajes.first; ver("Anulado: si Meta lo sigue entregando, no vuelve a aparecer", sigue?.texto == "Mensaje eliminado" && sigue?.adjuntos.isEmpty == true && ig().ultimo?.texto == "Mi número es secreto", ig().mensajes)
    await anula("x1", de: "I77"); await b.latido(forzar: true); await b.latido(forzar: true); ver("Anulado: el de alguien que no está aquí no cambia nada", ig().ultimo?.texto == "Mi número es secreto")
    await anula("con_otro_identificador", quita: "Mi número es secreto"); await b.latido(forzar: true); await b.latido(forzar: true)
    let textosIG: [String] = ig().mensajes.map(\.texto); ver("Anulado: se reconoce aunque llegue con otro identificador", textosIG == ["Mensaje eliminado", "Qué bonito lugar", "Gracias por venir", "", "", "¿La escuchaste?", "Mensaje eliminado"], textosIG)
    b.esperarEscritura(); let guardado: String = (try? String(contentsOf: raiz.appendingPathComponent("mensajes.json"), encoding: .utf8)) ?? ""
    ver("Anulado: lo que decía tampoco queda en el archivo", guardado.contains("Mensaje eliminado") && !guardado.contains("Mi número es secreto") && !guardado.contains("ejemplo.test/a.jpg"))
    b.borradores = [:]
    await limpiar(); await b.borrar(c.id); r = await registro()
    ver("WhatsApp: borrar también borra de la nube", opcion(r, "nube/whatsapp_borrar", "contacto") == "SV.1" && b.conversacion(c.id) == nil)
    b.esperarEscritura(); let u = raiz.appendingPathComponent("mensajes.json"), perm = (try? FileManager.default.attributesOfItem(atPath: u.path)[.posixPermissions]) as? Int
    ver("Los mensajes quedan en su archivo, solo para este usuario, y fuera de los respaldos", perm == 0o600 && !((try? String(contentsOf: raiz.appendingPathComponent("datos.json"), encoding: .utf8)) ?? "").contains("Diego"), perm as Any)
    central.preferir { $0.nubeActiva = false }; central.cambiar { $0.whatsapp = [:] }
}
try await tramo11()

// MARK: Resultados
@MainActor func tramo12() async throws {
    var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/El_Salvador")!
    func d(_ s: String) -> Date { ISO8601DateFormatter().date(from: s + "T00:00:00-06:00")! }
    let hoy = d("2026-12-28").addingTimeInterval(43200)
    func par(_ r: Rango) -> [Date] { [r.desde, r.hasta] }
    ver("Períodos: 7 días termina ayer", par(Rango(.dias7, hoy: hoy, cal)) == [d("2026-12-21"), d("2026-12-27")] && par(Rango(.dias7, hoy: hoy, cal).anterior(.dias7, cal)) == [d("2026-12-14"), d("2026-12-20")])
    ver("Períodos: este mes contra los mismos días del anterior", par(Rango(.esteMes, hoy: hoy, cal).anterior(.esteMes, cal)) == [d("2026-11-01"), d("2026-11-28")])
    ver("Períodos: mes pasado contra el mes previo completo", par(Rango(.mesPasado, hoy: hoy, cal)) == [d("2026-11-01"), d("2026-11-30")] && par(Rango(.mesPasado, hoy: hoy, cal).anterior(.mesPasado, cal)) == [d("2026-10-01"), d("2026-10-31")])
    let g = Graph(token: "t", base: M), cs = try await ConexionMeta.cuentasAnuncios(g); ver("Campañas: encuentra la cuenta publicitaria", cs == [CuentaAnuncios(id: "act_1", nombre: "NAVE Café", moneda: "USD")])
    central.cambiar { $0.anuncios["cafe"] = cs[0] }; central.medidor.cal = cal
    let r = Rango(.dias30, hoy: hoy, cal); await central.medidor.leerCampanas(.cafe, r, .dias30)
    let i = central.medidor.campanas.valor
    ver("Campañas: totales, comparación y cada campaña", i?.total.gasto == 90 && i?.previo.gasto == 90 && i?.campanas.map(\.nombre) == ["Salas de reunión", "Café de temporada"] && i?.campanas[0].estadoVisible == "Activa" && i?.campanas[0].resultados == 120 && i?.campanas[0].tipoDeResultado == "conversaciones iniciadas", central.medidor.campanas)
    ver("Campañas: trae todas las páginas del día por día", i?.dias.count == 60 && i?.porDia({ $0.gasto }, cal).allSatisfy { $0.1 == 3 } == true && i?.porDia({ $0.gasto }, cal).count == 30, i?.dias.count as Any)
    ver("Campañas: exporta resumen y día por día", Exportar.campanas(i!, cal).contains("\"Salas de reunión\",\"Activa\",\"USD\",\"60.00\",\"120\"") && Exportar.campanasPorDia(i!, cal).split(separator: "\r\n").count == 61)
    await limpiar(); await central.medidor.leerCampanas(.cafe, r, .dias30); var reg = await registro(); ver("Campañas: volver al mismo período no repite la consulta", reg.isEmpty)
    await fallar(["ruta": "act_1/insights", "metodo": "GET", "code": 100, "mensaje": "results"]); await central.medidor.leerCampanas(.cafe, Rango(.dias7, hoy: hoy, cal), .dias7)
    ver("Campañas: sin el dato de resultados, muestra lo demás", central.medidor.campanas.valor?.campanas.count == 2 && central.medidor.campanas.valor?.campanas[0].resultados == nil)

    central.ahora = { hoy }; await central.medidor.leerRedes(.cafe, Rango(.dias7, hoy: hoy, cal), .dias7); let x = central.medidor.redes.valor
    let ig = x?.redes.first { $0.red == .instagram }, fb = x?.redes.first { $0.red == .facebook }
    ver("Redes: medidas de Instagram y Facebook", ig?.medidas.first { $0.clase == .alcance }?.valor == 70 && fb?.medidas.first { $0.clase == .seguidores }?.valor == 1234, central.medidor.redes)
    ver("Redes: cada valor cae en su día", fb?.serie.map { Int($0.1) } == [21, 22, 23, 24, 25, 26, 27] && ig?.serie.map { Int($0.1) } == [21, 22, 23, 24, 25, 26, 27], [fb?.serie.map(\.1) as Any, ig?.serie.map(\.1) as Any])
    await limpiar(); await central.medidor.leerRedes(.cafe, Rango(.dias90, hoy: hoy, cal), .dias90); let y = central.medidor.redes.valor?.redes.first { $0.red == .instagram }
    ver("Redes: 90 días suma por tramos y no suma personas", y?.medidas.first { $0.clase == .visualizaciones }?.valor == 900 && y?.medidas.first { $0.clase == .alcance }?.valor == nil && y?.serie.count == 90, y?.medidas as Any)
    reg = await registro(); ver("Resultados: solo lee, nunca escribe", !reg.contains { $0["metodo"] as? String != "GET" }); central.ahora = { Date() }
}
try await tramo12()

// MARK: Volver a vincular
@MainActor func tramo13() async throws {
    let ps = try await central.paginasDisponibles(), cafe = ps.first { $0.id == "PAG1" }!, nueva = ps.first { $0.id == "PAG3" }!, lectura = ps.first { $0.id == "PAG2" }!
    ver("Vincular: Systems se conecta sin tocar Café", await central.vincular(nueva, a: .systems) && central.cuenta(.systems)?.paginaID == "PAG3" && central.cuenta(.cafe)?.paginaID == "PAG1" && caja.leer("meta.cafe") == "tok-pagina" && caja.leer("meta.systems") == "tok3")
    var x = Publicacion(marca: .cafe, texto: "Programada", redes: [.facebook], piezas: [Pieza(medio: foto45.id)], fecha: Date().addingTimeInterval(86400)); await central.programar(x)
    var otraMarca = Publicacion(marca: .systems, texto: "De Systems", redes: [.facebook], piezas: [Pieza(medio: foto45.id)], fecha: Date().addingTimeInterval(86400)); await central.programar(otraMarca)
    let antes = central.publicacion(x.id)!.envios[0].idsRemotos
    try caja.guardar("meta.cafe", "vencido"); central.cambiar { $0.cuentas["cafe"]?.enNube = true }; await limpiar(); let ok = await central.vincular(cafe, a: .cafe); var g = await registro(); x = central.publicacion(x.id)!
    ver("Vincular: renovar la misma página conserva lo programado", ok && caja.leer("meta.cafe") == "tok-pagina" && x.estado == .programada && x.envios[0].idsRemotos == antes && central.cuenta(.cafe)?.enNube == true && !g.contains { $0["metodo"] as? String == "DELETE" }, x.envios)
    central.cambiar { $0.cuentas["cafe"]?.enNube = false }
    ver("Vincular: rechaza una página donde no puedes publicar", !(await central.vincular(lectura, a: .cafe)) && central.cuenta(.cafe)?.paginaID == "PAG1")
    await fallar(["ruta": antes[0], "metodo": "DELETE", "code": 2, "mensaje": "corte", "status": 500]); let no = await central.vincular(nueva, a: .cafe)
    ver("Vincular: si no puede retirar lo programado, no cambia de página", !no && central.cuenta(.cafe)?.paginaID == "PAG1" && central.publicacion(x.id)?.estado == .programada && central.toast?.esError == true, central.toast as Any)
    await central.buzon.latido(forzar: true); let habia = central.buzon.de(.cafe).count; await limpiar(); let cambio = await central.vincular(nueva, a: .cafe); g = await registro(); x = central.publicacion(x.id)!; otraMarca = central.publicacion(otraMarca.id)!
    ver("Vincular: al cambiar de página, lo programado pasa a la nueva a la misma hora", cambio && x.estado == .programada && x.envios[0].estado == .programado && x.envios[0].idsRemotos != antes && cuenta(g, "PAG3/feed") == 1 && g.contains { $0["metodo"] as? String == "DELETE" && $0["ruta"] as? String == antes[0] }, x.envios)
    ver("Vincular: las conversaciones de la página anterior salen de la bandeja", habia > 0 && central.buzon.de(.cafe).filter { $0.canal != .whatsapp }.isEmpty)
    ver("Vincular: la otra marca queda igual", central.cuenta(.systems)?.paginaID == "PAG3" && otraMarca.estado == .programada && !g.contains { $0["ruta"] as? String == otraMarca.envios[0].idsRemotos.first })
    // Instagram conectado que Meta entrega vacío, como pasa sin el negocio verificado.
    let bz = central.buzon; central.cambiar { $0.cuentas["systems"]?.instagramID = "IG9" }; await limpiar(); await bz.latido(forzar: true); g = await registro()
    ver("Instagram vacío: la app explica qué falta en Meta", bz.motivoInstagram(.systems)?.contains("verificar el negocio") == true && bz.problemas[.instagram] == nil, bz.motivoInstagram(.systems) as Any)
    ver("Instagram vacío: pregunta por el negocio una sola vez", g.filter { $0["ruta"] as? String == "PAG3" }.count == 1); await limpiar(); await bz.latido(forzar: true); g = await registro()
    ver("Instagram vacío: la siguiente lectura no repite la pregunta", !g.contains { $0["ruta"] as? String == "PAG3" }, g.map { $0["ruta"] ?? "" })
    await central.vincular(cafe, a: .cafe); await bz.latido(forzar: true)
    ver("Instagram vacío: con conversaciones no aparece el aviso", bz.motivoInstagram(.cafe) == nil && bz.de(.cafe).contains { $0.canal == .instagram })
    await central.eliminar(x.id); await central.eliminar(otraMarca.id); await central.desconectar(.systems)
}
try await tramo13()

// MARK: Lo que se programa directo en la nube
@MainActor func tramo14() async throws {
    let antesActiva = central.preferencias.nubeActiva, antesURL = central.preferencias.nubeURL
    try caja.guardar("nube.llave", String(repeating: "k", count: 40)); central.cambiar { $0.cuentas["cafe"]?.enNube = true; $0.preferencias.nubeURL = M; $0.preferencias.nubeActiva = true }
    var avisos: [String] = []; let antesAvisa = central.avisar; central.avisar = { t, _, _ in avisos.append(t) }
    func pone(_ x: [String: Any]) async { var r = URLRequest(url: URL(string: "\(M)/_nube")!); r.httpMethod = "POST"; r.httpBody = try! JSONSerialization.data(withJSONObject: x); _ = try? await URLSession.shared.data(for: r) }
    func iso(_ d: Date) -> String { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f.string(from: d) }
    func trabajo(_ id: UUID, _ q: Paquete, _ f: Date, _ estado: String = "programado", _ extra: [String: Any] = [:]) -> [String: Any] {
        ["id": id.uuidString.lowercased(), "marca": "cafe", "publicar_el": iso(f), "estado": estado, "ids_remotos": [String](), "intentos": 0, "paquete": try! JSONSerialization.jsonObject(with: Almacen.codificador().encode(q))].merging(extra) { $1 }
    }
    func de(_ id: UUID) -> Publicacion? { central.publicaciones.first { $0.envios.contains { $0.id == id } } }
    let video = try Data(contentsOf: almacen.ruta(v916)), tapa = try Data(contentsOf: almacen.ruta(foto45)), total = central.publicaciones.count
    let cuando = Date(timeIntervalSince1970: (Date().timeIntervalSince1970 + 2 * 86400).rounded()), ig = UUID(), fb = UUID(), h1 = UUID(), h2 = UUID(), h3 = UUID(), viejo = UUID(), malo = UUID()
    func reel(_ r: Red, _ v: String) -> Paquete { Paquete(red: r, clase: .reel, texto: "Un año en 23 días", archivos: [.init(clase: .video, ruta: v, peso: 900, portada: "t.png")], parametros: r == .instagram ? ["share_to_feed": "true"] : [:]) }
    func historia(_ r: Red, _ peso: Int64) -> Paquete { Paquete(red: r, clase: .historia, archivos: [.init(clase: .imagen, ruta: "t.png", peso: peso)]) }
    let lista = [trabajo(fb, reel(.facebook, "f.mp4"), cuando), trabajo(ig, reel(.instagram, "i.mp4"), cuando), trabajo(h1, historia(.instagram, 10), cuando), trabajo(h2, historia(.facebook, 10), cuando), trabajo(h3, historia(.instagram, 20), cuando),
                 trabajo(viejo, historia(.instagram, 30), Date().addingTimeInterval(-7200), "publicado", ["enlace": "https://www.instagram.com/stories/x", "publicado_el": iso(Date().addingTimeInterval(-7200))]),
                 trabajo(malo, historia(.facebook, 40), Date().addingTimeInterval(-3600), "fallido", ["error": "No se pudo", "intentos": 5])]
    await pone(["sabe": false, "trabajos": lista]); await central.sincronizarNube(forzar: true)
    ver("Nube: una sin actualizar no da error ni trae nada", central.nubeBien && central.publicaciones.count == total, central.nubeEstado as Any)
    await pone(["trabajos": lista, "archivos": ["i.mp4": video.base64EncodedString(), "f.mp4": video.base64EncodedString(), "t.png": tapa.base64EncodedString()]])
    await limpiar(); await central.sincronizarNube(forzar: true); let bajando = central.bajada != nil; await central.bajada?.value
    var r = de(ig)
    ver("Nube: el reel en dos redes entra como una sola publicación, con sus identificadores", bajando && r?.tipo == .reel && r?.redes == [.instagram, .facebook] && r?.estado == .programada && r?.fecha == cuando && r?.texto == "Un año en 23 días" && Set(r?.envios.map(\.id) ?? []) == [ig, fb] && r?.envios.allSatisfy { $0.motor == .nube } == true, r as Any)
    ver("Nube: dos historias a la misma hora no se mezclan", de(h1)?.id == de(h2)?.id && de(h3)?.envios.count == 1 && de(h3)?.id != de(h1)?.id && central.publicaciones.count == total + 5, central.publicaciones.count - total)
    ver("Nube: llegan el video y la portada", r?.piezas.count == 1 && central.medio(r!.piezas[0].medio)?.clase == .video && r!.piezas[0].portadaMedio.flatMap { central.medio($0) }?.clase == .imagen && Validador.puedeSalir(central.revisar(r!)), r.map { central.revisar($0) } as Any)
    ver("Nube: lo que ya salió entra con su enlace y lo que falló con su motivo, sin avisar", de(viejo)?.estado == .publicada && de(viejo)?.envios[0].enlace != nil && de(malo)?.estado == .conError && de(malo)?.envios[0].error == "No se pudo" && avisos.isEmpty, avisos)
    let medios = central.datos.medios.count; await central.sincronizarNube(forzar: true); await central.bajada?.value; reg = await registro()
    ver("Nube: leerla otra vez no duplica nada ni baja otra vez", central.publicaciones.count == total + 5 && central.datos.medios.count == medios)
    ver("Nube: leer no programa, mueve, retira ni publica", !reg.contains { ["nube/programar", "nube/mover", "nube/cancelar", "nube/reintentar", "nube/subida"].contains($0["ruta"] as? String) || ($0["ruta"] as? String)?.contains("PAG") == true || ($0["ruta"] as? String)?.contains("IG1") == true }, reg.map { $0["ruta"] ?? "" })
    let luego = cuando.addingTimeInterval(3600); await limpiar(); await central.mover(r!.id, a: luego); reg = await registro(); r = de(ig)
    ver("Nube: moverla usa los mismos envíos, sin volver a subir", cuenta(reg, "nube/mover") == 2 && cuenta(reg, "nube/programar") == 0 && cuenta(reg, "nube/cancelar") == 0 && r?.fecha == luego && Set(r?.envios.map(\.id) ?? []) == [ig, fb], reg.map { $0["ruta"] ?? "" })
    await central.sincronizarNube(forzar: true); ver("Nube: la hora movida se mantiene", de(ig)?.fecha == luego && central.publicaciones.count == total + 5, de(ig)?.fecha as Any)
    // Alguien la mueve y retira otra directo en la nube.
    let otraHora = cuando.addingTimeInterval(7200); try await Task.sleep(for: .seconds(1.1))
    await pone(["trabajos": [trabajo(fb, reel(.facebook, "f.mp4"), otraHora), trabajo(ig, reel(.instagram, "i.mp4"), otraHora), trabajo(h1, historia(.instagram, 10), cuando), trabajo(h2, historia(.facebook, 10), cuando), trabajo(h3, historia(.instagram, 20), cuando, "cancelado")]])
    let tercera = de(h3)!.id; await central.sincronizarNube(forzar: true); await central.bajada?.value
    ver("Nube: si allá cambia la hora, el calendario la sigue", de(ig)?.fecha == otraHora, de(ig)?.fecha as Any)
    ver("Nube: si allá se retira, queda como borrador", central.publicacion(tercera)?.estado == .borrador && central.publicacion(tercera)?.envios.isEmpty == true, central.publicacion(tercera) as Any)
    // Quitar aquí también retira allá, y no vuelve aunque la nube todavía la mencione.
    let quitada = de(h1)!.id; await limpiar(); await central.eliminar(quitada); reg = await registro()
    ver("Nube: eliminarla también la retira de la nube", cuenta(reg, "nube/cancelar") == 2 && central.publicacion(quitada) == nil)
    await pone(["trabajos": [trabajo(h1, historia(.instagram, 10), cuando), trabajo(h2, historia(.facebook, 10), cuando)]]); await central.sincronizarNube(forzar: true)
    ver("Nube: lo eliminado no reaparece con una lista atrasada", de(h1) == nil && de(h2) == nil)
    // Todas las opciones hacen el camino de ida y vuelta.
    var c = Publicacion(marca: .cafe, tipo: .reel, texto: "Hola", fecha: cuando); c.textosPropios = ["facebook": "Hola, Facebook"]; c.instagram.colaboradores = ["nave.company"]; c.instagram.encuestaA = "Sí"; c.instagram.encuestaB = "No"; c.instagram.mostrarEnFeed = false; c.instagram.hechoConIA = true
    c.instagram.primerComentario = "#nave"; c.instagram.ubicacionID = "9"; c.instagram.nombreAudio = "Tema"; c.facebook.titulo = "T"; c.facebook.primerComentario = "Mira"; c.facebook.ubicacionID = "8"
    let ida = [Red.instagram, .facebook].map { Paquete.armar(c, red: $0, archivos: []) }, vuelta = Paquete.desarmar(ida, marca: .cafe, fecha: cuando)
    ver("Nube: las opciones de cada red sobreviven al ida y vuelta", [Red.instagram, .facebook].map { Paquete.armar(vuelta, red: $0, archivos: []) } == ida, vuelta)
    await pone(["sabe": false, "trabajos": [[String: Any]]()]); central.avisar = antesAvisa; central.cambiar { $0.cuentas["cafe"]?.enNube = false; $0.preferencias.nubeActiva = antesActiva; $0.preferencias.nubeURL = antesURL }
}
try await tramo14()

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
