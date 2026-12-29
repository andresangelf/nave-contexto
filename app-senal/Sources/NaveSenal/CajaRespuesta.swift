import SwiftUI
import NaveCore

/// La caja donde se escribe una respuesta. Entiende «/» para las respuestas guardadas y «@» para los datos del chat.
@MainActor @Observable final class CajaRespuesta {
    private(set) var opciones: [Atajos.Opcion] = []
    private(set) var buscado: Atajos.Buscado?
    var elegida = 0
    var conFoco = false
    var alto: CGFloat = 46
    @ObservationIgnored weak var vista: Editor?
    @ObservationIgnored var proveer: (Atajos.Buscado) -> [Atajos.Opcion] = { _ in [] }
    @ObservationIgnored var recibir: ([URL]) -> Void = { _ in }
    @ObservationIgnored private var raton = NSPoint.zero    // la lista puede abrirse bajo el puntero: solo cuenta si se mueve
    @ObservationIgnored private var cerradoEn: Int?         // se cerró con Escape: no vuelve a abrirse para el mismo comando
    var abierta: Bool { conFoco && !opciones.isEmpty }

    func revisar() {
        guard let v = vista, !v.hasMarkedText(), v.selectedRange().length == 0, let b = Atajos.buscar(v.string, cursor: v.selectedRange().location) else { cerradoEn = nil; limpiar(); return }
        if cerradoEn == b.rango.location { limpiar(); return }
        cerradoEn = nil; let l = proveer(b)
        if b != buscado || l != opciones { buscado = b; opciones = l; elegida = 0; raton = NSEvent.mouseLocation }
    }
    private func limpiar() { if buscado != nil { buscado = nil }; if !opciones.isEmpty { opciones = [] }; elegida = 0 }
    func cerrar() { cerradoEn = buscado?.rango.location; limpiar() }
    func mover(_ n: Int) { raton = NSEvent.mouseLocation; if !opciones.isEmpty { elegida = (elegida + n + opciones.count) % opciones.count } }

    func senalar(_ i: Int) { if NSEvent.mouseLocation != raton, opciones.indices.contains(i) { elegida = i } }

    /// Cambia el comando por su texto, que queda en la caja para editarlo.
    func poner(_ o: Atajos.Opcion) {
        guard let b = buscado, let v = vista else { return }
        limpiar(); v.cambiar(b.rango, o.texto); marcarHueco(desde: b.rango.location, hasta: b.rango.location + (o.texto as NSString).length); enfocar()
    }
    /// Al terminar un comando completo con espacio, se escribe solo.
    func completar() -> Bool {
        guard let b = buscado, let o = Atajos.exacta(opciones, b.consulta) else { return false }
        poner(o); return b.signo == "/"
    }
    /// Agrega un texto guardado desde el menú, sin borrar lo que ya estaba.
    func agregar(_ t: String) {
        guard let v = vista else { return }
        let fin = (v.string as NSString).length, x = v.string.isEmpty ? t : "\n" + t
        v.cambiar(NSRange(location: fin, length: 0), x); marcarHueco(desde: fin, hasta: fin + (x as NSString).length); enfocar()
    }
    /// Selecciona lo que falta llenar, como «[fecha]», para escribir encima.
    @discardableResult func marcarHueco(desde: Int, hasta: Int = .max) -> Bool {
        guard let v = vista, let r = Atajos.huecos(v.string).first(where: { $0.location >= desde && $0.location < hasta }) else { return false }
        v.setSelectedRange(r); v.scrollRangeToVisible(r); return true
    }
    func siguienteHueco() -> Bool { guard let v = vista else { return false }; return marcarHueco(desde: NSMaxRange(v.selectedRange())) || marcarHueco(desde: 0) }
    func formato(_ e: FormatoWhatsApp.Estilo) {
        guard let v = vista else { return }
        let c = FormatoWhatsApp.alternar(e, en: v.string, seleccion: v.selectedRange())
        v.cambiar(c.rango, c.texto); v.setSelectedRange(c.seleccion); enfocar()
    }
    func enfocar() { if let v = vista { v.window?.makeFirstResponder(v) } }

