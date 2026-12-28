import Foundation

/// Límites de cada red, tomados de la documentación oficial (diciembre de 2026, Graph API v27.0).
public struct Especificacion: Sendable {
    public var admite: Bool
    public var motivo: String?                 // por qué no se admite
    public var textoMaximo: Int
    public var hashtagsMaximo: Int?
    public var mencionesMaximo: Int?
    public var piezas: ClosedRange<Int>
    public var clases: Set<ClaseMedio>
    public var proporciones: ClosedRange<Double>?
    public var anchoMinimo: Int
    public var altoMinimo: Int
    public var pesoImagen: Int64
    public var pesoVideo: Int64
    public var duracion: ClosedRange<Double>
    public var altMaximo: Int?

    static func no(_ motivo: String) -> Especificacion {
        Especificacion(admite: false, motivo: motivo, textoMaximo: 0, piezas: 0...0, clases: [], proporciones: nil,
                       anchoMinimo: 0, altoMinimo: 0, pesoImagen: 0, pesoVideo: 0, duracion: 0...0, altMaximo: nil)
    }
    init(admite: Bool = true, motivo: String? = nil, textoMaximo: Int, hashtagsMaximo: Int? = nil, mencionesMaximo: Int? = nil,
         piezas: ClosedRange<Int>, clases: Set<ClaseMedio>, proporciones: ClosedRange<Double>?, anchoMinimo: Int, altoMinimo: Int,
         pesoImagen: Int64, pesoVideo: Int64, duracion: ClosedRange<Double>, altMaximo: Int?) {
        self.admite = admite; self.motivo = motivo; self.textoMaximo = textoMaximo; self.hashtagsMaximo = hashtagsMaximo
        self.mencionesMaximo = mencionesMaximo; self.piezas = piezas; self.clases = clases; self.proporciones = proporciones
        self.anchoMinimo = anchoMinimo; self.altoMinimo = altoMinimo; self.pesoImagen = pesoImagen; self.pesoVideo = pesoVideo
        self.duracion = duracion; self.altMaximo = altMaximo
    }
}

private let MB: Int64 = 1_000_000

