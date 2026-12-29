import Foundation

/// Lo que se ofrece al escribir «/» (respuestas guardadas) o «@» (datos del chat) en una respuesta.
public enum Atajos {
    public struct Buscado: Equatable, Sendable { public var signo: Character, consulta: String, rango: NSRange }
    public struct Opcion: Identifiable, Equatable, Sendable {
        public var id: String
        public var clave: String        // «/precios», «@nombre» o vacío si la respuesta no tiene comando
        public var titulo: String
        public var texto: String        // lo que queda escrito en la caja
        public init(id: String, clave: String, titulo: String, texto: String) { self.id = id; self.clave = clave; self.titulo = titulo; self.texto = texto }
    }

    private static let antesDe = CharacterSet.whitespacesAndNewlines.union(.init(charactersIn: "(¡¿«\"*_~"))
    private static let deClave = CharacterSet.alphanumerics.union(.init(charactersIn: "-"))
    private static func es(_ s: String, _ c: CharacterSet) -> Bool { !s.isEmpty && s.unicodeScalars.allSatisfy(c.contains) }

    /// El comando que se está escribiendo justo antes del cursor. «1/2», «y/o», un enlace o un correo no cuentan.
    public static func buscar(_ t: String, cursor: Int) -> Buscado? {
        let n = t as NSString; guard cursor > 0, cursor <= n.length else { return nil }
        func letra(_ i: Int) -> String { n.substring(with: n.rangeOfComposedCharacterSequence(at: i)) }
        if cursor < n.length, es(letra(cursor), .alphanumerics) { return nil }
        var i = cursor
        while i > 0, cursor - i < 40 {
            let r = n.rangeOfComposedCharacterSequence(at: i - 1), c = n.substring(with: r)
            if c == "/" || c == "@" {
                guard r.location == 0 || es(letra(r.location - 1), antesDe) else { return nil }
                return .init(signo: Character(c), consulta: n.substring(with: NSRange(location: i, length: cursor - i)), rango: NSRange(location: r.location, length: cursor - r.location))
            }
            guard es(c, deClave) else { return nil }
            i = r.location
        }
        return nil
    }