    // MARK: Editor

    final class Editor: NSTextView {
        weak var caja: CajaRespuesta?
        var conFormato = false

        /// Un cambio hecho por la caja se deshace aparte, sin llevarse lo que se escribió antes.
        func cambiar(_ r: NSRange, _ t: String) { breakUndoCoalescing(); super.insertText(t, replacementRange: r); breakUndoCoalescing() }
        override func insertText(_ s: Any, replacementRange r: NSRange) {
            if (s as? String) == " ", r.location == NSNotFound, caja?.completar() == true { return }
            super.insertText(s, replacementRange: r)
        }
        override func doCommand(by s: Selector) {
            if let c = caja, c.abierta {
                switch s {
                case #selector(moveUp(_:)): c.mover(-1); return
                case #selector(moveDown(_:)): c.mover(1); return
                case #selector(insertNewline(_:)), #selector(insertTab(_:)): c.poner(c.opciones[min(c.elegida, c.opciones.count - 1)]); return
                case #selector(cancelOperation(_:)), #selector(complete(_:)): c.cerrar(); return
                default: break
                }
            }
            switch s {
            case #selector(insertTab(_:)): if caja?.siguienteHueco() != true { window?.selectNextKeyView(self) }
            case #selector(insertBacktab(_:)): window?.selectPreviousKeyView(self)
            case #selector(cancelOperation(_:)), #selector(complete(_:)): break
            default: super.doCommand(by: s)
            }
        }
        override func becomeFirstResponder() -> Bool { let r = super.becomeFirstResponder(); if r { caja?.conFoco = true }; return r }
        override func resignFirstResponder() -> Bool { let r = super.resignFirstResponder(); if r { caja?.conFoco = false }; return r }

        /// Muestra el formato mientras se escribe. El texto no cambia: son los mismos signos que recibe WhatsApp.
        func pintar() {
            guard let t = textStorage, !hasMarkedText() else { return }
            let todo = NSRange(location: 0, length: t.length), base = Self.base()
            t.beginEditing(); t.setAttributes(base, range: todo)
            if conFormato {
                var fuentes: [Int: (Bool, Bool)] = [:]          // por letra: negrita, cursiva
                for x in FormatoWhatsApp.tramos(string) {
                    for i in x.dentro.location..<NSMaxRange(x.dentro) where x.estilo == .negrita || x.estilo == .cursiva { let y = fuentes[i] ?? (false, false); fuentes[i] = (y.0 || x.estilo == .negrita, y.1 || x.estilo == .cursiva) }
                    if x.estilo == .tachado { t.addAttribute(.strikethroughStyle, value: NSUnderlineStyle.single.rawValue, range: x.dentro) }
                }
                for (i, y) in fuentes { t.addAttribute(.font, value: Letra.nsStd(15, y.0 ? 720 : 400, cursiva: y.1), range: NSRange(location: i, length: 1)) }
                for x in FormatoWhatsApp.tramos(string) {
                    if x.estilo == .codigo { t.addAttribute(.font, value: Letra.nsMono(14), range: x.dentro) }
                    for i in [x.todo.location, NSMaxRange(x.todo) - 1] { t.addAttribute(.foregroundColor, value: NSColor(Tono.acero), range: NSRange(location: i, length: 1)) }
                }
            }
            for r in Atajos.huecos(string) { t.addAttribute(.backgroundColor, value: NSColor(Tono.ambar.opacity(0.32)), range: r) }
            t.endEditing(); typingAttributes = base
        }
        static func base() -> [NSAttributedString.Key: Any] {
            let p = NSMutableParagraphStyle(); p.lineSpacing = 3
            return [.font: Letra.nsStd(15), .foregroundColor: NSColor(Tono.tinta), .paragraphStyle: p]
        }

