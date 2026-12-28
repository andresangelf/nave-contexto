import SwiftUI
import NaveCore
import UniformTypeIdentifiers

struct CalendarioVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        @Bindable var mesa = mesa
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                cabecera
                if mesa.central.cuenta(mesa.marca) == nil { AvisoConectar() }
                else if !mesa.central.planificadasPorSalir.isEmpty { avisoPlanificadas }
                switch mesa.vista {
                case .mes: MesVista()
                case .semana: SemanaVista()
                case .lista: ListaVista()
                case .cuadricula: CuadriculaVista()
                }
            }.padding(.horizontal, 32).padding(.top, 26).padding(.bottom, 20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            if let id = mesa.elegida, let p = mesa.central.publicacion(id) {
                Rectangle().fill(Tono.linea).frame(width: 1)
                Detalle(p: p).frame(width: 384).id(id).transition(.move(edge: .trailing))
            }
        }.animation(.easeOut(duration: 0.18), value: mesa.elegida)
    }

    private var titulo: String {
        switch mesa.vista {
        case .mes: return Formato.con("LLLL yyyy", mesa.ancla).capitalizado
        case .semana:
            let a = mesa.ancla.inicioSemana, b = a.mas(6), mismo = Calendar.nave.isDate(a, equalTo: b, toGranularity: .month)
            return mismo ? "\(Formato.con("d", a)) al \(Formato.con("d 'de' MMMM", b))" : "\(Formato.con("d 'de' MMMM", a)) al \(Formato.con("d 'de' MMMM", b))"
        case .lista: return "Todo lo que viene"
        case .cuadricula: return "Así se verá tu perfil"
        }
    }
    private func pasar(_ n: Int) { mesa.ancla = mesa.vista == .mes ? mesa.ancla.mas(n, .month) : mesa.ancla.mas(7 * n) }

    private var cabecera: some View {
        @Bindable var mesa = mesa
        return VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 10) {
                Text(titulo).font(Letra.std(38, 700)).foregroundStyle(Tono.tinta).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 16)
                if mesa.vista == .mes || mesa.vista == .semana {
                    Button { pasar(-1) } label: { Image(systemName: "chevron.left") }.buttonStyle(.cuadrado).accessibilityLabel("Anterior").keyboardShortcut("[", modifiers: .command)
                    Button("Hoy") { mesa.ancla = Date() }.buttonStyle(.plain).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta).padding(.horizontal, 14).frame(height: 36)
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1)).tocable().keyboardShortcut("t", modifiers: .command)
                    Button { pasar(1) } label: { Image(systemName: "chevron.right") }.buttonStyle(.cuadrado).accessibilityLabel("Siguiente").keyboardShortcut("]", modifiers: .command)
                }
            }
            HStack(spacing: 12) {
                Segmentos(opciones: VistaCal.allCases.map { ($0, $0.nombre) }, valor: $mesa.vista)
                Spacer(minLength: 8)
                if mesa.vista != .cuadricula {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.system(size: 13)).foregroundStyle(Tono.suave)
                        TextField("", text: $mesa.busqueda, prompt: Text("Buscar").foregroundStyle(Tono.suave)).textFieldStyle(.plain).font(Letra.std(14)).frame(width: 120)
                    }.padding(.horizontal, 12).frame(height: 36).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1))
                    MenuPildora(titulo: mesa.redFiltro?.nombre ?? "Todas las redes") {
                        Button("Todas las redes") { mesa.redFiltro = nil }
                        ForEach(Red.allCases) { r in Button(r.nombre) { mesa.redFiltro = r } }
                    }
                    MenuPildora(titulo: mesa.estadoFiltro?.nombre ?? "Todos los estados") {
                        Button("Todos los estados") { mesa.estadoFiltro = nil }
                        ForEach(Estado.allCases, id: \.self) { e in Button(e.nombre) { mesa.estadoFiltro = e } }
                    }
                }
            }
        }
    }
    private var avisoPlanificadas: some View {
        let n = mesa.central.planificadasPorSalir.count
        return HStack(spacing: 14) {
            Text(n == 1 ? "Hay 1 publicación planificada que todavía no sale sola." : "Hay \(n) publicaciones planificadas que todavía no salen solas.").font(Letra.std(15)).foregroundStyle(Tono.tinta)
            Button(n == 1 ? "Programarla" : "Programarlas todas") { Task { await mesa.central.programarPlanificadas() } }.buttonStyle(.texto)
            Spacer()
        }
    }
}

