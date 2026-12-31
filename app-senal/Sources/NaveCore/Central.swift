import Foundation
import Observation

public struct Toast: Identifiable, Sendable {
    public let id = UUID()
    public var texto: String
    public var esError: Bool
    public var deshacer: (@MainActor @Sendable () -> Void)?
}

public enum Conexion: Equatable, Sendable {
    case nada, buscando, paginas([PaginaDisponible]), error(String)
}

/// El cerebro de la app: guarda, programa y publica. No sabe nada de pantallas.
@MainActor @Observable
public final class Central {
    public private(set) var datos: Datos
    public var toast: Toast?
    public var conexion: Conexion = .nada
    public private(set) var ocupadas: [UUID: String] = [:]      // publicación → paso actual
    public private(set) var nubeEstado: String?
    public private(set) var nubeBien = false
    public private(set) var ultimaRevisionNube: Date?

    @ObservationIgnored public let almacen: Almacen
    @ObservationIgnored public let caja: CajaSegura
    @ObservationIgnored public var hacerGraph: @Sendable (String, String) -> Graph
    @ObservationIgnored public var hacerNube: @Sendable (String, String) -> Nube
    @ObservationIgnored public var avisar: (String, String, UUID?) -> Void = { _, _, _ in }
    @ObservationIgnored public var recordar: (Publicacion, Red) -> Void = { _, _ in }
    @ObservationIgnored public var pausa: Double = 3
    @ObservationIgnored public var ahora: () -> Date = { Date() }
    @ObservationIgnored private var avisadas: Set<UUID> = []
    @ObservationIgnored public private(set) lazy var buzon = Buzon(self)
    @ObservationIgnored public private(set) lazy var medidor = Medidor(self)
    @ObservationIgnored private var revisandoNube = false
    @ObservationIgnored private var revisandoMeta = false
    @ObservationIgnored private var ultimaLista: Date?
    @ObservationIgnored public private(set) var bajada: Task<Void, Never>?      // archivos que están llegando de la nube

    public init(almacen: Almacen, caja: CajaSegura,
                hacerGraph: @escaping @Sendable (String, String) -> Graph = { Graph(token: $0, version: $1) },
                hacerNube: @escaping @Sendable (String, String) -> Nube = { Nube(url: $0, llave: $1) }) {
        self.almacen = almacen; self.caja = caja; self.hacerGraph = hacerGraph; self.hacerNube = hacerNube
        let l = almacen.leer()
        datos = l.datos ?? Semilla.datos()
        if l.datos != nil, Semilla.ponerAlDia(&datos) { almacen.guardar(datos) }
        if let a = l.aviso { toast = Toast(texto: a, esError: true) }
        // Si la app se cerró a mitad de un envío local, ese envío vuelve a la cola: el motor comprueba si ya había salido.
        for i in datos.publicaciones.indices {
            for j in datos.publicaciones[i].envios.indices where datos.publicaciones[i].envios[j].estado == .enviando {
                let e = datos.publicaciones[i].envios[j]
                if e.red == .facebook, e.idsRemotos.isEmpty {
                    datos.publicaciones[i].envios[j].estado = .fallido
                    datos.publicaciones[i].envios[j].error = "La app se cerró mientras publicaba. Revisa Facebook antes de reintentar, por si ya salió."
                } else {
                    datos.publicaciones[i].envios[j].estado = .programado
                }
            }
            datos.publicaciones[i].recalcularEstado()
        }
    }

    // MARK: Lectura