        // Fotos pegadas o arrastradas
        static func fotos(_ p: NSPasteboard) -> [URL] {
            let u = (p.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []).filter { Medios.extensionesImagen.contains($0.pathExtension.lowercased()) }
            if !u.isEmpty { return u }
            // Con texto de por medio se pega el texto. Un enlace que acompaña a la foto no cuenta.
            if let s = p.string(forType: .string), !s.isEmpty, !s.hasPrefix("http") { return [] }
            guard let t = p.availableType(from: [.png, .tiff]), let d = p.data(forType: t) else { return [] }
            let f = Sistema.temporales.appendingPathComponent("pegada-\(UUID().uuidString)").appendingPathExtension(t == .png ? "png" : "tiff")
            try? FileManager.default.createDirectory(at: Sistema.temporales, withIntermediateDirectories: true)
            return (try? d.write(to: f)) == nil ? [] : [f]
        }
        private static func hayFotos(_ p: NSPasteboard) -> Bool { p.availableType(from: [.png, .tiff, .fileURL]) != nil }
        override func paste(_ s: Any?) { let f = Self.fotos(.general); if f.isEmpty { pasteAsPlainText(s) } else { caja?.recibir(f) } }
        override func validateUserInterfaceItem(_ i: any NSValidatedUserInterfaceItem) -> Bool { i.action == #selector(paste(_:)) && Self.hayFotos(.general) ? true : super.validateUserInterfaceItem(i) }
        override func draggingEntered(_ s: any NSDraggingInfo) -> NSDragOperation { s.draggingPasteboard.availableType(from: [.fileURL]) != nil ? .copy : super.draggingEntered(s) }
        override func draggingUpdated(_ s: any NSDraggingInfo) -> NSDragOperation { s.draggingPasteboard.availableType(from: [.fileURL]) != nil ? .copy : super.draggingUpdated(s) }
        override func prepareForDragOperation(_ s: any NSDraggingInfo) -> Bool { s.draggingPasteboard.availableType(from: [.fileURL]) != nil ? true : super.prepareForDragOperation(s) }
        override func performDragOperation(_ s: any NSDraggingInfo) -> Bool {
            guard s.draggingPasteboard.availableType(from: [.fileURL]) != nil else { return super.performDragOperation(s) }
            let f = Self.fotos(s.draggingPasteboard); caja?.recibir(f); return !f.isEmpty
        }
        override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); pintar() }
    }
}

struct CampoRespuesta: NSViewRepresentable {
    @Binding var texto: String
    var caja: CajaRespuesta, conFormato: Bool
    static let minimo: CGFloat = 46, maximo: CGFloat = 150

