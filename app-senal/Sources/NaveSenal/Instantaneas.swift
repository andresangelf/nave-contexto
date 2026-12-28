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
                        m.editor = nil; m.original = nil; m.elegida = nil; m.confirmar = nil; c.toast = nil; m.vista = .mes; m.largo = n.hasPrefix("largo"); m.seccion = .calendario; m.ancla = c.ahora()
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
            d.cuentas[Marca.cafe.rawValue] = CuentaMeta(paginaID: "1", paginaNombre: "NAVE Café", instagramID: "2", instagramUsuario: "nave.cafesv", enNube: true)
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
        }
    }
}