struct AvisoConectar: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        HStack(spacing: 14) {
            Text("Conecta la cuenta de \(mesa.marca.nombre) para que las publicaciones salgan solas.").font(Letra.std(15)).foregroundStyle(Tono.tinta)
            Button("Conectar") { mesa.seccion = .ajustes; mesa.ajustes = .cuentas }.buttonStyle(.texto)
            Spacer()
        }
    }
}

extension String { var capitalizado: String { prefix(1).uppercased() + dropFirst() } }

// MARK: - Soltar: una publicación para moverla, o archivos para crear

private struct Recibe: ViewModifier {
    @Environment(Mesa.self) var mesa
    var dia: Date
    @State private var encima = false
    func body(content: Content) -> some View {
        content.overlay { if encima { Rectangle().strokeBorder(Tono.ambar, lineWidth: 2).allowsHitTesting(false) } }
            .onDrop(of: [.fileURL, .utf8PlainText], isTargeted: $encima) { ps in
                let archivos = ps.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
                if !archivos.isEmpty {
                    Task { @MainActor in
                        var u: [URL] = []
                        for p in archivos { if let x = await p.direccion() { u.append(x) } }
                        let m = await mesa.central.importar(u, marca: mesa.marca)
                        if !m.isEmpty { mesa.crear(fecha: mesa.horaPara(dia), medios: m) }
                    }
                    return true
                }
                guard let p = ps.first else { return false }
                _ = p.loadObject(ofClass: String.self) { s, _ in
                    guard let s, let id = UUID(uuidString: s) else { return }
                    Task { @MainActor in if let x = mesa.central.publicacion(id) { await mesa.central.mover(id, a: dia.conHora(de: x.fecha ?? mesa.horaPara(dia))) } }
                }
                return true
            }
    }
}
extension NSItemProvider {
    func direccion() async -> URL? {
        await withCheckedContinuation { c in _ = loadObject(ofClass: URL.self) { u, _ in c.resume(returning: u) } }
    }
}
extension View { func recibe(_ d: Date) -> some View { modifier(Recibe(dia: d)) } }
extension Mesa {
    /// La próxima hora habitual libre de ese día, o las 12:00.
    func horaPara(_ d: Date) -> Date {
        let sem = Calendar.nave.component(.weekday, from: d), ocup = deDia(d).compactMap(\.fecha)
        let h = central.datos.franjas.filter { $0.marca == marca && $0.dia == sem }.compactMap { Calendar.nave.date(bySettingHour: $0.hora, minute: $0.minuto, second: 0, of: d) }.sorted()
        if let l = h.first(where: { x in x > central.ahora() && !ocup.contains { abs($0.timeIntervalSince(x)) < 1800 } }) { return l }
        let m = Calendar.nave.date(bySettingHour: 12, minute: 0, second: 0, of: d)!
        return m > central.ahora() ? m : central.ahora().addingTimeInterval(3600)
    }
}

/// Menú que aparece con clic derecho en cualquier publicación.
struct MenuPublicacion: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion
    var body: some View {
        if p.editable { Button("Editar") { mesa.editar(p) } }
        Button("Duplicar") { mesa.editar(mesa.central.duplicar(p)) }
        if p.editable, p.estado != .programada { Button("Programar") { Task { await mesa.central.programar(p) } }.disabled(p.fecha == nil) }
        if p.editable { Button("Publicar ahora…") { mesa.confirmarPublicar(p) } }
        if p.estado == .programada { Button("Quitar de la cola") { Task { await mesa.central.pausar(p.id) } } }
        Button("Copiar texto") { Sistema.copiar(p.texto) }.disabled(p.texto.isEmpty)
        Button("Guardar como plantilla") { var b = p; b.envios = []; b.fecha = nil; b.estado = .borrador; mesa.central.cambiar { $0.plantillas.append(.init(nombre: String(p.nombreVisible.prefix(40)), base: b)) }; mesa.central.decir("Se guardó en Plantillas.") }
        Divider()
        Button(p.yaSalio ? "Quitar del calendario…" : "Eliminar…") { mesa.confirmarEliminar(p) }
    }
}

