import Foundation
import Observation

/// Reúne los mensajes de los tres canales. Las conversaciones viven en un archivo propio de esta Mac y no entran en los respaldos.
@MainActor @Observable
public final class Buzon {
    /// Días que se guarda un mensaje. La política de privacidad de NAVE promete este plazo; la nube usa el mismo.
    public static let conservar = 180
    struct Archivo: Codable { var conversaciones: [Conversacion] = []; var cursor: Date?; var vistos: [String] = []; var borradas: [String: Date]?; var anulados: [String]? }

    public private(set) var conversaciones: [Conversacion] = []
    public private(set) var problemas: [Canal: String] = [:]          // por qué un canal no se está leyendo
    public private(set) var revisado: [Canal: Date] = [:]
    public private(set) var trayendo = false
    /// Marcas cuyo Instagram respondió sin error y sin ninguna conversación, y si el negocio está verificado cuando se pudo saber.
    public private(set) var instagramVacio: [Marca: Bool?] = [:]
    @ObservationIgnored private var consultaNegocio: [Marca: Date] = [:]
    public private(set) var situacion: SituacionWhatsApp?
    /// Marcas cuyo WhatsApp desconectó Meta, y desde cuándo si se sabe.
    public private(set) var cortes: [Marca: ConexionWhatsApp] = [:]
    @ObservationIgnored private var proximaConexion = Date.distantPast
    public var borradores: [String: String] = [:] {
        // Al vaciar la caja, la sugerencia que se había puesto ahí vuelve a ofrecerse.
        didSet { for k in enCaja.keys where (borradores[k] ?? "").isEmpty && !(oldValue[k] ?? "").isEmpty { enCaja[k] = nil } }
    }
    /// Fotos que acompañan al borrador, ya preparadas. Viven en una carpeta temporal.
    public var imagenes: [String: [URL]] = [:]

    /// Ajustes del agente de respuestas. Es nulo mientras la nube no contesta.
    public private(set) var agente: AgenteRespuestas?
    public private(set) var problemaAgente: String?
    public private(set) var sugerencias: [Sugerencia] = []           // solo en memoria: la nube las guarda
    /// La sugerencia que está en cada caja, con el texto tal como se puso.
    public private(set) var enCaja: [String: EnCaja] = [:]
    public struct EnCaja: Equatable, Sendable { public var sugerencia: Sugerencia, texto: String }
    /// Quién lleva cada conversación, por canal y persona. Vacío mientras la nube no lo diga: la app no supone nada.
    public private(set) var atenciones: [String: Atencion] = [:]
    /// Si la IA contesta sola en este momento. Nulo mientras no se sepa.
    public private(set) var iaActiva: Bool?
    /// Los canales en los que la nube sabe devolverle una conversación a la IA.
    public private(set) var sabeDevolver: Set<Canal> = []
    /// Se pidió leer todo a mano y todavía no termina.
    public private(set) var sincronizando = false
    public private(set) var devolviendo: Set<String> = []
    @ObservationIgnored private var cambiosIA = 0                     // una lectura que empezó antes de un cambio no lo pisa
    @ObservationIgnored private var proximasAtenciones = Date.distantPast
    @ObservationIgnored private var atencionesLeidas = Date.distantPast
    @ObservationIgnored private var cerradas: Set<String> = []
    @ObservationIgnored private var porCerrar: [String: Sugerencia.Cierre] = [:]
    @ObservationIgnored private var proximasReglas = Date.distantPast
    @ObservationIgnored private var proximasSugerencias = Date.distantPast
    @ObservationIgnored private var cambiosAgente: (encendido: Bool?, modos: [String: AgenteRespuestas.Modo]) = (nil, [:])
    @ObservationIgnored private var cambiandoAgente = false

    /// La pantalla de mensajes está a la vista: se revisa más seguido.
    @ObservationIgnored public var atento = false
    @ObservationIgnored public var abierta: String?
    @ObservationIgnored public var avisar: (String, String, String) -> Void = { _, _, _ in }
    @ObservationIgnored private unowned let central: Central
    @ObservationIgnored private var cursor: Date?
    @ObservationIgnored private var vistos: Set<String> = []          // canal y marca que ya hicieron su primera lectura
    @ObservationIgnored private var proximo: [Canal: Date] = [:]
    @ObservationIgnored private var borradas: [String: Date] = [:]    // no se vuelven a descargar salvo que la persona escriba otra vez
    @ObservationIgnored private var anulados: Set<String> = []        // lo que se anuló en Facebook o Instagram, para no volver a mostrarlo
    @ObservationIgnored private var porDepurar: Set<String> = []      // conversaciones con un anulado que no se encontró por su identificador
    @ObservationIgnored private var sinArchivo: Set<String> = []      // la nube tampoco tiene su archivo
    @ObservationIgnored private let archivo: URL
    @ObservationIgnored private let cola = DispatchQueue(label: "nave.buzon")

    init(_ c: Central) {
        central = c; archivo = c.almacen.raiz.appendingPathComponent("mensajes.json")
        if let d = try? Data(contentsOf: archivo), let a = try? Almacen.decodificador().decode(Archivo.self, from: d) {
            conversaciones = a.conversaciones; cursor = a.cursor; vistos = Set(a.vistos); borradas = a.borradas ?? [:]; anulados = Set(a.anulados ?? []); olvidarViejos()
            // Un envío que quedó a medias al cerrar la app no se da por hecho.
            for i in conversaciones.indices { for j in conversaciones[i].mensajes.indices where conversaciones[i].mensajes[j].estado == .enviando {
                conversaciones[i].mensajes[j].estado = .fallido; conversaciones[i].mensajes[j].error = "La app se cerró antes de confirmar. Revisa si llegó antes de repetirlo."
            } }
        }
    }

