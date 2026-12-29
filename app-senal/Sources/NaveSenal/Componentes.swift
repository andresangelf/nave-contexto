import SwiftUI
import NaveCore

// MARK: - Botones

struct EstiloPrimario: ButtonStyle {
    @Environment(\.isEnabled) var activo
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(Letra.std(15, 600)).foregroundStyle(activo ? Tono.noche : Tono.suave).padding(.horizontal, 20).frame(height: 38)
            .background(activo ? Tono.ignicion.opacity(c.isPressed ? 0.8 : 1) : Tono.tinta.opacity(0.1), in: Capsule(style: .circular)).tocable()
    }
}
struct EstiloSecundario: ButtonStyle {
    var alerta = false, sobreOscuro = false
    @Environment(\.isEnabled) var activo
    @State private var encima = false
    func makeBody(configuration c: Configuration) -> some View {
        let t = sobreOscuro ? Tono.crema : (alerta ? Tono.alerta : Tono.tinta)
        c.label.font(Letra.std(15, 500)).foregroundStyle(t).padding(.horizontal, 16).frame(height: 38)
            .background(t.opacity(c.isPressed ? 0.12 : (encima ? 0.06 : 0)), in: Capsule(style: .circular))
            .overlay(Capsule(style: .circular).strokeBorder(t.opacity(0.42), lineWidth: 1)).opacity(activo ? 1 : 0.4)
            .tocable().onHover { encima = $0 }
    }
}
/// Acción escrita, sin caja.
struct EstiloTexto: ButtonStyle {
    var color: Color = Tono.enlace
    @Environment(\.isEnabled) var activo
    @State private var encima = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(Letra.std(14, 600)).foregroundStyle(color).underline(encima).opacity(activo ? (c.isPressed ? 0.6 : 1) : 0.4).tocable().onHover { encima = $0 }
    }
}
struct EstiloCuadrado: ButtonStyle {
    @State private var encima = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.system(size: 13, weight: .semibold)).foregroundStyle(Tono.tinta).frame(width: 36, height: 36)
            .background(encima ? Tono.toque : .clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1)).tocable().onHover { encima = $0 }
    }
}
extension ButtonStyle where Self == EstiloPrimario { static var primario: EstiloPrimario { .init() } }
extension ButtonStyle where Self == EstiloSecundario {
    static var secundario: EstiloSecundario { .init() }
    static var peligro: EstiloSecundario { .init(alerta: true) }
    static var enOscuro: EstiloSecundario { .init(sobreOscuro: true) }
}
extension ButtonStyle where Self == EstiloTexto { static var texto: EstiloTexto { .init() } }
extension ButtonStyle where Self == EstiloCuadrado { static var cuadrado: EstiloCuadrado { .init() } }

// MARK: - Selección

/// Opciones contiguas. La elegida va en Espacio con borde y texto Ámbar, como en los paneles de NAVE.
struct Segmentos<T: Hashable>: View {
    var opciones: [(T, String)]
    @Binding var valor: T
    var alto: CGFloat = 36
    var bloqueadas: [T] = []          // a la vista, pero no se pueden elegir
    var body: some View {
        HStack(spacing: 0) {
            ForEach(opciones.indices, id: \.self) { i in
                let (v, n) = opciones[i], si = v == valor, no = bloqueadas.contains(v)
                Button { valor = v } label: {
                    Text(n).font(Letra.std(14, si ? 600 : 500)).foregroundStyle(si ? Tono.ambar : (no ? Tono.suave.opacity(0.6) : Tono.tinta)).padding(.horizontal, 14).frame(height: alto)
                        .background(si ? Tono.espacio : .clear)
                        .overlay { if si { Rectangle().strokeBorder(Tono.ambar, lineWidth: 1) } }
                }.buttonStyle(.plain).tocable().disabled(no).accessibilityAddTraits(si ? .isSelected : [])
                if i < opciones.count - 1, !si, opciones[i + 1].0 != valor { Rectangle().fill(Tono.linea).frame(width: 1, height: alto) }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6)).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1)).fixedSize()
    }
}

