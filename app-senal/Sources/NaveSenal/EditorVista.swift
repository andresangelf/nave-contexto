import SwiftUI
import NaveCore
import UniformTypeIdentifiers

struct EditorVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        // Mientras la vista se cierra, `editor` ya es nil: se entrega la última versión en vez de desenvolver a la fuerza.
        if let ultima = mesa.editor {
            Editor(p: Binding(get: { mesa.editor ?? ultima }, set: { if mesa.editor?.id == $0.id { mesa.editor = $0 } })).id(ultima.id)
        }
    }
}

struct Editor: View {
    @Environment(Mesa.self) var mesa
    @Binding var p: Publicacion
    @State private var pieza: UUID?
    @State private var previa: Red = .instagram
    @State private var textoDe: Red?
    @State private var repetir: Repeticion = .no
    @State private var veces = 4
    @State private var biblioteca = false
    @State private var abiertas: Set<Red> = []

    var body: some View {
        let avisos = mesa.central.revisar(p)
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button { mesa.cerrarEditor() } label: { HStack(spacing: 8) { Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold)); Text("Volver") } }.buttonStyle(EstiloTexto(color: Tono.tinta)).keyboardShortcut(.cancelAction)
                Spacer()
                plantillas
            }.padding(.horizontal, 32).frame(height: 56)
            Raya()
            HStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 34) {
                        TextField("", text: $p.titulo, prompt: Text(mesa.original == nil ? "Nueva publicación" : "Publicación sin nombre").foregroundStyle(Tono.tinta.opacity(0.45)), axis: .vertical).textFieldStyle(.plain).font(Letra.std(34, 700)).foregroundStyle(Tono.tinta).lineLimit(1...2)
                            .help("Nombre interno. No se publica.").accessibilityLabel("Nombre interno")
                        que; Raya(); donde; Raya()
                        if p.tipo != .texto { archivos; Raya() }
                        if p.tipo.usaTexto { texto; Raya() }
                        detalles
                        cuando; Raya()
                        interno
                    }.padding(.horizontal, 40).padding(.vertical, 30).frame(maxWidth: 820).frame(maxWidth: .infinity)
                }
                Rectangle().fill(Tono.linea).frame(width: 1)
                lado(avisos).frame(width: 408).background(Tono.panel)
            }
            Raya()
            pie(avisos)
        }
        .background(Tono.fondo)
        .onAppear { previa = p.redesOrdenadas.first ?? .instagram; if pieza == nil { pieza = p.piezas.first?.id }; if mesa.largo { abiertas = p.redes } }
        .onChange(of: p.redes) { if !p.redes.contains(previa) { previa = p.redesOrdenadas.first ?? .instagram }; if let t = textoDe, !p.redes.contains(t) { textoDe = nil } }
        .sheet(isPresented: $biblioteca) { ElegirMedios(soloVideo: p.tipo == .reel, varios: p.tipo == .carrusel || p.tipo == .historia) { agregar($0) } }
    }

    // MARK: Qué y dónde

    private var plantillas: some View {
        MenuPildora(titulo: "Plantillas") {
            let t = mesa.central.datos.plantillas.filter { $0.base.marca == p.marca }
            ForEach(t) { x in Button(x.nombre) { var n = x.base; n.id = p.id; n.fecha = p.fecha; n.creada = p.creada; if n.piezas.isEmpty { n.piezas = p.piezas }; p = n } }
            if !t.isEmpty { Divider() }
            Button("Guardar esta como plantilla") { var b = p; b.envios = []; b.fecha = nil; b.estado = .borrador; mesa.central.cambiar { $0.plantillas.append(.init(nombre: String(p.nombreVisible.prefix(40)), base: b)) }; mesa.central.decir("Se guardó en Plantillas.") }
        }
    }

    private var que: some View {
        Bloque(titulo: "Qué publicas", detalle: p.tipo.explicacion) {
            HStack(spacing: 8) {
                ForEach(Tipo.allCases) { t in
                    let si = p.tipo == t
                    Button { cambiar(a: t) } label: {
                        VStack(spacing: 9) { GlifoTipo(tipo: t, lado: 26, color: si ? Tono.ambar : Tono.tinta); Text(t == .texto ? "Texto" : t.nombre).font(Letra.std(14, si ? 650 : 500)).foregroundStyle(si ? Tono.ambar : Tono.tinta) }
                            .frame(maxWidth: .infinity).frame(height: 82).background(si ? Tono.espacio : .clear, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(si ? Tono.ambar : Tono.linea, lineWidth: 1)).tocable()
                    }.buttonStyle(.plain).accessibilityAddTraits(si ? .isSelected : [])
                }
            }
        }
    }
    private func cambiar(a t: Tipo) {
        p.tipo = t
        p.proporcion = (t == .historia || t == .reel) ? .historia : (p.proporcion == .historia ? .vertical45 : p.proporcion)
        if t == .texto { p.redes.remove(.instagram); p.redes.remove(.tiktok); if p.redes.isEmpty { p.redes = [.facebook] } }
        if t == .historia { p.redes.remove(.linkedin); p.redes.remove(.tiktok) }
    }

    private var donde: some View {
        Bloque(titulo: "Dónde sale") {
            VStack(spacing: 0) {
                ForEach(Red.allCases) { r in
                    let e = Reglas.especificacion(r, p.tipo), si = p.redes.contains(r), c = mesa.central.cuenta(p.marca)
                    Button { if si { p.redes.remove(r) } else { p.redes.insert(r) } } label: {
                        HStack(spacing: 14) {
                            Glifo(red: r, lado: 20).accessibilityHidden(true)
                            Text(r.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta).frame(width: 96, alignment: .leading)
                            Text(!e.admite ? (e.motivo ?? "") : (r == .instagram ? (c?.instagramUsuario.map { "@\($0)" } ?? "Sin conectar") : r == .facebook ? (c?.paginaNombre ?? "Sin conectar") : "Pendiente. Te avisamos a la hora para publicarla a mano.")).font(Letra.std(14)).foregroundStyle(Tono.suave).lineLimit(1)
                            Spacer()
                            Casilla(si: si)
                        }.padding(.vertical, 13).tocable()
                    }.buttonStyle(.plain).disabled(!e.admite && !si).opacity(e.admite || si ? 1 : 0.5).accessibilityAddTraits(si ? .isSelected : [])
                    if r != .tiktok { Raya() }
                }
            }
        }
    }

    // MARK: Archivos

    private var maximoPiezas: Int { p.redesOrdenadas.map { Reglas.especificacion($0, p.tipo) }.filter(\.admite).map(\.piezas.upperBound).max() ?? 1 }

    private var archivos: some View {
        Bloque(titulo: p.tipo == .reel ? "El video" : (p.tipo == .historia ? "Las historias" : (p.tipo == .carrusel ? "Las fotos y videos" : "La foto o el video"))) {
            if p.piezas.isEmpty { vacioArchivos }
            else {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(Array(p.piezas.enumerated()), id: \.element.id) { i, z in tira(i, z) }
                        if p.piezas.count < maximoPiezas {
                            Menu { menuAgregar } label: { Image(systemName: "plus").font(.system(size: 18, weight: .medium)).foregroundStyle(Tono.tinta).frame(width: 84, height: 112).overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Tono.linea, lineWidth: 1)).tocable() }
                                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize().accessibilityLabel("Agregar otro archivo")
                        }
                    }.padding(2)
                }.scrollIndicators(.never)
                if p.tipo != .historia, p.tipo != .reel {
                    HStack(spacing: 14) { Text("Proporción").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta); Segmentos(opciones: [Proporcion.vertical45, .cuadrado, .horizontal, .original].map { ($0, $0.nombre) }, valor: $p.proporcion) }
                }
                if let z = p.piezas.first(where: { $0.id == pieza }), let m = mesa.central.medio(z.medio) {
                    PiezaEditor(z: $p.piezas.uno(z), medio: m, proporcion: p.proporcionEfectiva.valor ?? m.proporcion, p: p) { p.piezas.removeAll { $0.id == pieza }; pieza = p.piezas.first?.id }.id(pieza)
                }
            }
        }.onDrop(of: [.fileURL], isTargeted: nil) { ps in Task { @MainActor in var u: [URL] = []; for x in ps { if let d = await x.direccion() { u.append(d) } }; agregar(await mesa.central.importar(u, marca: p.marca)) }; return true }
    }
    private var vacioArchivos: some View {
        VStack(spacing: 14) {
            Text(p.tipo == .reel ? "Suelta aquí un video vertical" : "Suelta aquí tus archivos").font(Letra.std(17, 600)).foregroundStyle(Tono.tinta)
            HStack(spacing: 10) { Button("Elegir de la Mac") { traer() }.buttonStyle(.secundario); Button("Abrir la biblioteca") { biblioteca = true }.buttonStyle(.secundario) }
        }.frame(maxWidth: .infinity).frame(height: 176).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.tinta.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
    }
    @ViewBuilder private var menuAgregar: some View { Button("Elegir de la Mac…") { traer() }; Button("Abrir la biblioteca…") { biblioteca = true } }
    private func traer() { let u = mesa.elegirArchivos(varios: maximoPiezas > 1); Task { agregar(await mesa.central.importar(u, marca: p.marca)) } }
    private func agregar(_ ms: [Medio]) {
        guard !ms.isEmpty else { return }
        let n = ms.map { Pieza(medio: $0.id, alt: $0.altBase) }
        if p.tipo == .post, p.piezas.count + n.count > 1 { p.tipo = .carrusel; mesa.central.decir("Con más de un archivo pasa a ser carrusel.") }
        if maximoPiezas == 1 { p.piezas = [n[0]] } else { p.piezas += n }
        pieza = n[0].id
    }
    private func tira(_ i: Int, _ z: Pieza) -> some View {
        let m = mesa.central.medio(z.medio), r = p.proporcionEfectiva.valor ?? m?.proporcion ?? 0.8, si = pieza == z.id
        return Button { pieza = si ? nil : z.id } label: {
            Foto(medio: m, encuadre: z.encuadre, segundo: z.portada, maximo: 320).frame(width: 112 * min(max(r, 0.5), 1.91), height: 112).clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(alignment: .topLeading) { if p.piezas.count > 1 { Text("\(i + 1)").font(Letra.mono(13, "Bold")).foregroundStyle(Tono.crema).frame(width: 24, height: 24).background(Tono.noche.opacity(0.82), in: RoundedRectangle(cornerRadius: 3)).padding(5) } }
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(si ? Tono.ambar : .clear, lineWidth: 3)).tocable()
        }.buttonStyle(.plain).accessibilityLabel("Archivo \(i + 1)")
            .onDrag { NSItemProvider(object: "pieza:\(z.id.uuidString)" as NSString) }
            .onDrop(of: [.utf8PlainText], isTargeted: nil) { ps in
                _ = ps.first?.loadObject(ofClass: String.self) { s, _ in
                    guard let s, s.hasPrefix("pieza:"), let o = UUID(uuidString: String(s.dropFirst(6))) else { return }
                    Task { @MainActor in guard let de = p.piezas.firstIndex(where: { $0.id == o }), let a = p.piezas.firstIndex(where: { $0.id == z.id }), de != a else { return }; withAnimation(.easeOut(duration: 0.15)) { p.piezas.insert(p.piezas.remove(at: de), at: a) } }
                }; return true
            }
            .contextMenu {
                Button("Mover antes") { p.piezas.swapAt(i, i - 1) }.disabled(i == 0)
                Button("Mover después") { p.piezas.swapAt(i, i + 1) }.disabled(i == p.piezas.count - 1)
                Button("Quitar") { p.piezas.remove(at: i) }
            }
    }

    // MARK: Texto

    private var texto: some View {
        Bloque(titulo: "El texto") {
            if p.redes.count > 1 {
                Segmentos(opciones: [(nil, "Para todas")] + p.redesOrdenadas.map { (Optional($0), $0.nombre + (p.textosPropios[$0.rawValue] != nil ? " ·" : "")) }, valor: $textoDe)
            }
            let b = Binding<String>(get: { textoDe.map { p.texto(para: $0) } ?? p.texto }, set: { v in if let r = textoDe { p.textosPropios[r.rawValue] = v == p.texto ? nil : v } else { p.texto = v } })
            VStack(alignment: .leading, spacing: 10) {
                TextEditor(text: b).font(Letra.std(16)).lineSpacing(4).foregroundStyle(Tono.tinta).scrollContentBackground(.hidden).frame(minHeight: 150, maxHeight: 340).fixedSize(horizontal: false, vertical: true)
                    .overlay(alignment: .topLeading) { if b.wrappedValue.isEmpty { Text("Escribe lo que acompaña la publicación").font(Letra.std(16)).foregroundStyle(Tono.suave.opacity(0.7)).padding(.leading, 5).allowsHitTesting(false) } }
                    .padding(12).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1)).accessibilityLabel("Texto de la publicación")
                HStack(spacing: 10) {
                    guardados("Textos", .texto, b); guardados("Hashtags", .hashtags, b)
                    Button { NSApp.orderFrontCharacterPalette(nil) } label: { Image(systemName: "face.smiling") }.buttonStyle(.cuadrado).help("Emojis y símbolos").accessibilityLabel("Emojis y símbolos")
                    if let r = textoDe, p.textosPropios[r.rawValue] != nil { Button("Volver al texto común") { p.textosPropios[r.rawValue] = nil }.buttonStyle(.texto) }
                    Spacer()
                    contador
                }
            }
        }
    }
    private func guardados(_ n: String, _ c: TextoGuardado.Clase, _ b: Binding<String>) -> some View {
        MenuPildora(titulo: n) {
            ForEach(mesa.central.datos.textos.filter { $0.clase == c && ($0.marca == nil || $0.marca == p.marca) }) { t in
                Button(t.nombre) { b.wrappedValue += (b.wrappedValue.isEmpty || b.wrappedValue.hasSuffix("\n") ? "" : (c == .hashtags ? "\n\n" : "\n")) + t.contenido }
            }
            Divider()
            Button("Guardar el texto actual") { let s = b.wrappedValue; mesa.central.cambiar { $0.textos.append(.init(nombre: String(s.prefix(30)), contenido: s, clase: c, marca: p.marca)) }; mesa.central.decir("Se guardó en la biblioteca.") }.disabled(b.wrappedValue.isEmpty)
        }
    }
    private var contador: some View {
        let redes = textoDe.map { [$0] } ?? p.redesOrdenadas
        let r = redes.min { Reglas.especificacion($0, p.tipo).textoMaximo < Reglas.especificacion($1, p.tipo).textoMaximo } ?? .instagram
        let m = Reglas.especificacion(r, p.tipo).textoMaximo, n = Reglas.largo(p.texto(para: r)), h = Reglas.hashtags(p.texto(para: r)).count
        return HStack(spacing: 14) {
            if r == .instagram, h > 0 { Text("\(h)/30 #").foregroundStyle(h > 30 ? Tono.alerta : Tono.suave) }
            Text("\(n)/\(m)").foregroundStyle(n > m ? Tono.alerta : Tono.suave)
        }.font(Letra.mono(13)).help("Límite de \(r.nombre)")
    }

    // MARK: Detalles

    @ViewBuilder private var detalles: some View {
        if !p.redes.isEmpty {
            Bloque(titulo: "Detalles por red", detalle: "Todo es opcional.") {
                VStack(spacing: 0) {
                    ForEach(p.redesOrdenadas) { r in
                        let si = abiertas.contains(r)
                        Button { withAnimation(.easeOut(duration: 0.16)) { if si { abiertas.remove(r) } else { abiertas.insert(r) } } } label: {
                            HStack(spacing: 14) { Glifo(red: r, lado: 20).accessibilityHidden(true); Text(r.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Spacer(); Text(resumen(r)).font(Letra.std(14)).foregroundStyle(Tono.suave).lineLimit(1); Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(Tono.tinta).rotationEffect(.degrees(si ? 180 : 0)) }.padding(.vertical, 14).tocable()
                        }.buttonStyle(.plain).accessibilityHint(si ? "Cerrar" : "Abrir")
                        if si { DetallesRed(p: $p, red: r).padding(.bottom, 22).padding(.leading, 34) }
                        if r != p.redesOrdenadas.last { Raya() }
                    }
                }
            }
            Raya()
        }
    }
    private func resumen(_ r: Red) -> String {
        var x: [String] = []
        switch r {
        case .instagram: let i = p.instagram; if !i.primerComentario.isEmpty { x.append("Primer comentario") }; if i.colaboradores.contains(where: { !$0.isEmpty }) { x.append("Colaboradores") }; if !i.ubicacionID.isEmpty { x.append(i.ubicacionNombre) }; if !i.encuestaA.isEmpty { x.append("Encuesta") }; if i.hechoConIA { x.append("Hecho con IA") }
        case .facebook: let f = p.facebook; if !f.enlace.isEmpty { x.append("Enlace") }; if !f.primerComentario.isEmpty { x.append("Primer comentario") }; if !f.ubicacionID.isEmpty { x.append(f.ubicacionNombre) }
        case .linkedin: if !p.linkedin.enlace.isEmpty { x.append("Enlace") }
        case .tiktok: x.append(p.tiktok.privacidad == nil ? "Elige quién puede verlo" : "Listo")
        }
        return x.joined(separator: ", ")
    }

    // MARK: Cuándo

    private var cuando: some View {
        Bloque(titulo: "Cuándo sale") {
            let c = mesa.central
            HStack(spacing: 12) {
                SelectorFecha(titulo: p.fecha == nil ? "Elegir fecha y hora" : "", fecha: Binding(get: { p.fecha ?? c.siguienteFranja(p.marca, sin: p.id) ?? Date().addingTimeInterval(3600) }, set: { p.fecha = $0 }), tenue: p.fecha == nil)
                Button("Próxima hora libre") { p.fecha = c.siguienteFranja(p.marca, sin: p.id) }.buttonStyle(.texto)
                if p.fecha != nil { Button("Sin fecha") { p.fecha = nil }.buttonStyle(EstiloTexto(color: Tono.suave)) }
                Spacer()
            }
            if p.fecha != nil {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(p.redesOrdenadas) { r in
                        let m = Horario.motor(r, p, nube: c.nubeActiva && (c.cuenta(p.marca)?.enNube ?? false), ahora: c.ahora())
                        HStack(alignment: .firstTextBaseline, spacing: 10) { Text(r.nombre).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta).frame(width: 78, alignment: .leading); Text(m.explicacion).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
                    }
                }
            } else { Text("Sin fecha se guarda como borrador.").font(Letra.std(14)).foregroundStyle(Tono.suave) }
            if mesa.original == nil, p.fecha != nil {
                HStack(spacing: 12) {
                    MenuPildora(titulo: repetir.nombre) { ForEach(Repeticion.allCases) { r in Button(r.nombre) { repetir = r } } }
                    if repetir != .no { Stepper(value: $veces, in: 2...26) { Text("\(veces) veces, hasta el \(Formato.con("d 'de' MMMM", Horario.fechas(desde: p.fecha!, repetir, veces: veces, cal: .nave).last!))").font(Letra.std(14)).foregroundStyle(Tono.tinta) } }
                }
            }
            Interruptor(titulo: "Solo recordarme", detalle: "La app no publica. Te avisa a la hora con el texto copiado, por ejemplo para agregar música o stickers desde el teléfono.", si: $p.soloRecordar)
        }
    }

    private var interno: some View {
        Bloque(titulo: "Para el equipo", detalle: "No se publica.") {
            Campo(titulo: "Nota", ejemplo: "Lo que haya que recordar", texto: $p.notas)
            Campo(titulo: "Etiquetas", ejemplo: "campaña, salas, menú", texto: Binding(get: { p.etiquetas.joined(separator: ", ") }, set: { p.etiquetas = $0.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } + ($0.hasSuffix(",") || $0.hasSuffix(", ") ? [""] : []) }))
        }
    }

    // MARK: Lado derecho

    private func lado(_ avisos: [Aviso]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if p.redes.count > 1 { Segmentos(opciones: p.redesOrdenadas.map { ($0, $0.nombre) }, valor: $previa, alto: 34) }
                Previa(p: p, red: previa)
                Raya()
                VStack(alignment: .leading, spacing: 14) {
                    Text(avisos.contains { $0.nivel == .impide } ? "Falta esto para que salga" : (avisos.isEmpty ? "Todo en orden" : "Lista para salir")).font(Letra.std(19, 650)).foregroundStyle(Tono.tinta)
                    if avisos.isEmpty { Text("Cumple lo que pide cada red.").font(Letra.std(14)).foregroundStyle(Tono.suave) }
                    ForEach(avisos) { a in
                        HStack(alignment: .firstTextBaseline, spacing: 11) {
                            Circle().fill(a.nivel == .impide ? Tono.ignicion : (a.nivel == .atiende ? Tono.ambar : Tono.acero)).frame(width: 9, height: 9)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(a.mensaje).font(Letra.std(14, a.nivel == .impide ? 600 : 400)).foregroundStyle(Tono.tinta).fixedSize(horizontal: false, vertical: true)
                                if let x = a.arreglo { Button(x.boton) { arreglar(x) }.buttonStyle(.texto) }
                            }
                        }
                    }
                }
            }.padding(24)
        }
    }
    private func arreglar(_ a: Arreglo) {
        switch a {
        case .quitarRed(let r): p.redes.remove(r)
        case .proporcion(let x): p.proporcion = x
        case .recortarVideo(let id, let s): if let i = p.piezas.firstIndex(where: { $0.id == id }) { p.piezas[i].fin = p.piezas[i].inicio + s }
        case .dejarPiezas(let n): p.piezas = Array(p.piezas.prefix(n))
        case .separarTexto(let r): p.textosPropios[r.rawValue] = p.texto; textoDe = r
        case .cambiarTipo(let t): cambiar(a: t)
        case .siguienteFranja: p.fecha = mesa.central.siguienteFranja(p.marca, sin: p.id)
        case .conectar: mesa.cerrarEditor(); mesa.seccion = .ajustes; mesa.ajustes = .cuentas
        case .escribirAlt(let id): pieza = id
        }
    }

    // MARK: Pie

    private func pie(_ avisos: [Aviso]) -> some View {
        let puede = Validador.puedeSalir(avisos), sinCuenta = mesa.central.cuenta(p.marca) == nil && !p.soloRecordar && p.redes.contains(where: \.publicaSola)
        return HStack(spacing: 12) {
            Text(p.marca.nombre).font(Letra.std(15, 600)).foregroundStyle(Tono.tinta)
            if let f = p.fecha { Text(Formato.fechaHora(f)).font(Letra.std(15)).foregroundStyle(Tono.suave) }
            Spacer()
            if mesa.original?.estado != .programada { Button("Guardar borrador") { var b = p; if b.estado == .conError { b.envios = [] }; b.estado = .borrador; mesa.central.guardar(b); cerrar(b); mesa.central.decir("Se guardó como borrador.") }.buttonStyle(.secundario).keyboardShortcut("s", modifiers: .command) }
            Button("Publicar ahora") { mesa.confirmarPublicar(p) }.buttonStyle(.secundario).disabled(!Validador.puedeSalir(avisos.filter { $0.mensaje != "La fecha ya pasó." }) || sinCuenta)
            Button(sinCuenta ? "Guardar en el calendario" : (mesa.original?.estado == .programada ? "Guardar cambios" : "Programar")) { programar() }.buttonStyle(.primario).disabled(!puede || p.fecha == nil).keyboardShortcut(.return, modifiers: .command)
        }.padding(.horizontal, 32).frame(height: 68)
    }
    private func cerrar(_ b: Publicacion) { mesa.editor = nil; mesa.original = nil; if let f = b.fecha { mesa.ancla = f; mesa.elegida = b.id } }
    private func programar() {
        let b = p, r = repetir, v = veces
        cerrar(b)
        Task {
            await mesa.central.programar(b)
            guard r != .no, let f = b.fecha else { return }
            for d in Horario.fechas(desde: f, r, veces: v, cal: .nave).dropFirst() { var n = b; n.id = UUID(); n.creada = Date(); n.envios = []; n.fecha = d; await mesa.central.programar(n) }
            mesa.central.decir("Quedaron \(v) publicaciones en el calendario.")
        }
    }
}

