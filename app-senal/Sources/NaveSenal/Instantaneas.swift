import SwiftUI
import NaveCore

/// Dibuja cada pantalla a un PNG con datos de muestra, en una carpeta aparte. Sirve para revisar el diseño.
@MainActor enum Instantaneas {
    static let simboloMenu: NSImage = {
        let t = NSSize(width: 18, height: 18)
        let i = NSImage(size: t, flipped: true) { r in
            let l = TrazosMarca.simbolo, e = r.width / l.ancho
            NSColor.black.setFill()
            if let c = NSGraphicsContext.current?.cgContext { c.scaleBy(x: e, y: e); for z in l.trazos { c.addPath(TrazoSVG.leer(z.d).cgPath) }; c.fillPath() }
            return true
        }
        i.isTemplate = true; return i
    }()

    static func icono(a d: URL) {
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        for (n, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
            let s = CGFloat(px), lado = s * 0.805
            let v = ZStack {
                RoundedRectangle(cornerRadius: lado * 0.225, style: .continuous).fill(Tono.espacio).frame(width: lado, height: lado)
                Logo.simbolo(Tono.crema).frame(width: lado * 0.60)
                Circle().fill(Tono.ignicion).frame(width: lado * 0.13).offset(x: lado * 0.315, y: -lado * 0.315)
            }.frame(width: s, height: s)
            let r = ImageRenderer(content: v); r.scale = 1
            if let i = r.cgImage { try? NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])?.write(to: d.appendingPathComponent("icon_\(n).png")) }
        }
    }

    /// Versión cuadrada, a sangre y sin transparencia, para el panel de Meta y otros sitios que recortan las esquinas por su cuenta.
    static func iconoLleno(a u: URL) {
        let s: CGFloat = 1024, v = ZStack {
            Tono.espacio
            Logo.simbolo(Tono.crema).frame(width: s * 0.58)
            Circle().fill(Tono.ignicion).frame(width: s * 0.125).offset(x: s * 0.305, y: -s * 0.305)
        }.frame(width: s, height: s)
        let r = ImageRenderer(content: v); r.scale = 1
        guard let i = r.cgImage, let k = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return }
        k.draw(i, in: CGRect(x: 0, y: 0, width: s, height: s))
        if let o = k.makeImage() { try? NSBitmapImageRep(cgImage: o).representation(using: .png, properties: [:])?.write(to: u) }
    }

    static func correr(a d: URL, medios: URL?, solo: String?) {
        let app = NSApplication.shared; app.setActivationPolicy(.prohibited)
        Task { @MainActor in
            do {
                try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
                let base = d.appendingPathComponent("datos-de-muestra"); try? FileManager.default.removeItem(at: base)
                let c = Central(almacen: try Almacen(raiz: base), caja: CajaEnMemoria()), m = Mesa(central: c, demo: true)
                await Muestra.llenar(m, medios)
                for (n, prep) in Muestra.pantallas where solo == nil || solo!.split(separator: ",").contains(Substring(n)) {
                    for oscuro in [false, true] {
                        c.preferir { $0.apariencia = oscuro ? .oscuro : .claro }
                        m.editor = nil; m.original = nil; m.elegida = nil; m.confirmar = nil; c.toast = nil; m.conversacion = nil; m.queMedir = .campanas; m.periodo = .dias30; m.vista = .mes; m.largo = n.hasPrefix("largo"); m.seccion = .calendario; m.ancla = c.ahora()
                        m.marca = .cafe; prep(m)
                        await foto(m, n == "menu", d.appendingPathComponent("\(n)-\(oscuro ? "oscuro" : "claro").png"), oscuro)
                    }
                }
                exit(0)
            } catch { print("✗ \(error)"); exit(1) }
        }
        app.run()
    }

    private static func foto(_ m: Mesa, _ menu: Bool, _ u: URL, _ oscuro: Bool) async {
        let t = menu ? NSSize(width: 360, height: 430) : NSSize(width: 1380, height: m.largo ? 3000 : 880)
        let w = NSWindow(contentRect: NSRect(origin: NSPoint(x: -9000, y: -9000), size: t), styleMask: [.borderless], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false; w.appearance = NSAppearance(named: oscuro ? .darkAqua : .aqua)
        let raiz = menu ? AnyView(MenuBarra().environment(m)) : AnyView(Principal().environment(m).frame(width: t.width, height: t.height))
        let h = NSHostingView(rootView: raiz.environment(\.colorScheme, oscuro ? .dark : .light)); h.frame = NSRect(origin: .zero, size: t); w.contentView = h; w.orderBack(nil)
        try? await Task.sleep(for: .milliseconds(450))
        for _ in 0..<60 where Carrete.unico.pendientes > 0 { try? await Task.sleep(for: .milliseconds(100)) }
        try? await Task.sleep(for: .milliseconds(150))
        h.layoutSubtreeIfNeeded()
        if let r = h.bitmapImageRepForCachingDisplay(in: h.bounds) { h.cacheDisplay(in: h.bounds, to: r); try? r.representation(using: .png, properties: [:])?.write(to: u); print("✓ \(u.lastPathComponent)") }
        w.orderOut(nil)
    }
}