    /// Nada se conserva más de 180 días, igual que en la nube.
    private func olvidarViejos() {
        let limite = central.ahora().addingTimeInterval(-Double(Self.conservar) * 86400)
        guard conversaciones.contains(where: { ($0.mensajes.first?.fecha ?? $0.actualizada) < limite }) else { return }
        for i in conversaciones.indices { conversaciones[i].mensajes.removeAll { $0.fecha < limite } }
        conversaciones.removeAll { $0.mensajes.isEmpty }
    }
    private func guardar() {
        olvidarViejos()
        let a = Archivo(conversaciones: conversaciones, cursor: cursor, vistos: vistos.sorted(), borradas: borradas, anulados: anulados.sorted()), u = archivo
        cola.async {
            guard let d = try? Almacen.codificador().encode(a) else { return }
            try? d.write(to: u, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: u.path)
        }
    }
    public func esperarEscritura() { cola.sync {} }

    // MARK: Lectura

    public func de(_ m: Marca) -> [Conversacion] { conversaciones.filter { $0.marca == m && !$0.mensajes.isEmpty }.sorted { $0.actualizada > $1.actualizada } }
    public func conversacion(_ id: String?) -> Conversacion? { id.flatMap { i in conversaciones.first { $0.id == i } } }
    public func sinLeer(_ m: Marca) -> Int { conversaciones.filter { $0.marca == m && !$0.archivada && $0.sinLeer > 0 }.count }

    private func editar(_ id: String, _ f: (inout Conversacion) -> Void) {
        guard let i = conversaciones.firstIndex(where: { $0.id == id }) else { return }
        var c = conversaciones[i]; f(&c); conversaciones[i] = c; guardar()
    }
    public func marcarLeida(_ id: String) { editar(id) { $0.leidaHasta = max($0.ultimoDelCliente ?? .distantPast, $0.leidaHasta) } }
    public func marcarSinLeer(_ id: String) { editar(id) { c in if let u = c.ultimoDelCliente { c.leidaHasta = u.addingTimeInterval(-0.001) } } }
    public func archivar(_ id: String, _ si: Bool) { editar(id) { $0.archivada = si }; if si { marcarLeida(id) } }

    /// Qué canales tiene conectados una marca.
    public func canales(_ m: Marca) -> [Canal] {
        var r: [Canal] = []
        if central.datos.whatsapp[m.rawValue] != nil, central.nubeActiva { r.append(.whatsapp) }
        if let c = central.cuenta(m) { r.append(.facebook); if c.instagramID != nil { r.append(.instagram) } }
        return r
    }

    /// Borra a una persona de esta Mac y, si escribió por WhatsApp, también de la nube. En Meta y en el celular no cambia nada.
    @discardableResult
    public func borrar(_ id: String) async -> Bool {
        guard let c = conversacion(id) else { return false }
        if c.canal == .whatsapp, central.datos.whatsapp[c.marca.rawValue] != nil {
            do { try await central.nube().borrarWhatsApp(c.marca, contacto: c.remoto) } catch { central.decir("No se borró de la nube: \(ErrorNave.de(error).mensaje)", error: true); return false }
        } else if c.canal != .whatsapp { borradas[id] = max(c.actualizada, c.revisada ?? .distantPast) }
        conversaciones.removeAll { $0.id == id }; borradores[id] = nil; guardar()
        central.decir(c.canal == .whatsapp ? "La conversación se borró de esta Mac y de la nube." : "La conversación se borró de esta Mac."); return true
    }

    /// Después de renovar un permiso se lee enseguida, sin esperar el próximo turno.
    func revisarPronto() { for k in [Canal.facebook, .instagram] { proximo[k] = nil; problemas[k] = nil } }
    /// La marca cambió de página: las conversaciones de la anterior ya no se pueden responder desde aquí.
    func olvidarRedes(_ m: Marca) {
        for c in conversaciones where c.marca == m && c.canal != .whatsapp { borradores[c.id] = nil }
        conversaciones.removeAll { $0.marca == m && $0.canal != .whatsapp }
        instagramVacio[m] = nil; consultaNegocio[m] = nil
        for k in [Canal.facebook, .instagram] { vistos.remove("\(k.rawValue).\(m.rawValue)") }
        revisarPronto(); guardar()
    }

    // MARK: Traer

    /// Lo llama el reloj de la app. Cada canal lleva su propio ritmo y un error en uno no detiene a los demás.
    public func latido(forzar: Bool = false) async {
        guard !trayendo else { return }
        trayendo = true; defer { trayendo = false }
        let t = central.ahora()
        for canal in Canal.allCases {
            if !forzar, let p = proximo[canal], p > t { continue }
            let marcas = Marca.allCases.filter { canales($0).contains(canal) }
            guard !marcas.isEmpty else { problemas[canal] = nil; continue }
            do {
                if canal == .whatsapp { try await traerWhatsApp() } else { for m in marcas { try await traer(canal, m) } }
                problemas[canal] = nil; revisado[canal] = central.ahora()
                proximo[canal] = t.addingTimeInterval(canal == .whatsapp ? (atento ? 4 : 14) : (atento ? 30 : 120))
            } catch {
                let e = ErrorNave.de(error); problemas[canal] = e.mensaje
                proximo[canal] = t.addingTimeInterval(e.reconectar ? 900 : (e.reintentable ? 300 : 600))
            }
        }
        await traerSugerencias(forzar)
        await traerAtenciones(forzar)
        if forzar || proximaConexion <= t { await revisarConexion() }
    }