// MARK: - Mes

struct MesVista: View {
    @Environment(Mesa.self) var mesa
    private var semanas: [[Date]] {
        let c = Calendar.nave, mes = c.dateInterval(of: .month, for: mesa.ancla)!
        var d = mes.start.inicioSemana, r: [[Date]] = []
        while d < mes.end { r.append((0..<7).map { d.mas($0) }); d = d.mas(7) }
        return r
    }
    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"], id: \.self) { Text($0).rotulo(Tono.ambar).frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 12) }
                }.frame(height: 40)
                GeometryReader { g in
                    let s = semanas, alto = max(108, g.size.height / CGFloat(s.count))
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(s, id: \.first!) { sem in
                                HStack(spacing: 0) {
                                    ForEach(sem, id: \.self) { d in CeldaDia(dia: d, alto: alto).frame(width: g.size.width / 7).overlay(alignment: .leading) { if d != sem[0] { Rectangle().fill(Tono.niebla.opacity(0.12)).frame(width: 1) } } }
                                }.frame(height: alto).overlay(alignment: .top) { Rectangle().fill(Tono.niebla.opacity(0.18)).frame(height: 1) }
                            }
                        }
                    }.scrollIndicators(.never)
                }
            }.background(Tono.tablero).clipShape(RoundedRectangle(cornerRadius: 10))
            Leyenda()
        }
    }
}

struct Leyenda: View {
    var body: some View {
        HStack(spacing: 22) {
            punto("Programada", Tono.ambar); punto("Planificada", Tono.acero); punto("Publicada", Color.par(Tono.espacio, Tono.niebla)); punto("Con error", Tono.ignicion)
            Spacer()
            Text("Arrastra una publicación para moverla. Suelta fotos en un día para crear.").font(Letra.std(13)).foregroundStyle(Tono.suave).lineLimit(1)
        }
    }
    private func punto(_ t: String, _ c: Color) -> some View { HStack(spacing: 7) { Circle().fill(c).frame(width: 9, height: 9); Text(t).font(Letra.std(13)).foregroundStyle(Tono.suave) }.fixedSize() }
}

extension Estado {
    /// Color sobre el tablero oscuro.
    var enTablero: Color {
        switch self {
        case .programada, .publicando: Tono.ambar
        case .borrador, .planificada: Tono.acero
        case .publicada: Tono.niebla
        case .parcial, .conError: Tono.ignicion
        }
    }
}