@MainActor enum Muestra {
    static let pantallas: [(String, (Mesa) -> Void)] = [
        ("mes", { _ in }),
        ("detalle", { m in m.elegida = m.central.publicaciones.first { $0.estado == .programada }?.id }),
        ("semana", { $0.vista = .semana }),
        ("lista", { $0.vista = .lista }),
        ("cuadricula", { $0.vista = .cuadricula }),
        ("editor", { m in if let p = m.central.publicaciones.first(where: { $0.tipo == .carrusel && $0.editable }) { m.editar(p) } }),
        ("editor-historia", { m in if let p = m.central.publicaciones.first(where: { $0.tipo == .historia && $0.editable }) { m.editar(p) } }),
        ("largo-carrusel", { m in if let p = m.central.publicaciones.first(where: { $0.tipo == .carrusel && $0.editable }) { m.editar(p) } }),
        ("largo-reel", { m in if var p = m.central.publicaciones.first(where: { $0.tipo == .reel && $0.editable }) { p.redes.insert(.tiktok); p.estado = .borrador; m.editar(p) } }),
        ("systems", { m in m.marca = .systems; m.vista = .semana }),
        ("editor-vacio", { m in m.crear(fecha: m.central.siguienteFranja(m.marca)) }),
        ("biblioteca", { $0.seccion = .biblioteca }),
        ("actividad", { $0.seccion = .actividad }),
        ("mensajes", { m in m.seccion = .mensajes; m.conversacion = "whatsapp:SV.1" }),
        ("mensajes-instagram", { m in m.seccion = .mensajes; m.conversacion = "instagram:t1" }),
        ("mensajes-cerrada", { m in m.seccion = .mensajes; m.conversacion = "facebook:t3" }),
        ("mensajes-sin-instagram", { m in sinInstagram(m); m.seccion = .mensajes; m.canal = .instagram }),
        ("mensajes-aviso", { m in sinInstagram(m); m.seccion = .mensajes; m.canal = nil }),
        ("ajustes-sin-instagram", { m in sinInstagram(m); m.seccion = .ajustes; m.ajustes = .mensajes }),
        ("mensajes-sugerida", { m in sugerir(m, .init(mensaje: "SV.1-5", comando: "/incluye", texto: "¡Hola, [nombre]! Todas las salas incluyen:\n\n• *Pantalla* para conectar tu laptop\n• Internet y pizarra\n• Café y agua\n\n¿Quieres que la apartemos?")) }),
        ("mensajes-sugerida-propia", { m in sugerir(m, .init(mensaje: "SV.1-5", texto: "Sí, [nombre]. La sala tiene pantalla y puedes conectar tu laptop.")) }),
        ("mensajes-sin-sugerida", { m in sugerir(m, .init(mensaje: "SV.1-5", razon: "Pide un descuento.", paraPersona: true)) }),
        ("ajustes-agente", { m in m.central.buzon.cargar(.init(encendido: true, modos: ["/precios": .automatico, "/salas": .automatico, "/incluye": .sugerir, "/pago": .sugerir]), []); m.central.buzon.cargar(atenciones: [:], activa: true); m.seccion = .ajustes; m.ajustes = .agente }),
        ("largo-ajustes-agente", { m in m.central.buzon.cargar(.init(encendido: false), []); m.seccion = .ajustes; m.ajustes = .agente }),
        ("mensajes-ia", { m in atender(m); m.conversacion = "whatsapp:SV.4" }),
        ("mensajes-ia-responde", { m in atender(m); m.conversacion = "whatsapp:SV.5" }),
        ("mensajes-escalada", { m in atender(m); m.conversacion = "whatsapp:SV.6" }),
        ("mensajes-persona", { m in atender(m); m.conversacion = "whatsapp:SV.2" }),
        ("mensajes-devuelta", { m in atender(m, devuelta: true); m.conversacion = "whatsapp:SV.2" }),
        ("mensajes-devuelta-pendiente", { m in atender(m, devuelta: true); m.conversacion = "whatsapp:SV.1" }),
        ("mensajes-reserva", { m in atender(m); m.conversacion = "whatsapp:SV.7" }),
        ("mensajes-facebook-ia", { m in atender(m); m.conversacion = "facebook:t5" }),
        ("mensajes-facebook-escalada", { m in atender(m); m.conversacion = "facebook:t6" }),
        ("mensajes-corte", { m in cortar(m); m.seccion = .mensajes; m.conversacion = "whatsapp:SV.1" }),
        ("ajustes-corte", { m in cortar(m); m.seccion = .ajustes; m.ajustes = .mensajes }),
        ("resultados", { $0.seccion = .resultados }),
        ("largo-resultados", { $0.seccion = .resultados }),
        ("largo-redes", { m in m.seccion = .resultados; m.queMedir = .redes }),
        ("largo-ajustes-mensajes", { $0.seccion = .ajustes; $0.ajustes = .mensajes }),
        ("ajustes-mensajes", { $0.seccion = .ajustes; $0.ajustes = .mensajes }),
        ("cuentas", { $0.seccion = .ajustes; $0.ajustes = .cuentas }),
        ("nube", { $0.seccion = .ajustes; $0.ajustes = .nube }),
        ("horarios", { $0.seccion = .ajustes; $0.ajustes = .horarios }),
        ("fechas", { $0.seccion = .ajustes; $0.ajustes = .fechas }),
        ("app", { $0.seccion = .ajustes; $0.ajustes = .app }),
        ("datos", { $0.seccion = .ajustes; $0.ajustes = .datos }),
        ("pregunta", { m in if let p = m.central.publicaciones.first(where: { $0.estado == .programada }) { m.confirmarPublicar(p) } }),
        ("menu", { _ in }),
    ]