    public var marca: Marca { datos.preferencias.marcaActiva }
    public var preferencias: Preferencias { datos.preferencias }
    public var publicaciones: [Publicacion] { datos.publicaciones }
    public func publicacion(_ id: UUID) -> Publicacion? { datos.publicaciones.first { $0.id == id } }
    public func medio(_ id: UUID) -> Medio? { datos.medios.first { $0.id == id } }
    public var mediosPorID: [UUID: Medio] { Dictionary(datos.medios.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a }) }
    public func cuenta(_ m: Marca) -> CuentaMeta? { datos.cuentas[m.rawValue] }
    public func ruta(_ m: Medio) -> URL { almacen.ruta(m) }
    public var nubeActiva: Bool { datos.preferencias.nubeActiva && !datos.preferencias.nubeURL.isEmpty && caja.leer("nube.llave") != nil }

    public func contexto(_ m: Marca) -> ContextoRevision {
        ContextoRevision(medios: mediosPorID, cuenta: cuenta(m), ahora: ahora(), nubeActiva: nubeActiva, fechas: datos.fechas)
    }
    public func revisar(_ p: Publicacion) -> [Aviso] { Validador.revisar(p, contexto(p.marca)) }

    public func siguienteFranja(_ m: Marca, sin id: UUID? = nil) -> Date? {
        Horario.siguienteFranja(marca: m, franjas: datos.franjas,
                                ocupadas: datos.publicaciones.filter { $0.marca == m && $0.id != id && $0.editable }.compactMap(\.fecha),
                                cerradas: datos.fechas, desde: ahora())
    }

    // MARK: Escritura básica

    /// El cambio se hace sobre una copia. Así `f` puede leer los datos o la marca activa: hacerlo sobre `datos` directamente cierra la app.
    public func cambiar(_ f: (inout Datos) -> Void) { var d = datos; f(&d); datos = d; almacen.guardar(d) }
    public func preferir(_ f: (inout Preferencias) -> Void) { cambiar { f(&$0.preferencias) } }
    public func decir(_ t: String, error: Bool = false, deshacer: (@MainActor @Sendable () -> Void)? = nil) { toast = Toast(texto: t, esError: error, deshacer: deshacer) }

    private func editar(_ id: UUID, _ f: (inout Publicacion) -> Void) {
        guard let i = datos.publicaciones.firstIndex(where: { $0.id == id }) else { return }
        var p = datos.publicaciones[i]; f(&p); datos.publicaciones[i] = p; almacen.guardar(datos)
    }
    private func editarEnvio(_ id: UUID, _ red: Red, _ f: (inout Envio) -> Void) {
        editar(id) { p in
            if let j = p.envios.firstIndex(where: { $0.red == red }) { f(&p.envios[j]); p.recalcularEstado() }
        }
    }

    public func guardar(_ p: Publicacion) {
        var n = p; n.modificada = ahora()
        cambiar { d in
            if let i = d.publicaciones.firstIndex(where: { $0.id == p.id }) { d.publicaciones[i] = n } else { d.publicaciones.append(n) }
        }
    }

    @discardableResult
    public func importar(_ urls: [URL], marca: Marca?) async -> [Medio] {
        var nuevos: [Medio] = [], fallas: [String] = []
        for u in urls {
            do { nuevos.append(try await almacen.importar(u, marca: marca)) } catch { fallas.append(ErrorNave.de(error).mensaje) }
        }
        if !nuevos.isEmpty { cambiar { $0.medios.insert(contentsOf: nuevos.reversed(), at: 0) } }
        if let f = fallas.first { decir(fallas.count > 1 ? "\(fallas.count) archivos no se pudieron agregar. \(f)" : f, error: true) }
        return nuevos
    }

    public func usos(_ m: UUID) -> [Publicacion] { datos.publicaciones.filter { p in p.piezas.contains { $0.medio == m || $0.portadaMedio == m } } }

    public func quitarMedio(_ m: Medio) {
        guard usos(m.id).isEmpty else { decir("Ese archivo está en una publicación. Quítalo de ahí primero.", error: true); return }
        cambiar { $0.medios.removeAll { $0.id == m.id } }
        let origen = almacen.ruta(m), papelera = almacen.carpetaListos.appendingPathComponent("quitado-\(m.archivo)")
        try? FileManager.default.moveItem(at: origen, to: papelera)
        decir("Se quitó «\(m.nombre)» de la biblioteca.") { [weak self] in
            guard let self else { return }
            try? FileManager.default.moveItem(at: papelera, to: origen)
            self.cambiar { $0.medios.insert(m, at: 0) }
        }
    }

    public func duplicar(_ p: Publicacion, fecha: Date? = nil) -> Publicacion {
        var n = p
        n.id = UUID(); n.creada = ahora(); n.modificada = ahora(); n.envios = []; n.estado = .borrador; n.fecha = fecha
        n.piezas = p.piezas.map { var x = $0; x.id = UUID(); return x }
        guardar(n)
        return n
    }

    // MARK: Programar

    /// Deja la publicación en manos de quien la va a sacar: Meta, la nube, esta Mac o un recordatorio.
    public func programar(_ original: Publicacion) async {
        var p = original
        guard let fecha = p.fecha else { decir("Elige la fecha y la hora.", error: true); return }
        guard ocupadas[p.id] == nil else { return }
        let avisos = revisar(p)
        guard Validador.puedeSalir(avisos) else { decir(avisos.first?.mensaje ?? "Falta algo por revisar.", error: true); return }

        if let vieja = publicacion(p.id), !vieja.envios.isEmpty {
            guard await soltarEnvios(vieja) else { return }
        }
        p.envios = []
        let sinCuenta = cuenta(p.marca) == nil && !p.soloRecordar
        let redes = p.redesOrdenadas.filter { !(sinCuenta && $0.publicaSola) }
        if redes.isEmpty {
            p.estado = .planificada; guardar(p)
            decir("Quedó en el calendario. Cuando conectes la cuenta podrás programarla.")
            return
        }
        let nube = nubeActiva && (cuenta(p.marca)?.enNube ?? false)
        p.envios = redes.map { Envio(red: $0, motor: Horario.motor($0, p, nube: nube, ahora: ahora())) }
        p.estado = .programada
        guardar(p)
        for e in p.envios { await dejarProgramado(p, e, fecha: fecha) }
        guard let final = publicacion(p.id) else { return }
        if let f = final.envios.first(where: { $0.estado == .fallido }) { decir("\(f.red.nombre): \(f.error ?? "no se pudo programar")", error: true) }
        else { decir(sinCuenta ? "Quedó en el calendario con recordatorio." : "Programada para el \(Formato.fechaHora(fecha)).") }
    }

    private func dejarProgramado(_ p: Publicacion, _ e: Envio, fecha: Date) async {
        switch e.motor {
        case .recordatorio, .mac: editarEnvio(p.id, e.red) { $0.estado = .programado }
        case .meta, .nube:
            ocupadas[p.id] = "Preparando"
            defer { ocupadas[p.id] = nil }
            do {
                let q = try await empacar(p, e.red, paraNube: e.motor == .nube)
                if e.motor == .meta {
                    let r = try await publicador(p.marca).publicar(q, programar: fecha) { [weak self] a in await self?.progreso(p.id, nil, a) }
                    editarEnvio(p.id, e.red) { $0.estado = .programado; $0.idsRemotos = r.ids; $0.error = nil }
                } else {
                    let n = try nube()
                    let subido = try await n.subir(q) { [weak self] t in await self?.paso(p.id, t) }
                    try await n.programar(id: e.id, marca: p.marca, fecha: fecha, paquete: subido)
                    editarEnvio(p.id, e.red) { $0.estado = .programado; $0.error = nil }
                }
            } catch {
                let x = ErrorNave.de(error)
                editarEnvio(p.id, e.red) { $0.estado = .fallido; $0.error = x.mensaje; $0.nota = x.detalle }
            }
            Preparador(almacen: almacen).limpiar(p.id)
        }
    }

    /// Retira lo que ya estaba programado fuera de la Mac. Devuelve falso si ya no se puede.
    private func soltarEnvios(_ p: Publicacion) async -> Bool {
        for e in p.envios where e.estado == .programado || e.estado == .fallido {
            do {
                switch e.motor {
                case .meta: for id in e.idsRemotos { try await publicador(p.marca).quitar(id) }
                case .nube:
                    do { try await nube().cancelar(id: e.id) } catch let x as ErrorNave where e.estado == .fallido && !x.reintentable { _ = x }
                    cambiar { $0.soltar([e.id]) }
                case .mac, .recordatorio: break
                }
                editarEnvio(p.id, e.red) { $0.idsRemotos = []; $0.estado = .pendiente }
            } catch {
                decir("No se pudo retirar de \(e.red.nombre): \(ErrorNave.de(error).mensaje)", error: true)
                return false
            }
        }
        return true
    }

    /// Cambia la fecha. Si estaba programada, la mueve también donde esté esperando.
    public func mover(_ id: UUID, a fecha: Date) async {
        guard let p = publicacion(id), p.editable, let antes = p.fecha ?? Optional(fecha), ocupadas[id] == nil else { return }
        guard fecha > ahora() || p.estado == .borrador || p.estado == .planificada else { decir("Esa hora ya pasó.", error: true); return }
        var n = p; n.fecha = fecha
        if p.estado == .programada {
            let conNube = nubeActiva && (cuenta(p.marca)?.enNube ?? false)
            let igual = p.envios.allSatisfy { ($0.motor == .nube ? conNube : Horario.motor($0.red, n, nube: conNube, ahora: ahora()) == $0.motor) && $0.estado == .programado }
            guard igual else { await programar(n); return }
            ocupadas[id] = "Moviendo"
            defer { ocupadas[id] = nil }
            do {
                for e in p.envios {
                    if e.motor == .meta { for r in e.idsRemotos { try await publicador(p.marca).moverProgramada(r, a: fecha) } }
                    if e.motor == .nube { try await nube().mover(id: e.id, fecha: fecha) }
                }
            } catch { decir("No se pudo mover: \(ErrorNave.de(error).mensaje)", error: true); return }
        }
        editar(id) { $0.fecha = fecha; $0.modificada = Date() }
        avisadas.remove(id)
        var volver: (@MainActor @Sendable () -> Void)?
        if p.fecha != nil { volver = { [weak self] in _ = Task { @MainActor () async -> Void in await self?.mover(id, a: antes) } } }
        decir("Ahora sale el \(Formato.fechaHora(fecha)).", deshacer: volver)
    }

    /// Vuelve a dejarla como planificada, sin borrarla.
    public func pausar(_ id: UUID) async {
        guard let p = publicacion(id), ocupadas[id] == nil else { return }
        ocupadas[id] = "Retirando"
        let bien = await soltarEnvios(p)
        ocupadas[id] = nil
        guard bien else { return }
        editar(id) { $0.envios = []; $0.estado = .planificada }
        decir("Ya no saldrá sola. Sigue en el calendario.")
    }

    public func eliminar(_ id: UUID) async {
        guard let p = publicacion(id), ocupadas[id] == nil else { return }
        if p.editable {
            ocupadas[id] = "Retirando"
            let bien = await soltarEnvios(p)
            ocupadas[id] = nil
            guard bien else { return }
        }
        cambiar { $0.publicaciones.removeAll { $0.id == id }; $0.soltar(p.envios.filter { $0.motor == .nube }.map(\.id)) }
        decir(p.yaSalio ? "Se quitó del calendario. En las redes sigue publicada." : "Se eliminó «\(p.nombreVisible.prefix(40))».") { [weak self] in
            var v = p
            if p.estado == .programada || p.estado == .conError { v.estado = .planificada; v.envios = [] }
            self?.guardar(v)
        }
    }

    // MARK: Publicar

    public func publicarAhora(_ original: Publicacion) async {
        var p = original
        guard ocupadas[p.id] == nil else { return }
        p.fecha = ahora()
        let avisos = revisar(p)
        guard Validador.puedeSalir(avisos) else { decir(avisos.first?.mensaje ?? "Falta algo por revisar.", error: true); return }
        guard cuenta(p.marca) != nil || p.soloRecordar else { decir("Conecta la cuenta de \(p.marca.nombre) para publicar.", error: true); return }
        if let vieja = publicacion(p.id), !vieja.envios.isEmpty { guard await soltarEnvios(vieja) else { return } }
        p.envios = p.redesOrdenadas.map { Envio(red: $0, motor: p.soloRecordar || !$0.publicaSola ? .recordatorio : .mac, estado: .programado) }
        p.estado = .publicando
        guardar(p)
        for e in p.envios { if e.motor == .recordatorio { recordarAhora(p, e.red) } else { await enviar(p.id, e.red) } }
        resumir(p.id)
    }

    public func reintentar(_ id: UUID, _ red: Red) async {
        guard let p = publicacion(id), let e = p.envios.first(where: { $0.red == red }), ocupadas[id] == nil else { return }
        if e.motor == .nube, (p.fecha ?? .distantPast) <= ahora() {
            do { try await nube().reintentar(id: e.id); editarEnvio(id, red) { $0.estado = .programado; $0.error = nil }; decir("La nube lo intenta de nuevo."); return }
            catch { /* si la nube no lo tiene, se publica desde aquí */ }
        }
        if let f = p.fecha, f > ahora() { editarEnvio(id, red) { $0.estado = .pendiente; $0.error = nil }; await dejarProgramado(p, e, fecha: f); return }
        editarEnvio(id, red) { $0.motor = .mac; $0.intentos = 0; $0.estado = .programado; $0.error = nil }
        await enviar(id, red); resumir(id)
    }

    public func marcarHecha(_ id: UUID, _ red: Red) {
        editarEnvio(id, red) { $0.estado = .publicado; $0.publicadoEl = Date(); $0.error = nil }
        decir("Marcada como publicada en \(red.nombre).")
    }

    private func resumir(_ id: UUID) {
        guard let p = publicacion(id) else { return }
        if p.estado == .publicada { decir("Publicada en \(p.redesOrdenadas.map(\.nombre).formatted(.list(type: .and).locale(Locale(identifier: "es")))).") }
        else if let e = p.envios.first(where: { $0.estado == .fallido }) { decir("\(e.red.nombre): \(e.error ?? "no se pudo publicar")", error: true) }
    }

    private func enviar(_ id: UUID, _ red: Red) async {
        guard let p = publicacion(id), let e = p.envios.first(where: { $0.red == red }) else { return }
        ocupadas[id] = "Preparando \(red.nombre)"
        editarEnvio(id, red) { $0.estado = .enviando; $0.intentos += 1; $0.proximoIntento = nil; $0.error = nil }
        defer { ocupadas[id] = nil }
        do {
            let q = try await empacar(p, red, paraNube: false)
            let r = try await publicador(p.marca).publicar(q, hechas: e.idsRemotos, contenedores: e.contenedores) { [weak self] a in await self?.progreso(id, red, a) }
            editarEnvio(id, red) { $0.estado = .publicado; $0.idsRemotos = r.ids; $0.enlace = r.enlace; $0.nota = r.nota; $0.publicadoEl = Date(); $0.contenedores = [] }
            Preparador(almacen: almacen).limpiar(id)
            if preferencias.avisarAlPublicar { avisar("Salió en \(red.nombre)", p.nombreVisible, id) }
        } catch {
            let x = ErrorNave.de(error)
            let intentos = publicacion(id)?.envios.first { $0.red == red }?.intentos ?? 1
            let sigue = x.reintentable && intentos < Horario.intentosMaximos
            editarEnvio(id, red) {
                $0.estado = sigue ? .programado : .fallido; $0.error = x.mensaje; $0.nota = x.detalle
                $0.proximoIntento = sigue ? Date().addingTimeInterval(Horario.espera(intento: intentos)) : nil
            }
            if !sigue { avisar("No salió en \(red.nombre)", "\(p.nombreVisible). \(x.mensaje)", id) }
        }
    }

    private func recordarAhora(_ p: Publicacion, _ red: Red) {
        editarEnvio(p.id, red) { $0.estado = .avisado }
        avisar("Toca publicar en \(red.nombre)", p.nombreVisible, p.id)
        recordar(p, red)
    }

    private func progreso(_ id: UUID, _ red: Red?, _ a: Avance) {
        switch a {
        case .paso(let t): ocupadas[id] = t
        case .contenedor(let c): if let red { editarEnvio(id, red) { $0.contenedores.append(c) } }
        case .hecho(let h): if let red { editarEnvio(id, red) { if !$0.idsRemotos.contains(h) { $0.idsRemotos.append(h) }; $0.contenedores = [] } }
        }
    }
    private func paso(_ id: UUID, _ t: String) { ocupadas[id] = t }

    private func empacar(_ p: Publicacion, _ red: Red, paraNube: Bool) async throws -> Paquete {
        let prep = Preparador(almacen: almacen), m = mediosPorID, id = p.id
        let avance: @Sendable (String) async -> Void = { [weak self] t in await self?.paso(id, t) }
        let archivos = try await Task.detached(priority: .userInitiated) {
            try await prep.archivos(p, red: red, medios: m, paraNube: paraNube, avance: avance)
        }.value
        return Paquete.armar(p, red: red, archivos: archivos)
    }

    private func publicador(_ m: Marca) throws -> PublicadorMeta {
        guard let c = cuenta(m) else { throw ErrorNave("\(m.nombre) no tiene cuenta conectada.", reconectar: true) }
        guard let t = caja.leer("meta.\(m.rawValue)") else { throw ErrorNave("No se encontró el permiso en el Llavero. Vuelve a conectar la cuenta.", reconectar: true) }
        let g = hacerGraph(t, preferencias.versionAPI)
        let aloja: AlojaImagen = nubeActiva ? ((try? AlojaEnNube(nube: nube())) ?? AlojaEnPagina(graph: g, pagina: c.paginaID)) : AlojaEnPagina(graph: g, pagina: c.paginaID)
        return PublicadorMeta(graph: g, cuenta: c, aloja: aloja, pausa: pausa)
    }

    func nube() throws -> Nube {
        guard let l = caja.leer("nube.llave"), !preferencias.nubeURL.isEmpty else { throw ErrorNave("La nube no está vinculada.") }
        return hacerNube(preferencias.nubeURL, l)
    }

    // MARK: Reloj

    /// Se llama cada 15 segundos y al despertar la Mac.
    public func latido() async {
        let t = ahora()
        for p in datos.publicaciones where p.estado == .programada || p.estado == .parcial || p.estado == .publicando {
            guard let f = p.fecha, ocupadas[p.id] == nil else { continue }
            if preferencias.avisarAntes > 0, !avisadas.contains(p.id), f > t, f.timeIntervalSince(t) <= Double(preferencias.avisarAntes * 60) {
                avisadas.insert(p.id); avisar("Sale en \(preferencias.avisarAntes) minutos", p.nombreVisible, p.id)
            }
            guard f <= t else { continue }
            var envio = false
            for e in p.envios where e.estado == .programado && (e.motor == .mac || e.motor == .recordatorio) {
                if let prox = e.proximoIntento, prox > t { continue }
                if e.motor == .recordatorio { recordarAhora(p, e.red); continue }
                let atraso = t.timeIntervalSince(f) / 60
                if e.intentos == 0, atraso > Double(preferencias.tolerancia), preferencias.siSeAtrasa == .preguntar {
                    editarEnvio(p.id, e.red) { $0.estado = .fallido; $0.error = "La Mac estaba apagada a la hora de salir. Decide si la publicas ahora." }
                    avisar("Una publicación no salió a tiempo", p.nombreVisible, p.id)
                    continue
                }
                await enviar(p.id, e.red); envio = true
            }
            if envio { resumir(p.id) }
        }
        await sincronizarNube()
        await sincronizarMeta()
        await buzon.latido()
    }

    /// Anuncios y WhatsApp usan el permiso de quien entró, o uno permanente de la empresa si se guardó.
    public var tokenPersona: String? { [caja.leer("meta.sistema"), caja.leer("meta.usuario")].compactMap { $0 }.first { !$0.isEmpty } }
    public var faltanPocosDias: Int? {
        guard caja.leer("meta.sistema") == nil, let v = datos.permisoVence, !datos.anuncios.isEmpty || !datos.whatsapp.isEmpty else { return nil }
        let d = Int(v.timeIntervalSince(ahora()) / 86400); return d <= 7 ? max(d, 0) : nil
    }

    /// ¿Hay algo que esta Mac deba publicar pronto? Sirve para no dejarla dormir.
    public var pendienteLocalPronto: Bool {
        let t = ahora()
        return datos.publicaciones.contains { p in
            guard p.estado == .programada || p.estado == .publicando, let f = p.fecha else { return false }
            return f.timeIntervalSince(t) < 600 && p.envios.contains { $0.motor == .mac && ($0.estado == .programado || $0.estado == .enviando) }
        }
    }

    public func sincronizarNube(forzar: Bool = false) async {
        guard nubeActiva, !revisandoNube else { return }
        let t = ahora()
        let lista = forzar || (ultimaLista.map { t.timeIntervalSince($0) > 300 } ?? true)
        func pendientes() -> [UUID] { datos.publicaciones.flatMap { p in p.envios.filter { $0.motor == .nube && $0.estado == .programado && (lista || (p.fecha ?? .distantFuture) <= t) }.map(\.id) } }
        var ids = pendientes()
        guard lista || !ids.isEmpty || (ultimaRevisionNube.map { t.timeIntervalSince($0) > 3600 } ?? true) else { return }
        revisandoNube = true; defer { revisandoNube = false }
        do {
            let n = try nube()
            if lista || ids.isEmpty {
                let s = try await n.situacion()
                nubeBien = true
                nubeEstado = s.enCola == 0 ? "Conectada. Nada en espera." : "Conectada. \(s.enCola) en espera."
            }
            ultimaRevisionNube = t
            if lista {
                ultimaLista = t
                // Una nube sin actualizar no sabe listar. Lo demás sigue igual.
                do { recibir(try await n.listar(), leido: t) } catch where !ErrorNave.de(error).reintentable {}
                ids = pendientes()
            }
            for w in try await n.consultar(ids) {
                guard let p = datos.publicaciones.first(where: { $0.envios.contains { $0.id == w.id } }), let e = p.envios.first(where: { $0.id == w.id }) else { continue }
                switch w.estado {
                case "publicado":
                    editarEnvio(p.id, e.red) { $0.estado = .publicado; $0.idsRemotos = w.ids; $0.enlace = w.enlace; $0.nota = w.nota; $0.error = nil; $0.publicadoEl = w.publicadoEl; $0.intentos = w.intentos }
                    if preferencias.avisarAlPublicar { avisar("Salió en \(e.red.nombre)", p.nombreVisible, p.id) }
                case "fallido":
                    editarEnvio(p.id, e.red) { $0.estado = .fallido; $0.error = w.error; $0.intentos = w.intentos; $0.idsRemotos = w.ids }
                    avisar("No salió en \(e.red.nombre)", "\(p.nombreVisible). \(w.error ?? "")", p.id)
                case "en_proceso": if e.error != w.error || e.intentos != w.intentos { editarEnvio(p.id, e.red) { $0.error = w.error; $0.intentos = w.intentos } }
                case "cancelado" where e.estado == .programado:
                    // Se retiró directo en la nube. Queda como borrador para que nadie la vuelva a programar sin querer.
                    editar(p.id) { x in x.envios.removeAll { $0.id == w.id }; if x.envios.isEmpty { x.estado = .borrador } else { x.recalcularEstado() } }
                default: break
                }
            }
        } catch { nubeBien = false; nubeEstado = ErrorNave.de(error).mensaje }
    }

    /// Pone en el calendario lo que está en la nube y no se programó aquí. Cada envío conserva su identificador:
    /// así se puede mover, retirar o seguir desde la app, y nunca se crea un envío nuevo.
    private func recibir(_ lista: [Nube.Trabajo], leido: Date) {
        // Si alguien movió la hora en la nube, el calendario la sigue. Lo que se tocó aquí mientras llegaba la lista manda.
        for p in datos.publicaciones where !p.envios.isEmpty && p.envios.allSatisfy({ $0.motor == .nube && $0.estado == .programado }) && ocupadas[p.id] == nil && p.modificada < leido {
            let suyos = lista.filter { t in t.espera && p.envios.contains { $0.id == t.id } }
            guard suyos.count == p.envios.count, let f = suyos.first?.fecha, suyos.allSatisfy({ abs($0.fecha.timeIntervalSince(f)) < 1 }),
                  p.fecha.map({ abs($0.timeIntervalSince(f)) >= 1 }) ?? true else { continue }
            editar(p.id) { $0.fecha = f }; avisadas.remove(p.id)
        }

        let conocidos = Set(datos.publicaciones.flatMap { $0.envios.map(\.id) }).union(datos.nubeSoltados)
        var grupos: [[Nube.Trabajo]] = []
        for t in lista where !conocidos.contains(t.id) {
            // Lo mismo, a la misma hora y en otra red es una sola publicación.
            if let i = grupos.firstIndex(where: { g in !g.contains { $0.paquete.red == t.paquete.red } && Self.esLaMisma(g[0], t) }) { grupos[i].append(t) } else { grupos.append([t]) }
        }
        let nuevas = grupos.map { g in
            let g = g.sorted { $0.paquete.red == .instagram && $1.paquete.red != .instagram }
            var p = Paquete.desarmar(g.map(\.paquete), marca: g[0].marca, fecha: g[0].fecha)
            p.notas = "Se programó directo en la nube."
            p.envios = g.map { t in
                var e = Envio(id: t.id, red: t.paquete.red, motor: .nube, estado: t.espera ? .programado : (t.estado.estado == "publicado" ? .publicado : .fallido))
                e.idsRemotos = t.estado.ids; e.enlace = t.estado.enlace; e.error = t.estado.error; e.nota = t.estado.nota; e.intentos = t.estado.intentos; e.publicadoEl = t.estado.publicadoEl
                return e
            }
            p.recalcularEstado()
            return p
        }
        if !nuevas.isEmpty { cambiar { $0.publicaciones.append(contentsOf: nuevas) } }

        // Los archivos llegan aparte para no detener lo demás. Si algo falla, se intenta con la próxima lista.
        let faltan = datos.publicaciones.compactMap { p -> (UUID, Nube.Trabajo)? in
            guard p.piezas.isEmpty, p.tipo != .texto, p.estado == .programada, let t = lista.first(where: { t in t.espera && p.envios.contains { $0.id == t.id } }) else { return nil }
            return (p.id, t)
        }
        guard !faltan.isEmpty, bajada == nil else { return }
        bajada = Task { [weak self] in
            for (id, t) in faltan { await self?.traerArchivos(id, t) }
            self?.bajada = nil
        }
    }
    private static func esLaMisma(_ a: Nube.Trabajo, _ b: Nube.Trabajo) -> Bool {
        let x = a.paquete, y = b.paquete
        return a.marca == b.marca && abs(a.fecha.timeIntervalSince(b.fecha)) < 1 && x.clase == y.clase
            && x.archivos.map(\.clase) == y.archivos.map(\.clase) && x.archivos.map(\.peso) == y.archivos.map(\.peso) && (!x.archivos.isEmpty || x.texto == y.texto)
    }

    private func traerArchivos(_ id: UUID, _ t: Nube.Trabajo) async {
        guard ocupadas[id] == nil, let p = publicacion(id), p.piezas.isEmpty, let n = try? nube() else { return }
        ocupadas[id] = "Trayendo de la nube"
        defer { ocupadas[id] = nil }
        let nombre = "\(p.tipo.nombre) del \(Formato.con("d 'de' MMMM", t.fecha))"
        var medios: [Medio] = [], piezas: [Pieza] = []
        func traer(_ objeto: String, _ comoSeLlama: String, _ alt: String) async throws -> UUID {
            let u = try await n.bajar(objeto); defer { try? FileManager.default.removeItem(at: u) }
            var m = try await almacen.importar(u, marca: p.marca)
            m.nombre = comoSeLlama; m.altBase = alt; medios.append(m)
            return m.id
        }
        do {
            for (i, a) in t.paquete.archivos.enumerated() {
                let cual = t.paquete.archivos.count > 1 ? "\(nombre), \(i + 1)" : nombre
                var z = Pieza(medio: try await traer(a.ruta, cual, a.alt), alt: a.alt, etiquetados: a.etiquetas.map { .init(usuario: $0.username, x: $0.x ?? 0.5, y: $0.y ?? 0.5) }, portada: Double(a.portadaMs ?? 0) / 1000)
                if let c = a.portada { z.portadaMedio = try await traer(c, "\(cual), portada", "") }
                piezas.append(z)
            }
            guard let hoy = publicacion(id), hoy.piezas.isEmpty else { throw ErrorNave("La publicación cambió.") }
            cambiar { $0.medios.insert(contentsOf: medios.reversed(), at: 0) }
            editar(id) { $0.piezas = piezas }
        } catch { for m in medios { try? FileManager.default.removeItem(at: almacen.ruta(m)) } }
    }

    private func sincronizarMeta() async {
        guard !revisandoMeta else { return }
        revisandoMeta = true; defer { revisandoMeta = false }
        let t = ahora()
        for p in datos.publicaciones {
            guard let f = p.fecha, f.addingTimeInterval(60) <= t else { continue }
            for e in p.envios where e.motor == .meta && e.estado == .programado {
                if let x = e.proximoIntento, x > t { continue }
                guard let id = e.idsRemotos.last else { continue }
                do {
                    let (si, enlace) = try await publicador(p.marca).yaSalio(id, clase: p.tipo)
                    if si {
                        var nota: String?
                        let c = p.facebook.primerComentario.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !c.isEmpty { do { try await publicador(p.marca).comentar(id, c) } catch { nota = "Salió, pero no se pudo dejar el primer comentario." } }
                        editarEnvio(p.id, e.red) { $0.estado = .publicado; $0.enlace = enlace; $0.publicadoEl = f; $0.error = nil; $0.nota = nota }
                        if preferencias.avisarAlPublicar, t.timeIntervalSince(f) < 3600 { avisar("Salió en \(e.red.nombre)", p.nombreVisible, p.id) }
                    }
                    else { editarEnvio(p.id, e.red) { $0.proximoIntento = t.addingTimeInterval(120) } }
                } catch { editarEnvio(p.id, e.red) { $0.proximoIntento = t.addingTimeInterval(300) } }
            }
        }
    }

    public func actualizarReacciones(_ m: Marca) async {
        guard let pub = try? publicador(m) else { return }
        let recientes = datos.publicaciones.filter { $0.marca == m && $0.yaSalio && $0.tipo != .historia }.sorted { ($0.fecha ?? .distantPast) > ($1.fecha ?? .distantPast) }.prefix(30)
        for p in recientes {
            for e in p.envios where e.estado == .publicado && e.red.publicaSola {
                guard let id = e.idsRemotos.last, let r = try? await pub.reacciones(id, red: e.red) else { continue }
                editarEnvio(p.id, e.red) { $0.meGusta = r.meGusta; $0.comentarios = r.comentarios }
            }
        }
    }

    // MARK: Cuentas

    /// Recibe el permiso que la persona obtuvo en Meta. No se escribe en ningún archivo.
    public func buscarPaginas(token: String) async {
        let limpio = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        conexion = .buscando
        do {
            var t = limpio, vence: Date? = ahora().addingTimeInterval(3600)
            if let s = caja.leer("meta.secreto"), !s.isEmpty, !preferencias.appID.isEmpty,
               let largo = try? await ConexionMeta.alargar(hacerGraph(limpio, preferencias.versionAPI), appID: preferencias.appID, secreto: s) {
                t = largo; vence = ahora().addingTimeInterval(60 * 86400)
            }
            let g = hacerGraph(t, preferencias.versionAPI)
            let dados = (try? await ConexionMeta.concedidos(g)) ?? []
            // Anuncios y WhatsApp usan el permiso de la persona, no el de la página. Va al Llavero como los demás.
            try caja.guardar("meta.usuario", t)
            cambiar { $0.permisos = dados.sorted(); $0.permisoVence = vence }
            await buzon.renovarWhatsApp()
            let p = try await ConexionMeta.paginas(g)
            conexion = p.isEmpty ? .error("Ese permiso no da acceso a ninguna página. Al conectar, marca las páginas de NAVE.") : .paginas(p)
        } catch { conexion = .error(ErrorNave.de(error).mensaje) }
    }

    @discardableResult
    public func asignar(_ pg: PaginaDisponible, a m: Marca) async -> Bool {
        guard pg.puedePublicar else { decir("Tu usuario no puede publicar en \(pg.nombre).", error: true); return false }
        do { try caja.guardar("meta.\(m.rawValue)", pg.token) } catch { decir(ErrorNave.de(error).mensaje, error: true); return false }
        // Si es la misma página, la nube ya la conoce: mientras recibe el permiso nuevo sigue siendo suya.
        let antes = cuenta(m), enNube = antes?.paginaID == pg.id && antes?.enNube == true
        cambiar { $0.cuentas[m.rawValue] = CuentaMeta(paginaID: pg.id, paginaNombre: pg.nombre, instagramID: pg.instagramID, instagramUsuario: pg.instagramUsuario, enNube: enNube) }
        buzon.revisarPronto()
        decir("\(m.nombre) quedó conectada con \(pg.nombre).")
        if nubeActiva { await llevarCuentaANube(m) }
        return true
    }

    /// Las páginas a las que da acceso la última entrada con Facebook, sin pedir la contraseña otra vez.
    public func paginasDisponibles() async throws -> [PaginaDisponible] {
        guard let t = tokenPersona else { throw ErrorNave("Entra con Facebook para ver tus páginas.", reconectar: true) }
        return try await ConexionMeta.paginas(hacerGraph(t, preferencias.versionAPI))
    }

    /// Lo que Facebook guarda programado en la página de una marca. Al cambiar de página hay que pasarlo.
    public func programadasEnFacebook(_ m: Marca) -> [Publicacion] {
        datos.publicaciones.filter { $0.marca == m && $0.estado == .programada && $0.envios.contains { $0.motor == .meta && $0.estado == .programado } }
    }

    /// Vuelve a vincular una sola marca. La otra no se toca. Con la misma página renueva el permiso;
    /// con otra, retira lo que estaba programado en la anterior y lo programa en la nueva a la misma hora.
    @discardableResult
    public func vincular(_ pg: PaginaDisponible, a m: Marca) async -> Bool {
        guard let antes = cuenta(m), antes.paginaID != pg.id else {
            let bien = await asignar(pg, a: m)
            if bien, toast?.esError != true { decir("\(m.nombre) se vinculó otra vez con \(pg.nombre).") }
            return bien
        }
        guard pg.puedePublicar else { decir("Tu usuario no puede publicar en \(pg.nombre).", error: true); return false }
        var pasar: [Publicacion] = []
        for p in programadasEnFacebook(m) {
            if await soltarEnvios(p) { pasar.append(p); editar(p.id) { $0.envios = []; $0.estado = .planificada } }
            else {
                for x in pasar { await programar(x) }
                decir("\(m.nombre) sigue en \(antes.paginaNombre): no se pudo retirar «\(p.nombreVisible.prefix(40))», que está programada ahí. Renueva primero la página actual y vuelve a intentar.", error: true)
                return false
            }
        }
        let bien = await asignar(pg, a: m)
        if bien { buzon.olvidarRedes(m) }
        for x in pasar { await programar(x) }
        let sin = pasar.filter { x in publicacion(x.id)?.envios.contains { $0.estado == .fallido } != false }.count
        if sin > 0 { decir("\(m.nombre) cambió de página, pero \(sin == 1 ? "una publicación no se pudo" : "\(sin) publicaciones no se pudieron") programar otra vez. Revisa Actividad.", error: true) }
        else if bien, toast?.esError != true { decir("\(m.nombre) ahora usa \(pg.nombre).\(pasar.isEmpty ? "" : " Lo programado pasó a la página nueva.")") }
        return bien
    }

    public func llevarCuentaANube(_ m: Marca) async {
        guard let c = cuenta(m), let t = caja.leer("meta.\(m.rawValue)") else { return }
        do { try await nube().guardarCuenta(m, c, token: t); cambiar { $0.cuentas[m.rawValue]?.enNube = true } }
        catch { decir("La nube no recibió la cuenta: \(ErrorNave.de(error).mensaje)", error: true) }
    }

    public func desconectar(_ m: Marca) async {
        if cuenta(m)?.enNube == true { try? await nube().quitarCuenta(m) }
        caja.borrar("meta.\(m.rawValue)")
        cambiar { $0.cuentas[m.rawValue] = nil }
        decir("\(m.nombre) quedó desconectada.")
    }

    public var planificadasPorSalir: [Publicacion] {
        datos.publicaciones.filter { $0.estado == .planificada && $0.marca == marca && ($0.fecha ?? .distantPast) > ahora() && cuenta($0.marca) != nil }
    }
    public func programarPlanificadas() async { for p in planificadasPorSalir { await programar(p) } }

    public func buscarLugares(_ t: String) async throws -> [(id: String, nombre: String, detalle: String)] {
        guard let k = caja.leer("meta.\(marca.rawValue)") else { throw ErrorNave("Conecta la cuenta para buscar lugares.") }
        return try await ConexionMeta.lugares(hacerGraph(k, preferencias.versionAPI), t)
    }

    // MARK: Nube

    public func vincularNube(url: String, nombre: String) async -> Bool {
        do {
            let llave = caja.leer("nube.llave") ?? Nube.nuevaLlave()
            try await hacerNube(url, llave).vincular(nombre: nombre)
            try caja.guardar("nube.llave", llave)
            preferir { $0.nubeURL = url; $0.nubeActiva = true }
            for m in Marca.allCases where cuenta(m) != nil { await llevarCuentaANube(m) }
            await sincronizarNube(forzar: true)
            return true
        } catch { nubeBien = false; nubeEstado = ErrorNave.de(error).mensaje; return false }
    }

    /// Recorre todo el camino de la nube sin publicar nada en las redes.
    public func ensayarNube(con archivo: URL, en segundos: Double = 20) async throws -> UUID {
        let n = try nube(), id = UUID()
        var q = Paquete(red: .instagram, clase: .imagen, texto: "Ensayo", archivos: [.init(clase: .imagen, ruta: archivo.path, peso: 0)])
        q = try await n.subir(q)
        try await n.programar(id: id, marca: marca, fecha: Date().addingTimeInterval(segundos), paquete: q, ensayo: true)
        return id
    }
    public func consultarEnsayo(_ id: UUID) async throws -> Nube.EstadoTrabajo? { try await nube().consultar([id]).first }

    // MARK: Respaldo

    public func exportarRespaldo(a u: URL) throws { try Almacen.codificador(bonito: true).encode(datos).write(to: u, options: .atomic) }
    public func restaurar(desde u: URL) throws {
        guard let d = try? Data(contentsOf: u), var x = try? Almacen.decodificador().decode(Datos.self, from: d) else { throw ErrorNave("Ese archivo no es un respaldo de NAVE Señal.") }
        x.cuentas = datos.cuentas; x.preferencias = datos.preferencias; x.soltar(datos.nubeSoltados)
        let anterior = datos
        cambiar { $0 = x }
        decir("Se restauró el respaldo.") { [weak self] in self?.cambiar { $0 = anterior } }
    }
}

