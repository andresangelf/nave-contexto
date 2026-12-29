import Foundation
import Security

/// Guarda todo en `~/Library/Application Support/NAVE Señal`.
public final class Almacen: @unchecked Sendable {
    public let raiz: URL
    public var carpetaMedios: URL { raiz.appendingPathComponent("Medios", isDirectory: true) }
    public var carpetaListos: URL { raiz.appendingPathComponent("Listos", isDirectory: true) }
    public var carpetaRespaldos: URL { raiz.appendingPathComponent("Respaldos", isDirectory: true) }
    private var archivo: URL { raiz.appendingPathComponent("datos.json") }
    private let cola = DispatchQueue(label: "nave.almacen")

    public static var habitual: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("NAVE Señal", isDirectory: true)
    }
    public init(raiz: URL = Almacen.habitual) throws {
        self.raiz = raiz
        for c in [raiz, raiz.appendingPathComponent("Medios"), raiz.appendingPathComponent("Listos"), raiz.appendingPathComponent("Respaldos")] {
            try FileManager.default.createDirectory(at: c, withIntermediateDirectories: true)
        }
    }

    public static func codificador(bonito: Bool = false) -> JSONEncoder {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        if bonito { e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes] }
        return e
    }
    public static func decodificador() -> JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }

    /// Lee los datos. Si el archivo está dañado, lo aparta y usa el respaldo más reciente.
    public func leer() -> (datos: Datos?, aviso: String?) {
        guard let d = try? Data(contentsOf: archivo) else { return (nil, nil) }
        if let x = try? Self.decodificador().decode(Datos.self, from: d) { return (x, nil) }
        let dañado = raiz.appendingPathComponent("datos-dañado-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.copyItem(at: archivo, to: dañado)
        for r in respaldos() {
            if let b = try? Data(contentsOf: r), let x = try? Self.decodificador().decode(Datos.self, from: b) {
                return (x, "El archivo de datos estaba dañado. Se recuperó el respaldo del \(r.deletingPathExtension().lastPathComponent).")
            }
        }
        return (nil, "El archivo de datos estaba dañado y no había respaldo. Se guardó una copia para revisarla.")
    }

    public func guardar(_ d: Datos) {
        cola.async { [archivo, carpetaRespaldos] in
            guard let b = try? Self.codificador().encode(d) else { return }
            try? b.write(to: archivo, options: .atomic)
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
            let hoy = carpetaRespaldos.appendingPathComponent("\(f.string(from: Date())).json")
            if !FileManager.default.fileExists(atPath: hoy.path) {
                try? b.write(to: hoy, options: .atomic)
                for viejo in self.respaldos().dropFirst(14) { try? FileManager.default.removeItem(at: viejo) }
            }
        }
    }
    public func esperarEscritura() { cola.sync {} }

    public func respaldos() -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: carpetaRespaldos, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    public func ruta(_ m: Medio) -> URL { carpetaMedios.appendingPathComponent(m.archivo) }

    /// Copia el archivo a la biblioteca. En discos APFS no ocupa espacio extra.
    public func importar(_ u: URL, marca: Marca?) async throws -> Medio {
        guard Medios.admite(u) else { throw ErrorNave("«\(u.lastPathComponent)» no es una foto ni un video compatible.") }
        let destino = carpetaMedios.appendingPathComponent("\(UUID().uuidString).\(u.pathExtension.lowercased())")
        try FileManager.default.copyItem(at: u, to: destino)
        do {
            var m = try await Medios.inspeccionar(destino, archivo: destino.lastPathComponent, marca: marca)
            m.nombre = u.deletingPathExtension().lastPathComponent
            return m
        } catch { try? FileManager.default.removeItem(at: destino); throw error }
    }

    public func espacioUsado() -> Int64 {
        let e = FileManager.default.enumerator(at: carpetaMedios, includingPropertiesForKeys: [.fileSizeKey])
        var t: Int64 = 0
        while let u = e?.nextObject() as? URL { t += Int64((try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
        return t
    }
}

// MARK: - Llavero

public protocol CajaSegura: Sendable {
    func leer(_ clave: String) -> String?
    func guardar(_ clave: String, _ valor: String) throws
    func borrar(_ clave: String)
}

/// Los permisos de Meta y la llave de la nube viven en el Llavero de macOS, nunca en archivos.
public struct Llavero: CajaSegura {
    let servicio: String
    public init(servicio: String = "com.nave.senal") { self.servicio = servicio }
    private func base(_ c: String) -> [String: Any] { [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: servicio, kSecAttrAccount as String: c] }
    public func leer(_ c: String) -> String? {
        var q = base(c); q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
        var r: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &r) == errSecSuccess, let d = r as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    /// Mira si hay algo guardado, sin leerlo. Esto no pide permiso.
    func existe(_ c: String) -> Bool { SecItemCopyMatching(base(c) as CFDictionary, nil) == errSecSuccess }
    public func guardar(_ c: String, _ v: String) throws {
        let d = Data(v.utf8)
        var s = SecItemUpdate(base(c) as CFDictionary, [kSecValueData as String: d] as CFDictionary)
        if s == errSecItemNotFound {
            var q = base(c); q[kSecValueData as String] = d; q[kSecAttrLabel as String] = "NAVE Señal"
            s = SecItemAdd(q as CFDictionary, nil)
        }
        guard s == errSecSuccess else { throw ErrorNave("El Llavero no guardó el dato (código \(s)).") }
    }
    public func borrar(_ c: String) { SecItemDelete(base(c) as CFDictionary) }
}

public final class CajaEnMemoria: CajaSegura, @unchecked Sendable {
    private var d: [String: String] = [:]; private let l = NSLock()
    public init() {}
    public func leer(_ c: String) -> String? { l.withLock { d[c] } }
    public func guardar(_ c: String, _ v: String) throws { l.withLock { d[c] = v } }
    public func borrar(_ c: String) { l.withLock { d[c] = nil } }
}
