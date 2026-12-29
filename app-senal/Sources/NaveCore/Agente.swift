import Foundation

/// El agente de la nube lee los mensajes nuevos de WhatsApp y propone respuestas. Desde la app nada se envía solo.
public struct AgenteRespuestas: Equatable, Sendable {
    public enum Modo: String, CaseIterable, Sendable { case apagado, sugerir, automatico
        public var nombre: String { ["apagado": "Apagado", "sugerir": "Sugerir", "automatico": "Automático"][rawValue]! }
    }
    public struct Tipo: Identifiable, Equatable, Sendable {
        public var comando: String, titulo: String
        public var soloPersona: Bool          // compromete disponibilidad, dinero o una reserva: nunca podrá salir sola
        public var id: String { comando }
        /// Los modos que se muestran. «Automático» está a la vista solo donde algún día podría usarse.
        public var modos: [Modo] { soloPersona ? [.apagado, .sugerir] : Modo.allCases }
    }
    public static let tipos: [Tipo] = [
        ("/salas", "Primer contacto", false), ("/precios", "Salas y precios", false), ("/incluye", "Qué incluye", false), ("/ubicacion", "Dirección y horario", false),
        ("/info", "Quiero más información", false), ("/espacio", "El café y el espacio", false), ("/todo", "Las cuatro opciones", false),
        ("/disponible", "Hay espacio", true), ("/ocupada", "No hay espacio", true), ("/confirmada", "Reserva lista", true), ("/pago", "Pago y factura", true),
        ("/recordatorio", "Antes de la reserva", true), ("/cancelada", "Cancelación", true), ("/evento", "Espacio para eventos", true),
    ].map { Tipo(comando: $0.0, titulo: $0.1, soloPersona: $0.2) }
    /// Falta confirmar los términos de WhatsApp sobre respuestas automáticas. La nube también las rechaza.
    public static let permitidos: Set<Modo> = [.apagado, .sugerir]

    public var encendido: Bool
    public var modos: [String: Modo]
    public init(encendido: Bool = false, modos: [String: Modo] = [:]) { self.encendido = encendido; self.modos = modos }
    public func modo(_ comando: String) -> Modo { modos[comando] ?? .apagado }
}

public struct Sugerencia: Identifiable, Equatable, Sendable {
    public enum Cierre: String, Sendable { case usada, editada, descartada }
    public var mensaje: String            // el mensaje de la persona que se contesta
    public var comando: String            // «/precios», o vacío si el agente escribió un borrador propio
    public var texto: String
    public var razon: String
    public var paraPersona: Bool          // el agente prefirió no proponer nada
    public var id: String { mensaje }
    public init(mensaje: String, comando: String = "", texto: String = "", razon: String = "", paraPersona: Bool = false) {
        self.mensaje = mensaje; self.comando = comando; self.texto = texto; self.razon = razon; self.paraPersona = paraPersona || texto.isEmpty
    }
}

extension Nube {
    private func agente(_ r: [String: Any]) throws -> AgenteRespuestas {
        guard let si = r["encendido"] as? Bool else { throw ErrorNave("La nube no entregó los ajustes de las respuestas sugeridas.", reintentable: true) }
        return .init(encendido: si, modos: (r["por_plantilla"] as? [String: Any] ?? [:]).compactMapValues { ($0 as? String).flatMap(AgenteRespuestas.Modo.init) })
    }
    public func agente() async throws -> AgenteRespuestas { try agente(await llamar("whatsapp_agente")) }
    /// Los tipos de respuesta que no se mencionan quedan como estaban.
    public func cambiarAgente(encendido: Bool?, modos: [String: AgenteRespuestas.Modo]) async throws -> AgenteRespuestas {
        var c: [String: Any] = [:]
        if let encendido { c["encendido"] = encendido }
        if !modos.isEmpty { c["por_plantilla"] = modos.mapValues(\.rawValue) }
        return try agente(await llamar("whatsapp_agente_cambiar", c))
    }
    public func sugerencias() async throws -> [Sugerencia] {
        (try await llamar("whatsapp_sugerencias")["sugerencias"] as? [[String: Any]] ?? []).compactMap { x in
            guard let m = x["mensaje_id"] as? String else { return nil }
            return .init(mensaje: m, comando: x["plantilla"] as? String ?? "", texto: x["texto"] as? String ?? "", razon: x["razon"] as? String ?? "", paraPersona: x["accion"] as? String != "sugerir")
        }
    }
    public func cerrarSugerencia(_ mensaje: String, _ e: Sugerencia.Cierre) async throws { try await llamar("whatsapp_cerrar_sugerencia", ["mensaje_id": mensaje, "estado": e.rawValue]) }
}