struct Casilla: View {
    var si: Bool
    var body: some View {
        RoundedRectangle(cornerRadius: 4).fill(si ? Tono.espacio : .clear).frame(width: 24, height: 24)
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(si ? Tono.ambar : Tono.tinta.opacity(0.4), lineWidth: 1))
            .overlay { if si { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Tono.ambar) } }
    }
}

// MARK: - Una pieza: encuadre, recorte, portada, descripción y personas

struct PiezaEditor: View {
    @Environment(Mesa.self) var mesa
    @Binding var z: Pieza
    var medio: Medio, proporcion: Double, p: Publicacion, quitar: () -> Void
    @State private var base: Encuadre?
    @State private var elegirPortada = false

    var body: some View {
        let alto: CGFloat = 300, ancho = min(alto * proporcion, 420), h = ancho / proporcion
        HStack(alignment: .top, spacing: 28) {
            VStack(alignment: .leading, spacing: 10) {
                Foto(medio: medio, encuadre: z.encuadre, proporcion: proporcion, segundo: z.portada, maximo: 1000).frame(width: ancho, height: h).clipShape(RoundedRectangle(cornerRadius: 4))
                    .gesture(DragGesture().onChanged { g in
                        let b = base ?? z.encuadre; base = b
                        guard z.encuadre.modo == .llenar else { return }
                        let r = GeometriaEncuadre.recorte(ancho: Double(medio.ancho), alto: Double(medio.alto), proporcion: proporcion, z.encuadre)
                        let sx = (1 - r.width) / 2 / r.width * ancho, sy = (1 - r.height) / 2 / r.height * h
                        if sx > 1 { z.encuadre.x = min(max(b.x - g.translation.width / sx, -1), 1) }
                        if sy > 1 { z.encuadre.y = min(max(b.y - g.translation.height / sy, -1), 1) }
                    }.onEnded { _ in base = nil })
                    .overlay { personas(ancho, h) }.pointerStyle(.grabIdle)
                Text("\(medio.ancho) × \(medio.alto), \(Formato.peso(medio.peso))").font(Letra.mono(13)).foregroundStyle(Tono.suave)
            }
            VStack(alignment: .leading, spacing: 20) {
                HStack { Text(medio.nombre).font(Letra.std(15, 600)).foregroundStyle(Tono.tinta).lineLimit(1).truncationMode(.middle); Spacer(); Button("Quitar", action: quitar).buttonStyle(EstiloTexto(color: Tono.alerta)) }
                Segmentos(opciones: [(Encuadre.Modo.llenar, "Llenar"), (.ajustar, "Completa")], valor: $z.encuadre.modo, alto: 32)
                if z.encuadre.modo == .llenar {
                    deslizar("Acercar", $z.encuadre.acercamiento, 1...3, String(format: "%.1f×", z.encuadre.acercamiento))
                } else {
                    HStack(spacing: 8) {
                        Text("Fondo").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta)
                        ForEach(["FFF5EE", "D7E1E2", "012436", "00131D", "210A05", "E55C41", "EFA441", "005A88"], id: \.self) { c in
                            Button { z.encuadre.fondo = c } label: { Circle().fill(Color(hex: c)).frame(width: 24, height: 24).overlay(Circle().strokeBorder(Tono.linea, lineWidth: 1)).overlay(Circle().strokeBorder(z.encuadre.fondo == c ? Tono.ambar : .clear, lineWidth: 2).padding(-4)) }.buttonStyle(.plain).tocable().accessibilityLabel("Fondo \(c)")
                        }
                    }
                }
                if medio.clase == .video { video }
                else if p.tipo != .historia { Campo(titulo: "Descripción para lector de pantalla", ejemplo: "Qué se ve en la imagen", texto: $z.alt) }
                if p.redes.contains(.instagram) { etiquetar }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.sheet(isPresented: $elegirPortada) { ElegirMedios(soloImagen: true, varios: false) { z.portadaMedio = $0.first?.id } }
    }
    private func deslizar(_ t: String, _ v: Binding<Double>, _ r: ClosedRange<Double>, _ d: String) -> some View {
        HStack(spacing: 12) { Text(t).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta).frame(width: 58, alignment: .leading); Slider(value: v, in: r).tint(Tono.petroleo).controlSize(.small).accessibilityLabel(t); Text(d).font(Letra.mono(13)).foregroundStyle(Tono.suave).frame(width: 58, alignment: .trailing) }
    }
    @ViewBuilder private var video: some View {
        let d = medio.duracion ?? 0
        if d > 0.6 {
            VStack(alignment: .leading, spacing: 10) {
                deslizar("Empieza", Binding(get: { z.inicio }, set: { z.inicio = min($0, (z.fin ?? d) - 0.5); z.portada = max(z.portada, z.inicio) }), 0...d, Validador.segundos((z.inicio * 10).rounded() / 10))
                deslizar("Termina", Binding(get: { z.fin ?? d }, set: { z.fin = $0 >= d - 0.05 ? nil : max($0, z.inicio + 0.5) }), 0...d, Validador.segundos(((z.fin ?? d) * 10).rounded() / 10))
                if z.portadaMedio == nil { deslizar("Portada", Binding(get: { min(max(z.portada, z.inicio), z.fin ?? d) }, set: { z.portada = min(max($0, z.inicio), z.fin ?? d) }), 0...d, Validador.segundos((z.portada * 10).rounded() / 10)) }
                HStack(spacing: 16) {
                    Text("Dura \(Validador.segundos(((z.duracionFinal(medio) ?? 0) * 10).rounded() / 10))").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta)
                    if p.tipo == .reel || p.tipo == .post {
                        if let m = z.portadaMedio.flatMap({ mesa.central.medio($0) }) { Foto(medio: m, maximo: 120).frame(width: 27, height: 40).clipShape(RoundedRectangle(cornerRadius: 3)); Button("Quitar portada propia") { z.portadaMedio = nil }.buttonStyle(.texto) }
                        else { Button("Usar una imagen de portada") { elegirPortada = true }.buttonStyle(.texto) }
                    }
                }
            }
        }
        if medio.tieneAudio { Interruptor(titulo: "Sin audio", si: $z.sinAudio) }
    }
    private var etiquetar: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(z.etiquetados) { e in
                HStack(spacing: 10) { Campo(titulo: "", ejemplo: "@usuario", texto: $z.etiquetados.uno(e).usuario); Button { let id = e.id; z.etiquetados.removeAll { $0.id == id } } label: { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(Tono.tinta) }.buttonStyle(.plain).tocable().accessibilityLabel("Quitar etiqueta") }
            }
            if z.etiquetados.count < 20 { Button("Etiquetar a alguien en Instagram") { z.etiquetados.append(.init(usuario: "")) }.buttonStyle(.texto) }
            if !z.etiquetados.isEmpty, medio.clase == .imagen { Text("Arrastra el nombre sobre la foto para ubicarlo.").font(Letra.std(13)).foregroundStyle(Tono.suave) }
        }
    }
    @ViewBuilder private func personas(_ w: CGFloat, _ h: CGFloat) -> some View {
        if medio.clase == .imagen, p.redes.contains(.instagram) {
            ForEach(z.etiquetados) { e in
                Text(e.usuario.isEmpty ? "@" : e.usuario).font(Letra.std(13, 600)).foregroundStyle(Tono.crema).padding(.horizontal, 9).padding(.vertical, 5).background(Tono.noche.opacity(0.85), in: RoundedRectangle(cornerRadius: 4))
                    .position(x: e.x * w, y: e.y * h).gesture(DragGesture(coordinateSpace: .named("foto")).onChanged { g in var n = e; n.x = min(max(g.location.x / w, 0.02), 0.98); n.y = min(max(g.location.y / h, 0.02), 0.98); $z.etiquetados.uno(e).wrappedValue = n })
            }.frame(width: w, height: h).coordinateSpace(.named("foto"))
        }
    }
}