struct CeldaDia: View {
    @Environment(Mesa.self) var mesa
    var dia: Date, alto: CGFloat
    @State private var encima = false
    var body: some View {
        let hoy = Calendar.nave.isDateInToday(dia), delMes = Calendar.nave.isDate(dia, equalTo: mesa.ancla, toGranularity: .month)
        let ps = mesa.deDia(dia), claves = mesa.clave(dia), cerrado = claves.contains(where: \.cerrado), todas = Int((alto - 37) / 38), caben = ps.count <= todas ? ps.count : max(1, Int((alto - 54) / 38))
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(Formato.con("d", dia)).font(Letra.mono(14, hoy ? "Bold" : "Medium")).foregroundStyle(hoy ? Tono.noche : Tono.crema.opacity(delMes ? 1 : 0.42))
                    .frame(minWidth: 24, minHeight: 24, alignment: hoy ? .center : .leading).background { if hoy { Circle().fill(Tono.ambar).padding(-1) } }
                if let k = claves.first { Text(k.nombre).font(Letra.std(13)).foregroundStyle(Tono.niebla.opacity(delMes ? 0.8 : 0.4)).lineLimit(1) }
                Spacer(minLength: 0)
                if encima, dia.mas(1) > mesa.central.ahora() {
                    Button { mesa.crear(fecha: mesa.horaPara(dia)) } label: { Image(systemName: "plus").font(.system(size: 12, weight: .bold)).foregroundStyle(Tono.crema).frame(width: 24, height: 24) }.buttonStyle(.plain).tocable().help("Crear este día").accessibilityLabel("Crear el \(Formato.con("d 'de' MMMM", dia))")
                }
            }
            if ps.isEmpty, cerrado { Trama().padding(.bottom, 8).padding(.trailing, 10).opacity(delMes ? 1 : 0.4) }
            ForEach(ps.prefix(caben)) { p in FilaCelda(p: p).opacity(delMes ? 1 : 0.55) }
            if ps.count > caben { Button("\(ps.count - caben) más") { mesa.ancla = dia; mesa.vista = .semana }.buttonStyle(EstiloTexto(color: Tono.ambar)).padding(.leading, 2) }
            Spacer(minLength: 0)
        }
        .padding(.leading, 10).padding(.top, 7).padding(.trailing, 6).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(encima ? Tono.niebla.opacity(0.05) : .clear).contentShape(Rectangle())
        .onHover { encima = $0 }.onTapGesture(count: 2) { mesa.crear(fecha: mesa.horaPara(dia)) }.recibe(dia)
    }
}

struct FilaCelda: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion
    var body: some View {
        let si = mesa.elegida == p.id
        Button { mesa.elegida = si ? nil : p.id } label: {
            HStack(spacing: 8) {
                Miniatura(p: p, maximo: 90).frame(width: 27, height: 34).clipShape(RoundedRectangle(cornerRadius: 3))
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 6) {
                        Circle().fill(p.estado.enTablero).frame(width: 7, height: 7)
                        Text(p.fecha.map(Formato.horaCorta) ?? "").font(Letra.mono(13)).foregroundStyle(Tono.niebla).lineLimit(1).fixedSize()
                    }
                    Text(p.nombreVisible).font(Letra.std(13, 500)).foregroundStyle(Tono.crema).lineLimit(1)
                }
                Spacer(minLength: 0)
            }.padding(.vertical, 1).padding(.horizontal, 3).background(si ? Tono.niebla.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 4)).tocable()
        }.buttonStyle(.plain)
            .help("\(p.tipo.nombre) en \(p.redesOrdenadas.map(\.nombre).joined(separator: " y ")). \(p.estado.nombre).")
            .accessibilityLabel("\(p.nombreVisible), \(p.fecha.map(Formato.hora) ?? ""), \(p.estado.nombre)")
            .onDrag { NSItemProvider(object: p.id.uuidString as NSString) }.contextMenu { MenuPublicacion(p: p) }
    }
}
extension Formato {
    /// «7:30 am», para espacios angostos.
    static func horaCorta(_ d: Date) -> String { let h = Calendar.nave.component(.hour, from: d); return "\(con("h:mm", d)) \(h < 12 ? "am" : "pm")" }
}

// MARK: - Semana

struct SemanaVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        let ini = mesa.ancla.inicioSemana
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    let d = ini.mas(i)
                    ColumnaDia(dia: d).frame(minWidth: 0, maxWidth: .infinity).overlay(alignment: .leading) { if i > 0 { Rectangle().fill(Tono.niebla.opacity(0.14)).frame(width: 1) } }
                }
            }.background(Tono.tablero).clipShape(RoundedRectangle(cornerRadius: 10))
            Leyenda()
        }
    }
}

