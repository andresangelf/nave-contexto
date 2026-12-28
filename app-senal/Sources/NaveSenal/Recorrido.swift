import SwiftUI
import NaveCore

/// Abre la ventana real con datos de muestra y la usa con clics y teclado propios.
/// Uso: NaveSenal --recorrido carpeta --medios carpeta. No toca los datos del usuario ni la red.
@MainActor enum Recorrido {
    static let carpeta = valor("--recorrido").map { URL(fileURLWithPath: $0) }
    static var bien = 0, mal = 0
    static var m: Mesa { Delegado.sistema!.mesa }
    static func central() throws -> Central {
        let base = carpeta!.appendingPathComponent("datos-de-muestra"); try? FileManager.default.removeItem(at: base)
        return Central(almacen: try Almacen(raiz: base), caja: CajaEnMemoria())
    }
    static var ventana: NSWindow? { NSApp.windows.first { $0.title == "NAVE Señal" && $0.isVisible } }

    /// Los nodos de SwiftUI cumplen el protocolo sin declararlo; por eso se revisa el selector y no el tipo.
    static func elementos(_ o: AnyObject?, _ n: Int = 0) -> [NSAccessibilityProtocol] {
        guard n < 80, let o, o.responds(to: #selector(NSAccessibilityProtocol.accessibilityChildren)), o.responds(to: NSSelectorFromString("accessibilityFrame")) else { return [] }
        let e = unsafeBitCast(o, to: NSAccessibilityProtocol.self)
        return [e] + (e.accessibilityChildren() ?? []).flatMap { elementos($0 as AnyObject, n + 1) }
    }
    static func pide(_ e: NSAccessibilityProtocol, _ q: String) -> Any? { let o = e as AnyObject, q = NSSelectorFromString(q); return o.responds(to: q) ? o.perform(q)?.takeUnretainedValue() : nil }
    static func nombre(_ e: NSAccessibilityProtocol) -> String { ["accessibilityLabel", "accessibilityTitle", "accessibilityValue"].compactMap { pide(e, $0) as? String }.first { !$0.isEmpty } ?? "" }
    static func papel(_ e: NSAccessibilityProtocol) -> NSAccessibility.Role? { (pide(e, "accessibilityRole") as? String).map { NSAccessibility.Role(rawValue: $0) } }
    static func buscar(_ t: String, en w: NSWindow? = nil) -> NSAccessibilityProtocol? {
        let l = elementos(w ?? ventana), m = l.filter { let r = papel($0); return r == .button || r == .checkBox || r == .radioButton || r == .textField || r == .textArea || r == .popUpButton || r == .menuButton }
        return m.first { nombre($0) == t } ?? m.first { nombre($0).hasPrefix(t) } ?? l.first { nombre($0) == t }
    }
    static func pausa(_ ms: Int = 300) async { try? await Task.sleep(for: .milliseconds(ms)) }
    static func pulsar(_ p: NSPoint, _ w: NSWindow) {
        func ev(_ t: NSEvent.EventType) -> NSEvent { NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: t == .leftMouseDown ? 1 : 0)! }
        NSApp.postEvent(ev(.leftMouseUp), atStart: false); w.sendEvent(ev(.leftMouseDown))
    }
    @discardableResult static func clic(_ t: String, en otra: NSWindow? = nil) async -> Bool {
        guard let w = otra ?? ventana, let e = buscar(t, en: w) else { print("  · no encontré «\(t)»"); return false }
        let f = e.accessibilityFrame(), p = w.convertPoint(fromScreen: NSPoint(x: f.midX, y: f.midY)), alto = w.contentView!.bounds.height
        // Lo que quedó fuera de la vista se activa por accesibilidad, como haría VoiceOver.
        if p.y > (m.editor == nil ? 0 : 76), p.y < alto { pulsar(p, w) } else { _ = (e as AnyObject).perform(NSSelectorFromString("accessibilityPerformPress")) }
        await pausa(); return true
    }
    static func escribir(_ t: String) async { for c in t { (ventana?.firstResponder as? NSTextView)?.insertText(String(c), replacementRange: NSRange(location: NSNotFound, length: 0)) }; await pausa(250) }
    static func foto(_ n: String, _ w: NSWindow? = nil) {
        guard let v = (w ?? ventana)?.contentView?.superview ?? ventana?.contentView, let r = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
        v.cacheDisplay(in: v.bounds, to: r); try? r.representation(using: .png, properties: [:])?.write(to: carpeta!.appendingPathComponent("\(n).png"))
    }
    static func emergente() -> NSWindow? { let v = ventana; for w in NSApp.windows where w.isVisible && w !== v && w.parent === v && w.frame.height > 90 { return w }; return nil }
    static func ver(_ t: String, _ si: Bool) { if si { bien += 1 } else { mal += 1 }; print("\(si ? "✓" : "✗") \(t)") }

