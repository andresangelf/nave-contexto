import SwiftUI
import NaveCore
import UserNotifications
import ServiceManagement
import IOKit.pwr_mgt
import UniformTypeIdentifiers

enum Seccion: String, CaseIterable { case calendario, mensajes, resultados, biblioteca, actividad, ajustes
    var nombre: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}
enum VistaCal: String, CaseIterable { case mes, semana, lista, cuadricula
    var nombre: String { self == .cuadricula ? "Cuadrícula" : rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
}
enum SeccionAjustes: String, CaseIterable { case cuentas, mensajes, agente, nube, horarios, fechas, app, datos
    var nombre: String { ["cuentas": "Cuentas", "mensajes": "Mensajes y resultados", "agente": "Respuestas con IA", "nube": "Nube", "horarios": "Horarios", "fechas": "Fechas clave", "app": "Avisos y apariencia", "datos": "Datos y respaldo"][rawValue]! }
}

/// Lo que la persona tiene abierto en pantalla.
@MainActor @Observable final class Mesa {
    let central: Central
    let demo: Bool
    @ObservationIgnored var largo = false          // solo para las capturas de diseño
    var seccion: Seccion = .calendario
    var vista: VistaCal = .mes
    var ancla = Date()
    var elegida: UUID?
    var editor: Publicacion?
    @ObservationIgnored var original: Publicacion?
    var redFiltro: Red?
    var estadoFiltro: Estado?
    var busqueda = ""
    var ajustes: SeccionAjustes = .cuentas
    var confirmar: Confirmacion?
    /// Marca cuya página se está volviendo a vincular.
    var vinculando: Marca?
    // Mensajes
    enum Cuales: String, CaseIterable { case todas = "Todas", sinLeer = "Sin leer", sinResponder = "Sin responder", archivadas = "Archivadas" }
    var conversacion: String?
    var canal: Canal?
    var cuales: Cuales = .todas
    var buscaMensajes = ""
    // Resultados
    enum QueMedir: String, CaseIterable { case campanas = "Campañas", redes = "Redes" }
    enum Serie: String, CaseIterable { case inversion = "Inversión", alcance = "Alcance", clics = "Clics", conversaciones = "Conversaciones"
        var valor: (Cifras) -> Double { switch self { case .inversion: { $0.gasto }; case .alcance: { $0.alcance }; case .clics: { $0.clics }; case .conversaciones: { $0.conversaciones } } }
    }
    var queMedir: QueMedir = .campanas
    var serie: Serie = .inversion
    var periodo: Periodo = .dias30
    var desde = Date().mas(-30)
    var hasta = Date().mas(-1)
    var rango: Rango { periodo == .propio ? Rango(desde: min(desde, central.ahora()), hasta: min(hasta, central.ahora())) : Rango(periodo, hoy: central.ahora()) }
    /// Lee con el permiso de la persona: cuentas publicitarias y números de WhatsApp.
    var graphPersona: Graph? { central.tokenPersona.map { central.hacerGraph($0, central.preferencias.versionAPI) } }

    struct Confirmacion { var titulo: String, detalle: String, boton: String, accion: () -> Void }

    init(central: Central, demo: Bool) { self.central = central; self.demo = demo }

    var marca: Marca { get { central.marca } set { elegida = nil; conversacion = nil; central.preferir { $0.marcaActiva = newValue } } }

    var visibles: [Publicacion] {
        central.publicaciones.filter { p in
            p.marca == marca && (redFiltro == nil || p.redes.contains(redFiltro!)) && (estadoFiltro == nil || p.estado == estadoFiltro)
                && (busqueda.isEmpty || [p.titulo, p.texto, p.notas, p.etiquetas.joined(separator: " ")].contains { $0.localizedStandardContains(busqueda) })
        }.sorted { ($0.fecha ?? .distantFuture) < ($1.fecha ?? .distantFuture) }
    }
    func deDia(_ d: Date) -> [Publicacion] { visibles.filter { $0.fecha.map { Calendar.nave.isDate($0, inSameDayAs: d) } ?? false } }
    func clave(_ d: Date) -> [FechaClave] { central.datos.fechas.filter { ($0.marca == nil || $0.marca == marca) && $0.cae(en: d) } }