    /// Lee todo en este momento, sin esperar el turno de cada canal, y dice qué encontró.
    public func sincronizar() async {
        guard !sincronizando else { return }
        sincronizando = true; defer { sincronizando = false }
        while trayendo { guard (try? await Task.sleep(for: .milliseconds(80))) != nil else { return } }      // deja terminar la lectura en curso
        let antes = Set(conversaciones.flatMap { $0.mensajes.map(\.id) })
        await latido(forzar: true)
        let n = conversaciones.reduce(0) { $0 + $1.mensajes.filter { !$0.mio && !antes.contains($0.id) }.count }
        let nuevos = n == 0 ? "No hay mensajes nuevos." : (n == 1 ? "Llegó un mensaje nuevo." : "Llegaron \(n) mensajes nuevos.")
        let fallan = Canal.allCases.filter { problemas[$0] != nil }.map(\.nombre)
        if fallan.isEmpty { central.decir(n == 0 ? "Todo está al día. \(nuevos)" : nuevos) }
        else { central.decir("No se pudo leer \(fallan.formatted(.list(type: .and).locale(Locale(identifier: "es")))).\(n == 0 ? "" : " \(nuevos)")", error: true) }
    }

    /// Le pregunta a Meta, por medio de la nube, si los números siguen conectados. Avisa una vez por corte.
    public func revisarConexion() async {
        for m in Marca.allCases {
            guard canales(m).contains(.whatsapp) else { cortes[m] = nil; continue }
            // Sin respuesta clara no se cambia lo que ya se sabía.
            guard let x = try? await central.nube().conexionWhatsApp(m), let si = x.conectado else { continue }
            if si { if cortes.removeValue(forKey: m) != nil { central.decir("WhatsApp de \(m.nombre) está conectado otra vez.") }; continue }
            let nuevo = cortes[m] == nil; cortes[m] = x
            if nuevo { avisar("WhatsApp de \(m.nombre) se desconectó", "Los mensajes nuevos llegan solo al celular. Abre NAVE Señal para ver cómo reconectarlo.", "whatsapp") }
        }
        proximaConexion = central.ahora().addingTimeInterval(cortes.isEmpty ? 300 : 60)
    }

    private func mensajero(_ m: Marca) throws -> MensajeroMeta {
        guard let c = central.cuenta(m), let t = central.caja.leer("meta.\(m.rawValue)") else { throw ErrorNave("\(m.nombre) no tiene cuenta conectada.", reconectar: true) }
        return MensajeroMeta(graph: central.hacerGraph(t, central.preferencias.versionAPI), cuenta: c)
    }

    private func traer(_ canal: Canal, _ m: Marca) async throws {
        let x = try mensajero(m), clave = "\(canal.rawValue).\(m.rawValue)", primera = !vistos.contains(clave)
        let fichas = try await x.recientes(canal)
        var quedan = false, n = 0
        for f in fichas {
            let id = "\(canal.rawValue):\(f.id)", ya = conversacion(id)
            if let r = ya?.revisada ?? borradas[id], r >= f.actualizada { continue }
            // La primera vez se descargan de a pocas para no pasar del ritmo que permite Meta.
            if n == 12 { quedan = true; break }
            n += 1
            var ms = try await x.mensajes(f.id)
            if let b = borradas[id] { ms.removeAll { $0.fecha <= b } }
            await completar(&ms, ya)
            var c = ya ?? Conversacion(canal: canal, marca: m, remoto: f.id, persona: f.persona, nombre: f.nombre, usuario: f.usuario, actualizada: f.actualizada)
            c.nombre = f.nombre; c.usuario = f.usuario ?? c.usuario; c.persona = f.persona
            if porDepurar.remove(id) != nil { depurar(&c, ms) }
            incorporar(&c, ms, primera: primera && ya == nil, pendientes: f.pendientes)
            c.revisada = f.actualizada
            guardarConversacion(c)
        }
        if !quedan { vistos.insert(clave) }
        if canal == .instagram { await explicarInstagram(m, x, vacio: fichas.isEmpty) }
        guardar()
    }

    /// Instagram dice que las notas de voz no están admitidas, pero el archivo sí llegó en el aviso. Se pide a la nube.
    private func completar(_ ms: inout [Mensaje], _ ya: Conversacion?) async {
        func falta(_ m: Mensaje) -> Bool { !m.mio && m.adjuntos.count == 1 && m.adjuntos[0].clase == .otro }
        for i in ms.indices where falta(ms[i]) { if let v = ya?.mensajes.first(where: { $0.id == ms[i].id }), v.adjuntos.first?.clase != .otro { ms[i].adjuntos = v.adjuntos } }
        let ids = ms.filter { m in falta(m) && !sinArchivo.contains(m.id) }.map(\.id)
        guard !ids.isEmpty, central.nubeActiva, let r = try? await central.nube().mediosRedes(ids) else { return }
        for i in ms.indices where falta(ms[i]) { if let a = r[ms[i].id] { ms[i].adjuntos = a } else if central.ahora().timeIntervalSince(ms[i].fecha) > 300 { sinArchivo.insert(ms[i].id) } }      // uno recién llegado puede venir en camino
    }