    func makeCoordinator() -> Enlace { Enlace(self) }
    func makeNSView(context: Context) -> NSScrollView {
        // TextKit 1 da la altura exacta del texto al momento.
        let g = NSLayoutManager(), a = NSTextStorage(), k = NSTextContainer(size: NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude))
        a.addLayoutManager(g); g.addTextContainer(k); k.widthTracksTextView = true
        let v = CajaRespuesta.Editor(frame: .zero, textContainer: k)
        v.isRichText = false; v.importsGraphics = false; v.allowsUndo = true; v.drawsBackground = false; v.isVerticallyResizable = true; v.autoresizingMask = [.width]
        v.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude); v.textContainerInset = NSSize(width: 0, height: 0)
        v.isAutomaticQuoteSubstitutionEnabled = false; v.isAutomaticDashSubstitutionEnabled = false; v.isAutomaticTextReplacementEnabled = false; v.isAutomaticSpellingCorrectionEnabled = false; v.isContinuousSpellCheckingEnabled = true
        v.insertionPointColor = NSColor(Tono.tinta); v.setAccessibilityLabel("Respuesta"); v.registerForDraggedTypes([.fileURL])
        v.delegate = context.coordinator; v.caja = caja; v.conFormato = conFormato; caja.vista = v; v.string = texto; v.pintar()
        let s = NSScrollView(); s.documentView = v; s.drawsBackground = false; s.hasVerticalScroller = true; s.autohidesScrollers = true; s.scrollerStyle = .overlay; s.borderType = .noBorder
        v.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(context.coordinator, selector: #selector(Enlace.cambioAncho), name: NSView.frameDidChangeNotification, object: v)
        return s
    }
    func updateNSView(_ s: NSScrollView, context: Context) {
        context.coordinator.padre = self
        guard let v = s.documentView as? CajaRespuesta.Editor else { return }
        if v.string != texto, !v.hasMarkedText() { v.string = texto; context.coordinator.deshacer.removeAllActions(); v.pintar(); v.setSelectedRange(NSRange(location: (texto as NSString).length, length: 0)) }
        context.coordinator.medir()
    }
    @MainActor final class Enlace: NSObject, NSTextViewDelegate {
        var padre: CampoRespuesta
        // Cada caja lleva su propia historia. La de la ventana guardaría acciones de una caja que ya no existe.
        let deshacer = UndoManager()
        init(_ p: CampoRespuesta) { padre = p }
        func undoManager(for view: NSTextView) -> UndoManager? { deshacer }
        func textDidChange(_ n: Notification) { guard let v = padre.caja.vista else { return }; padre.texto = v.string; v.pintar(); medir(); padre.caja.revisar() }
        func textViewDidChangeSelection(_ n: Notification) { padre.caja.revisar() }
        @objc func cambioAncho() { medir() }
        func medir() {
            guard let v = padre.caja.vista, let g = v.layoutManager, let k = v.textContainer, v.frame.width > 0 else { return }
            g.ensureLayout(for: k); let a = min(max(ceil(g.usedRect(for: k).height) + 2, CampoRespuesta.minimo), CampoRespuesta.maximo), c = padre.caja
            if abs(c.alto - a) > 0.5 { Task { @MainActor in c.alto = a } }
        }
    }
}

// MARK: - Lista de comandos

struct ListaAtajos: View {
    var caja: CajaRespuesta
    private static let alto: CGFloat = 54, corto: CGFloat = 42
    var body: some View {
        let l = caja.opciones, datos = caja.buscado?.signo == "@", h = datos ? Self.corto : Self.alto
        VStack(alignment: .leading, spacing: 0) {
            ScrollViewReader { s in
                ScrollView {
                    VStack(spacing: 0) { ForEach(Array(l.enumerated()), id: \.element.id) { i, o in fila(o, i, datos).frame(height: h).id(o.id) } }
                }.frame(height: min(CGFloat(l.count), datos ? 6 : 5.5) * h).onChange(of: caja.elegida) { _, i in if l.indices.contains(i) { s.scrollTo(l[i].id) } }
            }
            Raya()
            Text(datos ? "Retorno para escribirlo en la respuesta" : "Retorno para escribirla en la caja. Puedes editarla antes de enviar.").font(Letra.std(13)).foregroundStyle(Tono.suave).padding(.horizontal, 16).padding(.vertical, 9)
        }.frame(maxWidth: 600, alignment: .leading).background(Tono.panel, in: RoundedRectangle(cornerRadius: 6)).clipShape(RoundedRectangle(cornerRadius: 6)).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1))
            .accessibilityElement(children: .contain).accessibilityLabel(datos ? "Datos del chat" : "Respuestas guardadas")
    }
    private func fila(_ o: Atajos.Opcion, _ i: Int, _ datos: Bool) -> some View {
        let si = i == caja.elegida
        return Button { caja.poner(o) } label: {
            HStack(spacing: 14) {
                Text(o.clave.isEmpty ? "Texto" : o.clave).font(Letra.mono(13, "SemiBold")).foregroundStyle(si ? Tono.ambar : Tono.enlace).lineLimit(1).frame(width: 128, alignment: .leading)
                VStack(alignment: .leading, spacing: 3) {
                    Text(datos ? o.texto : o.titulo).font(Letra.std(15, 550)).foregroundStyle(si ? Tono.crema : Tono.tinta).lineLimit(1)
                    if !datos { Text(o.texto.replacingOccurrences(of: "\n", with: " ")).font(Letra.std(13)).foregroundStyle(si ? Tono.niebla : Tono.suave).lineLimit(1) }
                }
                Spacer(minLength: 0)
                if datos { Text(o.titulo).font(Letra.std(13)).foregroundStyle(si ? Tono.niebla : Tono.suave) }
            }.padding(.horizontal, 16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(si ? Tono.petroleo : .clear).tocable()
        }.buttonStyle(.plain).onContinuousHover { if case .active = $0 { caja.senalar(i) } }.accessibilityLabel("\(o.clave) \(datos ? o.texto : o.titulo)").accessibilityAddTraits(si ? .isSelected : [])
    }
}