struct Interruptor: View {
    var titulo: String, detalle: String? = nil
    @Binding var si: Bool
    var body: some View {
        Toggle(isOn: $si) {
            VStack(alignment: .leading, spacing: 3) {
                Text(titulo).font(Letra.std(15, 500)).foregroundStyle(Tono.tinta)
                if let detalle { Text(detalle).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.toggleStyle(EstiloInterruptor())
    }
}

struct Campo: View {
    var titulo: String, ejemplo = "", ayuda: String? = nil, secreto = false
    @Binding var texto: String
    @FocusState private var foco: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !titulo.isEmpty { Text(titulo).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta) }
            Group { if secreto { SecureField("", text: $texto, prompt: Text(ejemplo).foregroundStyle(Tono.suave.opacity(0.7))) } else { TextField("", text: $texto, prompt: Text(ejemplo).foregroundStyle(Tono.suave.opacity(0.7))) } }
                .textFieldStyle(.plain).font(Letra.std(15)).foregroundStyle(Tono.tinta).focused($foco).padding(.vertical, 8)
                .accessibilityLabel(titulo.isEmpty ? ejemplo : titulo)
            Rectangle().fill(foco ? Tono.ambar : Tono.linea).frame(height: foco ? 2 : 1)
            if let ayuda { Text(ayuda).font(Letra.std(13)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
        }
    }
}

struct Raya: View { var body: some View { Rectangle().fill(Tono.linea).frame(height: 1) } }

/// Bloque de formulario: título grande y aire, sin caja.
struct Bloque<C: View>: View {
    var titulo: String, detalle: String? = nil
    @ViewBuilder var contenido: C
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text(titulo).font(Letra.std(21, 650)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                if let detalle { Text(detalle).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
            }
            contenido
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Vacio: View {
    var titulo: String, detalle: String, boton: String? = nil, accion: () -> Void = {}
    var body: some View {
        VStack(spacing: 14) {
            Logo.simbolo(Tono.linea).frame(width: 54)
            Text(titulo).font(Letra.std(22, 650)).foregroundStyle(Tono.tinta)
            Text(detalle).font(Letra.std(15)).foregroundStyle(Tono.suave).multilineTextAlignment(.center).frame(maxWidth: 420)
            if let boton { Button(boton, action: accion).buttonStyle(.secundario).padding(.top, 4) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(40)
    }
}

struct SelloEstado: View {
    var estado: Estado, sobreOscuro = false
    var color: Color {
        switch estado {
        case .borrador, .planificada: sobreOscuro ? Tono.niebla.opacity(0.75) : Tono.suave
        case .programada: sobreOscuro ? Tono.ambar : Tono.enlace
        case .publicando: Tono.ambar
        case .publicada: sobreOscuro ? Tono.niebla : Tono.tinta
        case .parcial, .conError: sobreOscuro ? Tono.ignicion : Tono.alerta
        }
    }
    var body: some View { Text(estado.nombre).font(Letra.mono(13, "SemiBold")).foregroundStyle(color) }
}

struct VistaToast: View {
    var toast: Toast, cerrar: () -> Void
    var body: some View {
        HStack(spacing: 16) {
            Text(toast.texto).font(Letra.std(15, 500)).foregroundStyle(Tono.crema).lineLimit(3)
            if let d = toast.deshacer { Button("Deshacer") { d(); cerrar() }.buttonStyle(EstiloTexto(color: Tono.ambar)) }
            Button(action: cerrar) { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(Tono.niebla) }.buttonStyle(.plain).tocable().accessibilityLabel("Cerrar aviso")
        }
        .padding(.horizontal, 20).padding(.vertical, 13).background(Tono.espacio, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(toast.esError ? Tono.ignicion : Tono.niebla.opacity(0.25), lineWidth: 1))
        .frame(maxWidth: 620)
    }
}

/// Menú con aspecto de botón secundario.
struct MenuPildora<C: View>: View {
    var titulo: String
    @ViewBuilder var contenido: C
    var body: some View {
        Menu { contenido } label: {
            HStack(spacing: 7) { Text(titulo).font(Letra.std(14, 500)); Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold)) }
                .foregroundStyle(Tono.tinta).padding(.horizontal, 14).frame(height: 36).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1)).tocable()
        }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().accessibilityLabel(titulo)
    }
}

/// Un botón con el mismo aspecto que MenuPildora.
struct EstiloPildora: ButtonStyle {
    @Environment(\.isEnabled) var activo
    @State private var encima = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(Letra.std(14, 500)).foregroundStyle(Tono.tinta).lineLimit(1).padding(.horizontal, 14).frame(height: 36).background(encima ? Tono.toque : .clear, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1)).fixedSize().opacity(activo ? (c.isPressed ? 0.6 : 1) : 0.4).tocable().onHover { encima = $0 }
    }
}