public enum Formato {
    static let es = Locale(identifier: "es_SV")
    public static func con(_ patron: String, _ d: Date) -> String {
        let f = DateFormatter(); f.locale = es; f.dateFormat = patron
        return f.string(from: d)
    }
    public static func hora(_ d: Date) -> String { con("h:mm a", d) }
    public static func fechaHora(_ d: Date) -> String { con("EEEE d 'de' MMMM, h:mm a", d) }
    /// Entiende «9», «9:30», «930», «9:30 pm», «6 p. m.» y «18:45». De 1 a 6 sin aclarar se toma como tarde.
    public static func leerHora(_ t: String) -> (Int, Int)? {
        let s = t.lowercased(), n = s.filter(\.isNumber), tarde = s.contains("p"), manana = s.contains("a")
        let partes = s.split { !$0.isNumber }.compactMap { Int($0) }
        var h: Int, m = 0
        if partes.count >= 2 { h = partes[0]; m = partes[1] }
        else if n.count >= 3, n.count <= 4, let v = Int(n) { h = v / 100; m = v % 100 }
        else if n.count <= 2, let v = Int(n) { h = v } else { return nil }
        guard (0...23).contains(h), (0...59).contains(m) else { return nil }
        if tarde, h < 12 { h += 12 } else if manana, h == 12 { h = 0 } else if !tarde, !manana, (1...6).contains(h), !s.hasPrefix("0") { h += 12 }
        return (h, m)
    }
    public static func peso(_ b: Int64) -> String { b < 1_000_000 ? "\(max(1, b / 1000)) KB" : String(format: "%.1f MB", Double(b) / 1_000_000) }
}

