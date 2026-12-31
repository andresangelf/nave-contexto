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
    /// Cada paso pasa por el ciclo de eventos, como una tecla o un clic de verdad. Sin eso, «deshacer» junta varios pasos en uno.
    static func pausa(_ ms: Int = 300) async {
        if let e = NSEvent.otherEvent(with: .applicationDefined, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil, subtype: 0, data1: 0, data2: 0) { NSApp.postEvent(e, atStart: false) }
        try? await Task.sleep(for: .milliseconds(ms)) }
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

    /// Abre un menú de verdad y elige una opción, por el mismo camino que un clic de la persona.
    @discardableResult static func elegir(_ opcion: String, en menu: String) async -> Bool {
        final class Paso: @unchecked Sendable { var hecho = false }
        let paso = Paso()
        let o = NotificationCenter.default.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: nil) { n in
            guard let x = n.object as? NSMenu else { return }
            RunLoop.main.perform(inModes: [.common, .eventTracking]) {
                guard !paso.hecho else { return }
                x.cancelTracking()
                if let i = x.items.firstIndex(where: { $0.title == opcion && $0.isEnabled }) { paso.hecho = true; x.performActionForItem(at: i) } else { print("  · el menú tiene:", x.items.map(\.title)) }
            }
        }
        // SwiftUI no siempre expone el nombre de un menú: si falta, se usa el que está junto al campo de respuesta, abajo a la izquierda.
        if buscar(menu) != nil { await clic(menu) }
        else if let w = ventana, let e = elementos(w).filter({ papel($0) == .menuButton }).min(by: { ($0.accessibilityFrame().minY, $0.accessibilityFrame().minX) < ($1.accessibilityFrame().minY, $1.accessibilityFrame().minX) }) {
            let f = e.accessibilityFrame(); pulsar(w.convertPoint(fromScreen: NSPoint(x: f.midX, y: f.midY)), w)
        }
        await pausa(700); NotificationCenter.default.removeObserver(o); return paso.hecho
    }
    static func guardadas(_ m: Mesa) async {
        let c = m.central, b = c.buzon, ig = "instagram:t1"
        // Con --respuestas archivo.json prueba también un juego de respuestas real.
        if let a = valor("--respuestas"), let d = try? Data(contentsOf: URL(fileURLWithPath: a)), let l = try? JSONDecoder().decode([[String: String]].self, from: d) {
            c.cambiar { x in for t in l { x.textos.append(.init(nombre: t["nombre"] ?? "", contenido: t["contenido"] ?? "", clase: .respuesta, marca: .cafe)) } }
        }
        await clic("Mensajes"); await clic("sofi.cafe"); let l = c.datos.textos.filter { $0.clase == .respuesta && $0.marca == .cafe }; var bien = 0
        for t in l { b.borradores[ig] = ""; await pausa(150); if await elegir(t.nombre, en: "Respuestas guardadas"), b.borradores[ig] == Atajos.preparar(t.contenido, para: b.conversacion(ig)!, ahora: Date()) { bien += 1 } else { print("  · no llegó «\(t.nombre)»: \(b.borradores[ig]?.count ?? -1) de \(t.contenido.count) letras") } }
        ver("Cada respuesta guardada llega completa al campo (\(bien) de \(l.count))", !l.isEmpty && bien == l.count); foto("22-respuesta-guardada")
        b.borradores[ig] = "Con gusto.\n\n¿Para qué día?"; await pausa()
        await elegir("Guardar lo escrito", en: "Respuestas guardadas"); let g = c.datos.textos.last
        ver("Guarda lo escrito como respuesta de Café", c.datos.textos.filter { $0.clase == .respuesta }.count == l.count + 1 && g?.contenido == "Con gusto.\n\n¿Para qué día?" && g?.marca == .cafe && b.borradores[ig] == g?.contenido)
        b.borradores[ig] = ""; await clic("Biblioteca"); await clic("Textos"); await pausa(); foto("23-textos"); let n = c.datos.textos.count
        await clic("Agregar"); ver("Agrega un texto en la Biblioteca", c.datos.textos.count == n + 1 && c.datos.textos.last?.marca == .cafe); await clic("Archivos")
    }
    static func mensajes(_ m: Mesa) async {
        let b = m.central.buzon, ig = "instagram:t1", wa = "whatsapp:SV.2"
        await clic("Mensajes"); ver("Abre Mensajes", m.seccion == .mensajes && m.conversacion == nil); foto("11-mensajes")
        await clic("Instagram"); ver("Filtra por canal", m.canal == .instagram); await clic("Todos"); ver("Vuelve a todos los canales", m.canal == nil)
        await clic("sofi.cafe"); ver("Abre una conversación", m.conversacion == ig)
        // Con la ventana detrás de otra app, macOS usa el primer clic solo para activarla: aquí el foco se da directo al campo.
        if let t = elementos(ventana).first(where: { papel($0) == .textArea }), let w = ventana { let f = t.accessibilityFrame(); w.makeFirstResponder(w.contentView?.superview?.hitTest(w.convertPoint(fromScreen: NSPoint(x: f.midX, y: f.midY)))); await pausa() }
        await escribir("A las 7, te esperamos."); ver("Escribe la respuesta", b.borradores[ig] == "A las 7, te esperamos.")
        await clic("taller.norte"); await clic("sofi.cafe"); ver("El borrador se conserva al cambiar de conversación", b.borradores[ig] == "A las 7, te esperamos."); foto("12-respuesta")
        if valor("--meta") != nil {
            await clic("Enviar"); await pausa(900); let u = b.conversacion(ig)?.ultimo
            ver("Envía la respuesta y vacía el campo", u?.autor == .app && u?.estado == .enviado && u?.texto == "A las 7, te esperamos." && b.conversacion(ig)?.sinLeer == 0 && (b.borradores[ig] ?? "").isEmpty); foto("13-enviada")
        }
        await clic("Diego Alas"); await clic("Volver a escribir"); ver("Un mensaje que no salió vuelve al campo", b.borradores[wa]?.hasPrefix("Gracias, Diego") == true && b.conversacion(wa)?.ultimo?.estado != .fallido)
        await clic("Archivar"); ver("Archiva y cierra la conversación", b.conversacion(wa)?.archivada == true && m.conversacion == nil)
        m.confirmarBorrar(b.conversacion("facebook:t2")!); await pausa(500); foto("14-borrar"); await clic("Borrar"); await pausa(500); ver("Borra solo después de confirmar", b.conversacion("facebook:t2") == nil)
        await clic("Systems"); ver("Cada marca ve solo lo suyo", b.de(.systems).isEmpty && m.conversacion == nil); foto("15-systems"); await clic("Café")
        m.seccion = .calendario; m.abrir(ig); await pausa(500); ver("Un aviso abre su conversación", m.seccion == .mensajes && m.conversacion == ig)
    }
    static func tecla(_ codigo: UInt16, _ letra: String, _ mod: NSEvent.ModifierFlags = []) async {
        guard let w = ventana, let e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: mod, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, characters: letra, charactersIgnoringModifiers: letra, isARepeat: false, keyCode: codigo) else { return }
        if mod.contains(.command) { if !w.performKeyEquivalent(with: e), NSApp.mainMenu?.performKeyEquivalent(with: e) != true { print("  · nadie atendió ⌘\(letra)") } } else { w.sendEvent(e) }
        await pausa(200)
    }
    static func enfocar() async -> CajaRespuesta.Editor? {
        if let t = elementos(ventana).first(where: { papel($0) == .textArea }), let w = ventana { let f = t.accessibilityFrame(); w.makeFirstResponder(w.contentView?.superview?.hitTest(w.convertPoint(fromScreen: NSPoint(x: f.midX, y: f.midY)))); await pausa() }
        return ventana?.firstResponder as? CajaRespuesta.Editor
    }
    /// «/», «@», formato y fotos, con el teclado de verdad.
    static func atajos(_ m: Mesa) async {
        let c = m.central, b = c.buzon, wa = "whatsapp:SV.1", ig = "instagram:t1"
        func guardar(_ n: String, _ t: String) { if !c.datos.textos.contains(where: { $0.nombre == n }) { c.cambiar { $0.textos.append(.init(nombre: n, contenido: t, clase: .respuesta, marca: .cafe)) } } }
        guardar("/precios · Salas y precios", "Tenemos cuatro opciones:\n\n• *Sala 1:* de 2 a 4 personas"); guardar("/pago · Pago y factura", "Puedes pagar en el café."); guardar("/recordatorio · Antes de la reserva", "¡Hola, [nombre]! Tu sala *[sala]* es el [fecha].")
        func texto(_ q: String) -> String { let t = c.datos.textos.first { $0.nombre.hasPrefix(q + " ") }!; return Atajos.preparar(t.contenido, para: b.conversacion(wa)!, ahora: Date()) }
        await clic("Mensajes"); await clic("Todos"); await clic("Carla Menjívar"); b.borradores[wa] = ""; await pausa()
        guard let e = await enfocar(), let k = e.caja else { ver("El campo de respuesta recibe el teclado", false); return }
        let antes = b.conversacion(wa)!.mensajes.count
        await escribir("/"); ver("Al escribir / aparecen las respuestas", k.abierta && k.opciones.count >= 3 && k.buscado?.signo == "/"); foto("24-comandos")
        await escribir("pre"); ver("Filtra mientras se escribe", k.abierta && k.opciones.first?.clave == "/precios"); foto("25-comando-filtrado")
        await tecla(36, "\r"); ver("Retorno escribe la respuesta en la caja, sin enviarla", b.borradores[wa] == texto("/precios") && !k.abierta && b.conversacion(wa)!.mensajes.count == antes); foto("26-comando-escrito")
        await escribir(" Listo"); ver("Queda lista para editar", b.borradores[wa] == texto("/precios") + " Listo")
let du = NSSelectorFromString("undo:"), deshacer = { _ = ventana?.tryToPerform(du, with: nil); await pausa(150) }
        await deshacer(); ver("Deshacer quita lo último escrito", b.borradores[wa] == texto("/precios"))
        b.borradores[wa] = ""; await pausa(); await escribir("Buenas. "); await escribir("/pago"); await tecla(36, "\r"); ver("Un comando también funciona a media respuesta", b.borradores[wa] == "Buenas. " + texto("/pago"))
        await deshacer(); print("  · tras deshacer: «\(b.borradores[wa] ?? "")»"); ver("Deshacer quita la respuesta y conserva lo anterior", b.borradores[wa]?.hasPrefix("Buenas. ") == true && b.borradores[wa]?.contains("Puedes") == false)
        b.borradores[wa] = ""; await pausa(); await escribir("/pago "); ver("Un comando completo se escribe solo al pulsar espacio", b.borradores[wa] == texto("/pago"))
        b.borradores[wa] = ""; await pausa(); await escribir("/"); let p0 = k.opciones[0].id; await tecla(125, "\u{F701}"); let uno = k.elegida; await tecla(126, "\u{F700}"); await tecla(126, "\u{F700}"); ver("Las flechas cambian la elegida", uno == 1 && k.elegida == k.opciones.count - 1 && k.opciones[0].id == p0); foto("27-flechas")
        await tecla(53, "\u{1B}"); ver("Escape cierra la lista y deja lo escrito", !k.abierta && b.borradores[wa] == "/"); await escribir("pa"); ver("Después de Escape no vuelve a abrirse sola", !k.abierta && b.borradores[wa] == "/pa")
        b.borradores[wa] = ""; await pausa(); await escribir("Hola, @"); ver("Al escribir @ aparecen los datos de quien escribió", k.abierta && k.opciones.map(\.texto).prefix(3) == ["Carla", "Carla Menjívar", "+503 7000 0001"]); foto("28-datos")
        await tecla(36, "\r"); ver("Escribe el nombre", b.borradores[wa] == "Hola, Carla"); await escribir(". Nos vemos el @mañana "); ver("Un dato completo también se escribe con espacio", b.borradores[wa] == "Hola, Carla. Nos vemos el \(Formato.con("EEEE d 'de' MMMM", Date().mas(1))) ")
        b.borradores[wa] = ""; await pausa(); await escribir("/recordatorio "); let r = texto("/recordatorio")
        ver("El nombre se llena solo y lo que falta queda seleccionado", b.borradores[wa] == r && r.contains("Hola, Carla") && (e.string as NSString).substring(with: e.selectedRange()) == "[sala]"); foto("29-por-llenar")
        await escribir("Sala 2"); await tecla(48, "\t"); ver("Tab pasa a lo siguiente que falta", b.borradores[wa]?.contains("*Sala 2*") == true && (e.string as NSString).substring(with: e.selectedRange()) == "[fecha]")
        b.borradores[wa] = ""; await pausa(); await escribir("Te esperamos mañana"); e.setSelectedRange(NSRange(location: 13, length: 6)); await tecla(11, "b", .command); ver("⌘B pone negrita", b.borradores[wa] == "Te esperamos *mañana*")
        await clic("Cursiva"); print("  · tras Cursiva: «\(b.borradores[wa] ?? "")» \(e.selectedRange())"); ver("El botón Cursiva se suma", b.borradores[wa] == "Te esperamos *_mañana_*"); let f = e.textStorage?.attribute(.font, at: 16, effectiveRange: nil) as? NSFont; ver("La caja muestra el formato", f != nil && f != Letra.nsStd(15))
        await tecla(11, "b", .command); ver("⌘B otra vez la quita", b.borradores[wa] == "Te esperamos _mañana_"); await tecla(34, "i", .command); ver("⌘I también", b.borradores[wa] == "Te esperamos mañana")
        b.borradores[wa] = "*Sala 2*\nUna línea con ~error~ y `código`"; await pausa(); await clic("Lista"); ver("El botón Lista agrega la viñeta", b.borradores[wa]?.hasSuffix("\n- Una línea con ~error~ y `código`") == true); foto("30-formato")
        // Fotos: pegar y soltar usan la misma lectura; aquí con un portapapeles propio, para no tocar el tuyo.
        guard let u = valor("--medios").flatMap({ try? FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: $0), includingPropertiesForKeys: nil) })?.first(where: { Medios.extensionesImagen.contains($0.pathExtension.lowercased()) }) else { return }
        let pp = NSPasteboard.withUniqueName(); pp.clearContents(); pp.writeObjects([u as NSURL]); let a1 = CajaRespuesta.Editor.fotos(pp); pp.clearContents(); pp.setString("hola", forType: .string); let a2 = CajaRespuesta.Editor.fotos(pp)
        pp.clearContents(); if let i = NSImage(contentsOf: u)?.tiffRepresentation { pp.setData(i, forType: .tiff) }; let a3 = CajaRespuesta.Editor.fotos(pp); pp.releaseGlobally()
        ver("Reconoce fotos copiadas y no confunde el texto", a1.map(\.lastPathComponent) == [u.lastPathComponent] && a2.isEmpty && a3.count == 1)
        k.recibir([u, u]); await pausa(1500); ver("Adjunta las fotos a la respuesta", b.imagenes[wa]?.count == 2); foto("31-fotos"); await clic("Quitar la foto"); ver("Quita una foto", b.imagenes[wa]?.count == 1)
        b.imagenes[wa] = nil; b.borradores[wa] = ""
        if valor("--meta") != nil {
            await clic("sofi.cafe"); await pausa(); ver("El formato solo aparece en WhatsApp", buscar("Negrita") == nil)
            guard let e2 = await enfocar() else { ver("La otra conversación recibe el teclado", false); return }
            e2.caja?.recibir([u]); await pausa(1200); await escribir("Así se ve hoy"); let n = b.conversacion(ig)!.mensajes.count; await clic("Enviar"); await pausa(1500); let l = b.conversacion(ig)!.mensajes.suffix(2)
            ver("Envía la foto y después el texto", b.conversacion(ig)!.mensajes.count == n + 2 && l.first?.adjuntos.first?.clase == .imagen && l.last?.texto == "Así se ve hoy" && l.allSatisfy { $0.estado == .enviado } && b.imagenes[ig] == nil); foto("32-foto-enviada")
        }
    }
    /// Las respuestas sugeridas, de punta a punta contra el servicio de mentira.
    static func sugeridas(_ m: Mesa) async {
        guard let base = valor("--meta") else { return }
        let c = m.central, b = c.buzon, wa = "whatsapp:SV.1"
        func llega(_ o: [String: Any]) async { var r = URLRequest(url: URL(string: base + "/_llega")!); r.httpMethod = "POST"; r.httpBody = try? JSONSerialization.data(withJSONObject: o); _ = try? await URLSession.shared.data(for: r); await b.latido(forzar: true); await pausa(500) }
        c.preferir { $0.nubeURL = base; $0.nubeActiva = true }; await b.latido(forzar: true)
        await clic("Ajustes"); await clic("Respuestas con IA"); await pausa(500); ver("La IA aparece apagada", b.agente?.encendido == false && buscar("Usar la IA en los mensajes") != nil); foto("33-agente-apagado")
        await clic("Automático"); await pausa(400); ver("Automático pide confirmar", m.confirmar != nil && b.agente?.modos.isEmpty == true); foto("33-automatico"); await clic("Activar"); await pausa(500); ver("Activa una respuesta en automático", b.agente?.modos == ["/salas": .automatico])
        await clic("Sugerir las que están apagadas"); await pausa(600); ver("Sugiere el resto sin tocar lo automático", b.agente?.modos.count == 17 && b.agente?.modos.values.filter { $0 == .sugerir }.count == 16 && b.agente?.modo("/salas") == .automatico && b.agente?.encendido == false)
        await clic("Sugerir"); await pausa(500); ver("Volver a Sugerir no pide nada", m.confirmar == nil && b.agente?.modo("/salas") == .sugerir)
        await clic("Usar la IA en los mensajes"); ver("Encender pide confirmar", m.confirmar != nil && b.agente?.encendido == false); foto("34-encender"); await clic("Encender"); await pausa(600); ver("Enciende las sugerencias", b.agente?.encendido == true); foto("35-agente-encendido")
        await clic("Mensajes"); await clic("Carla"); b.borradores[wa] = ""
        await llega(["wa": "SV.1", "id": "wamid.50", "texto": "¿Cuánto cuestan las salas?", "propuesta": "¡Hola, [nombre]! La *Sala 2* es para [numero] personas.", "plantilla": "/precios"])
        ver("La sugerencia aparece en la conversación", buscar("Usar") != nil && b.conversacion(wa).flatMap(b.sugerencia)?.comando == "/precios"); foto("36-sugerida"); let n = b.conversacion(wa)!.mensajes.count
        await clic("Usar"); await pausa(400); let t = b.borradores[wa] ?? "", e = ventana?.firstResponder as? CajaRespuesta.Editor
        ver("Usar la pasa a la caja con el nombre, sin enviarla", t.hasPrefix("¡Hola, Carla") && t.hasSuffix("La *Sala 2* es para [numero] personas.") && b.conversacion(wa)!.mensajes.count == n && buscar("Descartar") == nil)
        ver("Lo que falta llenar queda seleccionado", e.map { ($0.string as NSString).substring(with: $0.selectedRange()) } == "[numero]"); foto("37-en-la-caja")
        await escribir("6"); await clic("Enviar"); await pausa(1200); ver("Se envía cuando la persona pulsa Enviar", b.conversacion(wa)?.ultimo?.texto.hasSuffix("es para 6 personas.") == true && b.conversacion(wa)?.ultimo?.autor == .app && b.enCaja.isEmpty)
        await pausa(300); await llega(["wa": "SV.1", "id": "wamid.51", "texto": "¿Me hacen descuento?", "propuesta": "Con gusto lo revisamos."]); foto("38-borrador-propio")
        await clic("Descartar"); await pausa(500); ver("Descartar la quita y deja la caja vacía", b.conversacion(wa).flatMap(b.sugerencia) == nil && (b.borradores[wa] ?? "").isEmpty && b.conversacion(wa)?.ultimo?.id == "wamid.51")
        // Quién la lleva, en la lista y dentro.
        await llega(["lleva": ["contacto": "SV.1", "lleva": "persona", "motivo": "escalo", "escalo": ISO8601DateFormatter().string(from: Date()), "razon": "Pide un descuento."]]); ver("Se ve que necesita una persona", elementos(ventana).filter { nombre($0).lowercased().contains("necesita una persona") }.count >= 2); foto("39-necesita-persona")
        m.cuales = .sinResponder; await pausa(400); ver("También sale en Sin responder", buscar("Carla") != nil); m.cuales = .todas
        await llega(["lleva": ["contacto": "SV.1", "lleva": "ia"]]); ver("Se ve que la IA está respondiendo", b.conversacion(wa).map(b.turno) == .respondiendo && buscar("Devolver a la IA") == nil); foto("40-ia-responde")
        await llega(["lleva": ["contacto": "SV.1", "lleva": "persona", "motivo": "respondio_persona"]]); let habia = buscar("Devolver a la IA") != nil; foto("41-la-lleva-persona")
        await clic("Devolver a la IA"); await pausa(500); ver("Devolver a la IA cambia quién la lleva y deja deshacer", habia && b.conversacion(wa).flatMap(b.atencion)?.ia == true && buscar("Devolver a la IA") == nil && buscar("Deshacer") != nil); foto("42-devuelta")
        await clic("Deshacer"); await pausa(500); ver("Deshacer la regresa a la persona", b.conversacion(wa).flatMap(b.atencion)?.motivo == .respondio && buscar("Devolver a la IA") != nil)
        // Lo mismo en Facebook, y la lectura a mano.
        let fb = "facebook:t_fb1", hora = ISO8601DateFormatter().string(from: Date()); try? await Task.sleep(for: .seconds(1.1))
        await llega(["hilo": "t_fb1", "texto": "En un momento te atiende alguien.", "de": "PAG1"]); let suyo = b.conversacion(fb)?.ultimo?.id ?? ""
        await llega(["lleva": ["canal": "facebook", "contacto": "P1", "lleva": "persona", "motivo": "escalo", "escalo": hora, "razon": "Quiere reservar.", "suyos": [suyo]]]); await clic("Lucía Prado"); await pausa(400)
        ver("Facebook: se ve que necesita una persona y lo que escribió la IA", m.conversacion == fb && elementos(ventana).filter { nombre($0).lowercased().contains("necesita una persona") }.count >= 2 && elementos(ventana).contains { nombre($0).contains("La envió la IA") } && !elementos(ventana).contains { nombre($0).contains("fuera de esta app") }); foto("43-facebook-persona")
        await clic("Devolver a la IA"); await pausa(500); ver("Facebook: Devolver a la IA funciona igual", b.conversacion(fb).flatMap(b.atencion)?.ia == true && buscar("Devolver a la IA") == nil && buscar("Deshacer") != nil); foto("44-facebook-devuelta")
        await clic("Sincronizar"); await pausa(900); ver("Sincronizar lee todo y lo dice", !b.sincronizando && c.toast?.texto == "Todo está al día. No hay mensajes nuevos."); foto("45-sincronizar")
        await clic("Ajustes"); await clic("Respuestas con IA"); await clic("Usar la IA en los mensajes"); await pausa(600); ver("Apagar no pide nada y vale al momento", m.confirmar == nil && b.agente?.encendido == false)
        c.preferir { $0.nubeActiva = false }
    }
    static func vincular(_ m: Mesa) async {
        guard valor("--meta") != nil else { return }
        let c = m.central; await clic("Cuentas"); let sys = c.cuenta(.systems), n = c.publicaciones.filter { $0.estado == .programada }.count
        await clic("Volver a vincular NAVE Café"); await pausa(900); let h = ventana?.attachedSheet; ver("Abre la hoja para volver a vincular Café", m.vinculando == .cafe && h != nil && buscar("Renovar", en: h) != nil); foto("19-vincular", h)
        await clic("Cambiar a esta", en: h); await pausa(400); ver("Cambiar de página pide confirmar", buscar("Cambiar de página", en: h) != nil && c.cuenta(.cafe)?.paginaID == "PAG1"); foto("20-cambiar", h); await clic("Volver", en: h)
        await clic("Renovar", en: h); await pausa(1200); ver("Renueva Café, sin tocar Systems ni lo programado", m.vinculando == nil && c.caja.leer("meta.cafe") == "tok-pagina" && c.cuenta(.systems) == sys && c.publicaciones.filter { $0.estado == .programada }.count == n)
        foto("21-cuentas")
    }
    static func resultados(_ m: Mesa) async {
        await clic("Resultados"); ver("Abre Resultados", m.seccion == .resultados); foto("16-resultados")
        await clic("Clics"); ver("Cambia la medida de la gráfica", m.serie == .clics)
        await clic("Redes"); ver("Pasa a Redes", m.queMedir == .redes); foto("17-redes"); await clic("Campañas")
        await clic("7 días"); ver("Cambia el período", m.periodo == .dias7); await clic("Elegir fechas"); ver("Permite elegir fechas", m.periodo == .propio); foto("18-fechas"); await clic("Volver"); ver("Vuelve a los períodos", m.periodo == .dias30)
    }

    static func correr(_ m: Mesa) {
        Task { @MainActor in
            let c = m.central; c.preferir { $0.apariencia = .claro }
            // Con el Meta simulado, los envíos de esta prueba van a un servidor de la propia Mac.
            if let base = valor("--meta") { c.hacerGraph = { t, v in Graph(token: t, version: v, base: base, baseVideo: base, baseSubida: base) }; try? c.caja.guardar("meta.cafe", "muestra") }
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
            await mensajes(m); await guardadas(m); await atajos(m); await sugeridas(m); await resultados(m)
            for (t, s) in [("Biblioteca", Seccion.biblioteca), ("Actividad", .actividad), ("Ajustes", .ajustes)] { await clic(t); ver("Abre \(t)", m.seccion == s); foto("05-\(t)") }
            await vincular(m)
            for t in ["Mensajes y resultados", "Respuestas con IA", "Nube", "Horarios", "Fechas clave", "Avisos y apariencia", "Datos y respaldo", "Cuentas"] { let h = await clic(t); ver("Ajustes, \(t)", h); foto("06-\(t)") }
            await clic("Fechas clave"); await clic(Formato.con("d 'de' MMMM 'de' yyyy", Date())); await pausa(600)
            ver("Abre el calendario de fecha", emergente() != nil); foto("08-fecha", emergente()); if emergente() == nil { print("  · ventanas:", NSApp.windows.map { "\(type(of: $0)) \($0.isVisible) \($0.frame.size)" }) }
            let otro = Calendar.nave.date(byAdding: .day, value: 1, to: Date())!; await clic(Formato.con("d 'de' MMMM", otro), en: emergente()); ver("Elige otro día", buscar(Formato.con("d 'de' MMMM 'de' yyyy", otro)) != nil)
            await clic("Listo", en: emergente()); await pausa(500); ver("Cierra el calendario", emergente() == nil)
            await clic("Horarios"); await clic("Agregar"); let h0 = elementos(ventana).first { papel($0) == .button && nombre($0).contains("m.") }.map(nombre) ?? "?"; await clic(h0); await pausa(500); foto("08-hora", emergente())
            await clic("15 minutos después", en: emergente()); ver("Mueve la hora quince minutos", buscar("12:15") != nil); await clic("Listo", en: emergente()); await pausa(400)
            let fr = c.datos.franjas.count; await clic("Listo"); ver("Agrega la hora a los horarios de Café", c.datos.franjas.count == fr + 1 && c.datos.franjas.last.map { $0.hora == 12 && $0.minuto == 15 && $0.marca == .cafe } == true)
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