// MARK: - Imágenes

@MainActor @Observable final class Carrete {
    static let unico = Carrete()
    @ObservationIgnored private let guardadas: NSCache<NSString, Caja> = { let c = NSCache<NSString, Caja>(); c.totalCostLimit = 220_000_000; return c }()
    final class Caja { let i: CGImage; init(_ i: CGImage) { self.i = i } }
    @ObservationIgnored private(set) var pendientes = 0
    func ya(_ k: String) -> CGImage? { guardadas.object(forKey: k as NSString)?.i }
    func pedir(_ u: URL, video: Bool, segundo: Double, maximo: Int) async -> CGImage? {
        let k = Self.clave(u, segundo, maximo)
        if let i = ya(k) { return i }
        pendientes += 1; defer { pendientes -= 1 }
        let f = await Task.detached(priority: .userInitiated) { () -> Fotograma? in
            video ? await Medios.cuadro(u, segundo: segundo, maximo: CGFloat(maximo)) : Medios.imagen(u, maximo: maximo).map(Fotograma.init)
        }.value
        if let i = f?.imagen { guardadas.setObject(Caja(i), forKey: k as NSString, cost: i.width * i.height * 4) }
        return f?.imagen
    }
    static func clave(_ u: URL, _ s: Double, _ m: Int) -> String { "\(u.lastPathComponent)-\(Int(s * 10))-\(m)" }
}

/// Un archivo con su encuadre aplicado, tal como va a salir.
struct Foto: View {
    @Environment(Mesa.self) var mesa
    var medio: Medio?, encuadre = Encuadre(), proporcion: Double? = nil, segundo: Double = 0, maximo = 400
    @State private var imagen: CGImage?
    var body: some View {
        GeometryReader { g in
            let r = proporcion ?? (g.size.height > 0 ? g.size.width / g.size.height : 1)
            ZStack {
                encuadre.modo == .ajustar ? Color(hex: encuadre.fondo) : Tono.toque
                if let imagen {
                    let w = Double(imagen.width), h = Double(imagen.height)
                    if encuadre.modo == .llenar {
                        let z = GeometriaEncuadre.recorte(ancho: w, alto: h, proporcion: r, encuadre), e = g.size.width / (z.width * w)
                        Image(decorative: imagen, scale: 1).resizable().interpolation(.high).frame(width: w * e, height: h * e)
                            .offset(x: (0.5 - z.midX) * w * e, y: (0.5 - z.midY) * h * e)
                    } else { Image(decorative: imagen, scale: 1).resizable().interpolation(.high).scaledToFit() }
                }
            }.frame(width: g.size.width, height: g.size.height).clipped()
        }
        .task(id: "\(medio?.id.uuidString ?? "")-\(Int(segundo * 10))-\(maximo)") {
            guard let m = medio else { imagen = nil; return }
            imagen = await Carrete.unico.pedir(mesa.central.ruta(m), video: m.clase == .video, segundo: segundo, maximo: maximo)
        }
    }
}

/// Miniatura de una publicación: su primera pieza o un trozo del texto.
struct Miniatura: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion, maximo = 240
    var body: some View {
        if let z = p.piezas.first, let m = mesa.central.medio(z.medio) {
            Foto(medio: z.portadaMedio.flatMap { mesa.central.medio($0) } ?? m, encuadre: z.portadaMedio == nil ? z.encuadre : Encuadre(), segundo: z.portada, maximo: maximo)
        } else {
            ZStack { Tono.petroleo; GlifoTipo(tipo: p.tipo == .texto ? .texto : p.tipo, lado: 18, color: Tono.crema) }
        }
    }
}