    /// Meta no avisa cuando retiene los mensajes de Instagram: entrega la lista vacía. Se consulta el negocio una vez por hora para decir qué falta.
    private func explicarInstagram(_ m: Marca, _ x: MensajeroMeta, vacio: Bool) async {
        guard vacio, !conversaciones.contains(where: { $0.canal == .instagram && $0.marca == m }) else { instagramVacio[m] = nil; consultaNegocio[m] = nil; return }
        if instagramVacio[m] != nil, let u = consultaNegocio[m], central.ahora().timeIntervalSince(u) < 3600 { return }
        let v = try? await x.negocioVerificado()
        instagramVacio.updateValue(v ?? nil, forKey: m); consultaNegocio[m] = central.ahora()
    }
    /// Por qué Instagram aparece sin conversaciones. Es nulo cuando no hay nada que explicar.
    public func motivoInstagram(_ m: Marca) -> String? {
        guard canales(m).contains(.instagram), let v = instagramVacio[m] else { return nil }
        let falta = v == true ? "El negocio ya está verificado. Lo más probable es que falte la aprobación de Meta para leer los mensajes de Instagram."
            : "Lo más probable es que falten dos pasos en Meta: verificar el negocio y aprobar el acceso a los mensajes de Instagram."
        return "Instagram está conectado y Meta responde sin error, pero no entrega ninguna conversación. \(falta) Mientras tanto, responde desde la app de Instagram."
    }

    private func traerWhatsApp() async throws {
        let n = try central.nube(); var vueltas = 0
        while true {
            let primera = cursor == nil, r = try await n.avisosWhatsApp(desde: cursor)
            for (_, g) in Dictionary(grouping: r.avisos, by: { "\($0.marca.rawValue)/\($0.contacto)" }) {
                let a = g[0], id = "whatsapp:\(a.contacto)", ya = conversacion(id)
                let tel = g.lazy.compactMap(\.telefono).last, nom = g.lazy.compactMap(\.nombre).last
                var c = ya ?? Conversacion(canal: .whatsapp, marca: a.marca, remoto: a.contacto, persona: a.contacto, nombre: nom ?? tel.map { "+\($0)" } ?? "Sin nombre", usuario: nil, actualizada: a.mensaje.fecha)
                if let nom { c.nombre = nom }; if let tel { c.usuario = "+\(tel)" }
                // El mensaje local se reemplaza por el que ya tiene identificador de WhatsApp.
                for x in g { if let e = x.envio { c.mensajes.removeAll { $0.id == "local:\(e.uuidString)" || ($0.id == "local:\(e.uuidString.lowercased())" && $0.id != x.mensaje.id) } } }
                incorporar(&c, g.map(\.mensaje), primera: primera && ya == nil, pendientes: nil)
                guardarConversacion(c)
            }
            if let h = r.hasta { cursor = h }
            vueltas += 1
            if !r.mas || vueltas > 20 { break }
        }
        guardar()
    }

    private func guardarConversacion(_ c: Conversacion) {
        if let i = conversaciones.firstIndex(where: { $0.id == c.id }) { conversaciones[i] = c } else { conversaciones.append(c) }
    }

    /// Une los mensajes nuevos, decide si quedan sin leer y avisa.
    private func incorporar(_ c: inout Conversacion, _ ms: [Mensaje], primera: Bool, pendientes: Int?) {
        let conocidos = Set(c.mensajes.map(\.id)), t = central.ahora()
        c.unir(ms)
        // Meta podría seguir entregando un mensaje que ya se anuló.
        if c.canal != .whatsapp { for i in c.mensajes.indices where anulados.contains(c.mensajes[i].id) { c.mensajes[i].retirar() } }
        let nuevos = c.mensajes.filter { !$0.mio && !conocidos.contains($0.id) }
        // Una respuesta que no salió de aquí puede ser de la IA: se pregunta en esta misma lectura.
        if !nuevos.isEmpty || c.mensajes.contains(where: { $0.autor == .otro && !conocidos.contains($0.id) }) { proximasAtenciones = .distantPast }
        if primera {
            // Al conectar, solo queda pendiente lo de las últimas 24 horas que nadie respondió.
            let pend = c.sinResponder && (pendientes ?? 1) > 0 && t.timeIntervalSince(c.ultimoDelCliente ?? .distantPast) < 86400
            if !pend { c.leidaHasta = c.ultimoDelCliente ?? .distantPast } else if let u = c.mensajes.last(where: \.mio)?.fecha { c.leidaHasta = u }
            return
        }
        guard let u = nuevos.last else { return }
        c.archivada = false
        // Si NAVE ya respondió después, no queda pendiente.
        if let r = c.mensajes.last(where: \.mio)?.fecha, r > u.fecha { c.leidaHasta = max(c.leidaHasta, u.fecha); return }
        if atento, abierta == c.id { c.leidaHasta = max(c.leidaHasta, u.fecha); return }
        if central.preferencias.avisarMensajes, t.timeIntervalSince(u.fecha) < 3600 { avisar("\(c.nombre), por \(c.canal.nombre)", u.resumen(c.canal), c.id) }
    }

