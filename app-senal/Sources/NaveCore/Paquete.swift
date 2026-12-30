import Foundation

/// Lo que se envía a una red, ya preparado. Lo entienden igual la app y el servicio en la nube.
public struct Paquete: Codable, Hashable, Sendable {
    public enum Clase: String, Codable, Sendable { case texto, imagen, video, carrusel, reel, historia }
    public struct Etiqueta: Codable, Hashable, Sendable { public var username: String; public var x: Double?; public var y: Double? }
    public struct Archivo: Codable, Hashable, Sendable {
        public var clase: ClaseMedio
        public var ruta: String              // archivo local; en la nube, nombre del objeto
        public var peso: Int64
        public var alt: String
        public var etiquetas: [Etiqueta]
        public var portadaMs: Int?
        public var portada: String?          // imagen propia de portada
        public init(clase: ClaseMedio, ruta: String, peso: Int64, alt: String = "", etiquetas: [Etiqueta] = [], portadaMs: Int? = nil, portada: String? = nil) {
            self.clase = clase; self.ruta = ruta; self.peso = peso; self.alt = alt; self.etiquetas = etiquetas
            self.portadaMs = portadaMs; self.portada = portada
        }
    }
    public var red: Red
    public var clase: Clase
    public var texto: String
    public var enlace: String
    public var titulo: String
    public var primerComentario: String
    public var archivos: [Archivo]
    public var parametros: [String: String]  // opciones que se pasan tal cual a la API

    public init(red: Red, clase: Clase, texto: String = "", enlace: String = "", titulo: String = "", primerComentario: String = "",
                archivos: [Archivo] = [], parametros: [String: String] = [:]) {
        self.red = red; self.clase = clase; self.texto = texto; self.enlace = enlace; self.titulo = titulo
        self.primerComentario = primerComentario; self.archivos = archivos; self.parametros = parametros
    }

