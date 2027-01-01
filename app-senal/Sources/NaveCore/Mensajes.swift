import Foundation

// MARK: - Modelos

public enum Canal: String, Codable, CaseIterable, Identifiable, Sendable {
    case whatsapp, facebook, instagram
    public var id: String { rawValue }
    public var nombre: String { ["whatsapp": "WhatsApp", "facebook": "Facebook", "instagram": "Instagram"][rawValue]! }
    /// Largo máximo de una respuesta. Instagram lo mide en bytes: una tilde cuenta doble. WhatsApp, como la nube: un emoji cuenta dos o más.
    public var maximo: Int { self == .whatsapp ? 4096 : (self == .facebook ? 2000 : 1000) }
    public func largo(_ t: String) -> Int { self == .instagram ? t.utf8.count : (self == .whatsapp ? t.utf16.count : t.count) }
}

public struct Adjunto: Codable, Hashable, Sendable {
    public enum Clase: String, Codable, Sendable { case imagen, video, audio, archivo, ubicacion, historia, compartido, otro
        public var nombre: String { ["imagen": "Foto", "video": "Video", "audio": "Nota de voz", "archivo": "Archivo", "ubicacion": "Ubicación", "historia": "Respuesta a una historia", "compartido": "Contenido compartido", "otro": "Contenido que solo se ve en la app original"][rawValue]! }
    }
    public var clase: Clase
    public var url: String?
    public var nombre: String?
    public var referencia: String?      // en WhatsApp el archivo se pide a la nube con este dato
    /// La copia de una foto que salió de esta app.
    public var local: URL? { url.flatMap(URL.init).flatMap { $0.isFileURL && $0.standardizedFileURL.path.hasPrefix(FileManager.default.temporaryDirectory.standardizedFileURL.path) ? $0 : nil } }
    /// Lo que se lee en la conversación. WhatsApp a veces avisa que llegó un mensaje sin entregar lo que dice: está en el celular, no en «la app original».
    public func titulo(_ c: Canal) -> String { nombre ?? (clase == .otro && c == .whatsapp ? "WhatsApp no le pasó este mensaje a la app. Léelo en el celular." : clase.nombre) }
    public init(clase: Clase, url: String? = nil, nombre: String? = nil, referencia: String? = nil) { self.clase = clase; self.url = url; self.nombre = nombre; self.referencia = referencia }
}

public struct Mensaje: Codable, Hashable, Identifiable, Sendable {
    public enum Estado: String, Codable, Sendable { case enviando, enviado, entregado, leido, fallido
        public var nombre: String { ["enviando": "Enviando", "enviado": "Enviado", "entregado": "Entregado", "leido": "Leído", "fallido": "No se envió"][rawValue]! }
    }
    /// Quién escribió. `otro` es cualquier respuesta de NAVE que no salió de esta app: Houston, el celular o Meta Business Suite.
    public enum Autor: String, Codable, Sendable { case cliente, app, telefono, otro }
    public var id: String
    public var autor: Autor
    public var texto: String
    public var fecha: Date
    public var adjuntos: [Adjunto]
    public var estado: Estado?
    public var error: String?
    public var envio: UUID?         // con qué envío de la nube salió; dice si lo escribió la IA
    public var mio: Bool { autor != .cliente }
    public init(id: String, autor: Autor, texto: String, fecha: Date, adjuntos: [Adjunto] = [], estado: Estado? = nil, error: String? = nil, envio: UUID? = nil) {
        self.id = id; self.autor = autor; self.texto = texto; self.fecha = fecha; self.adjuntos = adjuntos; self.estado = estado; self.error = error; self.envio = envio
    }
    /// La persona lo anuló: se borra lo que decía y sus archivos. Queda la misma frase que en WhatsApp.
    mutating func retirar() { texto = "Mensaje eliminado"; adjuntos = [] }
    public func resumen(_ c: Canal) -> String { texto.isEmpty && c == .whatsapp && adjuntos.first?.clase == .otro ? "Sin texto. Léelo en el celular" : resumen }
    public var resumen: String { texto.isEmpty ? (adjuntos.first?.clase.nombre ?? "Mensaje sin texto") : texto.replacingOccurrences(of: "\n", with: " ") }
}

/// Hasta cuándo se puede responder. Meta lo decide por canal y por la hora del último mensaje del cliente.
public enum Ventana: Equatable, Sendable {
    case abierta(hasta: Date)
    case persona(hasta: Date)       // pasadas las 24 horas, solo una persona y solo por 7 días
    case cerrada
    case sinMensajes
}