public enum Reglas {
    public static func especificacion(_ red: Red, _ tipo: Tipo) -> Especificacion {
        switch (red, tipo) {
        case (.instagram, .post):
            return .init(textoMaximo: 2200, hashtagsMaximo: 30, mencionesMaximo: 20, piezas: 1...1, clases: [.imagen, .video],
                         proporciones: 0.8...1.91, anchoMinimo: 320, altoMinimo: 320, pesoImagen: 8 * MB, pesoVideo: 300 * MB,
                         duracion: 3...900, altMaximo: 1000)
        case (.instagram, .carrusel):
            return .init(textoMaximo: 2200, hashtagsMaximo: 30, mencionesMaximo: 20, piezas: 2...20, clases: [.imagen, .video],
                         proporciones: 0.8...1.91, anchoMinimo: 320, altoMinimo: 320, pesoImagen: 8 * MB, pesoVideo: 300 * MB,
                         duracion: 3...60, altMaximo: 1000)
        case (.instagram, .reel):
            return .init(textoMaximo: 2200, hashtagsMaximo: 30, mencionesMaximo: 20, piezas: 1...1, clases: [.video],
                         proporciones: 0.56...0.57, anchoMinimo: 540, altoMinimo: 960, pesoImagen: 0, pesoVideo: 300 * MB,
                         duracion: 3...900, altMaximo: nil)
        case (.instagram, .historia):
            return .init(textoMaximo: 0, piezas: 1...20, clases: [.imagen, .video], proporciones: 0.56...0.57, anchoMinimo: 540,
                         altoMinimo: 960, pesoImagen: 8 * MB, pesoVideo: 100 * MB, duracion: 3...60, altMaximo: nil)
        case (.instagram, .texto):
            return .no("Instagram no publica texto sin imagen.")

        case (.facebook, .post):
            return .init(textoMaximo: 63206, piezas: 1...1, clases: [.imagen, .video], proporciones: nil, anchoMinimo: 200,
                         altoMinimo: 200, pesoImagen: 4 * MB, pesoVideo: 1000 * MB, duracion: 1...14400, altMaximo: 1000)
        case (.facebook, .carrusel):
            return .init(textoMaximo: 63206, piezas: 2...20, clases: [.imagen], proporciones: nil, anchoMinimo: 200, altoMinimo: 200,
                         pesoImagen: 4 * MB, pesoVideo: 0, duracion: 0...0, altMaximo: 1000)
        case (.facebook, .reel):
            return .init(textoMaximo: 63206, piezas: 1...1, clases: [.video], proporciones: 0.56...0.57, anchoMinimo: 540,
                         altoMinimo: 960, pesoImagen: 0, pesoVideo: 1000 * MB, duracion: 3...90, altMaximo: nil)
        case (.facebook, .historia):
            return .init(textoMaximo: 0, piezas: 1...20, clases: [.imagen, .video], proporciones: 0.56...0.57, anchoMinimo: 540,
                         altoMinimo: 960, pesoImagen: 4 * MB, pesoVideo: 1000 * MB, duracion: 3...60, altMaximo: nil)
        case (.facebook, .texto):
            return .init(textoMaximo: 63206, piezas: 0...0, clases: [], proporciones: nil, anchoMinimo: 0, altoMinimo: 0,
                         pesoImagen: 0, pesoVideo: 0, duracion: 0...0, altMaximo: nil)

        case (.linkedin, .post), (.linkedin, .reel):
            return .init(textoMaximo: 3000, piezas: 1...1, clases: tipo == .reel ? [.video] : [.imagen, .video], proporciones: nil,
                         anchoMinimo: 200, altoMinimo: 200, pesoImagen: 8 * MB, pesoVideo: 500 * MB, duracion: 3...1800, altMaximo: 4086)
        case (.linkedin, .carrusel):
            return .init(textoMaximo: 3000, piezas: 2...20, clases: [.imagen], proporciones: nil, anchoMinimo: 200, altoMinimo: 200,
                         pesoImagen: 8 * MB, pesoVideo: 0, duracion: 0...0, altMaximo: 4086)
        case (.linkedin, .texto):
            return .init(textoMaximo: 3000, piezas: 0...0, clases: [], proporciones: nil, anchoMinimo: 0, altoMinimo: 0,
                         pesoImagen: 0, pesoVideo: 0, duracion: 0...0, altMaximo: nil)
        case (.linkedin, .historia):
            return .no("LinkedIn no tiene historias.")

        case (.tiktok, .post), (.tiktok, .carrusel):
            return .init(textoMaximo: 4000, piezas: tipo == .post ? 1...1 : 2...35, clases: tipo == .post ? [.imagen, .video] : [.imagen],
                         proporciones: nil, anchoMinimo: 360, altoMinimo: 360, pesoImagen: 20 * MB, pesoVideo: 1000 * MB,
                         duracion: 3...600, altMaximo: nil)
        case (.tiktok, .reel):
            return .init(textoMaximo: 2200, piezas: 1...1, clases: [.video], proporciones: nil, anchoMinimo: 360, altoMinimo: 360,
                         pesoImagen: 0, pesoVideo: 1000 * MB, duracion: 3...600, altMaximo: nil)
        case (.tiktok, .historia):
            return .no("La API de TikTok no publica historias.")
        case (.tiktok, .texto):
            return .no("TikTok necesita un video o fotos.")
        }
    }

    /// Cuenta como lo hacen las redes: un emoji compuesto pesa lo mismo que sus unidades UTF-16.
    public static func largo(_ t: String) -> Int { t.utf16.count }

