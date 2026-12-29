import SwiftUI
import NaveCore

final class Delegado: NSObject, NSApplicationDelegate {
    @MainActor static var sistema: Sistema?
    func applicationDidFinishLaunching(_ n: Notification) { MainActor.assumeIsolated { if Recorrido.carpeta != nil, let s = Self.sistema { Recorrido.correr(s.mesa) } else { Self.sistema?.arrancar() } } }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ n: Notification) { MainActor.assumeIsolated { Self.sistema?.mesa.central.almacen.esperarEscritura(); Self.sistema?.mesa.central.buzon.esperarEscritura() } }
}

struct NaveSenalApp: App {
    @NSApplicationDelegateAdaptor(Delegado.self) var delegado
    @State private var mesa: Mesa
    init() {
        if Recorrido.carpeta != nil, let c = try? Recorrido.central() {
            let m = Mesa(central: c, demo: true); _mesa = State(initialValue: m); Delegado.sistema = Sistema(m); return
        }
        let a: Almacen
        do { a = try Almacen() } catch {
            let m = NSAlert(); m.messageText = "NAVE Señal no pudo abrir su carpeta"; m.informativeText = error.localizedDescription; m.runModal(); exit(1)
        }
        let m = Mesa(central: Central(almacen: a, caja: Self.llavero()), demo: false)
        _mesa = State(initialValue: m); Delegado.sistema = Sistema(m)
    }
    static func llavero() -> CajaSegura { guard let l = LlaveroFijo() else { return Llavero() }; l.preparar(); return l }
    var body: some Scene {
        Window("NAVE Señal", id: "principal") {
            Principal().environment(mesa).frame(minWidth: 1200, minHeight: 720).preferredColorScheme(mesa.esquema)
        }
        .windowStyle(.hiddenTitleBar).defaultSize(width: 1380, height: 880)
        .commands { Ordenes(mesa: mesa) }
        MenuBarExtra { MenuBarra().environment(mesa).preferredColorScheme(mesa.esquema) } label: { Image(nsImage: Instantaneas.simboloMenu) }.menuBarExtraStyle(.window)
    }
}

extension Mesa {
    var esquema: ColorScheme? { switch central.preferencias.apariencia { case .claro: .light; case .oscuro: .dark; case .sistema: nil } }
}

struct Ordenes: Commands {
    var mesa: Mesa
    var body: some Commands {
        CommandGroup(replacing: .newItem) { Button("Nueva publicación") { mesa.crear(fecha: mesa.central.siguienteFranja(mesa.marca)) }.keyboardShortcut("n") }
        CommandGroup(replacing: .appSettings) { Button("Ajustes…") { mesa.cerrarEditor(); mesa.seccion = .ajustes }.keyboardShortcut(",") }
        CommandMenu("Ir a") {
            ForEach(Array(Seccion.allCases.enumerated()), id: \.element) { i, s in Button(s.nombre) { mesa.cerrarEditor(); mesa.seccion = s }.keyboardShortcut(KeyEquivalent(Character("\(i + 1)"))) }
            Divider()
            ForEach(Marca.allCases) { m in Button(m.nombre) { mesa.cerrarEditor(); mesa.marca = m } }
        }
    }
}

struct Principal: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        @Bindable var c = mesa.central
        VStack(spacing: 0) {
            Barra()
            Raya()
            ZStack {
                Group {
                    switch mesa.seccion {
                    case .calendario: CalendarioVista()
                    case .mensajes: MensajesVista()
                    case .resultados: ResultadosVista()
                    case .biblioteca: BibliotecaVista()
                    case .actividad: ActividadVista()
                    case .ajustes: AjustesVista()
                    }
                }.allowsHitTesting(mesa.editor == nil).accessibilityHidden(mesa.editor != nil)
                if mesa.editor != nil { EditorVista().transition(.move(edge: .bottom)) }
            }.animation(.easeOut(duration: 0.2), value: mesa.editor?.id).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Tono.fondo).ignoresSafeArea()
        .overlay(alignment: .bottom) {
            if let t = c.toast { VistaToast(toast: t) { c.toast = nil }.padding(.bottom, 84).transition(.opacity).task(id: t.id) { try? await Task.sleep(for: .seconds(t.esError ? 10 : 6)); if !Task.isCancelled, c.toast?.id == t.id { c.toast = nil } } }
        }.animation(.easeOut(duration: 0.18), value: c.toast?.id)
        .overlay { if let k = mesa.confirmar { Pregunta(k: k) { mesa.confirmar = nil } } }
        .onAppear { if !mesa.demo { Delegado.sistema?.pedirPermiso() } }
    }
}