/// Acomoda elementos en filas, como palabras.
struct Fluir: Layout {
    var espacio: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { medir(proposal.width ?? .infinity, subviews).0 }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (i, p) in medir(b.width, subviews).1.enumerated() { subviews[i].place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: .unspecified) }
    }
    private func medir(_ w: CGFloat, _ s: Subviews) -> (CGSize, [CGPoint]) {
        var x: CGFloat = 0, y: CGFloat = 0, fila: CGFloat = 0, ancho: CGFloat = 0, p: [CGPoint] = []
        for v in s {
            let t = v.sizeThatFits(.unspecified)
            if x > 0, x + t.width > w { x = 0; y += fila + espacio; fila = 0 }
            p.append(CGPoint(x: x, y: y)); x += t.width + espacio; fila = max(fila, t.height); ancho = max(ancho, x - espacio)
        }
        return (CGSize(width: ancho, height: y + fila), p)
    }
}

/// Interruptor propio: conserva los colores de NAVE aunque la ventana no esté al frente.
struct EstiloInterruptor: ToggleStyle {
    func makeBody(configuration c: Configuration) -> some View {
        Button { withAnimation(.easeOut(duration: 0.14)) { c.isOn.toggle() } } label: {
            HStack(spacing: 20) {
                c.label
                Capsule(style: .circular).fill(c.isOn ? Tono.petroleo : Tono.tinta.opacity(0.16)).frame(width: 42, height: 24)
                    .overlay(alignment: c.isOn ? .trailing : .leading) { Circle().fill(Tono.crema).padding(3) }
            }.tocable()
        }.buttonStyle(.plain).accessibilityAddTraits(.isToggle).accessibilityValue(c.isOn ? "Sí" : "No")
    }
}

/// Fecha y hora escritas en palabras. Al tocarlas se abre el calendario.
struct SelectorFecha: View {
    var titulo: String
    @Binding var fecha: Date
    var conHora = true, conFecha = true, tenue = false
    @State private var abierto = false
    private var texto: String { !conFecha ? Formato.hora(fecha) : (conHora ? Formato.fechaHora(fecha).capitalizado : Formato.con("d 'de' MMMM 'de' yyyy", fecha)) }
    var body: some View {
        Button { abierto.toggle() } label: {
            HStack(spacing: 10) { Text(titulo.isEmpty ? texto : titulo).font(Letra.std(15, 550)); Image(systemName: conFecha ? "calendar" : "clock").font(.system(size: 13)) }
                .foregroundStyle(tenue ? Tono.suave : Tono.tinta).padding(.horizontal, 14).frame(height: 38).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(abierto ? Tono.ambar : Tono.linea, lineWidth: 1)).tocable()
        }.buttonStyle(.plain).fixedSize()
            .popover(isPresented: $abierto, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 16) {
                    if conFecha { MiniMes(fecha: $fecha) }
                    if conHora { CampoHora(fecha: $fecha) }
                    HStack { Spacer(); Button("Listo") { abierto = false }.buttonStyle(.secundario).keyboardShortcut(.defaultAction) }
                }.padding(20).frame(width: conFecha ? 324 : 312).background(Tono.panel)
            }
    }
}

/// Enlace a un elemento por su identidad y no por su posición: quitarlo mientras se edita no rompe la vista.
extension Binding where Value: MutableCollection, Value.Element: Identifiable {
    func uno(_ e: Value.Element) -> Binding<Value.Element> {
        Binding<Value.Element>(get: { wrappedValue.first { $0.id == e.id } ?? e },
                               set: { v in if let i = wrappedValue.firstIndex(where: { $0.id == e.id }) { wrappedValue[i] = v } })
    }
}

