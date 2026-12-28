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
}