struct Barra: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 14) {
                Logo.marca(mesa.marca).frame(height: 21)
                Text("Señal").font(Letra.mono(13, "Medium")).tracking(1.6).textCase(.uppercase).foregroundStyle(Tono.suave)
            }.fixedSize().padding(.trailing, 32).frame(minWidth: 252, alignment: .leading)
            HStack(spacing: 26) {
                ForEach(Seccion.allCases, id: \.self) { s in
                    let si = mesa.seccion == s, n = s == .mensajes ? mesa.central.buzon.sinLeer(mesa.marca) : s == .actividad ? mesa.central.publicaciones.filter { p in p.marca == mesa.marca && p.envios.contains { $0.estado == .fallido || $0.estado == .avisado } }.count : 0
                    Button { if mesa.editor != nil { mesa.cerrarEditor() }; mesa.seccion = s } label: {
                        HStack(spacing: 7) { Text(s.nombre).font(Letra.std(15, si ? 650 : 450)).foregroundStyle(Tono.tinta); if n > 0 { Text("\(n)").font(Letra.mono(13, "Bold")).foregroundStyle(Tono.alerta) } }
                            .frame(height: 64).overlay(alignment: .bottom) { Rectangle().fill(si ? Tono.ignicion : .clear).frame(height: 3) }.tocable()
                    }.buttonStyle(.plain).accessibilityAddTraits(si ? .isSelected : [])
                }
            }
            Spacer(minLength: 20)
            HStack(spacing: 14) {
                if mesa.puedeCambiarMarca { Segmentos(opciones: Marca.allCases.map { ($0, $0.corto) }, valor: Binding(get: { mesa.marca }, set: { mesa.cambiarMarca($0) }), alto: 34) }
                if mesa.editor == nil { Button("Crear") { mesa.crear(fecha: mesa.central.siguienteFranja(mesa.marca)) }.buttonStyle(.primario) }
            }
        }.padding(.leading, 92).padding(.trailing, 32).frame(height: 64)
    }
}

struct Pregunta: View {
    var k: Mesa.Confirmacion, cerrar: () -> Void
    var body: some View {
        ZStack {
            Tono.noche.opacity(0.55).ignoresSafeArea().onTapGesture(perform: cerrar)
            VStack(alignment: .leading, spacing: 14) {
                Text(k.titulo).font(Letra.std(23, 700)).foregroundStyle(Tono.tinta)
                Text(k.detalle).font(Letra.std(15)).lineSpacing(3).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) { Spacer(); Button("Cancelar", action: cerrar).buttonStyle(.secundario).keyboardShortcut(.cancelAction); Button(k.boton) { cerrar(); k.accion() }.buttonStyle(.primario).keyboardShortcut(.defaultAction) }.padding(.top, 10)
            }.padding(28).frame(width: 440).background(Tono.panel, in: RoundedRectangle(cornerRadius: 6))
        }.accessibilityAddTraits(.isModal)
    }
}

struct MenuBarra: View {
    @Environment(Mesa.self) var mesa
    @Environment(\.openWindow) var abrir
    var body: some View {
        let c = mesa.central, ahora = c.ahora()
        let ps = c.publicaciones.filter { ($0.fecha ?? .distantPast) > ahora && $0.estado != .borrador }.sorted { $0.fecha! < $1.fecha! }.prefix(4)
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text("Lo que viene").font(Letra.std(18, 700)).foregroundStyle(Tono.tinta); Spacer(); if c.nubeActiva { Text(c.nubeBien ? "Nube al día" : "Nube sin respuesta").font(Letra.std(13)).foregroundStyle(c.nubeBien ? Tono.suave : Tono.alerta) } }
            if ps.isEmpty { Text("No hay nada en el calendario.").font(Letra.std(15)).foregroundStyle(Tono.suave) }
            VStack(spacing: 0) {
                ForEach(ps) { p in
                    Button { mesa.marca = p.marca; mesa.seccion = .calendario; mesa.ancla = p.fecha!; mesa.elegida = p.id; mostrar() } label: {
                        HStack(spacing: 12) {
                            Miniatura(p: p, maximo: 120).frame(width: 36, height: 45).clipShape(RoundedRectangle(cornerRadius: 3))
                            VStack(alignment: .leading, spacing: 3) { Text(p.nombreVisible).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta).lineLimit(1); Text("\(p.marca.corto), \(Formato.con("EEE d", p.fecha!).replacingOccurrences(of: ".", with: "")), \(Formato.horaCorta(p.fecha!))").font(Letra.std(13)).foregroundStyle(Tono.suave) }
                            Spacer()
                        }.padding(.vertical, 8).tocable()
                    }.buttonStyle(.plain)
                    Raya()
                }
            }
            let sin = Marca.allCases.map { ($0, c.buzon.sinLeer($0)) }.filter { $0.1 > 0 }
            ForEach(sin, id: \.0) { m, n in Button("\(n) \(n == 1 ? "conversación" : "conversaciones") sin leer en \(m.corto)") { mesa.cerrarEditor(); mesa.marca = m; mesa.seccion = .mensajes; mostrar() }.buttonStyle(.texto) }
            HStack(spacing: 10) {
                Button("Crear") { mesa.crear(fecha: c.siguienteFranja(mesa.marca)); mostrar() }.buttonStyle(.primario)
                Button("Abrir") { mostrar() }.buttonStyle(.secundario)
                Spacer()
                Button("Salir") { NSApp.terminate(nil) }.buttonStyle(EstiloTexto(color: Tono.suave))
            }
        }.padding(20).frame(width: 360).background(Tono.fondo)
    }
    private func mostrar() { abrir(id: "principal"); NSApp.activate(ignoringOtherApps: true) }
}