struct ColumnaDia: View {
    @Environment(Mesa.self) var mesa
    var dia: Date
    private enum Cosa: Identifiable { case pub(Publicacion), libre(Date)
        var id: String { switch self { case .pub(let p): p.id.uuidString; case .libre(let d): "\(d)" } }
        var hora: Date { switch self { case .pub(let p): p.fecha!; case .libre(let d): d } }
    }
    var body: some View {
        let hoy = Calendar.nave.isDateInToday(dia), claves = mesa.clave(dia), cerrado = claves.contains(where: \.cerrado), ps = mesa.deDia(dia)
        let sem = Calendar.nave.component(.weekday, from: dia)
        let libres = cerrado ? [] : mesa.central.datos.franjas.filter { $0.marca == mesa.marca && $0.dia == sem }.compactMap { Calendar.nave.date(bySettingHour: $0.hora, minute: $0.minuto, second: 0, of: dia) }
            .filter { x in x > mesa.central.ahora() && !ps.contains { abs($0.fecha!.timeIntervalSince(x)) < 1800 } }
        let cosas = (ps.map(Cosa.pub) + libres.map(Cosa.libre)).sorted { $0.hora < $1.hora }
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Formato.con("EEE", dia).replacingOccurrences(of: ".", with: "")).rotulo(Tono.ambar)
                Text(Formato.con("d", dia)).font(Letra.std(27, 700)).foregroundStyle(hoy ? Tono.ambar : Tono.crema)
                Text(claves.first?.nombre ?? " ").font(Letra.std(13)).foregroundStyle(Tono.niebla.opacity(0.8)).lineLimit(1)
            }.padding(.horizontal, 12).padding(.vertical, 14)
            Rectangle().fill(Tono.niebla.opacity(0.18)).frame(height: 1)
            if cerrado, ps.isEmpty { Trama().padding(12) }
            else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(cosas) { c in
                            switch c {
                            case .pub(let p): TarjetaSemana(p: p)
                            case .libre(let d):
                                Button { mesa.crear(fecha: d) } label: {
                                    HStack(spacing: 6) { Text(Formato.horaCorta(d)).font(Letra.mono(13)); Spacer(minLength: 0); Image(systemName: "plus").font(.system(size: 11, weight: .bold)) }
                                        .foregroundStyle(Tono.niebla.opacity(0.75)).padding(.horizontal, 9).frame(height: 38)
                                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Tono.niebla.opacity(0.32), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))).tocable()
                                }.buttonStyle(.plain).help("Crear a esta hora").accessibilityLabel("Crear a las \(Formato.hora(d))")
                            }
                        }
                    }.padding(12)
                }.scrollIndicators(.never)
            }
        }.frame(maxHeight: .infinity, alignment: .top).contentShape(Rectangle()).onTapGesture(count: 2) { mesa.crear(fecha: mesa.horaPara(dia)) }.recibe(dia)
    }
}

struct TarjetaSemana: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion
    var body: some View {
        let si = mesa.elegida == p.id
        Button { mesa.elegida = si ? nil : p.id } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Circle().fill(p.estado.enTablero).frame(width: 8, height: 8)
                    Text(p.fecha.map(Formato.horaCorta) ?? "").font(Letra.mono(13)).foregroundStyle(Tono.niebla).fixedSize()
                    Spacer(minLength: 0)
                    ForEach(p.redesOrdenadas) { Glifo(red: $0, lado: 13, color: Tono.niebla) }
                }
                Miniatura(p: p, maximo: 420).aspectRatio(p.piezas.isEmpty ? 2.4 : 1, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 4))
                    .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(si ? Tono.ambar : .clear, lineWidth: 2))
                    .overlay(alignment: .topTrailing) { if p.tipo != .post, !p.piezas.isEmpty { GlifoTipo(tipo: p.tipo, lado: 18, color: Tono.crema).padding(5).background(Tono.noche.opacity(0.75), in: RoundedRectangle(cornerRadius: 4)).padding(6) } }
                Text(p.nombreVisible).font(Letra.std(14, 550)).foregroundStyle(Tono.crema).lineLimit(2).multilineTextAlignment(.leading)
            }.tocable()
        }.buttonStyle(.plain).onDrag { NSItemProvider(object: p.id.uuidString as NSString) }.contextMenu { MenuPublicacion(p: p) }
            .accessibilityLabel("\(p.nombreVisible), \(p.fecha.map(Formato.hora) ?? ""), \(p.estado.nombre)")
    }
}

// MARK: - Lista

