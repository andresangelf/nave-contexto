#if os(macOS)
import Foundation
import Security

/// Lo que sabe hacer la pieza fija de las claves. Es igual al de `herramientas/llaves/pieza.swift`, que no se vuelve a compilar.
@objc(NaveLlaves) protocol NaveLlaves {
    func leer(_ clave: String, ensayo: Bool, _ r: @escaping (Int32, String?) -> Void)
    func guardar(_ clave: String, _ valor: String, ensayo: Bool, _ r: @escaping (Int32) -> Void)
    func borrar(_ clave: String, ensayo: Bool, _ r: @escaping (Int32) -> Void)
}

/// Las claves en el Llavero, a través de una pieza que no cambia entre versiones, para que macOS no vuelva a pedir la contraseña.
/// Lo que guardaron las versiones anteriores se pasa a la pieza la primera vez. Es la última vez que macOS pregunta.
public final class LlaveroFijo: CajaSegura, @unchecked Sendable {
    public static let conocidas = ["nube.llave", "meta.cafe", "meta.systems", "meta.usuario", "meta.secreto", "meta.sistema"]
    /// macOS no deja borrar una clave que guardó otra versión. Esta marca dice que ya no cuenta, para que no reaparezca.
    private static let borrada = "-borrada-"
    private enum Caso { case valor(String), nada, fallo }
    private let anterior: Llavero, ensayo: Bool, candado = NSRecursiveLock()
    private var memoria: [String: String?] = [:]

    /// Es nulo si la app se armó sin la pieza, como al compilar para probar.
    public init?(ensayo: Bool = false) {
        guard FileManager.default.fileExists(atPath: Bundle.main.bundlePath + "/Contents/XPCServices/com.nave.senal.llaves.xpc") else { return nil }
        self.ensayo = ensayo; anterior = Llavero(servicio: "com.nave.senal" + (ensayo ? ".ensayo" : ""))
    }
    /// Pasa todas las claves de una vez, al abrir. Así las preguntas de macOS salen juntas y no a mitad del trabajo.
    public func preparar() { for c in Self.conocidas { _ = leer(c) } }

    public func leer(_ c: String) -> String? {
        candado.withLock {
            if let m = memoria[c] { return m }
            switch pedir(c) {
            case .valor(let v): let v = v == Self.borrada ? nil : v; memoria[c] = .some(v); return v
            case .nada:
                guard anterior.existe(c) else { memoria[c] = .some(nil); return nil }
                // Si la persona no da permiso, no se le insiste hasta la próxima vez que abra la app.
                let v = anterior.leer(c); memoria[c] = .some(v)
                if let v { _ = poner(c, v) }
                return v
            // Sin la pieza, la app sigue funcionando como antes.
            case .fallo: let v = anterior.leer(c); memoria[c] = .some(v); return v
            }
        }
    }
    public func guardar(_ c: String, _ v: String) throws {
        try candado.withLock {
            let s = poner(c, v); guard s == errSecSuccess else { throw ErrorNave("El Llavero no guardó el dato (código \(s)).") }
            memoria[c] = .some(v)
        }
    }
    public func borrar(_ c: String) {
        candado.withLock {
            anterior.borrar(c); memoria[c] = .some(nil)
            if anterior.existe(c) { _ = poner(c, Self.borrada) } else { hablar { $0.borrar(c, ensayo: self.ensayo) { _ in } } }
        }
    }

    private func pedir(_ c: String) -> Caso {
        var r = Caso.fallo
        hablar { $0.leer(c, ensayo: self.ensayo) { s, v in r = s == errSecItemNotFound ? .nada : (v.map(Caso.valor) ?? .fallo) } }
        return r
    }
    /// Guarda y vuelve a leer, para no dar por guardado algo que no quedó.
    private func poner(_ c: String, _ v: String) -> OSStatus {
        var s: OSStatus = errSecNotAvailable
        hablar { $0.guardar(c, v, ensayo: self.ensayo) { s = $0 } }
        guard s == errSecSuccess else { return s }
        if case .valor(v) = pedir(c) { return errSecSuccess }
        return errSecDecode
    }
    /// Espera la respuesta. Si la pieza no contesta, no se llama a nada y queda el valor de fallo.
    private func hablar(_ f: (NaveLlaves) -> Void) {
        let n = NSXPCConnection(serviceName: "com.nave.senal.llaves"); n.remoteObjectInterface = NSXPCInterface(with: NaveLlaves.self); n.resume()
        defer { n.invalidate() }
        guard let p = n.synchronousRemoteObjectProxyWithErrorHandler({ _ in }) as? NaveLlaves else { return }
        f(p)
    }
}
#endif