    static func correr(_ m: Mesa) {
        Task { @MainActor in
            let c = m.central; c.preferir { $0.apariencia = .claro }
            await Muestra.llenar(m, valor("--medios").map { URL(fileURLWithPath: $0) }); c.preferir { $0.nubeActiva = false }
            await pausa(1200)
            setbuf(stdout, nil)
            ver("La ventana abre", ventana != nil); foto("01-inicio")
            _ = (NSApp as NSObject).perform(NSSelectorFromString("accessibilitySetValue:forAttribute:"), with: true as NSNumber, with: "AXEnhancedUserInterface" as NSString); await pausa(500)
            let t0 = Date(); print("  · \(elementos(ventana).count) elementos en \(Int(Date().timeIntervalSince(t0) * 1000)) ms")
            for (t, v) in [("Semana", VistaCal.semana), ("Lista", .lista), ("Cuadrícula", .cuadricula), ("Mes", .mes)] { await clic(t); ver("Vista \(t)", m.vista == v) }
            let a = m.ancla; await clic("Siguiente"); ver("Avanza de mes", m.ancla > a); await clic("Hoy"); ver("Vuelve a hoy", Calendar.nave.isDate(m.ancla, equalTo: Date(), toGranularity: .month))
            await clic("Systems"); ver("Cambia a Systems", m.marca == .systems); foto("02-systems"); await clic("Café"); ver("Cambia a Café", m.marca == .cafe)
            await clic("Crear"); await pausa(400); ver("Crear abre el editor", m.editor != nil); foto("03-crear")
            await clic("Historia"); ver("Elige Historia", m.editor?.tipo == .historia)
            await clic("Post"); ver("Elige Post", m.editor?.tipo.nombre == "Post")
            await clic("LinkedIn, "); ver("Agrega LinkedIn", m.editor?.redes.contains(.linkedin) == true); await clic("LinkedIn, "); ver("Quita LinkedIn", m.editor?.redes.contains(.linkedin) == false)
            if let t = elementos(ventana).first(where: { papel($0) == .textField }) { let f = t.accessibilityFrame(), w = ventana!; pulsar(w.convertPoint(fromScreen: NSPoint(x: f.midX, y: f.midY)), w); await pausa(); await escribir("Prueba de título") }
            ver("Escribe el título", m.editor?.titulo == "Prueba de título")
            print("  · en el editor:", elementos(ventana).filter { [.button, .textField, .textArea, .checkBox, .menuButton, .popUpButton].contains(papel($0) ?? .unknown) }.map(nombre).filter { !$0.isEmpty }.joined(separator: " | ").prefix(1400))
            foto("04-editor")
            let n = c.publicaciones.count; await clic("Guardar borrador"); ver("Guarda el borrador", c.publicaciones.count == n + 1 && c.publicaciones.contains { $0.titulo == "Prueba de título" && $0.estado == .borrador })
            if m.editor != nil { await clic("Volver") }; ver("Vuelve al calendario", m.editor == nil)
            if let x = c.publicaciones.first(where: { $0.tipo == .carrusel && $0.editable }) {
                m.editar(x); await pausa(700); let k = m.editor!.piezas.count
                await clic("Etiquetar a alguien"); ver("Agrega una etiqueta", m.editor?.piezas.first?.etiquetados.count == 1)
                await clic("Quitar etiqueta"); ver("Quita la etiqueta", m.editor?.piezas.first?.etiquetados.isEmpty == true)
                await clic("Archivo \(k)"); await clic("Quitar"); ver("Quita la última foto", m.editor?.piezas.count == k - 1)
                foto("04b-carrusel")
                await clic("Volver"); ver("Pregunta antes de descartar", m.confirmar != nil); foto("04c-pregunta"); await clic("Descartar"); ver("Descarta y conserva la original", m.editor == nil && c.publicaciones.first { $0.id == x.id }?.piezas.count == k)
                m.elegida = x.id; await pausa(500); foto("04d-detalle"); await clic("Mover"); ver("Abre el detalle y mover", buscar("Mover") != nil); m.elegida = nil; await pausa()
            }
            for (t, s) in [("Biblioteca", Seccion.biblioteca), ("Actividad", .actividad), ("Ajustes", .ajustes)] { await clic(t); ver("Abre \(t)", m.seccion == s); foto("05-\(t)") }
            for t in ["Nube", "Horarios", "Fechas clave", "Avisos y apariencia", "Datos y respaldo", "Cuentas"] { let h = await clic(t); ver("Ajustes, \(t)", h); foto("06-\(t)") }
            await clic("Fechas clave"); await clic(Formato.con("d 'de' MMMM 'de' yyyy", Date())); await pausa(600)
            ver("Abre el calendario de fecha", emergente() != nil); foto("08-fecha", emergente()); if emergente() == nil { print("  · ventanas:", NSApp.windows.map { "\(type(of: $0)) \($0.isVisible) \($0.frame.size)" }) }
            let otro = Calendar.nave.date(byAdding: .day, value: 1, to: Date())!; await clic(Formato.con("d 'de' MMMM", otro), en: emergente()); ver("Elige otro día", buscar(Formato.con("d 'de' MMMM 'de' yyyy", otro)) != nil)
            await clic("Listo", en: emergente()); await pausa(500); ver("Cierra el calendario", emergente() == nil)
            await clic("Horarios"); await clic("Agregar"); let h0 = elementos(ventana).first { papel($0) == .button && nombre($0).contains("m.") }.map(nombre) ?? "?"; await clic(h0); await pausa(500); foto("08-hora", emergente())
            await clic("15 minutos después", en: emergente()); ver("Mueve la hora quince minutos", buscar("12:15") != nil); await clic("Listo", en: emergente()); await pausa(400)
            await clic("Avisos y apariencia"); await clic("Oscura"); await pausa(500); ver("Cambia a oscuro", c.preferencias.apariencia == .oscuro); foto("07-oscuro")
            await clic("Calendario"); await clic("Crear"); await pausa(500)
            await clic("Abrir la biblioteca"); await pausa(700)
            let hoja = ventana?.attachedSheet; ver("Abre la biblioteca para elegir", hoja != nil); foto("09-biblioteca", hoja)
            if let hoja, let b = elementos(hoja).first(where: { papel($0) == .button && nombre($0).contains("_") }) { let f = b.accessibilityFrame(); pulsar(hoja.convertPoint(fromScreen: NSPoint(x: f.midX, y: f.midY)), hoja); await pausa(); await clic("Usar", en: hoja); await pausa(700) }
            ver("Agrega la foto elegida", m.editor?.piezas.count == 1); foto("10-con-foto")
            print("\n\(bien) bien, \(mal) mal"); exit(mal == 0 ? 0 : 1)
        }
    }
}