public struct Conversacion: Codable, Hashable, Identifiable, Sendable {
    public var id: String           // canal:identificador
    public var canal: Canal
    public var marca: Marca
    public var remoto: String       // conversación en Meta o contacto en WhatsApp
    public var persona: String      // a quién se le responde
    public var nombre: String
    public var usuario: String?     // @usuario o teléfono
    public var mensajes: [Mensaje]
    public var actualizada: Date
    public var leidaHasta: Date
    public var archivada: Bool
    public var revisada: Date?      // la última versión de Meta que ya se descargó
    public init(canal: Canal, marca: Marca, remoto: String, persona: String, nombre: String, usuario: String? = nil, mensajes: [Mensaje] = [], actualizada: Date, leidaHasta: Date = .distantPast, archivada: Bool = false) {
        id = "\(canal.rawValue):\(remoto)"; self.canal = canal; self.marca = marca; self.remoto = remoto; self.persona = persona; self.nombre = nombre
        self.usuario = usuario; self.mensajes = mensajes; self.actualizada = actualizada; self.leidaHasta = leidaHasta; self.archivada = archivada
    }
    public var ultimo: Mensaje? { mensajes.last }
    public var ultimoDelCliente: Date? { mensajes.last { !$0.mio }?.fecha }
    public var sinLeer: Int { mensajes.filter { !$0.mio && $0.fecha > leidaHasta }.count }
    /// El último en hablar fue el cliente.
    public var sinResponder: Bool { ultimo.map { !$0.mio } ?? false }

    public func ventana(_ ahora: Date) -> Ventana {
        guard let u = ultimoDelCliente else { return .sinMensajes }
        let dia = u.addingTimeInterval(86400), semana = u.addingTimeInterval(7 * 86400)
        if ahora < dia { return .abierta(hasta: dia) }
        if canal != .whatsapp, ahora < semana { return .persona(hasta: semana) }
        return .cerrada
    }

    /// Une lo que llega con lo que ya estaba. Un mensaje enviado desde la app se reemplaza por su versión de Meta sin perder el autor.
    public mutating func unir(_ nuevos: [Mensaje]) {
        var m = Dictionary(mensajes.map { ($0.id, $0) }, uniquingKeysWith: { _, b in b })
        for n in nuevos {
            if var v = m[n.id] {
                if v.autor == .cliente || n.autor != .otro { v.autor = n.autor }
                v.texto = n.texto; v.fecha = n.fecha; if !n.adjuntos.isEmpty { v.adjuntos = n.adjuntos }
                if let e = n.estado { v.estado = e }; if let e = n.error { v.error = e }; if let e = n.envio { v.envio = e }
                m[n.id] = v
            } else { m[n.id] = n }
        }
        mensajes = m.values.sorted { $0.fecha == $1.fecha ? $0.id < $1.id : $0.fecha < $1.fecha }
        if mensajes.count > 200 { mensajes.removeFirst(mensajes.count - 200) }
        if let u = mensajes.last?.fecha, u > actualizada { actualizada = u }
    }
}

// MARK: - Facebook e Instagram

/// Lee y responde conversaciones por la API oficial. No cambia quién lleva cada chat ni toca otras apps conectadas a la página.
public struct MensajeroMeta: Sendable {
    public var graph: Graph
    public var cuenta: CuentaMeta
    public init(graph: Graph, cuenta: CuentaMeta) { self.graph = graph; self.cuenta = cuenta }

    public struct Ficha: Sendable { public var id: String; public var actualizada: Date; public var persona: String; public var nombre: String; public var usuario: String?; public var pendientes: Int? }

