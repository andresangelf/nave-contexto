// La pieza que guarda las claves de NAVE Señal en el Llavero.
//
// macOS autoriza a cada programa por su huella exacta. La app cambia con cada versión, y por eso volvía a pedir la contraseña.
// Esta pieza se compila una sola vez y se copia igual en todas las versiones: su huella no cambia y macOS no vuelve a preguntar.
// Solo le responde a una app firmada con el certificado de NAVE Señal de esta Mac. Si se cambia este archivo, hay que autorizar todo otra vez.
import Foundation
import Security

@objc(NaveLlaves) protocol NaveLlaves {
    func leer(_ clave: String, ensayo: Bool, _ r: @escaping (Int32, String?) -> Void)
    func guardar(_ clave: String, _ valor: String, ensayo: Bool, _ r: @escaping (Int32) -> Void)
    func borrar(_ clave: String, ensayo: Bool, _ r: @escaping (Int32) -> Void)
}

final class Pieza: NSObject, NaveLlaves, NSXPCListenerDelegate {
    private func base(_ c: String, _ ensayo: Bool) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.nave.senal.llaves" + (ensayo ? ".ensayo" : ""), kSecAttrAccount as String: c]
    }
    func leer(_ c: String, ensayo: Bool, _ r: @escaping (Int32, String?) -> Void) {
        var q = base(c, ensayo); q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
        var x: AnyObject?; let s = SecItemCopyMatching(q as CFDictionary, &x)
        r(s, (x as? Data).flatMap { String(data: $0, encoding: .utf8) })
    }
    func guardar(_ c: String, _ v: String, ensayo: Bool, _ r: @escaping (Int32) -> Void) {
        let d = Data(v.utf8); var s = SecItemUpdate(base(c, ensayo) as CFDictionary, [kSecValueData as String: d] as CFDictionary)
        if s == errSecItemNotFound { var q = base(c, ensayo); q[kSecValueData as String] = d; q[kSecAttrLabel as String] = "NAVE Señal"; s = SecItemAdd(q as CFDictionary, nil) }
        r(s)
    }
    func borrar(_ c: String, ensayo: Bool, _ r: @escaping (Int32) -> Void) { r(SecItemDelete(base(c, ensayo) as CFDictionary)) }

    func listener(_ l: NSXPCListener, shouldAcceptNewConnection n: NSXPCConnection) -> Bool {
        n.setCodeSigningRequirement("identifier \"com.nave.senal\" and certificate leaf = H\"HUELLA\"")
        n.exportedInterface = NSXPCInterface(with: NaveLlaves.self); n.exportedObject = self; n.resume(); return true
    }
}
let pieza = Pieza(), puerta = NSXPCListener.service()
puerta.delegate = pieza; puerta.resume()