struct FilaPublicacion<D: View>: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion
    @ViewBuilder var derecha: D
    @State private var encima = false
    var body: some View {
        Button { mesa.elegida = mesa.elegida == p.id ? nil : p.id } label: {
            HStack(spacing: 18) {
                Text(p.fecha.map(Formato.horaCorta) ?? "Sin hora").font(Letra.mono(14)).foregroundStyle(Tono.suave).frame(width: 84, alignment: .leading)
                Miniatura(p: p, maximo: 140).frame(width: 46, height: 57).clipShape(RoundedRectangle(cornerRadius: 4))
                VStack(alignment: .leading, spacing: 4) {
                    Text(p.nombreVisible).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta).lineLimit(1)
                    HStack(spacing: 8) { Text(p.tipo.nombre).font(Letra.std(14)).foregroundStyle(Tono.suave); ForEach(p.redesOrdenadas) { Glifo(red: $0, lado: 14, color: Tono.suave) } }
                }
                Spacer(minLength: 12)
                derecha
            }.padding(.vertical, 12).padding(.horizontal, 10).background(encima || mesa.elegida == p.id ? Tono.toque : .clear).tocable()
        }.buttonStyle(.plain).onHover { encima = $0 }.contextMenu { MenuPublicacion(p: p) }.overlay(alignment: .bottom) { Raya() }
    }
}

struct ListaVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        let hoy = Calendar.nave.startOfDay(for: mesa.central.ahora())
        let ps = mesa.visibles.filter { p in p.fecha == nil || p.fecha! >= hoy || !mesa.busqueda.isEmpty || mesa.estadoFiltro != nil || p.estado == .conError }
        let grupos = Dictionary(grouping: ps) { $0.fecha.map { Calendar.nave.startOfDay(for: $0) } }.sorted { ($0.key ?? .distantFuture) < ($1.key ?? .distantFuture) }
        if ps.isEmpty { Vacio(titulo: "Nada por aquí", detalle: mesa.busqueda.isEmpty ? "Lo que programes aparece en esta lista, ordenado por día." : "Ninguna publicación coincide con la búsqueda.", boton: "Crear publicación") { mesa.crear(fecha: mesa.central.siguienteFranja(mesa.marca)) } }
        else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 26) {
                    ForEach(grupos, id: \.key) { d, xs in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(d.map { Calendar.nave.isDateInToday($0) ? "Hoy, \(Formato.con("d 'de' MMMM", $0))" : Formato.con("EEEE d 'de' MMMM", $0).capitalizado } ?? "Sin fecha").font(Letra.std(19, 650)).foregroundStyle(Tono.tinta).padding(.leading, 10).padding(.bottom, 4)
                            Raya()
                            ForEach(xs) { p in FilaPublicacion(p: p) { SelloEstado(estado: p.estado) } }
                        }
                    }
                }.padding(.bottom, 20)
            }
        }
    }
}

// MARK: - Cuadrícula de Instagram

struct CuadriculaVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        let ps = mesa.central.publicaciones.filter { $0.marca == mesa.marca && $0.redes.contains(.instagram) && $0.tipo != .historia && $0.tipo != .texto && $0.fecha != nil && !($0.tipo == .reel && !$0.instagram.mostrarEnFeed) }.sorted { $0.fecha! > $1.fecha! }
        if ps.isEmpty { Vacio(titulo: "Tu perfil empieza aquí", detalle: "Las publicaciones de Instagram con fecha se ordenan como en tu perfil. Las historias no aparecen.") }
        else {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("La más nueva va primero. Toca una para ver su detalle.").font(Letra.std(15)).foregroundStyle(Tono.suave)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 3), spacing: 3) {
                        ForEach(ps) { p in
                            Button { mesa.elegida = mesa.elegida == p.id ? nil : p.id } label: {
                                Miniatura(p: p, maximo: 520).aspectRatio(3.0 / 4.0, contentMode: .fit)
                                    .overlay(alignment: .topTrailing) { if p.tipo != .post { GlifoTipo(tipo: p.tipo, lado: 20, color: Tono.crema).padding(5).background(Tono.noche.opacity(0.75), in: RoundedRectangle(cornerRadius: 4)).padding(8) } }
                                    .overlay(alignment: .bottomLeading) { if !p.yaSalio { Text(Formato.con("d MMM", p.fecha!).replacingOccurrences(of: ".", with: "")).font(Letra.mono(13, "SemiBold")).foregroundStyle(Tono.crema).padding(.horizontal, 8).padding(.vertical, 5).background(Tono.noche.opacity(0.82), in: RoundedRectangle(cornerRadius: 4)).padding(8) } }
                                    .overlay { if mesa.elegida == p.id { Rectangle().strokeBorder(Tono.ambar, lineWidth: 3) } }.tocable()
                            }.buttonStyle(.plain).contextMenu { MenuPublicacion(p: p) }.accessibilityLabel(p.nombreVisible)
                        }
                    }
                }.frame(maxWidth: 640).frame(maxWidth: .infinity)
            }.scrollIndicators(.never)
        }
    }
}