    static func llenar(_ m: Mesa, _ carpeta: URL?) async {
        let c = m.central, fm = FileManager.default
        let us = ((carpeta.flatMap { try? fm.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil) }) ?? []).sorted { $0.lastPathComponent < $1.lastPathComponent }
        let ms = await c.importar(us, marca: .cafe)
        let fotos = ms.filter { $0.clase == .imagen }, videos = ms.filter { $0.clase == .video }, vert = fotos.filter(\.esVertical)
        func f(_ i: Int) -> [Pieza] { fotos.isEmpty ? [] : [Pieza(medio: fotos[i % fotos.count].id, alt: "Mesa junto a la ventana en NAVE Café")] }
        func dia(_ n: Int, _ h: Int, _ min: Int = 0) -> Date { Calendar.nave.date(bySettingHour: h, minute: min, second: 0, of: Date().mas(n))! }
        func pub(_ t: Tipo, _ titulo: String, _ texto: String, _ z: [Pieza], _ d: Date, _ e: Estado, _ r: Set<Red> = [.instagram, .facebook]) -> Publicacion {
            var p = Publicacion(marca: .cafe, tipo: t, titulo: titulo, texto: texto, redes: r, piezas: z, fecha: d)
            p.estado = e
            if t == .historia || t == .reel { p.proporcion = .historia }
            if e != .borrador && e != .planificada {
                p.envios = p.redesOrdenadas.map { red in
                    var x = Envio(red: red, motor: red.publicaSola ? (red == .facebook && t != .historia ? .meta : .nube) : .recordatorio, estado: e == .programada ? .programado : (e == .conError && red == .instagram ? .fallido : .publicado))
                    if x.estado == .publicado { x.meGusta = 40 + titulo.count * 3; x.comentarios = titulo.count % 9; x.enlace = "https://www.instagram.com/" }
                    if x.estado == .fallido { x.error = "Instagram no pudo leer la imagen. Vuelve a intentarlo." }
                    return x
                }
                if e == .conError, p.envios.contains(where: { $0.estado == .publicado }) { p.estado = .parcial }
            }
            return p
        }
        let car = Array(fotos.prefix(4)).map { Pieza(medio: $0.id, alt: "Sala de reuniones de NAVE Café") }
        let hist = (vert.isEmpty ? fotos : vert).prefix(2).map { Pieza(medio: $0.id) } + videos.prefix(1).map { Pieza(medio: $0.id) }
        var salas = pub(.carrusel, "Salas para reunirse", "Hay conversaciones que piden una puerta cerrada y un buen café.\n\nReserva una sala en Colonia Escalón por WhatsApp al +503 2501 5032.\n\n#NaveCafé #SanSalvador", car, dia(3, 12), .programada, [.instagram, .facebook, .linkedin])
        salas.instagram.primerComentario = "¿Con quién te reunirías aquí?"; salas.instagram.ubicacionNombre = "NAVE Café"; salas.instagram.ubicacionID = "1"
        try? c.caja.guardar("nube.llave", "muestra"); c.preferir { $0.nubeActiva = true; $0.nubeURL = "https://ejemplo.supabase.co" }
        c.cambiar { d in
            d.cuentas[Marca.cafe.rawValue] = CuentaMeta(paginaID: "PAG1", paginaNombre: "NAVE Café", instagramID: "2", instagramUsuario: "nave.cafesv", enNube: true)
            d.publicaciones = [
                pub(.post, "Apertura del lunes", "La semana empieza a las 7:00.", f(1), dia(-3, 8), .publicada),
                pub(.reel, "Cómo sale un espresso", "Veinticinco segundos.", videos.isEmpty ? f(2) : [Pieza(medio: videos[0].id, portada: 1)], dia(-2, 18), .publicada),
                pub(.historia, "Mesas libres", "", Array(hist.prefix(1)), dia(-1, 9), .publicada),
                pub(.post, "Postre de la casa", "Uno para compartir. O no.", f(3), dia(-1, 16), .conError),
                pub(.post, "Café de la tarde", "Las 4:00 tienen su propio sabor.", f(4), dia(0, 23, 30), .programada),
                pub(.historia, "Invitación a las salas", "", hist, dia(1, 9), .programada),
                salas,
                pub(.reel, "Una mañana en NAVE", "Siete minutos antes de abrir.", videos.count > 1 ? [Pieza(medio: videos[1].id, portada: 1)] : f(5), dia(4, 18), .programada),
                pub(.post, "Primer café del año", "Abrimos el sábado a las 7:00.", f(6), dia(5, 8), .planificada),
                pub(.texto, "Horario de fin de año", "Cerramos el 31 de diciembre y el 1 de enero. Nos vemos el sábado 2.", [], dia(2, 10), .programada, [.facebook]),
                pub(.post, "Menú de temporada", "", f(7), dia(8, 12), .borrador),
            ]
            d.whatsapp["cafe"] = CuentaWhatsApp(id: "1", cuenta: "1", numero: "+503 2501 5032", nombre: "NAVE Café")
            d.anuncios["cafe"] = CuentaAnuncios(id: "act_1", nombre: "NAVE Café", moneda: "USD")
            d.textos.append(.init(nombre: "Reserva de sala", contenido: "Con gusto. ¿Para cuántas personas y a qué hora?", clase: .respuesta, marca: .cafe))
        }
        try? c.caja.guardar("meta.usuario", "muestra"); try? c.caja.guardar("meta.secreto", "muestra")
        c.buzon.cargar(conversaciones(c.ahora())); c.medidor.cargar(campanas(c.ahora()), redes(c.ahora()))
    }

    static func sugerir(_ m: Mesa, _ s: Sugerencia) { let b = m.central.buzon; b.cargar(conversaciones(m.central.ahora())); b.cargar(.init(encendido: true), [s]); m.seccion = .mensajes; m.conversacion = "whatsapp:SV.1" }
    /// Una conversación en cada estado, con quién la lleva.
    static func atender(_ m: Mesa, devuelta: Bool = false) {
        let b = m.central.buzon, h = m.central.ahora(), e = (0..<4).map { _ in UUID() }
        func hace(_ min: Double) -> Date { h.addingTimeInterval(-min * 60) }
        func conv(_ id: String, _ n: String, _ t: [(Mensaje.Autor, String, Double, UUID?)], _ k: Canal = .whatsapp) -> Conversacion {
            var c = Conversacion(canal: k, marca: .cafe, remoto: id, persona: id, nombre: n, usuario: k == .whatsapp ? "+503 7000 000\(id.last!)" : nil, actualizada: hace(t.last!.2))
            c.unir(t.enumerated().map { .init(id: "\(id)-\($0)", autor: $1.0, texto: $1.1, fecha: hace($1.2), estado: $1.0 == .app ? .entregado : nil, envio: $1.3) }); c.leidaHasta = h; return c
        }
        b.cargar(conversaciones(h) + [
            conv("SV.4", "Paola Rivas", [(.cliente, "Hola, ¿dónde están?", 6, nil), (.app, "¡Hola, Paola! Estamos en San Benito. Abrimos todos los días.", 5, e[0])]),
            conv("SV.5", "Rodrigo Paz", [(.cliente, "Buenas, ¿qué precio tienen las salas?", 0.5, nil)]),
            conv("SV.6", "Elena Soto", [(.cliente, "¿Qué incluyen las salas?", 31, nil), (.app, "¡Hola, Elena! Todas incluyen pantalla, internet y pizarra.", 30, e[1]), (.cliente, "Quiero hablar con una persona, por favor", 14, nil), (.app, "Claro, Elena. En un momento te atiende alguien del equipo.", 13, e[2])]),
            conv("t5", "Nadia Solís", [(.cliente, "Hola, quiero reservar una sala el sábado a las 10", 21, nil), (.otro, "¡Hola, Nadia! Soy el asistente de IA de NAVE Café. La Sala 2 está libre de 10:00 a 12:00.", 20, nil), (.cliente, "Esa, gracias", 18, nil), (.otro, "Listo, Nadia. Te esperamos.", 17, nil)], .facebook),
            conv("t6", "Iván Peña", [(.cliente, "¿Me pueden hacer un descuento?", 26, nil), (.otro, "En un momento te atiende alguien del equipo, Iván.", 25, nil)], .facebook),
            conv("SV.7", "Tomás Lara", [(.cliente, "Entonces el sábado de 10 a 12", 52, nil), (.app, "Listo, Tomás. Te esperamos.", 50, e[3])]),
        ])
        let dia = Calendar.nave.date(bySettingHour: 10, minute: 0, second: 0, of: h.mas(4))!
        b.cargar(.init(encendido: true, modos: ["/info": .automatico]), [])
        b.cargar(atenciones: [
            "whatsapp:SV.1": .init(ia: devuelta, motivo: devuelta ? nil : .respondio, devuelta: devuelta ? h : nil), "whatsapp:SV.2": .init(ia: devuelta, motivo: devuelta ? nil : .respondio, devuelta: devuelta ? h : nil),
            "whatsapp:SV.4": .init(ia: true, envios: [e[0]]), "whatsapp:SV.5": .init(ia: true),
            "whatsapp:SV.6": .init(ia: false, motivo: .escalo, escalo: hace(13), razon: "Pidió hablar con una persona.", envios: [e[1], e[2]]),
            "facebook:t5": .init(ia: true, mensajes: ["t5-1", "t5-3"], reserva: .init(sala: "Sala 2", inicio: dia, fin: dia.addingTimeInterval(7200))),
            "facebook:t6": .init(ia: false, motivo: .escalo, escalo: hace(25), razon: "Pide un descuento.", mensajes: ["t6-1"]),
            "whatsapp:SV.7": .init(ia: true, envios: [e[3]], reserva: .init(sala: "Atlantis", inicio: dia, fin: dia.addingTimeInterval(7200))),
        ], activa: true)
        m.seccion = .mensajes
    }
    static func cortar(_ m: Mesa) { let b = m.central.buzon; b.cargar(conversaciones(m.central.ahora())); b.cargar(cortes: [.cafe: .init(conectado: false, desde: m.central.ahora().addingTimeInterval(-720))]) }
    static func sinInstagram(_ m: Mesa) { m.central.buzon.cargar(conversaciones(m.central.ahora()).filter { $0.canal != .instagram }, instagramVacio: [.cafe: false]) }

    /// Personas y textos inventados.
    static func conversaciones(_ h: Date) -> [Conversacion] {
        func hace(_ min: Double) -> Date { h.addingTimeInterval(-min * 60) }
        func conv(_ k: Canal, _ id: String, _ n: String, _ u: String?, _ ms: [(Mensaje.Autor, String, Double)], leida: Double, _ ad: [Int: Adjunto] = [:], falla: Bool = false) -> Conversacion {
            let l = ms.enumerated().map { i, m in Mensaje(id: "\(id)-\(i)", autor: m.0, texto: m.1, fecha: hace(m.2), adjuntos: ad[i].map { [$0] } ?? [], estado: m.0 == .app ? (falla && i == ms.count - 1 ? .fallido : .leido) : nil, error: falla && i == ms.count - 1 ? "WhatsApp pidió bajar el ritmo. Espera un momento." : nil) }
            return Conversacion(canal: k, marca: .cafe, remoto: id, persona: id == "t1" ? "I1" : id, nombre: n, usuario: u, mensajes: l, actualizada: l.last!.fecha, leidaHasta: hace(leida))
        }
        return [
            conv(.whatsapp, "SV.1", "Carla Menjívar", "+503 7000 0001", [(.cliente, "Hola, buenas tardes", 1500), (.cliente, "¿Tienen salas para reuniones?", 1499), (.telefono, "Hola, Carla. Sí, hay salas para 4, 6 y 10 personas.", 1480), (.cliente, "Perfecto. Necesito una para seis, el martes a las 3.", 42), (.app, "Con gusto. La *Sala 2* está libre el martes, _de 3:00 a 5:00 p. m._ ¿La apartamos a tu nombre?", 30), (.cliente, "Sí, por favor. ¿Tienen pantalla para conectar una laptop?", 3)], leida: 20),
            conv(.instagram, "t1", "sofi.cafe", "@sofi.cafe", [(.cliente, "", 95), (.cliente, "Qué bonito quedó el rincón de la ventana. ¿A qué hora cierran hoy?", 94)], leida: 100, [0: .init(clase: .historia, url: "https://ejemplo.test")]),
            conv(.facebook, "t2", "Mario Cea", nil, [(.cliente, "¿Tienen parqueo?", 9), (.otro, "Sí, hay parqueo interno en Pasaje Los Pinos.", 8)], leida: 1),
            conv(.whatsapp, "SV.2", "Diego Alas", "+503 7000 0002", [(.cliente, "Les mando el comprobante", 200), (.cliente, "", 199), (.app, "Gracias, Diego. Lo revisamos y te confirmamos.", 180)], leida: 1, [1: .init(clase: .archivo, nombre: "comprobante.pdf", referencia: "1")], falla: true),
            conv(.instagram, "t4", "taller.norte", "@taller.norte", [(.cliente, "Hola, ¿hacen eventos privados los domingos?", 1700), (.app, "Hola. Los domingos abrimos de 7:00 a 6:00. Cuéntanos la fecha y cuántas personas serían.", 1650)], leida: 1),
            conv(.facebook, "t3", "Ana Ruiz", nil, [(.cliente, "Gracias por la atención de hoy", 60 * 24 * 9), (.otro, "Gracias a ti, Ana. Aquí te esperamos.", 60 * 24 * 9 - 4)], leida: 1),
        ]
    }
    static func campanas(_ h: Date) -> InformeCampanas {
        let r = Rango(.dias30, hoy: h), cs: [(String, String, String, Double, Double, String)] = [("a", "Salas de reunión, diciembre", "ACTIVE", 1.0, 0.9, "conversaciones iniciadas"), ("b", "Café de temporada", "ACTIVE", 0.62, 6.5, "clics en el enlace"), ("c", "Apertura temprano", "PAUSED", 0.28, 3.1, "clics en el enlace")]
        var dias: [DiaCampana] = []
        for (i, d) in r.lista().enumerated() { for (j, c) in cs.enumerated() where !(c.0 == "c" && i > 12) {
            let o = c.3 * (3.4 + 1.5 * sin(Double(i) * 0.9 + Double(j)) + ([1, 7].contains(Calendar.nave.component(.weekday, from: d)) ? 1.4 : 0))
            dias.append(.init(dia: d, campana: c.0, nombre: c.1, cifras: .init(gasto: o, impresiones: (o * 410).rounded(), alcance: (o * 265).rounded(), clics: (o * 7.2).rounded(), conversaciones: (o * (c.0 == "a" ? 0.9 : 0.2)).rounded())))
        } }
        func suma(_ x: [DiaCampana], _ k: Double = 1) -> Cifras { x.reduce(into: Cifras()) { $0.gasto += $1.cifras.gasto * k; $0.impresiones += $1.cifras.impresiones * k; $0.alcance += $1.cifras.alcance * k * 0.61; $0.clics += $1.cifras.clics * k; $0.conversaciones += $1.cifras.conversaciones * k } }
        let t = suma(dias); var p = suma(dias, 0.86); p.clics *= 0.78; p.conversaciones *= 0.7
        return .init(rango: r, anterior: r.anterior(.dias30), moneda: "USD", total: t, previo: p, campanas: cs.map { c in let f = suma(dias.filter { $0.campana == c.0 }), n = c.5.hasPrefix("conv") ? f.conversaciones : f.clics; return Campana(id: c.0, nombre: c.1, estado: c.2, objetivo: "", cifras: f, resultados: n, costoPorResultado: n > 0 ? f.gasto / n : nil, tipoDeResultado: c.5) }, dias: dias, leido: h)
    }
    static func redes(_ h: Date) -> InformeRedes {
        let r = Rango(.dias30, hoy: h)
        func s(_ b: Double, _ f: Double) -> [(Date, Double)] { r.lista().enumerated().map { ($1, (b * (1 + 0.45 * sin(Double($0) * f) + 0.2 * cos(Double($0) * 2.3))).rounded()) } }
        return .init(rango: r, anterior: r.anterior(.dias30), redes: [
            .init(red: .instagram, medidas: [.init(clase: .visualizaciones, valor: 41280, previo: 35110), .init(clase: .alcance, valor: 12940, previo: 13820), .init(clase: .interacciones, valor: 1874, previo: 1502), .init(clase: .visitas, valor: 962, previo: 961), .init(clase: .seguidores, valor: 5310)], serie: s(620, 0.7), nombreSerie: "Personas alcanzadas por día"),
            .init(red: .facebook, medidas: [.init(clase: .visualizaciones, valor: 9860, previo: 11200), .init(clase: .interacciones, valor: 312, previo: 288), .init(clase: .visitas, valor: 540, previo: nil), .init(clase: .seguidoresNuevos, valor: 24, previo: 0), .init(clase: .seguidores, valor: 1986)], serie: s(330, 0.5), nombreSerie: "Visualizaciones por día"),
        ], mejores: [.init(id: "1", red: .instagram, texto: "Hay conversaciones que piden una puerta cerrada y un buen café.", fecha: h.mas(-5), enlace: "https://www.instagram.com/", meGusta: 212, comentarios: 18), .init(id: "2", red: .instagram, texto: "Veinticinco segundos.", fecha: h.mas(-9), enlace: "https://www.instagram.com/", meGusta: 164, comentarios: 9), .init(id: "3", red: .facebook, texto: "Cerramos el 24 y el 25 de diciembre.", fecha: h.mas(-7), enlace: "https://www.facebook.com/", meGusta: 61, comentarios: 12)], leido: h)
    }
}
