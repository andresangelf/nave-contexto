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
    ver("Conectar: lista páginas y detecta la que solo se puede leer", ps.count == 3 && ps[0].instagramUsuario == "nave.cafesv" && !ps[1].puedePublicar)
    await central.asignar(ps[0], a: .cafe)
} else { ver("Conectar", false, central.conexion) }
ver("Conectar: anota los permisos aceptados y guarda el de la persona en el Llavero", central.datos.permisos == ["ads_read", "pages_manage_posts", "pages_messaging", "pages_show_list"] && caja.leer("meta.usuario") != nil && central.datos.permisoVence != nil)
do {
    let viejo = #"{"version":1,"publicaciones":[],"medios":[],"textos":[],"plantillas":[],"fechas":[],"franjas":[],"cuentas":{},"preferencias":{"marcaActiva":"systems"}}"#
    let d = try? Almacen.decodificador().decode(Datos.self, from: Data(viejo.utf8))
    ver("Un archivo de la versión anterior se abre igual", d?.preferencias.marcaActiva == .systems && d?.permisos == [])
}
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
do {
    let n = central.datos.textos.count; central.cambiar { $0.textos.append(.init(nombre: "Prueba", contenido: "a\n\nb", clase: .respuesta, marca: central.marca)) }
    ver("Cambiar los datos permite leerlos a la vez", central.datos.textos.count == n + 1 && central.datos.textos.last?.marca == central.marca); central.cambiar { $0.textos.removeLast() }
}

// MARK: Mensajes
func llega(_ x: [String: Any]) async { var r = URLRequest(url: URL(string: "\(M)/_llega")!); r.httpMethod = "POST"; r.httpBody = try! JSONSerialization.data(withJSONObject: x); _ = try? await URLSession.shared.data(for: r) }
do {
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
    b.descartar(c.ultimo!.id, de: c.id); ver("Mensajes: descartar uno que no salió", b.conversacion(c.id)!.ultimo?.estado != .fallido)
    ver("Mensajes: Instagram mide el largo en bytes", Canal.instagram.largo("ñandú") == 7 && Canal.facebook.largo("ñandú") == 5)
    await b.borrar(c.id); await b.latido(forzar: true)
    ver("Mensajes: una conversación borrada no vuelve sola", b.conversacion(c.id) == nil)
    try await Task.sleep(for: .seconds(1.1)); await llega(["hilo": "t_fb1", "texto": "Una consulta más"]); await b.latido(forzar: true)
    ver("Mensajes: si la persona escribe otra vez, llega solo lo nuevo", b.conversacion(c.id)?.mensajes.map(\.texto) == ["Una consulta más"], b.conversacion(c.id)?.mensajes as Any)
}

// MARK: WhatsApp
do {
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
    await limpiar(); await b.borrar(c.id); r = await registro()
    ver("WhatsApp: borrar también borra de la nube", opcion(r, "nube/whatsapp_borrar", "contacto") == "SV.1" && b.conversacion(c.id) == nil)
    b.esperarEscritura(); let u = raiz.appendingPathComponent("mensajes.json"), perm = (try? FileManager.default.attributesOfItem(atPath: u.path)[.posixPermissions]) as? Int
    ver("Los mensajes quedan en su archivo, solo para este usuario, y fuera de los respaldos", perm == 0o600 && !((try? String(contentsOf: raiz.appendingPathComponent("datos.json"), encoding: .utf8)) ?? "").contains("Diego"), perm as Any)
    central.preferir { $0.nubeActiva = false }; central.cambiar { $0.whatsapp = [:] }
}

// MARK: Resultados
do {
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

// MARK: Volver a vincular
do {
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
