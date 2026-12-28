import Foundation

// MARK: - Transporte (se puede sustituir en las pruebas)

public protocol Transporte: Sendable {
    func enviar(_ r: URLRequest, archivo: URL?) async throws -> (Data, Int)
}

public struct TransporteRed: Transporte {
    private let sesion: URLSession
    public init() {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 120
        c.timeoutIntervalForResource = 1800
        c.waitsForConnectivity = false
        sesion = URLSession(configuration: c)
    }
    public func enviar(_ r: URLRequest, archivo: URL?) async throws -> (Data, Int) {
        let (d, resp) = archivo == nil ? try await sesion.data(for: r) : try await sesion.upload(for: r, fromFile: archivo!)
        return (d, (resp as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

// MARK: - Errores en palabras claras

public struct ErrorNave: Error, LocalizedError, Equatable, Sendable {
    public var mensaje: String
    public var reintentable: Bool
    public var reconectar: Bool
    public var detalle: String?
    public var dudoso = false            // el servidor falló sin decir si llegó a publicar
    public init(_ mensaje: String, reintentable: Bool = false, reconectar: Bool = false, detalle: String? = nil, dudoso: Bool = false) {
        self.mensaje = mensaje; self.reintentable = reintentable; self.reconectar = reconectar; self.detalle = detalle; self.dudoso = dudoso
    }
    public var errorDescription: String? { mensaje }

    static func deMeta(_ e: [String: Any], http: Int) -> ErrorNave {
        let codigo = e["code"] as? Int ?? 0
        let sub = e["error_subcode"] as? Int ?? 0
        let crudo = (e["error_user_msg"] as? String) ?? (e["message"] as? String) ?? "Error \(http)"
        let det = "Meta \(codigo)\(sub != 0 ? "/\(sub)" : ""): \(crudo)"
        func r(_ m: String, _ reintenta: Bool = false, _ reconecta: Bool = false) -> ErrorNave { .init(m, reintentable: reintenta, reconectar: reconecta, detalle: det) }
        switch sub {
        case 2207003: return r("Instagram tardó demasiado en descargar el archivo.", true)
        case 2207020, 2207008: return r("El archivo preparado caducó. Se prepara de nuevo.", true)
        case 2207001, 2207032, 2207053: return r("Instagram tuvo un problema momentáneo.", true)
        case 2207027: return r("Instagram todavía está procesando el archivo.", true)
        case 2207051: return r("Instagram frenó la publicación por actividad inusual. Revisa la cuenta en la app de Instagram.")
        case 2207042: return r("Se alcanzó el máximo de publicaciones por día en Instagram. Prueba mañana.")
        case 2207050: return r("La cuenta de Instagram está restringida. Entra a la app de Instagram y completa lo que pida.")
        case 2207026: return r("Instagram no acepta el formato del video.")
        case 2207052: return r("Instagram no pudo abrir el archivo.", true)
        case 2207004: return r("La imagen pesa más de 8 MB.")
        case 2207005: return r("Instagram no acepta el formato de la imagen.")
        case 2207009: return r("La proporción de la imagen queda fuera de 4:5 a 1.91:1.")
        case 2207010: return r("El texto pasa del máximo de Instagram.")
        case 2207028: return r("El carrusel necesita entre 2 y 20 archivos.")
        case 2207040: return r("Hay más de 20 personas etiquetadas.")
        case 1363041, 1363026: return r("Facebook no pudo procesar el video.", true)
        case 2018278: return r("Pasó el tiempo que Meta da para responder. La conversación se abre otra vez cuando la persona escriba.")
        case 2018276, 2018300: return r("Meta todavía no habilita responder después de 24 horas en esta app. La conversación se abre otra vez cuando la persona escriba.")
        default: break
        }
        switch codigo {
        case 190, 102: return r("El permiso de Meta caducó. Vuelve a conectar la cuenta.", false, true)
        case 10, 200, 294, 3: return r("La cuenta no tiene permiso para esta acción. Vuelve a conectar y acepta todos los permisos.", false, true)
        case 4, 17, 32, 613: return r("Meta pidió bajar el ritmo. Se reintenta en unos minutos.", true)
        case 1, 2: return r("Meta tuvo un problema momentáneo.", true)
        case 368: return r("Meta bloqueó esta acción por un tiempo. Revisa la cuenta en Facebook.")
        case 551: return r("Esta persona ya no recibe mensajes de la página.")
        case 506: return r("Facebook detectó que este texto ya se publicó. Cambia algo antes de repetirlo.")
        case 100: return r("Meta rechazó un dato: \(crudo)")
        default: return r(http >= 500 ? "Meta no responde en este momento." : "Meta respondió: \(crudo)", http >= 500)
        }
    }

    public static func de(_ e: Error) -> ErrorNave {
        if let n = e as? ErrorNave { return n }
        if let u = e as? URLError {
            switch u.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .dnsLookupFailed: return .init("No hay conexión a internet.", reintentable: true)
            case .timedOut: return .init("La conexión tardó demasiado.", reintentable: true)
            case .cancelled: return .init("Se canceló el envío.")
            default: return .init("Falló la conexión.", reintentable: true, detalle: u.localizedDescription)
            }
        }
        return .init(e.localizedDescription)
    }
}

// MARK: - Cliente de Graph API

public struct Graph: Sendable {
    public var base: String
    public var baseVideo: String
    public var baseSubida: String
    public var version: String
    public var token: String
    public var transporte: Transporte

    public init(token: String, version: String = "v27.0", transporte: Transporte = TransporteRed(),
                base: String = "https://graph.facebook.com", baseVideo: String = "https://graph-video.facebook.com",
                baseSubida: String = "https://rupload.facebook.com") {
        self.token = token; self.version = version; self.transporte = transporte
        self.base = base; self.baseVideo = baseVideo; self.baseSubida = baseSubida
    }

    private static let permitidos: CharacterSet = {
        var c = CharacterSet.alphanumerics; c.insert(charactersIn: "-._~"); return c
    }()
    static func formulario(_ p: [String: String]) -> String {
        p.sorted { $0.key < $1.key }.map { k, v in
            "\(k.addingPercentEncoding(withAllowedCharacters: permitidos) ?? k)=\(v.addingPercentEncoding(withAllowedCharacters: permitidos) ?? "")"
        }.joined(separator: "&")
    }

    private func url(_ host: String, _ ruta: String, _ q: [String: String] = [:]) throws -> URL {
        let t = "\(host)/\(version)/\(ruta)" + (q.isEmpty ? "" : "?" + Self.formulario(q))
        guard let u = URL(string: t) else { throw ErrorNave("La dirección de Meta no es válida.") }
        return u
    }

    @discardableResult
    private func ejecutar(_ r: URLRequest, archivo: URL? = nil) async throws -> [String: Any] {
        let (d, http) = try await transporte.enviar(r, archivo: archivo)
        let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
        if let e = j?["error"] as? [String: Any] { var x = ErrorNave.deMeta(e, http: http); x.dudoso = http >= 500; throw x }
        if let i = j?["debug_info"] as? [String: Any], !(200..<300).contains(http) {
            throw ErrorNave("Meta rechazó el archivo.", reintentable: (i["retriable"] as? Bool) ?? true, detalle: i["message"] as? String)
        }
        guard (200..<300).contains(http) else { var x = ErrorNave.deMeta([:], http: http); x.dudoso = http >= 500; throw x }
        return j ?? [:]
    }

    public func get(_ ruta: String, _ p: [String: String] = [:]) async throws -> [String: Any] {
        var r = URLRequest(url: try url(base, ruta, p))
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return try await ejecutar(r)
    }

    @discardableResult
    public func post(_ ruta: String, _ p: [String: String] = [:]) async throws -> [String: Any] {
        var r = URLRequest(url: try url(base, ruta))
        r.httpMethod = "POST"
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        r.httpBody = Data(Self.formulario(p).utf8)
        return try await ejecutar(r)
    }

    @discardableResult
    public func borrar(_ ruta: String) async throws -> [String: Any] {
        var r = URLRequest(url: try url(base, ruta))
        r.httpMethod = "DELETE"
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return try await ejecutar(r)
    }

    /// Envía archivos como multipart, armando el cuerpo en disco para no cargar videos en memoria.
    public func postArchivos(_ ruta: String, _ p: [String: String], archivos: [(campo: String, url: URL, mime: String)], video: Bool = false) async throws -> [String: Any] {
        let limite = "nave-\(UUID().uuidString)"
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("envio-\(UUID().uuidString)")
        FileManager.default.createFile(atPath: tmp.path, contents: nil)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let h = try FileHandle(forWritingTo: tmp)
        for (k, v) in p.sorted(by: { $0.key < $1.key }) {
            try h.write(contentsOf: Data("--\(limite)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n".utf8))
        }
        for a in archivos {
            try h.write(contentsOf: Data("--\(limite)\r\nContent-Disposition: form-data; name=\"\(a.campo)\"; filename=\"\(a.campo).\(a.url.pathExtension)\"\r\nContent-Type: \(a.mime)\r\n\r\n".utf8))
            let e = try FileHandle(forReadingFrom: a.url)
            while let t = try e.read(upToCount: 1 << 20), !t.isEmpty { try h.write(contentsOf: t) }
            try e.close()
            try h.write(contentsOf: Data("\r\n".utf8))
        }
        try h.write(contentsOf: Data("--\(limite)--\r\n".utf8))
        try h.close()
        var r = URLRequest(url: try url(video ? baseVideo : base, ruta))
        r.httpMethod = "POST"
        r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        r.setValue("multipart/form-data; boundary=\(limite)", forHTTPHeaderField: "Content-Type")
        return try await ejecutar(r, archivo: tmp)
    }

    /// Sube un video a la dirección que entregó Meta (`rupload.facebook.com`).
    public func subir(_ destino: String, archivo: URL) async throws {
        var t = destino
        if baseSubida != "https://rupload.facebook.com" { t = t.replacingOccurrences(of: "https://rupload.facebook.com", with: baseSubida) }
        guard let u = URL(string: t), let peso = try? FileManager.default.attributesOfItem(atPath: archivo.path)[.size] as? Int64 else {
            throw ErrorNave("No se pudo leer el video.")
        }
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.setValue("OAuth \(token)", forHTTPHeaderField: "Authorization")
        r.setValue("0", forHTTPHeaderField: "offset")
        r.setValue("\(peso)", forHTTPHeaderField: "file_size")
        r.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        try await ejecutar(r, archivo: archivo)
    }
}