    func crear(fecha: Date? = nil, medios: [Medio] = [], tipo: Tipo? = nil) {
        let t = tipo ?? (medios.count > 1 ? .carrusel : (medios.first?.clase == .video && medios.first?.esVertical == true ? .reel : (medios.first?.esVertical == true ? .historia : .post)))
        var p = Publicacion(marca: marca, tipo: t, piezas: medios.map { Pieza(medio: $0.id, alt: $0.altBase) }, fecha: fecha)
        if let c = central.cuenta(marca), c.instagramID == nil { p.redes = [.facebook] }
        original = nil; editor = p; elegida = nil
    }
    /// Una publicación que aún no sale a la cola puede cambiar de marca.
    var puedeCambiarMarca: Bool { guard let e = editor else { return true }; return e.estado == .borrador || e.estado == .planificada }
    func cambiarMarca(_ m: Marca) { marca = m; editor?.marca = m }
    func editar(_ p: Publicacion) { original = p; editor = p }

    /// Cierra el editor. Lo escrito se conserva como borrador si vale la pena.
    func cerrarEditor() {
        guard let e = editor else { return }
        if let o = original, e != o, !(o.estado == .borrador || o.estado == .planificada) {
            confirmar = .init(titulo: "¿Descartar los cambios?", detalle: "La publicación ya está programada y sigue como estaba.", boton: "Descartar") { [weak self] in self?.editor = nil; self?.original = nil }
            return
        }
        if e != original, !e.piezas.isEmpty || !e.texto.isEmpty || !e.titulo.isEmpty { central.guardar(e); central.decir("Se guardó como borrador.") }
        editor = nil; original = nil
    }

    func elegirArchivos(varios: Bool = true, soloImagen: Bool = false) -> [URL] {
        let p = NSOpenPanel()
        p.allowsMultipleSelection = varios; p.canChooseDirectories = false; p.allowedContentTypes = soloImagen ? [.image] : [.image, .mpeg4Movie, .quickTimeMovie, .movie]
        p.prompt = "Agregar"; p.message = "Elige fotos o videos"
        return p.runModal() == .OK ? p.urls : []
    }
    func confirmarEliminar(_ p: Publicacion) {
        confirmar = .init(titulo: p.yaSalio ? "¿Quitar del calendario?" : "¿Eliminar esta publicación?",
                          detalle: p.yaSalio ? "Se borra solo de esta app. En las redes sigue publicada." : (p.estado == .programada ? "También se retira de Facebook y de la nube. No va a salir." : "Puedes deshacerlo justo después."),
                          boton: p.yaSalio ? "Quitar" : "Eliminar") { [weak self] in
            self?.elegida = nil; Task { await self?.central.eliminar(p.id) }
        }
    }
    func abrir(_ id: String) {
        guard let c = central.buzon.conversacion(id) else { if id == "whatsapp" { cerrarEditor(); seccion = .mensajes }; return }
        cerrarEditor(); if marca != c.marca { marca = c.marca }
        canal = nil; cuales = .todas; buscaMensajes = ""; seccion = .mensajes; conversacion = id
    }
    func archivar(_ c: Conversacion) { central.buzon.archivar(c.id, !c.archivada); if !c.archivada, conversacion == c.id { conversacion = nil } }
    func confirmarBorrar(_ c: Conversacion) {
        confirmar = .init(titulo: "¿Borrar la conversación con \(c.nombre)?", detalle: c.canal == .whatsapp ? "Se borra de esta Mac y de la nube, y no se puede deshacer. En el celular sigue igual." : "Se borra de esta Mac y no se puede deshacer. En \(c.canal.nombre) sigue igual, y lo que la nube haya guardado para la IA se borra solo a los 180 días.", boton: "Borrar") { [weak self] in
            Task { if await self?.central.buzon.borrar(c.id) == true, self?.conversacion == c.id { self?.conversacion = nil } }
        }
    }
    func confirmarPublicar(_ p: Publicacion) {
        let r = p.redesOrdenadas.map(\.nombre).formatted(.list(type: .and).locale(Locale(identifier: "es")))
        confirmar = .init(titulo: "¿Publicar ahora?", detalle: "Sale en \(r) de \(p.marca.nombre) en cuanto confirmes.", boton: "Publicar ahora") { [weak self] in
            self?.editor = nil; self?.original = nil; self?.elegida = p.id
            Task { await self?.central.publicarAhora(p) }
        }
    }
}

extension Calendar {
    /// La semana empieza el lunes, como en los paneles de NAVE.
    static let nave: Calendar = { var c = Calendar(identifier: .gregorian); c.firstWeekday = 2; c.locale = Locale(identifier: "es_SV"); return c }()
}
extension Date {
    var inicioSemana: Date { Calendar.nave.dateInterval(of: .weekOfYear, for: self)!.start }
    func mas(_ n: Int, _ c: Calendar.Component = .day) -> Date { Calendar.nave.date(byAdding: c, value: n, to: self)! }
    func conHora(de o: Date) -> Date { let k = Calendar.nave.dateComponents([.hour, .minute], from: o); return Calendar.nave.date(bySettingHour: k.hour!, minute: k.minute!, second: 0, of: self)! }
}

/// Avisos, sueño de la Mac y arranque. Lo que toca al sistema vive aquí.
@MainActor final class Sistema: NSObject, UNUserNotificationCenterDelegate {
    let mesa: Mesa
    private var despierta: IOPMAssertionID = 0
    private var reloj: Task<Void, Never>?
    private var puedeAvisar: Bool { Bundle.main.bundleIdentifier != nil && !mesa.demo }