// MARK: - Panel de detalle

struct Detalle: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion
    @State private var moviendo = false
    @State private var nueva = Date()
    var body: some View {
        let c = mesa.central, paso = c.ocupadas[p.id]
        VStack(spacing: 0) {
            HStack { SelloEstado(estado: p.estado); Spacer(); Button { mesa.elegida = nil } label: { Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(Tono.tinta).frame(width: 30, height: 30) }.buttonStyle(.plain).tocable().accessibilityLabel("Cerrar detalle").keyboardShortcut(.cancelAction) }
                .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(p.nombreVisible).font(Letra.std(24, 700)).foregroundStyle(Tono.tinta).lineLimit(3)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(p.yaSalio ? "Salió" : "Sale").rotulo(Tono.ambar)
                        Text(p.fecha.map { Formato.con("EEEE d 'de' MMMM", $0).capitalizado } ?? "Sin fecha").font(Letra.std(19, 650)).foregroundStyle(Tono.crema)
                        if let f = p.fecha { Text(Formato.hora(f)).font(Letra.mono(16)).foregroundStyle(Tono.niebla) }
                        if let paso { HStack(spacing: 8) { ProgressView().controlSize(.small).tint(Tono.ambar); Text(paso).font(Letra.std(14)).foregroundStyle(Tono.niebla) }.padding(.top, 6) }
                    }.padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Tono.ficha, in: RoundedRectangle(cornerRadius: 6))
                    if !p.piezas.isEmpty {
                        ScrollView(.horizontal) { HStack(spacing: 8) { ForEach(p.piezas) { z in
                            let m = c.medio(z.medio), r = p.proporcionEfectiva.valor ?? m?.proporcion ?? 1
                            Foto(medio: m, encuadre: z.encuadre, segundo: z.portada, maximo: 600).frame(width: 200 * min(r, 1.6), height: 200).clipShape(RoundedRectangle(cornerRadius: 4))
                                .overlay(alignment: .bottomLeading) { if let d = m.flatMap({ z.duracionFinal($0) }) { Text(Validador.segundos(d.rounded())).font(Letra.mono(13)).foregroundStyle(Tono.crema).padding(.horizontal, 7).padding(.vertical, 4).background(Tono.noche.opacity(0.8), in: RoundedRectangle(cornerRadius: 3)).padding(6) } }
                        } } }.scrollIndicators(.never)
                    }
                    if p.tipo.usaTexto, !p.texto.isEmpty { Text(p.texto).font(Letra.std(15)).lineSpacing(4).foregroundStyle(Tono.tinta).textSelection(.enabled).fixedSize(horizontal: false, vertical: true) }
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(p.redesOrdenadas) { r in Raya(); FilaRed(p: p, red: r) }
                        Raya()
                    }
                    if !p.notas.isEmpty { VStack(alignment: .leading, spacing: 6) { Text("Nota interna").font(Letra.std(14, 650)).foregroundStyle(Tono.tinta); Text(p.notas).font(Letra.std(14)).foregroundStyle(Tono.suave) } }
                    if p.editable, moviendo { mover }
                }.padding(.horizontal, 24).padding(.bottom, 24)
            }
            Raya()
            acciones.padding(20).disabled(paso != nil)
        }.background(Tono.panel)
    }
    private var mover: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mover a").font(Letra.std(16, 650)).foregroundStyle(Tono.tinta)
            HStack { SelectorFecha(titulo: "", fecha: $nueva); Spacer()
                Button("Mover") { moviendo = false; Task { await mesa.central.mover(p.id, a: nueva); mesa.ancla = nueva } }.buttonStyle(.secundario) }
        }
    }
    @ViewBuilder private var acciones: some View {
        if p.editable {
            HStack(spacing: 10) {
                Button("Editar") { mesa.editar(p) }.buttonStyle(.primario)
                Button("Mover") { nueva = max(p.fecha ?? Date(), Date().addingTimeInterval(900)); moviendo.toggle() }.buttonStyle(.secundario)
                Spacer()
                Menu { MenuPublicacion(p: p) } label: { Image(systemName: "ellipsis").font(.system(size: 15, weight: .bold)).foregroundStyle(Tono.tinta).frame(width: 38, height: 38).overlay(Circle().strokeBorder(Tono.tinta.opacity(0.42), lineWidth: 1)).tocable() }
                    .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().accessibilityLabel("Más acciones")
            }
        } else {
            HStack(spacing: 10) {
                Button("Duplicar") { mesa.editar(mesa.central.duplicar(p)) }.buttonStyle(.secundario)
                Spacer()
                Button("Quitar") { mesa.confirmarEliminar(p) }.buttonStyle(.secundario)
            }
        }
    }
}