enum LineaDeComandos {
    /// Ensaya las claves con datos inventados, aparte de las de verdad. Sirve para comprobar que dos versiones seguidas leen sin que macOS pregunte.
    static func llaves(_ q: String) {
        SecKeychainSetUserInteractionAllowed(false)
        guard let l = LlaveroFijo(ensayo: true) else { print("✗ La app no trae la pieza"); exit(1) }
        let viejo = Llavero(servicio: "com.nave.senal.ensayo"), a = "nube.llave", b = "meta.cafe"
        var bien = true; func ver(_ n: String, _ si: Bool) { print(si ? "✓" : "✗", n); bien = bien && si }
        switch q {
        case "guardar": ver("Guarda", (try? l.guardar(a, "uno")) != nil); ver("Lee lo suyo", l.leer(a) == "uno")
        case "leer": ver("Lee lo que guardó la versión anterior", l.leer(a) == "uno"); ver("Lo cambia", (try? l.guardar(a, "uno")) != nil)
        case "heredar":
            ver("Prepara un dato como los de antes", (try? viejo.guardar(b, "dos")) != nil); ver("Lo pasa a la pieza", l.leer(b) == "dos"); viejo.borrar(b)
            ver("Queda en la pieza sin el anterior", LlaveroFijo(ensayo: true)?.leer(b) == "dos")
        // Antes de esta, guarda «meta.systems» con otro programa: security add-generic-password -s com.nave.senal.ensayo -a meta.systems -w tres
        case "ajena": let c = "meta.systems"
            ver("Sin permiso responde vacío", l.leer(c) == nil); ver("Guarda la nueva sin tocar la vieja", (try? l.guardar(c, "cuatro")) != nil && LlaveroFijo(ensayo: true)?.leer(c) == "cuatro")
            l.borrar(c); ver("Lo que se borra no reaparece", l.leer(c) == nil && LlaveroFijo(ensayo: true)?.leer(c) == nil)
            ver("Se puede volver a guardar", (try? l.guardar(c, "cinco")) != nil && LlaveroFijo(ensayo: true)?.leer(c) == "cinco"); l.borrar(c)
        case "borrar": for c in LlaveroFijo.conocidas { l.borrar(c) }; ver("Borra todo el ensayo", LlaveroFijo.conocidas.allSatisfy { LlaveroFijo(ensayo: true)?.leer($0) == nil })
        default: print("Usa guardar, leer, heredar, ajena o borrar"); exit(1)
        }
        exit(bien ? 0 : 1)
    }
    /// Vincula la nube y corre el ensayo con la misma app firmada que se va a usar. No publica nada.
    static func vincular(_ u: String) {
        Task { @MainActor in
            do {
                let c = Central(almacen: try Almacen(), caja: NaveSenalApp.llavero())
                guard await c.vincularNube(url: u, nombre: Host.current().localizedName ?? "Mac") else { print("✗ \(c.nubeEstado ?? "No se vinculó")"); exit(1) }
                print("✓ Mac vinculada")
                try await PruebaNube.correr(c) { print("✓ \($0)") }
                c.almacen.esperarEscritura(); exit(0)
            } catch { print("✗ \(ErrorNave.de(error).mensaje)"); exit(1) }
        }
        RunLoop.main.run()
    }
}