    static let formato: DateFormatter = { let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZZZZZ"; return f }()
    static func fecha(_ x: Any?) -> Date? {
        if let n = x as? Double { return Date(timeIntervalSince1970: n) }
        guard let s = x as? String else { return nil }
        if let n = Double(s) { return Date(timeIntervalSince1970: n) }
        return formato.date(from: s) ?? ISO8601DateFormatter().date(from: s)
    }

    private func propios() -> Set<String> { Set([cuenta.paginaID, cuenta.instagramID].compactMap { $0 }) }

    /// Las conversaciones más recientes, sin su contenido. Es la consulta que se repite, por eso es ligera.
    public func recientes(_ canal: Canal, limite: Int = 30) async throws -> [Ficha] {
        let campos = canal == .facebook ? "id,updated_time,participants,unread_count" : "id,updated_time,participants"
        let r = try await graph.get("\(cuenta.paginaID)/conversations", ["platform": canal == .facebook ? "messenger" : "instagram", "fields": campos, "limit": String(limite)])
        let mios = propios()
        return (r["data"] as? [[String: Any]] ?? []).compactMap { c in
            guard let id = c["id"] as? String else { return nil }
            let gente = (c["participants"] as? [String: Any])?["data"] as? [[String: Any]] ?? []
            let otro = gente.first { !mios.contains($0["id"] as? String ?? "") && ($0["username"] as? String) != cuenta.instagramUsuario }
            guard let p = otro?["id"] as? String else { return nil }
            let u = otro?["username"] as? String
            return Ficha(id: id, actualizada: Self.fecha(c["updated_time"]) ?? .distantPast, persona: p, nombre: otro?["name"] as? String ?? u ?? "Sin nombre", usuario: u.map { "@\($0)" }, pendientes: c["unread_count"] as? Int)
        }
    }

    /// Si el negocio dueño de la página está verificado en Meta. Sin eso, Meta no aprueba leer los mensajes de Instagram.
    func negocioVerificado() async throws -> Bool? {
        let r = try await graph.get(cuenta.paginaID, ["fields": "business{verification_status}"])
        return ((r["business"] as? [String: Any])?["verification_status"] as? String).map { $0 == "verified" }
    }

    /// Los últimos 20 mensajes. Meta no entrega el contenido de los anteriores.
    public func mensajes(_ conversacion: String) async throws -> [Mensaje] {
        let r = try await graph.get(conversacion, ["fields": "messages.limit(20){id,created_time,from,to,message,attachments,shares{link,name},story,is_unsupported}"])
        let mios = propios()
        return ((r["messages"] as? [String: Any])?["data"] as? [[String: Any]] ?? []).compactMap { m in
            guard let id = m["id"] as? String, let f = Self.fecha(m["created_time"]) else { return nil }
            let de = m["from"] as? [String: Any]
            let mio = mios.contains(de?["id"] as? String ?? "") || (cuenta.instagramUsuario != nil && de?["username"] as? String == cuenta.instagramUsuario)
            // Las salas que manda la IA llegan como tarjeta. Se muestran como en WhatsApp: la foto con su descripción.
            var pie = ""
            var a: [Adjunto] = ((m["attachments"] as? [String: Any])?["data"] as? [[String: Any]] ?? []).map { x in
                if let g = x["generic_template"] as? [String: Any] ?? (x["generic_template"] as? [[String: Any]])?.first {
                    pie = [g["title"], g["subtitle"]].compactMap { $0 as? String }.filter { !$0.isEmpty }.joined(separator: " · ")
                    return .init(clase: .imagen, url: (g["media_url"] ?? g["medial_url"] ?? g["image_url"]) as? String)      // la referencia de Meta escribe «medial_url»
                }
                if let i = x["image_data"] as? [String: Any] { return .init(clase: .imagen, url: i["url"] as? String ?? i["preview_url"] as? String) }
                if let v = x["video_data"] as? [String: Any] { return .init(clase: .video, url: v["url"] as? String) }
                let mime = x["mime_type"] as? String ?? ""
                return .init(clase: mime.hasPrefix("audio") ? .audio : .archivo, url: x["file_url"] as? String, nombre: x["name"] as? String)
            }
            if let s = m["story"] as? [String: Any] { a.append(.init(clase: .historia, url: ((s["mention"] ?? s["reply_to"]) as? [String: Any])?["link"] as? String)) }
            a += ((m["shares"] as? [String: Any])?["data"] as? [[String: Any]] ?? []).map { .init(clase: .compartido, url: $0["link"] as? String, nombre: $0["name"] as? String) }
            if m["is_unsupported"] as? Bool == true { a.append(.init(clase: .otro)) }
            return Mensaje(id: id, autor: mio ? .otro : .cliente, texto: (m["message"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? pie, fecha: f, adjuntos: a)
        }.sorted { $0.fecha < $1.fecha }
    }

    /// Responde. Pasadas las 24 horas usa la etiqueta de atención por una persona, que Meta debe habilitar en la app.
    /// Un mensaje lleva texto o una foto, nunca los dos. La foto va directo de esta Mac a Meta.
    public func responder(_ persona: String, _ texto: String, imagen: URL? = nil, porPersona: Bool) async throws -> String {
        func json(_ o: Any) throws -> String { String(decoding: try JSONSerialization.data(withJSONObject: o), as: UTF8.self) }
        var p = ["recipient": try json(["id": persona]), "message": try json(imagen == nil ? ["text": texto] : ["attachment": ["type": "image", "payload": ["is_reusable": false]] as [String: Any]]), "messaging_type": porPersona ? "MESSAGE_TAG" : "RESPONSE"]
        if porPersona { p["tag"] = "HUMAN_AGENT" }
        let r = if let imagen { try await graph.postArchivos("\(cuenta.paginaID)/messages", p, archivos: [("filedata", imagen, "image/jpeg")]) } else { try await graph.post("\(cuenta.paginaID)/messages", p) }
        guard let id = r["message_id"] as? String else { throw ErrorNave("Meta no confirmó el envío. Revisa la conversación antes de repetirlo.", dudoso: true) }
        return id
    }
}

// MARK: - WhatsApp

/// WhatsApp no deja leer el historial: cada mensaje llega como aviso a la nube y la app lo recoge de ahí.
public struct AvisoWhatsApp: Sendable {
    public var marca: Marca, contacto: String, telefono: String?, nombre: String?, envio: UUID?, mensaje: Mensaje
}

public struct SituacionWhatsApp: Sendable, Equatable {
    public var aviso: String            // dirección que va en el panel de Meta
    public var verificacion: String     // palabra que Meta repite al comprobarla
    public var conClave: Bool
    public var marcas: [Marca]
    public var ultimo: Date?
    public var fotos = false             // la nube ya sabe enviar fotos
}

/// Cómo ve Meta el número. Un corte no da ningún error al leer: solo dejan de llegar mensajes.
public struct ConexionWhatsApp: Sendable, Equatable {
    public var conectado: Bool?         // nulo si Meta no contestó
    public var desde: Date?             // cuándo avisó Meta del corte
    public init(conectado: Bool?, desde: Date? = nil) { self.conectado = conectado; self.desde = desde }
}

extension Nube {
    public func conexionWhatsApp(_ m: Marca) async throws -> ConexionWhatsApp {
        let r = try await llamar("whatsapp_conexion", ["marca": m.rawValue]); return .init(conectado: r["conectado"] as? Bool, desde: Self.fecha(r["desde"]))
    }
    private func situacion(_ r: [String: Any]) -> SituacionWhatsApp {
        .init(aviso: r["aviso"] as? String ?? "", verificacion: r["verificacion"] as? String ?? "", conClave: r["con_clave"] as? Bool ?? false,
              marcas: (r["numeros"] as? [[String: Any]] ?? []).compactMap { ($0["marca"] as? String).flatMap(Marca.init) }, ultimo: Self.fecha(r["ultimo"]), fotos: r["fotos"] as? Bool ?? false)
    }
    public func situacionWhatsApp() async throws -> SituacionWhatsApp { situacion(try await llamar("whatsapp_situacion")) }

    public func guardarWhatsApp(_ m: Marca, _ w: CuentaWhatsApp, token: String, secreto: String?) async throws -> SituacionWhatsApp {
        try await llamar("whatsapp_guardar", ["marca": m.rawValue, "numero_id": w.id, "cuenta_id": w.cuenta, "numero": w.numero, "nombre": w.nombre, "token": token, "secreto": secreto ?? ""])
        return try await situacionWhatsApp()
    }
    public func quitarWhatsApp(_ m: Marca) async throws { try await llamar("whatsapp_quitar", ["marca": m.rawValue]) }

    /// Lo que llegó o cambió desde la última lectura.
    public func avisosWhatsApp(desde: Date?) async throws -> (avisos: [AvisoWhatsApp], hasta: Date?, mas: Bool) {
        let r = try await llamar("whatsapp_leer", desde.map { ["desde": Self.texto($0)] } ?? [:])
        let a: [AvisoWhatsApp] = (r["mensajes"] as? [[String: Any]] ?? []).compactMap { x in
            guard let id = x["id"] as? String, let m = (x["marca"] as? String).flatMap(Marca.init), let c = x["contacto"] as? String, let f = Self.fecha(x["fecha"]),
                  let autor = (x["autor"] as? String).flatMap(Mensaje.Autor.init) else { return nil }
            let ad = (x["adjuntos"] as? [[String: Any]] ?? []).map { Adjunto(clase: ($0["clase"] as? String).flatMap(Adjunto.Clase.init) ?? .otro, url: $0["url"] as? String, nombre: $0["nombre"] as? String, referencia: $0["referencia"] as? String) }
            let envio = (x["envio"] as? String).flatMap(UUID.init)
            return .init(marca: m, contacto: c, telefono: x["telefono"] as? String, nombre: x["nombre"] as? String, envio: envio,
                         mensaje: .init(id: id, autor: autor, texto: x["texto"] as? String ?? "", fecha: f, adjuntos: ad, estado: (x["estado"] as? String).flatMap(Mensaje.Estado.init), error: x["error"] as? String, envio: envio))
        }
        return (a, Self.fecha(r["hasta"]), r["mas"] as? Bool ?? false)
    }

    /// La foto pasa por la nube hacia WhatsApp sin guardarse. Devuelve la referencia para volver a verla.
    public func responderWhatsApp(_ m: Marca, contacto: String, texto: String, imagen: Data? = nil, envio: UUID) async throws -> (id: String, referencia: String?) {
        var c: [String: Any] = ["marca": m.rawValue, "contacto": contacto, "texto": texto, "envio": envio.uuidString.lowercased()]
        if let imagen { c["imagen"] = imagen.base64EncodedString() }
        let r = try await llamar("whatsapp_responder", c)
        guard let id = r["id"] as? String else { throw ErrorNave("WhatsApp no confirmó el envío. Revisa la conversación antes de repetirlo.", dudoso: true) }
        return (id, r["referencia"] as? String)
    }
    /// Los archivos de Facebook e Instagram que Meta solo entrega en el aviso, por mensaje. Una nube sin actualizar no los sabe.
    public func mediosRedes(_ ids: [String]) async throws -> [String: [Adjunto]] {
        let r = try await llamar("whatsapp_medios_redes", ["ids": ids]); var s: [String: [Adjunto]] = [:]
        for x in r["mensajes"] as? [[String: Any]] ?? [] {
            guard let id = x["id"] as? String else { continue }
            let a: [Adjunto] = (x["adjuntos"] as? [[String: Any]] ?? []).compactMap { y in
                guard let k = (y["clase"] as? String).flatMap(Adjunto.Clase.init), k != .otro, let u = y["url"] as? String else { return nil }
                return Adjunto(clase: k, url: u)
            }
            if !a.isEmpty { s[id] = a }
        }
        return s
    }
    public func borrarWhatsApp(_ m: Marca, contacto: String) async throws { try await llamar("whatsapp_borrar", ["marca": m.rawValue, "contacto": contacto]) }
    public func medioWhatsApp(_ m: Marca, _ referencia: String) async throws -> Data { try await llamarBytes("whatsapp_medio", ["marca": m.rawValue, "referencia": referencia]) }
}

// MARK: - Elegir números y cuentas publicitarias

extension ConexionMeta {
    /// Los números de WhatsApp de las empresas que la persona administra.
    public static func numerosWhatsApp(_ g: Graph) async throws -> [CuentaWhatsApp] {
        let r = try await g.get("me/businesses", ["fields": "id,name", "limit": "50"])
        var todos: [CuentaWhatsApp] = [], ultimo: Error?
        for e in r["data"] as? [[String: Any]] ?? [] {
            guard let id = e["id"] as? String else { continue }
            for lista in ["owned_whatsapp_business_accounts", "client_whatsapp_business_accounts"] {
                do {
                    let c = try await g.get("\(id)/\(lista)", ["fields": "id,name,phone_numbers{id,display_phone_number,verified_name}", "limit": "50"])
                    for w in c["data"] as? [[String: Any]] ?? [] {
                        guard let cuenta = w["id"] as? String else { continue }
                        for n in (w["phone_numbers"] as? [String: Any])?["data"] as? [[String: Any]] ?? [] {
                            guard let nid = n["id"] as? String, !todos.contains(where: { $0.id == nid }) else { continue }
                            todos.append(.init(id: nid, cuenta: cuenta, numero: n["display_phone_number"] as? String ?? "", nombre: n["verified_name"] as? String ?? w["name"] as? String ?? "WhatsApp"))
                        }
                    }
                } catch { ultimo = error }
            }
        }
        if todos.isEmpty, let ultimo { throw ultimo }
        return todos
    }

    public static func cuentasAnuncios(_ g: Graph) async throws -> [CuentaAnuncios] {
        let r = try await g.get("me/adaccounts", ["fields": "id,name,currency", "limit": "100"])
        return (r["data"] as? [[String: Any]] ?? []).compactMap { a in
            (a["id"] as? String).map { .init(id: $0, nombre: a["name"] as? String ?? $0, moneda: a["currency"] as? String ?? "USD") }
        }
    }

    /// Pide que los avisos de esa cuenta también lleguen a esta app. No quita ni cambia las otras apps conectadas.
    public static func recibirAvisos(_ g: Graph, cuenta: String) async throws { try await g.post("\(cuenta)/subscribed_apps") }
}