    // MARK: Responder

    /// Alguien más respondió hace poco: Houston, el celular o Meta Business Suite. Lo que contestó la IA no cuenta.
    public func respondieronHacePoco(_ c: Conversacion) -> Mensaje? {
        guard let u = c.ultimo, u.autor == .otro || u.autor == .telefono, !esDeIA(u, c), central.ahora().timeIntervalSince(u.fecha) < 600 else { return nil }
        return u
    }

    /// Texto y fotos en una sola respuesta. Con una foto, WhatsApp lleva el texto al pie; en lo demás cada foto es un mensaje y el texto va al final.
    @discardableResult
    public func responder(_ id: String, _ texto: String, imagenes: [URL] = [], sugerencia: EnCaja? = nil) async -> Bool {
        let si = await responder(id, texto, imagenes)
        guard let x = sugerencia else { return si }
        if si { await cerrar(x.sugerencia, texto.trimmingCharacters(in: .whitespacesAndNewlines) == x.texto.trimmingCharacters(in: .whitespacesAndNewlines) ? .usada : .editada) } else { enCaja[id] = x }
        return si
    }
    private func responder(_ id: String, _ texto: String, _ imagenes: [URL]) async -> Bool {
        let t = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty || !imagenes.isEmpty, let c = conversacion(id) else { return false }
        guard c.canal.largo(t) <= c.canal.maximo else { devolver(id, t, imagenes); central.decir("El mensaje pasa del máximo de \(c.canal.nombre).", error: true); return false }
        let porPersona: Bool
        switch c.ventana(central.ahora()) {
        case .abierta: porPersona = false
        case .persona: porPersona = true
        case .cerrada, .sinMensajes: devolver(id, t, imagenes); central.decir("Ya no se puede responder por \(c.canal.nombre) hasta que la persona escriba otra vez.", error: true); return false
        }
        // Una nube sin actualizar mandaría el texto y perdería la foto: se comprueba antes.
        if c.canal == .whatsapp, !imagenes.isEmpty, situacion?.fotos != true {
            await revisarWhatsApp()
            guard situacion?.fotos == true else { devolver(id, t, imagenes); central.decir(situacion == nil ? "No se pudo consultar la nube. La foto sigue en la caja." : "La nube todavía no envía fotos por WhatsApp. La foto sigue en la caja.", error: true); return false }
        }
        let alPie = c.canal == .whatsapp && imagenes.count == 1 && c.canal.largo(t) <= Self.maximoAlPie
        let partes: [(texto: String, imagen: URL?)] = alPie ? [(t, imagenes[0])] : imagenes.map { ("", $0) } + (t.isEmpty ? [] : [(t, nil)])
        for (i, p) in partes.enumerated() where !(await enviar(id, c, p.texto, p.imagen, porPersona: porPersona)) {
            // Lo que faltaba por salir vuelve a la caja, para no mandar una respuesta a medias.
            let resto = partes[(i + 1)...]; devolver(id, resto.last?.texto ?? "", resto.compactMap(\.imagen)); return false
        }
        return true
    }
    public static let maximoAlPie = 1024
    /// Regresa a la caja lo que no salió, sin pisar lo que ya se esté escribiendo.
    public func devolver(_ id: String, _ texto: String, _ fotos: [URL]) {
        let f = fotos.filter { FileManager.default.fileExists(atPath: $0.path) }
        if !f.isEmpty { imagenes[id] = f + (imagenes[id] ?? []) }
        if !texto.isEmpty { let ya = borradores[id] ?? ""; borradores[id] = ya.isEmpty ? texto : texto + "\n" + ya }
    }
    /// Copia una foto lista para enviar: derecha, sin datos de ubicación, en JPEG y con el peso que aceptan los tres canales.
    public nonisolated static func prepararFoto(_ u: URL, en carpeta: URL) throws -> URL {
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        let d = carpeta.appendingPathComponent("foto-\(UUID().uuidString).jpg")
        _ = try Medios.prepararFoto(u, ladoMaximo: 2048, pesoMaximo: 3_000_000, destino: d)
        return d
    }

    private func enviar(_ id: String, _ c: Conversacion, _ t: String, _ imagen: URL?, porPersona: Bool) async -> Bool {
        let envio = UUID(), local = "local:\(envio.uuidString)", fotos = imagen.map { [Adjunto(clase: .imagen, url: $0.absoluteString)] } ?? []
        editar(id) { $0.unir([Mensaje(id: local, autor: .app, texto: t, fecha: central.ahora(), adjuntos: fotos, estado: .enviando)]); if let u = $0.ultimoDelCliente { $0.leidaHasta = max($0.leidaHasta, u) } }
        do {
            let final: String; var referencia: String?
            if c.canal == .whatsapp { (final, referencia) = try await central.nube().responderWhatsApp(c.marca, contacto: c.persona, texto: t, imagen: imagen.map { try Data(contentsOf: $0) }, envio: envio) }
            else { final = try await mensajero(c.marca).responder(c.persona, t, imagen: imagen, porPersona: porPersona) }
            editar(id) { x in
                guard let i = x.mensajes.firstIndex(where: { $0.id == local }) else { return }
                var m = x.mensajes.remove(at: i); m.id = final; m.estado = .enviado; if let referencia, !m.adjuntos.isEmpty { m.adjuntos[0].referencia = referencia }
                // Si la lectura llegó antes que la confirmación, el mensaje ya está: solo se corrige quién lo escribió.
                if let j = x.mensajes.firstIndex(where: { $0.id == final }) { x.mensajes[j].autor = .app } else { x.mensajes.append(m); x.mensajes.sort { $0.fecha < $1.fecha } }
            }
            proximasAtenciones = .distantPast      // al responder una persona, la IA deja de llevarla
            return true
        } catch {
            let e = ErrorNave.de(error)
            editar(id) { x in if let i = x.mensajes.firstIndex(where: { $0.id == local }) { x.mensajes[i].estado = .fallido; x.mensajes[i].error = e.mensaje } }
            return false
        }
    }
    /// Quita un mensaje que no salió. Los enviados no se pueden borrar desde aquí.
    public func descartar(_ mensaje: String, de id: String) { editar(id) { $0.mensajes.removeAll { $0.id == mensaje && $0.estado == .fallido } } }

