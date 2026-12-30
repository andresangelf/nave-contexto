import Foundation

/// Habla con el servicio de NAVE en Supabase, que publica aunque la Mac esté apagada.
public struct Nube: Sendable {
    public var url: String
    public var llave: String
    public var transporte: Transporte
    public init(url: String, llave: String, transporte: Transporte = TransporteRed()) {
        self.url = url.trimmingCharacters(in: CharacterSet(charactersIn: "/ ")); self.llave = llave; self.transporte = transporte
    }

    public struct Situacion: Sendable { public var hora: Date?; public var enCola: Int; public var cuentas: [String]; public var ultimoLatido: Date? }
    public struct EstadoTrabajo: Sendable, Equatable {
        public var id: UUID; public var estado: String; public var ids: [String]; public var enlace: String?; public var error: String?
        public var nota: String?; public var intentos: Int; public var publicadoEl: Date?
    }

    /// Un envío tal como está en la nube, con lo que se va a publicar.
    public struct Trabajo: Sendable {
        public var estado: EstadoTrabajo; public var marca: Marca; public var fecha: Date; public var paquete: Paquete
        public var id: UUID { estado.id }
        public var espera: Bool { estado.estado == "programado" || estado.estado == "en_proceso" }
    }

    @discardableResult
    func llamar(_ accion: String, _ cuerpo: [String: Any] = [:]) async throws -> [String: Any] {
        let d = try await llamarBytes(accion, cuerpo)
        return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] ?? [:]
    }
    func llamarBytes(_ accion: String, _ cuerpo: [String: Any] = [:]) async throws -> Data {
        let puerta = accion.hasPrefix("whatsapp_") ? "senal-mensajes" : (accion == "listar" ? "senal-lista" : "senal")
        guard let u = URL(string: "\(url)/functions/v1/\(puerta)") else { throw ErrorNave("La dirección de la nube no es válida.") }
        var r = URLRequest(url: u)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue(llave, forHTTPHeaderField: "x-nave-llave")
        var c = cuerpo; c["accion"] = accion
        r.httpBody = try JSONSerialization.data(withJSONObject: c)
        let (d, http) = try await transporte.enviar(r, archivo: nil)
        if (200..<300).contains(http) { return d }
        let m = ((try? JSONSerialization.jsonObject(with: d)) as? [String: Any])?["error"] as? String
        if http == 401 { throw ErrorNave(m ?? "La nube no reconoce esta Mac. Vuelve a vincularla en Ajustes.") }
        throw ErrorNave(m ?? "La nube no respondió (\(http)).", reintentable: http >= 500 || http == 429)
    }

    private static let iso: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()
    static func texto(_ d: Date) -> String { iso.string(from: d) }
    public static func fecha(_ s: Any?) -> Date? {
        guard var s = s as? String else { return nil }
        // Postgres escribe microsegundos y Foundation espera milésimas.
        if let r = s.range(of: #"\.\d+"#, options: .regularExpression) { s.replaceSubrange(r, with: "." + (s[r].dropFirst() + "000").prefix(3)) }
        return iso.date(from: s) ?? ISO8601DateFormatter().date(from: s)
    }

    public func vincular(nombre: String) async throws { try await llamar("vincular", ["nombre": nombre]) }

    public func situacion() async throws -> Situacion {
        let r = try await llamar("estado")
        return .init(hora: Self.fecha(r["hora"]), enCola: r["en_cola"] as? Int ?? 0, cuentas: r["cuentas"] as? [String] ?? [], ultimoLatido: Self.fecha(r["ultimo_latido"]))
    }

    public func guardarCuenta(_ m: Marca, _ c: CuentaMeta, token: String) async throws {
        try await llamar("guardar_cuenta", ["marca": m.rawValue, "pagina_id": c.paginaID, "instagram_id": c.instagramID ?? "", "token": token])
    }
    public func quitarCuenta(_ m: Marca) async throws { try await llamar("quitar_cuenta", ["marca": m.rawValue]) }

    /// Sube un archivo a un espacio privado y devuelve su nombre dentro de la nube.
    public func subir(_ archivo: URL, mime: String) async throws -> String {
        let peso = (try? FileManager.default.attributesOfItem(atPath: archivo.path)[.size] as? Int64) ?? 0
        let r = try await llamar("subida", ["extension": archivo.pathExtension, "peso": peso])
        guard let o = r["objeto"] as? String, let s = r["url"] as? String, let u = URL(string: s) else { throw ErrorNave("La nube no abrió la subida.", reintentable: true) }
        var q = URLRequest(url: u)
        q.httpMethod = "PUT"
        q.setValue(mime, forHTTPHeaderField: "Content-Type")
        q.setValue("max-age=3600", forHTTPHeaderField: "cache-control")
        let (d, http) = try await transporte.enviar(q, archivo: archivo)
        guard (200..<300).contains(http) else {
            let m = ((try? JSONSerialization.jsonObject(with: d)) as? [String: Any])?["message"] as? String
            throw ErrorNave("La nube no recibió el archivo.", reintentable: http >= 500, detalle: m)
        }
        return o
    }

    public func subir(_ q: Paquete, avance: @Sendable (String) async -> Void = { _ in }) async throws -> Paquete {
        var n = q
        for i in n.archivos.indices {
            await avance(n.archivos.count > 1 ? "Subiendo a la nube \(i + 1) de \(n.archivos.count)" : "Subiendo a la nube")
            n.archivos[i].ruta = try await subir(URL(fileURLWithPath: n.archivos[i].ruta), mime: n.archivos[i].clase == .video ? "video/mp4" : "image/jpeg")
            if let c = n.archivos[i].portada { n.archivos[i].portada = try await subir(URL(fileURLWithPath: c), mime: "image/jpeg") }
        }
        return n
    }

    public func programar(id: UUID, marca: Marca, fecha: Date, paquete: Paquete, ensayo: Bool = false) async throws {
        let p = try JSONSerialization.jsonObject(with: Almacen.codificador().encode(paquete))
        try await llamar("programar", ["id": id.uuidString.lowercased(), "marca": marca.rawValue, "publicar_el": Self.iso.string(from: fecha), "paquete": p, "ensayo": ensayo])
    }
    public func mover(id: UUID, fecha: Date) async throws { try await llamar("mover", ["id": id.uuidString.lowercased(), "publicar_el": Self.iso.string(from: fecha)]) }
    public func cancelar(id: UUID) async throws { try await llamar("cancelar", ["id": id.uuidString.lowercased()]) }
    public func reintentar(id: UUID) async throws { try await llamar("reintentar", ["id": id.uuidString.lowercased()]) }

    public func consultar(_ ids: [UUID]) async throws -> [EstadoTrabajo] {
        guard !ids.isEmpty else { return [] }
        let r = try await llamar("consultar", ["ids": ids.map { $0.uuidString.lowercased() }])
        return (r["trabajos"] as? [[String: Any]] ?? []).compactMap(Self.estado)
    }
    private static func estado(_ t: [String: Any]) -> EstadoTrabajo? {
        guard let s = t["id"] as? String, let id = UUID(uuidString: s), let e = t["estado"] as? String else { return nil }
        return .init(id: id, estado: e, ids: t["ids_remotos"] as? [String] ?? [], enlace: t["enlace"] as? String, error: t["error"] as? String,
                     nota: t["nota"] as? String, intentos: t["intentos"] as? Int ?? 0, publicadoEl: fecha(t["publicado_el"]))
    }

    /// Todo lo que espera en la nube y lo que salió en los últimos 7 días, se haya programado o no desde esta app.
    public func listar() async throws -> [Trabajo] {
        let r = try await llamar("listar")
        return (r["trabajos"] as? [[String: Any]] ?? []).compactMap { t in
            guard let e = Self.estado(t), let m = (t["marca"] as? String).flatMap(Marca.init(rawValue:)), let f = Self.fecha(t["publicar_el"]),
                  let p = t["paquete"], let d = try? JSONSerialization.data(withJSONObject: p), let q = try? Almacen.decodificador().decode(Paquete.self, from: d) else { return nil }
            return .init(estado: e, marca: m, fecha: f, paquete: q)
        }
    }

    /// Trae a un archivo temporal una foto o un video que espera en la nube.
    public func bajar(_ objeto: String) async throws -> URL {
        guard let u = URL(string: try await direccionTemporal(objeto)) else { throw ErrorNave("La nube no devolvió la dirección.") }
        let (d, http) = try await transporte.enviar(URLRequest(url: u), archivo: nil)
        guard (200..<300).contains(http), !d.isEmpty else { throw ErrorNave("La nube no entregó el archivo.", reintentable: true) }
        let destino = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).\((objeto as NSString).pathExtension)")
        try d.write(to: destino)
        return destino
    }

    public func direccionTemporal(_ objeto: String) async throws -> String {
        guard let u = try await llamar("direccion", ["objeto": objeto])["url"] as? String else { throw ErrorNave("La nube no devolvió la dirección.", reintentable: true) }
        return u
    }

    public static func nuevaLlave() -> String {
        var b = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, b.count, &b)
        return Data(b).base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
}

/// Instagram toma la imagen desde un enlace temporal y privado de la nube.
public struct AlojaEnNube: AlojaImagen {
    let nube: Nube
    public init(nube: Nube) { self.nube = nube }
    public func direccion(de archivo: URL) async throws -> String { try await nube.direccionTemporal(nube.subir(archivo, mime: "image/jpeg")) }
}