/// Negrita, cursiva y lo demás que entiende WhatsApp.
struct BarraFormato: View {
    var caja: CajaRespuesta
    private static let iconos: [FormatoWhatsApp.Estilo: String] = [.negrita: "bold", .cursiva: "italic", .tachado: "strikethrough", .codigo: "chevron.left.forwardslash.chevron.right", .lista: "list.bullet", .numeros: "list.number", .cita: "text.quote"]
    var body: some View {
        HStack(spacing: 2) { ForEach(FormatoWhatsApp.Estilo.allCases, id: \.self) { e in BotonFormato(estilo: e, icono: Self.iconos[e]!) { caja.formato(e) } } }
    }
    private struct BotonFormato: View {
        var estilo: FormatoWhatsApp.Estilo, icono: String, accion: () -> Void
        @State private var encima = false
        var body: some View {
            let tecla: KeyboardShortcut? = estilo == .negrita ? .init("b") : (estilo == .cursiva ? .init("i") : (estilo == .tachado ? .init("x", modifiers: [.command, .shift]) : nil))
            Button(action: accion) { Image(systemName: icono).font(.system(size: 13, weight: .semibold)).foregroundStyle(Tono.tinta).frame(width: 32, height: 28).background(encima ? Tono.toque : .clear, in: RoundedRectangle(cornerRadius: 4)).tocable() }
                .buttonStyle(.plain).onHover { encima = $0 }.keyboardShortcut(tecla).accessibilityLabel(estilo.nombre)
                .help(estilo.nombre + (estilo == .negrita ? " (⌘B)" : (estilo == .cursiva ? " (⌘I)" : (estilo == .tachado ? " (⇧⌘X)" : ""))))
        }
    }
}

/// Un mensaje de WhatsApp con su formato a la vista, sin los signos.
extension FormatoWhatsApp {
    @MainActor static func vista(_ t: String) -> AttributedString {
        let n = NSMutableAttributedString(string: t), l = tramos(t)
        for x in l where x.estilo == .tachado { n.addAttribute(.strikethroughStyle, value: 1, range: x.dentro) }
        let n2 = l.filter { $0.estilo == .negrita }, c = l.filter { $0.estilo == .cursiva }, k = l.filter { $0.estilo == .codigo }
        func en(_ i: Int, _ l: [Tramo]) -> Bool { l.contains { NSLocationInRange(i, $0.dentro) } }
        for x in l { for i in x.dentro.location..<NSMaxRange(x.dentro) { n.addAttribute(.init("nave"), value: (en(i, n2) ? 1 : 0) + (en(i, c) ? 2 : 0) + (en(i, k) ? 4 : 0), range: NSRange(location: i, length: 1)) } }
        for r in l.flatMap({ [NSRange(location: $0.todo.location, length: 1), NSRange(location: NSMaxRange($0.todo) - 1, length: 1)] }).sorted(by: { $0.location > $1.location }) { n.deleteCharacters(in: r) }
        var s = AttributedString()
        n.enumerateAttributes(in: NSRange(location: 0, length: n.length)) { a, r, _ in
            var p = AttributedString((n.string as NSString).substring(with: r)); let e = a[.init("nave")] as? Int ?? 0
            p.font = e & 4 != 0 ? Letra.mono(14, "Regular") : Letra.std(15, e & 1 != 0 ? 720 : 400, cursiva: e & 2 != 0)
            if a[.strikethroughStyle] != nil { p.strikethroughStyle = .single }
            s += p
        }
        return s
    }
}
