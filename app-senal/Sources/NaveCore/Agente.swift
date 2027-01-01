import Foundation

/// El agente de la nube lee los mensajes nuevos de WhatsApp, Facebook e Instagram. Propone respuestas y, en conversaciones nuevas, envía solo la información fija que esté en automático.
public struct AgenteRespuestas: Equatable, Sendable {
    public enum Modo: String, CaseIterable, Sendable { case apagado, sugerir, automatico
        public var nombre: String { ["apagado": "Apagado", "sugerir": "Sugerir", "automatico": "Automático"][rawValue]! }
    }
    public struct Tipo: Identifiable, Equatable, Sendable {
        public var comando: String, titulo: String
        public var soloPersona: Bool          // compromete disponibilidad, dinero o una reserva: nunca sale sola
        public var id: String { comando }
        /// Los modos que se ofrecen. «Automático» existe solo para la información fija.
        public var modos: [Modo] { soloPersona ? [.apagado, .sugerir] : Modo.allCases }
    }
    public static let tipos: [Tipo] = [
        ("/salas", "Primer contacto", false), ("/precios", "Salas y precios", false), ("/incluye", "Qué incluye", false), ("/ubicacion", "Dirección y horario", false),
        ("/info", "Quiero más información", false), ("/espacio", "El café y el espacio", false), ("/todo", "Las cuatro opciones", false),
        ("/robot", "Pregunta si es un robot", false), ("/persona", "Pide hablar con una persona", false),
        ("/disponible", "Hay espacio", true), ("/ocupada", "No hay espacio", true), ("/confirmada", "Reserva lista", true), ("/pago", "Pago y factura", true),
        ("/recordatorio", "Antes de la reserva", true), ("/cancelada", "Cancelación", true), ("/evento", "Espacio para eventos", true), ("/cotizacion", "Estimado de cotización", true),
    ].map { Tipo(comando: $0.0, titulo: $0.1, soloPersona: $0.2) }
    /// La nube rechaza lo mismo que aquí: nada que comprometa una reserva o dinero puede quedar en automático.
    public static func permite(_ comando: String, _ m: Modo) -> Bool { tipos.first { $0.comando == comando }?.modos.contains(m) ?? false }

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

/// Quién lleva una conversación, según la nube. Aquí no viajan nombres, teléfonos ni mensajes.
public struct Atencion: Equatable, Sendable {
    public struct Reserva: Equatable, Sendable {
        public var hecha: Bool            // si no, está cancelada
        public var sala: String?, inicio: Date, fin: Date?
        public init(hecha: Bool = true, sala: String? = nil, inicio: Date, fin: Date? = nil) { self.hecha = hecha; self.sala = sala; self.inicio = inicio; self.fin = fin }
    }
    /// Por qué la lleva una persona.
    public enum Motivo: String, Sendable { case escalo, respondio = "respondio_persona", anterior, excluida }
    public var ia: Bool                   // el próximo mensaje de esta persona podría contestarse solo
    public var motivo: Motivo?
    public var escalo: Date?              // la IA la pasó a una persona y nadie ha respondido
    public var razon: String
    public var envios: Set<UUID>          // lo que la IA envió sola
    public var mensajes: Set<String>      // lo mismo en Facebook e Instagram, que se leen directo de Meta y no traen el envío
    public var reserva: Reserva?
    public var devuelta: Date?            // cuándo se la devolvieron a la IA; solo contesta lo que llegue después
    public init(ia: Bool, motivo: Motivo? = nil, escalo: Date? = nil, razon: String = "", envios: Set<UUID> = [], mensajes: Set<String> = [], reserva: Reserva? = nil, devuelta: Date? = nil) {
        self.mensajes = mensajes; self.devuelta = devuelta; self.ia = ia; self.motivo = motivo; self.escalo = escalo; self.razon = razon; self.envios = envios; self.reserva = reserva
    }
}

/// Un mensaje que se anuló en Facebook o Instagram. La nube solo dice cuál era y de quién: el contenido ya no está.
public struct Anulado: Hashable, Sendable {
    public var canal: Canal, contacto: String, id: String
    public init(canal: Canal, contacto: String, id: String) { self.canal = canal; self.contacto = contacto; self.id = id }
}

/// A quién le toca en una conversación.
public enum Turno: Equatable, Sendable {
    case escalada(Date, String)           // la IA la pasó a una persona y nadie ha respondido
    case respondiendo                     // la IA está por contestar el último mensaje
    case pendiente                        // falta que responda una persona
    case ia                               // la lleva la IA y está al día
    case persona                          // al día, sin la IA
}

extension Nube {
    /// Si la IA contesta sola en este momento, en qué canales la nube sabe devolverle conversaciones, quién lleva cada una por canal y persona, y qué mensajes se anularon.
    public func atenciones() async throws -> (activa: Bool, devolver: Set<Canal>, conversaciones: [String: Atencion], anulados: [Anulado]) {
        let r = try await llamar("whatsapp_conversaciones"); var a: [String: Atencion] = [:]
        for x in r["conversaciones"] as? [[String: Any]] ?? [] {
            guard let c = x["contacto"] as? String, let quien = x["lleva"] as? String else { continue }
            var v = Atencion(ia: quien == "ia", motivo: (x["motivo"] as? String).flatMap(Atencion.Motivo.init), escalo: Self.fecha(x["escalo"]), razon: x["razon"] as? String ?? "",
                             envios: Set((x["envios"] as? [String] ?? []).compactMap(UUID.init)), mensajes: Set(x["mensajes_ia"] as? [String] ?? []), devuelta: Self.fecha(x["reactivada"]))
            if let y = x["reserva"] as? [String: Any], let e = y["estado"] as? String, ["confirmada", "cancelada"].contains(e), let i = Self.fecha(y["inicio"]) { v.reserva = .init(hecha: e == "confirmada", sala: y["sala"] as? String, inicio: i, fin: Self.fecha(y["fin"])) }
            // Una nube sin actualizar no dice el canal: entonces todo lo que entrega es de WhatsApp.
            a["\(x["canal"] as? String ?? "whatsapp"):\(c)"] = v
        }
        let sabe: Set<Canal> = r["reactivable"] as? Bool != true ? [] : (r["reactivable_redes"] as? Bool == true ? Set(Canal.allCases) : [.whatsapp])
        let anulados: [Anulado] = (r["anulados"] as? [[String: Any]] ?? []).compactMap { x in
            guard let k = (x["canal"] as? String).flatMap(Canal.init), let c = x["contacto"] as? String, let id = x["id"] as? String else { return nil }
            return Anulado(canal: k, contacto: c, id: id)
        }
        return (r["activo"] as? Bool ?? false, sabe, a, anulados)
    }
    /// Le devuelve la conversación a la IA, o la deja como estaba. Entrega la hora desde la que la IA contesta.
    public func devolverIA(_ m: Marca, _ canal: Canal, contacto: String, _ si: Bool) async throws -> Date? {
        let r = try await llamar("whatsapp_reactivar_ia", ["marca": m.rawValue, "canal": canal.rawValue, "contacto": contacto, "activa": si])
        if si, Self.fecha(r["desde"]) == nil { throw ErrorNave("La nube no confirmó el cambio.", reintentable: true) }
        return Self.fecha(r["desde"])
    }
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