    init(_ m: Mesa) {
        mesa = m; super.init()
        m.central.avisar = { [weak self] t, c, id in self?.avisar(t, c, id) }
        m.central.buzon.avisar = { [weak self] t, c, id in self?.avisarMensaje(t, c, id) }
        m.central.recordar = { [weak self] p, r in self?.prepararAMano(p, r) }
    }
    /// Archivos recibidos que se abrieron para verlos. Se borran al abrir la app.
    static let temporales = FileManager.default.temporaryDirectory.appendingPathComponent("NAVE Senal recibidos")
    func arrancar() {
        try? FileManager.default.removeItem(at: Self.temporales)
        if puedeAvisar { UNUserNotificationCenter.current().delegate = self }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in try? await Task.sleep(for: .seconds(4)); await self?.mesa.central.latido() }
        }
        reloj = Task { [weak self] in
            while !Task.isCancelled { await self?.mesa.central.latido(); self?.cuidarSueno(); self?.contarEnElDock(); try? await Task.sleep(for: .seconds(15)) }
        }
    }
    func pedirPermiso() { if puedeAvisar { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } } }

    /// Si esta Mac debe publicar en los próximos minutos, no se duerme sola.
    private func cuidarSueno() {
        let hace = mesa.central.pendienteLocalPronto
        if hace, despierta == 0 { IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleSystemSleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), "NAVE Señal va a publicar" as CFString, &despierta) }
        if !hace, despierta != 0 { IOPMAssertionRelease(despierta); despierta = 0 }
    }
    private func avisar(_ t: String, _ c: String, _ id: UUID?) {
        guard puedeAvisar else { return }
        let n = UNMutableNotificationContent(); n.title = t; n.body = c; n.sound = .default
        if let id { n.userInfo = ["id": id.uuidString] }
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: n, trigger: nil))
    }
    private func avisarMensaje(_ t: String, _ c: String, _ id: String) {
        guard puedeAvisar else { return }
        let n = UNMutableNotificationContent(); n.title = t; n.body = String(c.prefix(180)); n.sound = .default; n.threadIdentifier = id; n.userInfo = ["conversacion": id]
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: n, trigger: nil)); contarEnElDock()
    }
    private func contarEnElDock() { let n = mesa.central.preferencias.avisarMensajes ? Marca.allCases.reduce(0) { $0 + mesa.central.buzon.sinLeer($1) } : 0; NSApp.dockTile.badgeLabel = n > 0 ? "\(n)" : nil }
    nonisolated func userNotificationCenter(_ c: UNUserNotificationCenter, willPresent n: UNNotification) async -> UNNotificationPresentationOptions { [.banner, .sound] }
    nonisolated func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        let u = r.notification.request.content.userInfo, id = (u["id"] as? String).flatMap(UUID.init), k = u["conversacion"] as? String
        await MainActor.run { NSApp.activate(ignoringOtherApps: true); NSApp.windows.first { $0.title == "NAVE Señal" }?.makeKeyAndOrderFront(nil); if let k { mesa.abrir(k) }; if let id { mesa.seccion = .calendario; mesa.elegida = id; if let f = mesa.central.publicacion(id)?.fecha { mesa.ancla = f } } }
    }

    /// Para LinkedIn y TikTok: copia el texto y deja los archivos listos en una carpeta.
    func prepararAMano(_ p: Publicacion, _ red: Red) { Self.copiar(p.texto(para: red)) }
    static func copiar(_ t: String) { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(t, forType: .string) }
    static func sitio(_ r: Red) -> URL { URL(string: ["instagram": "https://www.instagram.com/", "facebook": "https://business.facebook.com/latest/composer", "linkedin": "https://www.linkedin.com/company/", "tiktok": "https://www.tiktok.com/upload"][r.rawValue]!)! }

    static func arranque(_ si: Bool) -> Bool {
        do { if si { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }; return true } catch { return false }
    }
}