/// Con qué arranca la app la primera vez. Son datos vigentes de NAVE, todos editables.
public enum Semilla {
    static let distribucion = TextoGuardado(nombre: "/distribucion · Cómo acomodar la sala", contenido: """
        ¿Qué tipo de distribución te gustaría?

        Tenemos:

        1. *Formato auditorio*: perfecto para charlas, presentaciones y conferencias.
        2. *Formato escuela*: ideal para clases, talleres prácticos y sesiones de trabajo.
        3. *Formato cóctel*: especial para reuniones sociales y eventos para conocer y convivir en ambientes más cercanos.
        """, clase: .respuesta, marca: .cafe)
    /// Agrega una sola vez lo que trae cada versión. Si después se quita o se edita, no vuelve a aparecer.
    static func ponerAlDia(_ d: inout Datos) -> Bool {
        guard d.version < 2 else { return false }
        d.version = 2
        if let i = d.textos.lastIndex(where: { $0.clase == .respuesta && $0.marca == .cafe && $0.nombre.hasPrefix("/") }), !d.textos.contains(where: { $0.nombre.hasPrefix("/distribucion") }) {
            d.textos.insert(distribucion, at: i + 1)
        }
        return true
    }
    public static func datos() -> Datos {
        var d = Datos()
        d.version = 2
        d.fechas = [
            .init(nombre: "Nochebuena", mes: 12, dia: 24, cerrado: true), .init(nombre: "Navidad", mes: 12, dia: 25, cerrado: true),
            .init(nombre: "Fin de año", mes: 12, dia: 31, cerrado: true), .init(nombre: "Año Nuevo", mes: 1, dia: 1, cerrado: true),
            .init(nombre: "San Valentín", mes: 2, dia: 14), .init(nombre: "Día de la Mujer", mes: 3, dia: 8), .init(nombre: "Día de la Madre", mes: 5, dia: 10),
            .init(nombre: "Día del Padre", mes: 6, dia: 17), .init(nombre: "Independencia", mes: 9, dia: 15),
            .init(nombre: "Día Internacional del Café", mes: 10, dia: 1, marca: .cafe),
        ]
        for dia in 2...7 { d.franjas.append(.init(marca: .cafe, dia: dia, hora: 7, minuto: 30)); d.franjas.append(.init(marca: .cafe, dia: dia, hora: 12, minuto: 0)) }
        d.franjas.append(.init(marca: .cafe, dia: 1, hora: 9, minuto: 0))
        for dia in 3...5 { d.franjas.append(.init(marca: .systems, dia: dia, hora: 9, minuto: 0)) }
        d.textos = [
            .init(nombre: "Horario", contenido: "Lunes a sábado de 7:00 a. m. a 7:00 p. m.\nDomingo de 7:00 a. m. a 6:00 p. m.", clase: .texto, marca: .cafe),
            .init(nombre: "Dirección", contenido: "#242, Pasaje Los Pinos, Colonia Escalón. Parqueo interno.", clase: .texto, marca: .cafe),
            .init(nombre: "Reservar una sala", contenido: "Llama o escribe por WhatsApp al +503 2501 5032.", clase: .texto, marca: .cafe),
            .init(nombre: "Diagnóstico", contenido: "Agenda tu diagnóstico: marketing@nave.company", clase: .texto, marca: .systems),
            .init(nombre: "Café", contenido: "#NaveCafé #SanSalvador #ColoniaEscalón", clase: .hashtags, marca: .cafe),
            .init(nombre: "Systems", contenido: "#NaveSystems", clase: .hashtags, marca: .systems),
        ]
        return d
    }
}