    /// Abre un archivo recibido. Los de WhatsApp pasan por la nube; los de Meta traen una dirección temporal.
    public func adjunto(_ a: Adjunto, marca: Marca) async throws -> Data {
        // Una foto recién enviada se muestra desde la copia de esta Mac mientras exista.
        if let u = a.local { if let d = try? Data(contentsOf: u) { return d }; if a.referencia == nil { throw ErrorNave("La copia de esta foto ya no está en la Mac.") } }
        if let r = a.referencia { return try await central.nube().medioWhatsApp(marca, r) }
        guard let u = a.url.flatMap(URL.init), u.scheme == "https" else { throw ErrorNave("El archivo no trae dirección.") }
        let (d, r) = try await URLSession.shared.data(from: u)
        guard (r as? HTTPURLResponse)?.statusCode == 200 else { throw ErrorNave("El enlace del archivo caducó. Ábrelo en la app original.") }
        return d
    }

    // MARK: Respuestas sugeridas

    /// La sugerencia para el último mensaje sin responder. Si alguien ya respondió, o si está puesta en la caja, no se muestra.
    public func sugerencia(_ c: Conversacion) -> Sugerencia? {
        guard !sugerencias.isEmpty else { return nil }
        let nuevos = c.mensajes[((c.mensajes.lastIndex(where: \.mio) ?? -1) + 1)...]
        let s = nuevos.reversed().lazy.compactMap { m in self.sugerencias.first { $0.mensaje == m.id } }.first
        return s == nil || enCaja[c.id]?.sugerencia == s ? nil : s
    }
    /// Se puso en la caja para editarla. No se envía nada.
    public func tomar(_ s: Sugerencia, en id: String, texto: String) { enCaja[id] = .init(sugerencia: s, texto: texto) }
    public func descartar(_ s: Sugerencia) async { await cerrar(s, .descartada) }