// MARK: - Detalles de cada red

struct DetallesRed: View {
    @Environment(Mesa.self) var mesa
    @Binding var p: Publicacion
    var red: Red
    private func lista(_ b: Binding<[String]>, _ maximo: Int) -> Binding<String> { Binding(get: { b.wrappedValue.joined(separator: ", ") }, set: { b.wrappedValue = $0.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) } }) }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            switch red {
            case .instagram: instagram
            case .facebook: facebook
            case .linkedin: linkedin
            case .tiktok: tiktok
            }
        }
    }
    @ViewBuilder private var instagram: some View {
        if p.tipo == .historia { Text("La API de Instagram no agrega música, stickers ni enlaces a las historias. Si los necesitas, activa «Solo recordarme» y súbela desde el teléfono.").font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
        else {
            Campo(titulo: "Primer comentario", ejemplo: "Por ejemplo, los hashtags", texto: $p.instagram.primerComentario)
            Campo(titulo: "Colaboradores", ejemplo: "@cuenta, @otra", ayuda: "Hasta 3. Cada uno debe aceptar la invitación.", texto: lista($p.instagram.colaboradores, 3))
            Lugar(id: $p.instagram.ubicacionID, nombre: $p.instagram.ubicacionNombre)
            if p.tipo == .reel {
                Interruptor(titulo: "Mostrar también en el feed", si: $p.instagram.mostrarEnFeed)
                Campo(titulo: "Nombre del audio original", ejemplo: "NAVE Café", texto: $p.instagram.nombreAudio)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Reel de prueba").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta)
                    Segmentos(opciones: [(AjustesInstagram.ReelPrueba.no, "No"), (.manual, "Lo comparto yo"), (.automatico, "Si funciona, se comparte")], valor: $p.instagram.reelPrueba, alto: 32)
                    Text("Se muestra primero a quienes no siguen la cuenta.").font(Letra.std(13)).foregroundStyle(Tono.suave)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Encuesta en el texto").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta)
                HStack(spacing: 20) { Campo(titulo: "", ejemplo: "Opción 1", texto: $p.instagram.encuestaA); Campo(titulo: "", ejemplo: "Opción 2", texto: $p.instagram.encuestaB) }
            }
            if p.instagram.encuestaA.isEmpty { Interruptor(titulo: "Invitar a comentar", si: $p.instagram.invitarAComentar) }
            Interruptor(titulo: "Colaboración pagada", si: $p.instagram.asociacionPagada)
            if p.instagram.asociacionPagada { Campo(titulo: "Marcas patrocinadoras", ejemplo: "@marca", ayuda: "Hasta 2.", texto: lista($p.instagram.patrocinadores, 2)) }
        }
        Interruptor(titulo: "Marcar como hecho con IA", si: $p.instagram.hechoConIA)
    }
    @ViewBuilder private var facebook: some View {
        if p.tipo != .historia {
            Campo(titulo: "Enlace", ejemplo: "https://nave.company", ayuda: p.tipo == .texto ? "Facebook arma la tarjeta con la imagen de la página." : "Se agrega al final del texto.", texto: $p.facebook.enlace)
            if p.tipo == .reel || p.tipo == .post { Campo(titulo: "Título del video", texto: $p.facebook.titulo) }
            Campo(titulo: "Primer comentario", texto: $p.facebook.primerComentario)
            Lugar(id: $p.facebook.ubicacionID, nombre: $p.facebook.ubicacionNombre)
        }
        if p.tipo == .historia || p.tipo == .reel { Interruptor(titulo: "Marcar como hecho con IA", si: $p.facebook.hechoConIA) }
    }
    @ViewBuilder private var linkedin: some View {
        Campo(titulo: "Enlace", ejemplo: "https://nave.company", texto: $p.linkedin.enlace)
        Campo(titulo: "Título", texto: $p.linkedin.titulo)
        Segmentos(opciones: [(AjustesLinkedIn.Visibilidad.publico, "Para todos"), (.conexiones, "Solo conexiones")], valor: $p.linkedin.visibilidad, alto: 32)
        Interruptor(titulo: "Permitir que la compartan", si: $p.linkedin.permitirCompartir)
    }
    @ViewBuilder private var tiktok: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Quién puede verlo").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta)
            MenuPildora(titulo: p.tiktok.privacidad.map { ["todos": "Todos", "amigos": "Amigos", "seguidores": "Seguidores", "soloYo": "Solo yo"][$0.rawValue]! } ?? "Elige una opción") {
                Button("Todos") { p.tiktok.privacidad = .todos }; Button("Seguidores") { p.tiktok.privacidad = .seguidores }; Button("Amigos") { p.tiktok.privacidad = .amigos }; Button("Solo yo") { p.tiktok.privacidad = .soloYo }.disabled(p.tiktok.contenidoDeMarca)
            }
        }
        Interruptor(titulo: "Permitir comentarios", si: $p.tiktok.permitirComentarios)
        if p.tipo != .carrusel { Interruptor(titulo: "Permitir dúo", si: $p.tiktok.permitirDuo); Interruptor(titulo: "Permitir pegar", si: $p.tiktok.permitirPegar) }
        Interruptor(titulo: "Es contenido comercial", detalle: "Actívalo si promociona una marca, un producto o un servicio.", si: $p.tiktok.contenidoComercial)
        if p.tiktok.contenidoComercial { VStack(alignment: .leading, spacing: 14) { Interruptor(titulo: "Tu marca", si: $p.tiktok.tuMarca); Interruptor(titulo: "Contenido de marca de un tercero", si: $p.tiktok.contenidoDeMarca) }.padding(.leading, 20) }
        Interruptor(titulo: "Hecho con IA", si: $p.tiktok.hechoConIA)
        Interruptor(titulo: "Acepto la confirmación de uso de música de TikTok", si: $p.tiktok.aceptaMusica)
    }
}