    static func usuario(_ s: String) -> String { s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "@", with: "") }
    static func json<T: Encodable>(_ v: T) -> String {
        let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(v)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }

    /// Traduce una publicación a lo que pide cada red. `archivos` llega ya preparado, en el mismo orden que las piezas.
    public static func armar(_ p: Publicacion, red: Red, archivos: [Archivo]) -> Paquete {
        let clase: Clase
        switch p.tipo {
        case .texto: clase = .texto
        case .carrusel: clase = .carrusel
        case .reel: clase = .reel
        case .historia: clase = .historia
        case .post: clase = archivos.first?.clase == .video ? .video : .imagen
        }
        var q = Paquete(red: red, clase: clase, archivos: archivos)
        q.texto = p.tipo.usaTexto ? p.texto(para: red).trimmingCharacters(in: .whitespacesAndNewlines) : ""
        switch red {
        case .instagram:
            let i = p.instagram
            var o: [String: String] = [:]
            if clase != .historia {
                let col = i.colaboradores.map(usuario).filter { !$0.isEmpty }
                if !col.isEmpty { o["collaborators"] = json(col) }
                if !i.ubicacionID.isEmpty { o["location_id"] = i.ubicacionID }
                if !i.encuestaA.isEmpty, !i.encuestaB.isEmpty, !q.texto.isEmpty {
                    o["poll_attachment"] = json(["option_a": i.encuestaA, "option_b": i.encuestaB])
                    if i.encuestaLarga { o["is_poll_duration_extended"] = "true" }
                } else if i.invitarAComentar, !q.texto.isEmpty { o["is_comment_prompt_used"] = "true" }
                q.primerComentario = i.primerComentario.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if i.hechoConIA { o["is_ai_generated"] = "true" }
            if i.asociacionPagada, clase != .historia {
                o["is_paid_partnership"] = "true"
                let pat = i.patrocinadores.map(usuario).filter { !$0.isEmpty }
                if !pat.isEmpty { o["branded_content_sponsor_ids"] = json(pat) }
            }
            if clase == .reel || clase == .video {
                o["share_to_feed"] = (clase == .video || i.mostrarEnFeed) ? "true" : "false"
                if !i.nombreAudio.isEmpty { o["audio_name"] = i.nombreAudio }
                if clase == .reel, i.reelPrueba != .no {
                    o["trial_params"] = json(["graduation_strategy": i.reelPrueba == .manual ? "MANUAL" : "SS_PERFORMANCE"])
                    o["collaborators"] = nil
                }
            }
            q.parametros = o
        case .facebook:
            let f = p.facebook
            var o: [String: String] = [:]
            if !f.ubicacionID.isEmpty, clase != .historia { o["place"] = f.ubicacionID }
            if f.hechoConIA, clase == .reel || clase == .historia { o["is_ai_generated"] = "true" }
            q.titulo = f.titulo.trimmingCharacters(in: .whitespaces)
            q.enlace = f.enlace.trimmingCharacters(in: .whitespaces)
            if clase != .texto, clase != .historia, !q.enlace.isEmpty {
                q.texto = q.texto.isEmpty ? q.enlace : "\(q.texto)\n\n\(q.enlace)"; q.enlace = ""
            }
            if clase != .historia { q.primerComentario = f.primerComentario.trimmingCharacters(in: .whitespacesAndNewlines) }
            q.parametros = o
        case .linkedin, .tiktok: break
        }
        return q
    }
    /// El camino de vuelta: arma la publicación a partir de lo que espera en la nube, una entrada por red. Los archivos se agregan después.
    public static func desarmar(_ qs: [Paquete], marca: Marca, fecha: Date) -> Publicacion {
        let tipo: Tipo
        switch qs.first?.clase ?? .texto {
        case .texto: tipo = .texto
        case .carrusel: tipo = .carrusel
        case .reel: tipo = .reel
        case .historia: tipo = .historia
        case .imagen, .video: tipo = .post
        }
        var p = Publicacion(marca: marca, tipo: tipo, texto: qs.first?.texto ?? "", redes: Set(qs.map(\.red)), fecha: fecha, estado: .programada)
        if tipo == .post || tipo == .carrusel { p.proporcion = .original }      // el archivo ya viene recortado
        func lista(_ s: String?) -> [String] { s.flatMap { try? JSONDecoder().decode([String].self, from: Data($0.utf8)) } ?? [] }
        func mapa(_ s: String?) -> [String: String] { s.flatMap { try? JSONDecoder().decode([String: String].self, from: Data($0.utf8)) } ?? [:] }
        for q in qs {
            if q.texto != p.texto { p.textosPropios[q.red.rawValue] = q.texto }
            let o = q.parametros
            switch q.red {
            case .instagram:
                p.instagram.colaboradores = lista(o["collaborators"])
                p.instagram.ubicacionID = o["location_id"] ?? ""; p.instagram.ubicacionNombre = o["location_id"] == nil ? "" : "Lugar elegido"
                let e = mapa(o["poll_attachment"])
                p.instagram.encuestaA = e["option_a"] ?? ""; p.instagram.encuestaB = e["option_b"] ?? ""; p.instagram.encuestaLarga = o["is_poll_duration_extended"] == "true"
                p.instagram.invitarAComentar = o["is_comment_prompt_used"] == "true"
                p.instagram.hechoConIA = o["is_ai_generated"] == "true"
                p.instagram.asociacionPagada = o["is_paid_partnership"] == "true"; p.instagram.patrocinadores = lista(o["branded_content_sponsor_ids"])
                p.instagram.mostrarEnFeed = o["share_to_feed"] != "false"; p.instagram.nombreAudio = o["audio_name"] ?? ""
                if let g = mapa(o["trial_params"])["graduation_strategy"] { p.instagram.reelPrueba = g == "MANUAL" ? .manual : .automatico }
                p.instagram.primerComentario = q.primerComentario
            case .facebook:
                p.facebook.ubicacionID = o["place"] ?? ""; p.facebook.ubicacionNombre = o["place"] == nil ? "" : "Lugar elegido"
                p.facebook.hechoConIA = o["is_ai_generated"] == "true"
                p.facebook.titulo = q.titulo; p.facebook.enlace = q.enlace; p.facebook.primerComentario = q.primerComentario
            case .linkedin, .tiktok: break
            }
        }
        return p
    }
}