    private func cerrar(_ s: Sugerencia, _ e: Sugerencia.Cierre) async {
        sugerencias.removeAll { $0.mensaje == s.mensaje }; for (k, x) in enCaja where x.sugerencia.mensaje == s.mensaje { enCaja[k] = nil }
        cerradas.insert(s.mensaje); porCerrar[s.mensaje] = e
        await avisarCierres()
    }
    /// Lo que no se pudo avisar a la nube se intenta otra vez en la siguiente lectura.
    private func avisarCierres() async {
        guard !porCerrar.isEmpty, let n = try? central.nube() else { return }
        for (m, e) in porCerrar { do { try await n.cerrarSugerencia(m, e); porCerrar[m] = nil } catch { if ErrorNave.de(error).reintentable { return }; porCerrar[m] = nil } }
    }
    private func traerSugerencias(_ forzar: Bool) async {
        guard central.nubeActiva, !central.datos.whatsapp.isEmpty else { if agente != nil { agente = nil }; if !sugerencias.isEmpty { sugerencias = [] }; return }
        let t = central.ahora()
        if forzar || proximasReglas <= t { await revisarAgente() }
        await avisarCierres()
        guard agente?.encendido == true else { if !sugerencias.isEmpty { sugerencias = [] }; return }
        guard forzar || proximasSugerencias <= t else { return }
        proximasSugerencias = t.addingTimeInterval(atento ? 15 : 60)
        guard let l = try? await central.nube().sugerencias().filter({ !cerradas.contains($0.mensaje) }), agente?.encendido == true, l != sugerencias else { return }
        sugerencias = l
    }
    /// Pregunta quién lleva cada conversación. Una nube sin actualizar no lo sabe, y entonces no se muestra nada de la IA.
    private func traerAtenciones(_ forzar: Bool) async {
        guard central.nubeActiva, !central.datos.whatsapp.isEmpty else { olvidarAtenciones(); return }
        let t = central.ahora()
        guard forzar || proximasAtenciones <= t else { return }
        proximasAtenciones = t.addingTimeInterval(agente?.encendido == true ? (atento ? 15 : 60) : 300)
        let v = cambiosIA
        do {
            let r = try await central.nube().atenciones(); guard v == cambiosIA else { proximasAtenciones = .distantPast; return }
            atencionesLeidas = central.ahora(); retirar(r.anulados); if r.devolver != sabeDevolver { sabeDevolver = r.devolver }
            if r.activa != iaActiva { iaActiva = r.activa }
            guard r.conversaciones != atenciones else { return }
            // La nube se entera antes que la lectura de Meta: si algo cambió en un canal, se lee en el siguiente latido.
            for k in [Canal.facebook, .instagram] where problemas[k] == nil && r.conversaciones.contains(where: { $0.key.hasPrefix(k.rawValue) && atenciones[$0.key] != $0.value }) { proximo[k] = nil }
            atenciones = r.conversaciones
        } catch {
            // Tras diez minutos sin noticias se deja de afirmar quién la lleva.
            if central.ahora().timeIntervalSince(atencionesLeidas) > 600 { olvidarAtenciones() }
        }
    }
    /// Borra de esta Mac lo que la persona anuló en Facebook o Instagram. En WhatsApp la nube ya entrega el mensaje cambiado.
    private func retirar(_ l: [Anulado]) {
        let nuevos = l.filter { !anulados.contains($0.id) }
        anulados = Set(l.map(\.id))      // la nube los recuerda el mismo plazo que se guarda un mensaje
        guard !nuevos.isEmpty else { return }
        for a in nuevos {
            guard let i = conversaciones.firstIndex(where: { $0.canal == a.canal && $0.persona == a.contacto }) else { continue }
            if let j = conversaciones[i].mensajes.firstIndex(where: { $0.id == a.id }) { conversaciones[i].mensajes[j].retirar() }
            else { conversaciones[i].revisada = nil; porDepurar.insert(conversaciones[i].id); proximo[a.canal] = nil }
        }
        guardar()
    }
    /// Meta avisó de un anulado que aquí no está con ese identificador. Lo de la persona que ya no venga en la lectura, dentro del mismo tramo, es lo que anuló.
    private func depurar(_ c: inout Conversacion, _ ms: [Mensaje]) {
        guard let desde = ms.first?.fecha else { return }
        let siguen = Set(ms.map(\.id))
        for i in c.mensajes.indices where !c.mensajes[i].mio && c.mensajes[i].fecha > desde && !siguen.contains(c.mensajes[i].id) { c.mensajes[i].retirar() }
    }
    private func olvidarAtenciones() { if iaActiva != nil { iaActiva = nil }; if !sabeDevolver.isEmpty { sabeDevolver = [] }; if !atenciones.isEmpty { atenciones = [:] } }
    /// En Facebook e Instagram la conversación se llama por su hilo de Meta, y la nube la conoce por la persona.
    private func clave(_ c: Conversacion) -> String { "\(c.canal.rawValue):\(c.persona)" }
    public func atencion(_ c: Conversacion) -> Atencion? { atenciones[clave(c)] }
    /// A quién le toca. Si la IA no contestó en tres minutos, el mensaje queda pendiente de una persona.
    public func turno(_ c: Conversacion) -> Turno {
        let a = atencion(c), lleva = iaActiva == true && a?.ia == true
        if let a, let e = a.escalo { return .escalada(e, a.razon) }
        guard c.sinResponder, let u = c.ultimo else { return lleva ? .ia : .persona }
        if let d = a?.devuelta, u.fecha <= d { return .pendiente }      // llegó antes de devolvérsela: le toca a una persona
        let t = revisado[c.canal] ?? central.ahora()
        return lleva && enCaja[c.id] == nil && sugerencia(c) == nil && t.timeIntervalSince(u.fecha) < 180 ? .respondiendo : .pendiente
    }
    /// La lleva una persona y se le puede devolver a la IA.
    public func puedeDevolver(_ c: Conversacion) -> Bool { iaActiva == true && sabeDevolver.contains(c.canal) && atencion(c)?.ia == false }
    /// Desde aquí la IA contesta lo que llegue. Lo que ya estaba sin responder sigue siendo de una persona.
    public func devolverIA(_ c: Conversacion) async {
        guard puedeDevolver(c), let antes = atencion(c), !devolviendo.contains(c.id) else { return }
        if await cambiarIA(c, true, { d in Atencion(ia: true, envios: antes.envios, mensajes: antes.mensajes, reserva: antes.reserva, devuelta: d) }) {
            central.decir("La IA contesta desde el próximo mensaje.", deshacer: { [weak self] in Task { await self?.cambiarIA(c, false) { _ in antes } } })
        }
    }
    @discardableResult private func cambiarIA(_ c: Conversacion, _ si: Bool, _ queda: (Date?) -> Atencion) async -> Bool {
        devolviendo.insert(c.id); cambiosIA += 1; defer { devolviendo.remove(c.id); cambiosIA += 1; proximasAtenciones = .distantPast }
        do { let d = try await central.nube().devolverIA(c.marca, c.canal, contacto: c.persona, si); atenciones[clave(c)] = queda(d); return true }
        catch { central.decir("La conversación sigue como estaba. \(ErrorNave.de(error).mensaje)", error: true); return false }
    }
    /// El mensaje lo escribió y lo envió la IA, sin que nadie lo revisara.
    public func esDeIA(_ m: Mensaje, _ c: Conversacion) -> Bool {
        guard m.mio, let a = atencion(c) else { return false }
        return a.mensajes.contains(m.id) || m.envio.map(a.envios.contains) == true
    }