struct FilaRed: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion, red: Red
    var body: some View {
        let e = p.envios.first { $0.red == red }
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Glifo(red: red, lado: 18).accessibilityHidden(true)
                Text(red.nombre).font(Letra.std(15, 600)).foregroundStyle(Tono.tinta)
                Spacer()
                Text(estado(e)).font(Letra.std(14, 500)).foregroundStyle(e?.estado == .fallido ? Tono.alerta : Tono.suave)
            }
            if let e {
                if let x = e.error { Text(x).font(Letra.std(14)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true) }
                else if e.estado == .programado { Text(e.motor.explicacion).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
                if let n = e.nota, e.estado == .publicado || e.estado == .fallido { Text(n).font(Letra.std(13)).foregroundStyle(Tono.suave).textSelection(.enabled).fixedSize(horizontal: false, vertical: true) }
                if let g = e.meGusta { Text("\(g) me gusta, \(e.comentarios ?? 0) comentarios").font(Letra.std(14)).foregroundStyle(Tono.suave) }
                HStack(spacing: 16) {
                    if let s = e.enlace, let u = URL(string: s) { Button("Ver en \(red.nombre)") { NSWorkspace.shared.open(u) }.buttonStyle(.texto) }
                    if e.estado == .fallido { Button("Reintentar") { Task { await mesa.central.reintentar(p.id, red) } }.buttonStyle(.texto) }
                    if e.motor == .recordatorio, e.estado != .publicado {
                        Button("Copiar texto") { Sistema.copiar(p.texto(para: red)); mesa.central.decir("Texto copiado.") }.buttonStyle(.texto)
                        Button("Ver archivos") { NSWorkspace.shared.activateFileViewerSelecting(p.piezas.compactMap { mesa.central.medio($0.medio) }.map { mesa.central.ruta($0) }) }.buttonStyle(.texto)
                        Button("Ya la publiqué") { mesa.central.marcarHecha(p.id, red) }.buttonStyle(.texto)
                    }
                }
            }
        }.padding(.vertical, 14)
    }
    private func estado(_ e: Envio?) -> String {
        guard let e else { return p.estado == .borrador ? "Sin programar" : "En el calendario" }
        switch e.estado {
        case .pendiente: return "Pendiente"
        case .programado: return e.intentos > 0 ? "Se reintenta" : e.motor.nombre
        case .enviando: return "Enviando"
        case .publicado: return "Publicada"
        case .fallido: return "No salió"
        case .avisado: return "Te toca publicarla"
        }
    }
}