    public static func hashtags(_ t: String) -> [String] { coincidencias(t, #"(?<![\p{L}\p{N}_&])#[\p{L}\p{N}_]+"#) }
    public static func menciones(_ t: String) -> [String] { coincidencias(t, #"(?<![\p{L}\p{N}_.])@[A-Za-z0-9_.]+"#) }

    private static func coincidencias(_ t: String, _ patron: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: patron) else { return [] }
        let ns = t as NSString
        return re.matches(in: t, range: NSRange(location: 0, length: ns.length)).map { ns.substring(with: $0.range) }
    }
}

// MARK: - Revisión

public enum Arreglo: Hashable, Sendable {
    case quitarRed(Red)
    case proporcion(Proporcion)
    case recortarVideo(pieza: UUID, segundos: Double)
    case dejarPiezas(Int)
    case separarTexto(Red)
    case cambiarTipo(Tipo)
    case siguienteFranja
    case conectar
    case escribirAlt(UUID)

    public var boton: String {
        switch self {
        case .quitarRed(let r): "Quitar \(r.nombre)"
        case .proporcion(let p): "Usar \(p.nombre)"
        case .recortarVideo(_, let s): "Recortar a \(Int(s)) s"
        case .dejarPiezas(let n): "Dejar las primeras \(n)"
        case .separarTexto(let r): "Escribir uno para \(r.nombre)"
        case .cambiarTipo(let t): "Cambiar a \(t.nombre)"
        case .siguienteFranja: "Usar la próxima hora"
        case .conectar: "Conectar"
        case .escribirAlt: "Describir"
        }
    }
}

public struct Aviso: Identifiable, Hashable, Sendable {
    public enum Nivel: Int, Sendable { case impide = 0, atiende = 1, sugiere = 2 }
    public var id: String { "\(red?.rawValue ?? "todas")-\(mensaje)" }
    public var nivel: Nivel
    public var red: Red?
    public var mensaje: String
    public var arreglo: Arreglo?
    public init(_ nivel: Nivel, _ red: Red?, _ mensaje: String, _ arreglo: Arreglo? = nil) {
        self.nivel = nivel; self.red = red; self.mensaje = mensaje; self.arreglo = arreglo
    }
}

public struct ContextoRevision: Sendable {
    public var medios: [UUID: Medio]
    public var cuenta: CuentaMeta?
    public var ahora: Date
    public var nubeActiva: Bool
    public var fechas: [FechaClave]
    public init(medios: [UUID: Medio], cuenta: CuentaMeta?, ahora: Date = Date(), nubeActiva: Bool = false, fechas: [FechaClave] = []) {
        self.medios = medios; self.cuenta = cuenta; self.ahora = ahora; self.nubeActiva = nubeActiva; self.fechas = fechas
    }
}

public enum Validador {
    public static func revisar(_ p: Publicacion, _ ctx: ContextoRevision) -> [Aviso] {
        var a: [Aviso] = []
        if p.redes.isEmpty { a.append(.init(.impide, nil, "Elige al menos una red.")) }

        for red in p.redesOrdenadas {
            let e = Reglas.especificacion(red, p.tipo)
            guard e.admite else {
                a.append(.init(.impide, red, e.motivo ?? "No admite este tipo.", .quitarRed(red))); continue
            }
            a += piezas(p, red, e, ctx)
            a += texto(p, red, e)
            a += detalles(p, red)
        }

        // Cuenta
        let solas = p.redesOrdenadas.filter(\.publicaSola)
        if !p.soloRecordar, !solas.isEmpty {
            if ctx.cuenta == nil {
                a.append(.init(.atiende, nil, "\(p.marca.nombre) no tiene cuenta conectada. Se guarda en el calendario, pero no saldrá sola.", .conectar))
            } else if p.redes.contains(.instagram), ctx.cuenta?.instagramID == nil {
                a.append(.init(.impide, .instagram, "La página conectada no tiene un Instagram profesional vinculado.", .conectar))
            }
        }
        for red in p.redesOrdenadas where !red.publicaSola {
            a.append(.init(.sugiere, red, "\(red.nombre) está pendiente. A la hora te avisamos con el texto y el archivo listos."))
        }

        // Fecha
        if let f = p.fecha, p.editable {
            if f < ctx.ahora.addingTimeInterval(-60) {
                a.append(.init(.impide, nil, "La fecha ya pasó.", .siguienteFranja))
            }
            if let c = ctx.fechas.first(where: { $0.cerrado && ($0.marca == nil || $0.marca == p.marca) && $0.cae(en: f) }) {
                a.append(.init(.sugiere, nil, "Ese día está cerrado: \(c.nombre)."))
            }
            if !ctx.nubeActiva, !p.soloRecordar, p.redes.contains(.instagram) || (p.tipo == .historia && p.redes.contains(.facebook)) {
                a.append(.init(.sugiere, nil, "Sin la nube, esta Mac tiene que estar encendida a esa hora."))
            }
        }
        var vistos = Set<String>()
        return a.filter { vistos.insert($0.id).inserted }.sorted { $0.nivel.rawValue < $1.nivel.rawValue }
    }

    public static func puedeSalir(_ avisos: [Aviso]) -> Bool { !avisos.contains { $0.nivel == .impide } }

    private static func piezas(_ p: Publicacion, _ red: Red, _ e: Especificacion, _ ctx: ContextoRevision) -> [Aviso] {
        var a: [Aviso] = []
        let n = p.piezas.count
        if p.tipo == .texto { return a }
        if n < e.piezas.lowerBound {
            let falta: String
            switch p.tipo {
            case .carrusel: falta = "Agrega al menos \(e.piezas.lowerBound) archivos."
            case .reel: falta = "Agrega un video."
            default: falta = "Agrega una foto o un video."
            }
            a.append(.init(.impide, nil, falta))
        }
        if n > e.piezas.upperBound {
            a.append(.init(.impide, red, "\(red.nombre) admite hasta \(e.piezas.upperBound) \(e.piezas.upperBound == 1 ? "archivo" : "archivos") y hay \(n).",
                           e.piezas.upperBound == 1 && p.tipo == .post ? .cambiarTipo(.carrusel) : .dejarPiezas(e.piezas.upperBound)))
        }
        var faltaAlt: UUID?
        for (i, pieza) in p.piezas.enumerated() {
            guard let m = ctx.medios[pieza.medio] else {
                a.append(.init(.impide, nil, "Falta el archivo \(i + 1). Vuelve a agregarlo.")); continue
            }
            let cual = n > 1 ? "El archivo \(i + 1)" : (m.clase == .video ? "El video" : "La foto")
            if !e.clases.contains(m.clase) {
                let msj = m.clase == .video ? "\(red.nombre) no mezcla videos en este tipo de publicación." : "\(p.tipo.nombre) necesita un video, no una foto."
                a.append(.init(.impide, red, msj, m.clase == .video ? .quitarRed(red) : .cambiarTipo(.post)))
                continue
            }
            if let r = e.proporciones, p.tipo != .reel, p.tipo != .historia {
                let final = p.proporcion.valor ?? m.proporcion
                if final < r.lowerBound - 0.005 || final > r.upperBound + 0.005 {
                    a.append(.init(.impide, red, "\(cual) queda fuera de lo que admite \(red.nombre): entre 4:5 y 1.91:1.",
                                   .proporcion(m.proporcion < 1 ? .vertical45 : .horizontal)))
                }
            }
            if m.ancho < e.anchoMinimo || m.alto < e.altoMinimo {
                a.append(.init(.atiende, red, "\(cual) es pequeño (\(m.ancho) × \(m.alto)) y se puede ver borroso."))
            } else if m.clase == .imagen, p.tipo != .texto, m.ancho < 1080 {
                a.append(.init(.sugiere, nil, "\(cual) mide \(m.ancho) px de ancho. Lo ideal es 1080 o más."))
            }
            if m.clase == .video, let d = pieza.duracionFinal(m) {
                if d > e.duracion.upperBound + 0.05 {
                    a.append(.init(.impide, red, "\(cual) dura \(segundos(d)) y \(red.nombre) admite hasta \(segundos(e.duracion.upperBound)).",
                                   .recortarVideo(pieza: pieza.id, segundos: e.duracion.upperBound)))
                }
                if d < e.duracion.lowerBound {
                    a.append(.init(.impide, red, "\(cual) dura \(segundos(d)). El mínimo es \(segundos(e.duracion.lowerBound))."))
                }
            }
            if m.clase == .imagen, let maximo = e.altMaximo {
                if pieza.alt.isEmpty { faltaAlt = faltaAlt ?? pieza.id }
                if pieza.alt.count > maximo { a.append(.init(.impide, red, "La descripción de la imagen pasa de \(maximo) caracteres.")) }
            }
        }
        if let faltaAlt { a.append(.init(.sugiere, nil, "Describe la imagen para quien usa lector de pantalla.", .escribirAlt(faltaAlt))) }
        return a
    }

    private static func texto(_ p: Publicacion, _ red: Red, _ e: Especificacion) -> [Aviso] {
        guard p.tipo.usaTexto else { return [] }
        var a: [Aviso] = []
        let t = p.texto(para: red)
        let n = Reglas.largo(t)
        if n > e.textoMaximo {
            a.append(.init(.impide, red, "El texto pasa por \(n - e.textoMaximo) caracteres el máximo de \(red.nombre).",
                           p.textosPropios[red.rawValue] == nil && p.redes.count > 1 ? .separarTexto(red) : nil))
        }
        if let h = e.hashtagsMaximo {
            let c = Reglas.hashtags(t).count
            if c > h { a.append(.init(.impide, red, "Hay \(c) hashtags. Instagram admite \(h).")) }
        }
        if let m = e.mencionesMaximo {
            let c = Reglas.menciones(t).count
            if c > m { a.append(.init(.impide, red, "Hay \(c) menciones. Instagram admite \(m).")) }
        }
        let vacio = t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if p.tipo == .texto {
            if vacio && !(red == .facebook && !p.facebook.enlace.isEmpty) { a.append(.init(.impide, nil, "Escribe el texto.")) }
        } else if vacio {
            a.append(.init(.sugiere, nil, "La publicación va sin texto."))
        }
        if red == .instagram, t.range(of: #"https?://"#, options: .regularExpression) != nil {
            a.append(.init(.sugiere, red, "En Instagram los enlaces del texto no se pueden tocar."))
        }
        return a
    }

    private static func detalles(_ p: Publicacion, _ red: Red) -> [Aviso] {
        var a: [Aviso] = []
        switch red {
        case .instagram:
            let i = p.instagram
            if i.colaboradores.filter({ !$0.isEmpty }).count > 3 { a.append(.init(.impide, red, "Instagram admite hasta 3 colaboradores.")) }
            if i.patrocinadores.filter({ !$0.isEmpty }).count > 2 { a.append(.init(.impide, red, "Se admiten hasta 2 marcas patrocinadoras.")) }
        case .facebook:
            if !p.facebook.enlace.isEmpty, !enlaceValido(p.facebook.enlace) { a.append(.init(.impide, red, "El enlace no es válido. Debe empezar con https://.")) }
            if p.tipo != .texto, !p.facebook.enlace.isEmpty, p.tipo != .historia {
                a.append(.init(.sugiere, red, "El enlace se agrega al final del texto, porque Facebook no muestra tarjeta junto a fotos o videos."))
            }
        case .tiktok:
            let t = p.tiktok
            if t.privacidad == nil { a.append(.init(.atiende, red, "Elige quién puede ver el video en TikTok.")) }
            if !t.aceptaMusica { a.append(.init(.atiende, red, "Falta aceptar la confirmación de uso de música de TikTok.")) }
            if t.contenidoComercial && !t.tuMarca && !t.contenidoDeMarca { a.append(.init(.atiende, red, "Indica si promocionas tu marca o la de un tercero.")) }
            if t.contenidoDeMarca && t.privacidad == .soloYo { a.append(.init(.impide, red, "El contenido de marca no puede ser privado.")) }
        case .linkedin:
            if !p.linkedin.enlace.isEmpty, !enlaceValido(p.linkedin.enlace) { a.append(.init(.impide, red, "El enlace no es válido.")) }
        }
        return a
    }

    public static func enlaceValido(_ s: String) -> Bool {
        guard let u = URL(string: s.trimmingCharacters(in: .whitespaces)), let e = u.scheme?.lowercased(), let h = u.host() else { return false }
        return (e == "https" || e == "http") && h.contains(".")
    }

    public static func segundos(_ d: Double) -> String {
        if d < 60 { return d == d.rounded() ? "\(Int(d)) s" : String(format: "%.1f s", d) }
        let m = Int(d) / 60, s = Int(d) % 60
        return s == 0 ? "\(m) min" : "\(m) min \(s) s"
    }
}