struct Lugar: View {
    @Environment(Mesa.self) var mesa
    @Binding var id: String
    @Binding var nombre: String
    @State private var q = ""
    @State private var r: [(id: String, nombre: String, detalle: String)] = []
    @State private var error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !id.isEmpty { HStack(spacing: 12) { VStack(alignment: .leading, spacing: 3) { Text("Ubicación").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta); Text(nombre).font(Letra.std(15)).foregroundStyle(Tono.tinta) }; Button("Quitar") { id = ""; nombre = "" }.buttonStyle(.texto) } }
            else {
                Campo(titulo: "Ubicación", ejemplo: "Escribe un lugar y presiona Intro", texto: $q).onSubmit { Task { do { r = try await mesa.central.buscarLugares(q); error = r.isEmpty ? "No se encontró ese lugar." : nil } catch let e { error = ErrorNave.de(e).mensaje } } }
                if let error { Text(error).font(Letra.std(13)).foregroundStyle(Tono.alerta) }
                ForEach(r.prefix(6), id: \.id) { x in Button { id = x.id; nombre = x.nombre; r = [] } label: { VStack(alignment: .leading, spacing: 2) { Text(x.nombre).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta); Text(x.detalle).font(Letra.std(13)).foregroundStyle(Tono.suave) }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6).tocable() }.buttonStyle(.plain) }
            }
        }
    }
}