    private static func plano(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Formato.es) }

    /// «/precios · Salas y precios» se separa en comando y título.
    public static func partes(_ nombre: String) -> (clave: String, titulo: String) {
        guard nombre.hasPrefix("/") else { return ("", nombre) }
        let clave = String(nombre.prefix { !$0.isWhitespace }), resto = nombre.dropFirst(clave.count).trimmingCharacters(in: .init(charactersIn: " ·-–—:\t"))
        return (clave, resto.isEmpty ? clave.dropFirst().prefix(1).uppercased() + clave.dropFirst(2) : resto)
    }

    public static func respuestas(_ l: [TextoGuardado], consulta: String, para c: Conversacion, ahora: Date) -> [Opcion] {
        filtrar(l.map { let p = partes($0.nombre); return .init(id: $0.id.uuidString, clave: p.clave, titulo: p.titulo, texto: preparar($0.contenido, para: c, ahora: ahora)) }, consulta)
    }
    /// Primero lo que empieza igual que el comando; después lo que coincide con alguna palabra del título.
    public static func filtrar(_ l: [Opcion], _ consulta: String) -> [Opcion] {
        let q = plano(consulta); guard !q.isEmpty else { return l }
        let a = l.filter { plano(String($0.clave.dropFirst())).hasPrefix(q) }
        return a + l.filter { o in !a.contains(o) && plano(o.titulo).split { !$0.isLetter && !$0.isNumber }.contains { $0.hasPrefix(q) } }
    }
    /// El comando completo, para escribirlo solo al pulsar espacio.
    public static func exacta(_ l: [Opcion], _ consulta: String) -> Opcion? { consulta.isEmpty ? nil : l.first { !$0.clave.isEmpty && plano(String($0.clave.dropFirst())) == plano(consulta) } }

    // MARK: Datos del chat

    /// El nombre tal como se usa en un saludo. Si la red solo da un usuario o un teléfono, no se inventa.
    public static func nombres(_ c: Conversacion) -> (primero: String, completo: String)? {
        let usuario = (c.usuario ?? "").trimmingCharacters(in: .init(charactersIn: "@ "))
        guard !c.nombre.hasPrefix("@"), c.nombre != "Sin nombre", c.nombre != usuario else { return nil }
        let permitido = CharacterSet.letters.union(.nonBaseCharacters).union(.init(charactersIn: " .'’-"))
        var n = String(String.UnicodeScalarView(c.nombre.precomposedStringWithCanonicalMapping.unicodeScalars.map { permitido.contains($0) ? $0 : " " })).split(separator: " ").joined(separator: " ")
        guard n.contains(where: \.isLetter) else { return nil }
        if n == n.uppercased(with: Formato.es) || n == n.lowercased(with: Formato.es) { n = n.capitalized(with: Formato.es) }
        let palabras = n.split(separator: " ").map(String.init)
        return (palabras.first.map { $0.filter(\.isLetter).count > 1 && !$0.hasSuffix(".") ? $0 : n } ?? n, n)
    }
    public static func datos(_ c: Conversacion, ahora: Date) -> [Opcion] {
        var l: [Opcion] = []
        func dato(_ clave: String, _ titulo: String, _ texto: String) { l.append(.init(id: clave, clave: "@" + clave, titulo: titulo, texto: texto)) }
        if let n = nombres(c) { dato("nombre", "Nombre", n.primero); if n.completo != n.primero { dato("completo", "Nombre completo", n.completo) } }
        if let u = c.usuario, !u.isEmpty { c.canal == .whatsapp ? dato("telefono", "Teléfono", u) : dato("usuario", "Usuario", u) }
        var k = Calendar(identifier: .gregorian); k.timeZone = .current
        dato("hoy", "Fecha de hoy", Formato.con("EEEE d 'de' MMMM", ahora))
        if let m = k.date(byAdding: .day, value: 1, to: ahora) { dato("mañana", "Fecha de mañana", Formato.con("EEEE d 'de' MMMM", m)) }
        return l
    }

    /// Deja una respuesta guardada lista para este chat: pone el nombre donde va y, fuera de WhatsApp, quita los signos de formato.
    public static func preparar(_ t: String, para c: Conversacion, ahora: Date) -> String {
        var s = t
        if let n = nombres(c) {
            s = s.replacingOccurrences(of: #"(?i)(a nombre de:?\s*)\[nombre\]"#, with: "$1" + NSRegularExpression.escapedTemplate(for: n.completo), options: .regularExpression)
            s = s.replacingOccurrences(of: "[nombre]", with: n.primero, options: .caseInsensitive)
        }
        for d in datos(c, ahora: ahora) {
            s = s.replacingOccurrences(of: #"(?<![\p{L}\p{N}_.])"# + d.clave + #"(?![\p{L}\p{N}_]|\.[\p{L}\p{N}])"#, with: NSRegularExpression.escapedTemplate(for: d.texto), options: [.regularExpression, .caseInsensitive])
        }
        return c.canal == .whatsapp ? s : FormatoWhatsApp.limpio(s)
    }

    /// Lo que quedó por llenar: «[fecha]», «[hora]».
    public static func huecos(_ t: String) -> [NSRange] {
        guard let r = try? NSRegularExpression(pattern: #"\[[\p{L}][^\[\]\n]{0,30}\]"#) else { return [] }
        return r.matches(in: t, range: NSRange(location: 0, length: (t as NSString).length)).map(\.range)
    }
}

/// El formato que WhatsApp entiende: *negrita*, _cursiva_, ~tachado~, `código`, listas y citas.
public enum FormatoWhatsApp {
    public enum Estilo: String, CaseIterable, Sendable { case negrita, cursiva, tachado, codigo, lista, numeros, cita
        public var signo: String? { ["negrita": "*", "cursiva": "_", "tachado": "~", "codigo": "`"][rawValue] }
        public var nombre: String { ["negrita": "Negrita", "cursiva": "Cursiva", "tachado": "Tachado", "codigo": "Código", "lista": "Lista", "numeros": "Lista numerada", "cita": "Cita"][rawValue]! }
    }
    public struct Tramo: Equatable, Sendable { public var estilo: Estilo, todo: NSRange, dentro: NSRange }
    public struct Cambio: Equatable, Sendable { public var rango: NSRange, texto: String, seleccion: NSRange }

    private static let patrones: [(Estilo, NSRegularExpression)] = Estilo.allCases.compactMap { e in
        guard let s = e.signo else { return nil }
        let x = NSRegularExpression.escapedPattern(for: s)
        return (e, try! NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}\(x)])\(x)(?=[^\\s\(x)])([^\(x)\\n]*[^\\s\(x)])\(x)(?![\\p{L}\\p{N}\(x)])"))
    }
    /// Solo cuenta lo que WhatsApp mostraría con formato: signos pegados al texto y en la misma línea.
    public static func tramos(_ t: String) -> [Tramo] {
        let todo = NSRange(location: 0, length: (t as NSString).length)
        let l = patrones.flatMap { e, r in r.matches(in: t, range: todo).map { Tramo(estilo: e, todo: $0.range, dentro: $0.range(at: 1)) } }
        let codigo = l.filter { $0.estilo == .codigo }
        return l.filter { x in x.estilo == .codigo || !codigo.contains { NSIntersectionRange($0.todo, x.todo).length > 0 && !($0.todo.location >= x.dentro.location && NSMaxRange($0.todo) <= NSMaxRange(x.dentro)) } }.sorted { $0.todo.location < $1.todo.location }
    }
    /// El mismo texto sin los signos. Las listas y citas se leen bien tal cual.
    public static func limpio(_ t: String) -> String {
        let n = NSMutableString(string: t)
        for r in tramos(t).flatMap({ [NSRange(location: $0.todo.location, length: 1), NSRange(location: NSMaxRange($0.todo) - 1, length: 1)] }).sorted(by: { $0.location > $1.location }) { n.deleteCharacters(in: r) }
        return n as String
    }

    /// Pone o quita un formato en lo seleccionado. Sin selección toma la palabra del cursor.
    public static func alternar(_ e: Estilo, en t: String, seleccion: NSRange) -> Cambio { e.signo == nil ? lineas(e, t, seleccion) : signos(e, t, seleccion) }

    private static func signos(_ e: Estilo, _ t: String, _ sel: NSRange) -> Cambio {
        let n = t as NSString, s = e.signo!, hay = tramos(t); var sel = sel
        // Si la selección abarca los signos de otro formato, cuenta lo de adentro.
        while let x = hay.first(where: { $0.todo == sel && $0.estilo != e }), x.estilo != .codigo { sel = x.dentro }
        // Ya tiene el formato: se quita.
        if let x = hay.first(where: { $0.estilo == e && $0.todo.location <= sel.location && NSMaxRange($0.todo) >= NSMaxRange(sel) }) {
            let corre = sel.location > x.todo.location ? 1 : 0, largo = min(sel.length, x.dentro.length)
            return .init(rango: x.todo, texto: n.substring(with: x.dentro), seleccion: NSRange(location: min(sel.location - corre, x.todo.location + x.dentro.length - largo), length: largo))
        }
        var r = sel
        if r.length == 0 {
            let letra = CharacterSet.alphanumerics
            func es(_ i: Int) -> Bool { let c = n.substring(with: n.rangeOfComposedCharacterSequence(at: i)); return c.unicodeScalars.allSatisfy { letra.contains($0) || CharacterSet.nonBaseCharacters.contains($0) } }
            while r.location > 0, es(r.location - 1) { let c = n.rangeOfComposedCharacterSequence(at: r.location - 1); r = NSRange(location: c.location, length: NSMaxRange(r) - c.location) }
            while NSMaxRange(r) < n.length, es(NSMaxRange(r)) { r.length = NSMaxRange(n.rangeOfComposedCharacterSequence(at: NSMaxRange(r))) - r.location }
            if r.length == 0 { return .init(rango: sel, texto: s + s, seleccion: NSRange(location: sel.location + 1, length: 0)) }
            let w = n.substring(with: r); return .init(rango: r, texto: s + w + s, seleccion: NSRange(location: r.location + 1, length: r.length))
        }
        // Los signos no cruzan líneas y no pueden quedar junto a un espacio.
        let ls = n.substring(with: r).components(separatedBy: "\n").map { l -> (marca: String, centro: String, cola: String) in
            let marca = l.range(of: #"^\s*([-*•>]\s+|\d+\.\s+)?"#, options: .regularExpression).map { String(l[$0]) } ?? "", resto = String(l.dropFirst(marca.count))
            let centro = resto.trimmingCharacters(in: .whitespaces); return (marca, centro, String(repeating: " ", count: resto.count - centro.count))
        }
        let llenas = ls.filter { !$0.centro.isEmpty }, quitar = !llenas.isEmpty && llenas.allSatisfy { l in tramos(l.centro).contains { $0.estilo == e && $0.todo.length == (l.centro as NSString).length } }
        let partes = ls.map { l in l.centro.isEmpty ? l.marca + l.cola : l.marca + (quitar ? String(l.centro.dropFirst().dropLast()) : s + l.centro + s) + l.cola }
        if ls.count == 1, !quitar, !ls[0].centro.isEmpty { return .init(rango: r, texto: partes[0], seleccion: NSRange(location: r.location + (ls[0].marca as NSString).length + 1, length: (ls[0].centro as NSString).length)) }
        let nuevo = partes.joined(separator: "\n"); return .init(rango: r, texto: nuevo, seleccion: NSRange(location: r.location, length: (nuevo as NSString).length))
    }
    private static func lineas(_ e: Estilo, _ t: String, _ sel: NSRange) -> Cambio {
        let n = t as NSString; var r = n.lineRange(for: sel)
        if r.length > 0, n.substring(with: NSRange(location: NSMaxRange(r) - 1, length: 1)) == "\n" { r.length -= 1 }
        let ls = n.substring(with: r).components(separatedBy: "\n"), propio = e == .lista ? #"^[-*•] +"# : (e == .numeros ? #"^\d+\. +"# : #"^> ?"#)
        let llenas = ls.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }, quitar = !llenas.isEmpty && llenas.allSatisfy { $0.range(of: propio, options: .regularExpression) != nil }
        var i = 0
        let nuevas = ls.map { l -> String in
            if l.trimmingCharacters(in: .whitespaces).isEmpty, ls.count > 1 { return l }
            let base = l.replacingOccurrences(of: #"^([-*•] +|\d+\. +|> ?)"#, with: "", options: .regularExpression)
            if quitar { return base }
            i += 1; return (e == .lista ? "- " : (e == .numeros ? "\(i). " : "> ")) + base
        }
        let nuevo = nuevas.joined(separator: "\n"), largo = (nuevo as NSString).length
        return .init(rango: r, texto: nuevo, seleccion: sel.length == 0 ? NSRange(location: r.location + largo, length: 0) : NSRange(location: r.location, length: largo))
    }
}