    public func revisarAgente() async {
        proximasReglas = central.ahora().addingTimeInterval(600)
        do { let a = try await central.nube().agente(); if !cambiandoAgente, a != agente { agente = a }; problemaAgente = nil }
        catch { let m = ErrorNave.de(error).mensaje; problemaAgente = m == "Acción desconocida" ? "La nube todavía no tiene las respuestas sugeridas." : m }
    }
    /// Cambia el interruptor o el modo de algún tipo. Los cambios salen de uno en uno, para que dos clics seguidos no se pisen.
    public func cambiarAgente(encendido: Bool? = nil, modos: [String: AgenteRespuestas.Modo] = [:]) async {
        guard agente != nil else { return }
        let modos = modos.filter { AgenteRespuestas.permite($0.key, $0.value) }; proximasAtenciones = .distantPast
        if let encendido { agente?.encendido = encendido; cambiosAgente.encendido = encendido }
        agente?.modos.merge(modos) { $1 }; cambiosAgente.modos.merge(modos) { $1 }
        guard !cambiandoAgente else { return }
        cambiandoAgente = true; defer { cambiandoAgente = false }
        while cambiosAgente.encendido != nil || !cambiosAgente.modos.isEmpty {
            let x = cambiosAgente; cambiosAgente = (nil, [:])
            do {
                let r = try await central.nube().cambiarAgente(encendido: x.encendido, modos: x.modos)
                if cambiosAgente.encendido == nil, cambiosAgente.modos.isEmpty { agente = r }
            } catch {
                // Se vuelve a leer lo que de verdad quedó. Sin respuesta, no se muestra un estado que podría ser falso.
                cambiosAgente = (nil, [:]); agente = try? await central.nube().agente()
                problemaAgente = agente == nil ? ErrorNave.de(error).mensaje : nil
                central.decir("El cambio no se guardó. \(ErrorNave.de(error).mensaje)", error: true)
            }
        }
        proximasSugerencias = .distantPast
        if agente?.encendido != true { sugerencias = [] }
    }

    // MARK: Activar WhatsApp

    public func revisarWhatsApp() async { situacion = try? await central.nube().situacionWhatsApp() }

    public func activarWhatsApp(_ w: CuentaWhatsApp, _ m: Marca) async -> Bool {
        do {
            guard let t = central.tokenPersona else { throw ErrorNave("Entra con Facebook en Ajustes, Cuentas.", reconectar: true) }
            guard central.nubeActiva else { throw ErrorNave("WhatsApp necesita la nube. Actívala en Ajustes, Nube.") }
            guard let s = central.caja.leer("meta.secreto"), !s.isEmpty else { throw ErrorNave("Falta la clave secreta de la app de Meta. Con ella la nube comprueba que cada aviso viene de Meta.") }
            situacion = try await central.nube().guardarWhatsApp(m, w, token: t, secreto: s)
            central.cambiar { $0.whatsapp[m.rawValue] = w }
            proximo[.whatsapp] = nil
            return true
        } catch { central.decir(ErrorNave.de(error).mensaje, error: true); return false }
    }
    /// Último paso: cuando el panel de Meta ya tiene la dirección, la cuenta empieza a mandar avisos también a esta app.
    public func recibirWhatsApp(_ m: Marca) async -> Bool {
        do {
            guard let w = central.datos.whatsapp[m.rawValue], let t = central.tokenPersona else { throw ErrorNave("Elige primero el número.") }
            try await ConexionMeta.recibirAvisos(central.hacerGraph(t, central.preferencias.versionAPI), cuenta: w.cuenta)
            central.cambiar { $0.whatsapp[m.rawValue]?.recibe = true }
            central.decir("WhatsApp quedó activo. Los mensajes nuevos llegan aquí desde ahora."); return true
        } catch { central.decir(ErrorNave.de(error).mensaje, error: true); return false }
    }
    public func quitarWhatsApp(_ m: Marca) async {
        do { try await central.nube().quitarWhatsApp(m) } catch { central.decir(ErrorNave.de(error).mensaje, error: true); return }
        central.cambiar { $0.whatsapp[m.rawValue] = nil }; await revisarWhatsApp()
        central.decir("La app dejó de leer WhatsApp de \(m.nombre). El celular sigue igual.")
    }
    /// Después de entrar otra vez con Facebook, la nube necesita el permiso nuevo.
    func renovarWhatsApp() async {
        guard central.nubeActiva, let t = central.tokenPersona else { return }
        for m in Marca.allCases { if let w = central.datos.whatsapp[m.rawValue] { _ = try? await central.nube().guardarWhatsApp(m, w, token: t, secreto: central.caja.leer("meta.secreto")) } }
    }

    /// Solo para datos de muestra y pruebas.
    public func cargar(_ c: [Conversacion], instagramVacio v: [Marca: Bool?] = [:]) { conversaciones = c; instagramVacio = v; guardar() }
    public func cargar(cortes c: [Marca: ConexionWhatsApp]) { cortes = c }
    public func cargar(_ a: AgenteRespuestas?, _ s: [Sugerencia]) { agente = a; sugerencias = s; enCaja = [:]; cerradas = []; porCerrar = [:] }
    public func cargar(atenciones a: [String: Atencion], activa: Bool?, devolver: Set<Canal> = Set(Canal.allCases)) { atenciones = a; iaActiva = activa; sabeDevolver = devolver }
    public func borrarTodo() { cargar(nil, []); olvidarAtenciones(); proximasAtenciones = .distantPast; conversaciones = []; cursor = nil; vistos = []; proximo = [:]; borradas = [:]; anulados = []; porDepurar = []; sinArchivo = []; instagramVacio = [:]; consultaNegocio = [:]; cortes = [:]; proximaConexion = .distantPast; guardar() }
}