/// Un mes para elegir el día. Conserva la hora que ya tenía la fecha.
struct MiniMes: View {
    @Binding var fecha: Date
    @State private var mes = Date()
    private var dias: [Date] {
        let c = Calendar.nave, m = c.dateInterval(of: .month, for: mes)!, i = c.dateInterval(of: .weekOfMonth, for: m.start)!.start
        return (0..<42).compactMap { c.date(byAdding: .day, value: $0, to: i) }
    }
    var body: some View {
        let c = Calendar.nave
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                Text(Formato.con("LLLL yyyy", mes).capitalizado).font(Letra.std(17, 680)).foregroundStyle(Tono.tinta); Spacer()
                Button { mover(-1) } label: { Image(systemName: "chevron.left") }.buttonStyle(.cuadrado).accessibilityLabel("Mes anterior")
                Button { mover(1) } label: { Image(systemName: "chevron.right") }.buttonStyle(.cuadrado).accessibilityLabel("Mes siguiente")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(38), spacing: 3), count: 7), spacing: 3) {
                ForEach(Array("LMMJVSD".enumerated()), id: \.offset) { _, l in Text(String(l)).font(Letra.mono(13, "Medium")).foregroundStyle(Tono.suave).frame(height: 24).accessibilityHidden(true) }
                ForEach(dias, id: \.self) { d in
                    let si = c.isDate(d, inSameDayAs: fecha), dentro = c.isDate(d, equalTo: mes, toGranularity: .month)
                    Button { let h = c.dateComponents([.hour, .minute], from: fecha); fecha = c.date(bySettingHour: h.hour ?? 9, minute: h.minute ?? 0, second: 0, of: d) ?? d } label: {
                        Text("\(c.component(.day, from: d))").font(Letra.mono(14, si ? "Bold" : "Regular")).foregroundStyle(si ? Tono.ambar : Tono.tinta).opacity(dentro || si ? 1 : 0.4)
                            .frame(width: 38, height: 34).background(si ? Tono.espacio : .clear, in: RoundedRectangle(cornerRadius: 5))
                            .overlay { if si || c.isDateInToday(d) { RoundedRectangle(cornerRadius: 5).strokeBorder(si ? Tono.ambar : Tono.linea, lineWidth: 1) } }.tocable()
                    }.buttonStyle(.plain).accessibilityLabel(Formato.con("d 'de' MMMM", d)).accessibilityAddTraits(si ? .isSelected : [])
                }
            }
        }.onAppear { mes = fecha }.onChange(of: fecha) { _, f in if !Calendar.nave.isDate(f, equalTo: mes, toGranularity: .month) { mes = f } }
    }
    private func mover(_ n: Int) { mes = Calendar.nave.date(byAdding: .month, value: n, to: mes) ?? mes }
}

/// La hora se escribe como salga («9», «9:30 pm», «18:45») o se mueve de quince en quince.
struct CampoHora: View {
    @Binding var fecha: Date
    @State private var texto = ""
    @FocusState private var foco: Bool
    var body: some View {
        HStack(spacing: 10) {
            Text("Hora").font(Letra.std(15, 600)).foregroundStyle(Tono.tinta).fixedSize(); Spacer(minLength: 8)
            Button { paso(-15) } label: { Image(systemName: "minus") }.buttonStyle(.cuadrado).accessibilityLabel("15 minutos antes")
            TextField("", text: $texto).textFieldStyle(.plain).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta).multilineTextAlignment(.center).frame(width: 92, height: 34)
                .overlay(alignment: .bottom) { Rectangle().fill(foco ? Tono.ambar : Tono.linea).frame(height: 1) }.focused($foco).onSubmit(leer).accessibilityLabel("Hora")
            Button { paso(15) } label: { Image(systemName: "plus") }.buttonStyle(.cuadrado).accessibilityLabel("15 minutos después")
        }.onAppear { texto = Formato.hora(fecha) }.onChange(of: foco) { _, f in if !f { leer() } }.onChange(of: fecha) { _, f in if !foco { texto = Formato.hora(f) } }.onDisappear(perform: leer)
    }
    private func paso(_ m: Int) { foco = false; fecha = Calendar.nave.date(byAdding: .minute, value: m, to: fecha) ?? fecha; texto = Formato.hora(fecha) }
    private func leer() {
        if let (h, m) = Formato.leerHora(texto), let d = Calendar.nave.date(bySettingHour: h, minute: m, second: 0, of: fecha), d != fecha { fecha = d }
        texto = Formato.hora(fecha)
    }
}
