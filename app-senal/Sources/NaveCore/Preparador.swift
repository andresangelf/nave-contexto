import Foundation

/// Convierte las piezas de una publicación en archivos que cada red acepta.
public struct Preparador: Sendable {
    public var almacen: Almacen
    public init(almacen: Almacen) { self.almacen = almacen }

    /// El plan gratis de Supabase admite archivos de hasta 50 MB.
    public static let maximoNube: Int64 = 48_000_000

    public func archivos(_ p: Publicacion, red: Red, medios: [UUID: Medio], paraNube: Bool,
                         avance: @escaping @Sendable (String) async -> Void = { _ in }) async throws -> [Paquete.Archivo] {
        let e = Reglas.especificacion(red, p.tipo)
        var salida: [Paquete.Archivo] = []
        let carpeta = almacen.carpetaListos.appendingPathComponent(p.id.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)

        for (i, pieza) in p.piezas.enumerated() {
            guard let m = medios[pieza.medio] else { throw ErrorNave("Falta el archivo \(i + 1).") }
            let origen = almacen.ruta(m)
            guard FileManager.default.fileExists(atPath: origen.path) else { throw ErrorNave("No se encuentra «\(m.nombre)» en la biblioteca.") }
            var prop = p.proporcionEfectiva.valor
            // En un carrusel, Instagram recorta todo según la primera pieza: se iguala aquí para que no sorprenda.
            if p.tipo == .carrusel, prop == nil, let primera = p.piezas.first.flatMap({ medios[$0.medio] }) { prop = primera.proporcion }
            if red == .instagram, let r = e.proporciones, p.proporcionEfectiva != .historia {
                prop = min(max(prop ?? m.proporcion, r.lowerBound), r.upperBound)
            }
            let base = "\(red.rawValue)-\(i + 1)-\(UUID().uuidString.prefix(8))"
            let etiquetas = pieza.etiquetados.filter { !$0.usuario.isEmpty }.map { Paquete.Etiqueta(username: Paquete.usuario($0.usuario), x: $0.x, y: $0.y) }
            if m.clase == .imagen {
                let d = carpeta.appendingPathComponent("\(base).jpg")
                let peso = try Medios.prepararImagen(origen, proporcion: prop, encuadre: pieza.encuadre, pesoMaximo: e.pesoImagen, destino: d)
                salida.append(.init(clase: .imagen, ruta: d.path, peso: peso, alt: pieza.alt, etiquetas: red == .instagram ? etiquetas : []))
            } else {
                await avance(p.piezas.count > 1 ? "Convirtiendo el video \(i + 1)" : "Convirtiendo el video")
                let d = carpeta.appendingPathComponent("\(base).mp4")
                let tope = paraNube ? min(e.pesoVideo, Self.maximoNube) : e.pesoVideo
                let peso = try await Medios.prepararVideo(origen, medio: m, pieza: pieza, proporcion: prop, pesoMaximo: tope, destino: d)
                var a = Paquete.Archivo(clase: .video, ruta: d.path, peso: peso, etiquetas: red == .instagram ? etiquetas : [],
                                        portadaMs: Int(max(0, pieza.portada - pieza.inicio) * 1000))
                if let pm = pieza.portadaMedio.flatMap({ medios[$0] }), pm.clase == .imagen {
                    let c = carpeta.appendingPathComponent("\(base)-portada.jpg")
                    _ = try Medios.prepararImagen(almacen.ruta(pm), proporcion: prop ?? m.proporcion, encuadre: Encuadre(), pesoMaximo: 8_000_000, destino: c)
                    a.portada = c.path
                }
                salida.append(a)
            }
        }
        return salida
    }

    public func limpiar(_ id: UUID) { try? FileManager.default.removeItem(at: almacen.carpetaListos.appendingPathComponent(id.uuidString)) }
}
