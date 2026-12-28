import SwiftUI
import NaveCore

struct BibliotecaVista: View {
    enum Parte: String, CaseIterable { case archivos = "Archivos", textos = "Textos", plantillas = "Plantillas" }
    @Environment(Mesa.self) var mesa
    @State var parte: Parte = .archivos
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Text("Biblioteca").font(Letra.std(38, 700)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                Spacer()
                Segmentos(opciones: Parte.allCases.map { ($0, $0.rawValue) }, valor: $parte)
            }
            switch parte {
            case .archivos: ArchivosVista()
            case .textos: TextosVista()
            case .plantillas: PlantillasVista()
            }
        }.padding(.horizontal, 32).padding(.top, 26).padding(.bottom, 20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Archivos

enum FiltroMedios: String, CaseIterable { case todos = "Todos", fotos = "Fotos", videos = "Videos", sinUsar = "Sin usar" }

extension Mesa {
    func medios(_ f: FiltroMedios, _ q: String) -> [Medio] {
        central.datos.medios.filter { m in
            (m.marca == nil || m.marca == marca) && (q.isEmpty || ([m.nombre, m.altBase] + m.etiquetas).contains { $0.localizedStandardContains(q) })
                && (f == .todos || (f == .fotos && m.clase == .imagen) || (f == .videos && m.clase == .video) || (f == .sinUsar && central.usos(m.id).isEmpty))
        }.sorted { $0.agregado > $1.agregado }
    }
}

struct CuadroMedio: View {
    var m: Medio, orden: Int?, ancho: CGFloat = 168
    var body: some View {
        Foto(medio: m, segundo: m.clase == .video ? min(1, (m.duracion ?? 0) / 3) : 0, maximo: 420).frame(height: ancho * 1.2).clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(alignment: .bottomLeading) { if let d = m.duracion { Text(Validador.segundos(d.rounded())).font(Letra.mono(13)).foregroundStyle(Tono.crema).padding(.horizontal, 7).padding(.vertical, 4).background(Tono.noche.opacity(0.82), in: RoundedRectangle(cornerRadius: 3)).padding(7) } }
            .overlay(alignment: .topTrailing) { if let orden { Text("\(orden)").font(Letra.mono(13, "Bold")).foregroundStyle(Tono.noche).frame(width: 26, height: 26).background(Tono.ambar, in: Circle()).padding(7) } }
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(orden != nil ? Tono.ambar : .clear, lineWidth: 3)).tocable()
    }
}

struct ArchivosVista: View {
    @Environment(Mesa.self) var mesa
    @State private var filtro: FiltroMedios = .todos
    @State private var q = ""
    @State private var elegidos: [UUID] = []
    @State private var encima = false
    var body: some View {
        let ms = mesa.medios(filtro, q)
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Segmentos(opciones: FiltroMedios.allCases.map { ($0, $0.rawValue) }, valor: $filtro)
                Buscador(q: $q)
                Spacer()
                if elegidos.count > 0 {
                    Button("Quitar selección") { elegidos = [] }.buttonStyle(EstiloTexto(color: Tono.suave))
                    Button(elegidos.count == 1 ? "Crear con este" : "Crear con \(elegidos.count)") { mesa.crear(fecha: mesa.central.siguienteFranja(mesa.marca), medios: elegidos.compactMap { mesa.central.medio($0) }) }.buttonStyle(.secundario)
                }
                Button("Agregar archivos") { let u = mesa.elegirArchivos(); Task { _ = await mesa.central.importar(u, marca: mesa.marca) } }.buttonStyle(.secundario)
            }
            HStack(alignment: .top, spacing: 28) {
                if ms.isEmpty {
                    Vacio(titulo: q.isEmpty && filtro == .todos ? "Todavía no hay archivos" : "Sin resultados", detalle: "Suelta aquí fotos y videos. La app guarda una copia y no toca los originales.")
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 220), spacing: 12)], spacing: 12) {
                            ForEach(ms) { m in
                                Button { if let i = elegidos.firstIndex(of: m.id) { elegidos.remove(at: i) } else { elegidos.append(m.id) } } label: { CuadroMedio(m: m, orden: elegidos.firstIndex(of: m.id).map { $0 + 1 }) }.buttonStyle(.plain)
                                    .accessibilityLabel(m.nombre)
                                    .contextMenu {
                                        Button("Crear publicación") { mesa.crear(fecha: mesa.central.siguienteFranja(mesa.marca), medios: [m]) }
                                        Button("Mostrar en el Finder") { NSWorkspace.shared.activateFileViewerSelecting([mesa.central.ruta(m)]) }
                                        Divider(); Button("Quitar de la biblioteca") { elegidos.removeAll { $0 == m.id }; mesa.central.quitarMedio(m) }
                                    }
                            }
                        }.padding(.bottom, 20)
                    }
                }
                if elegidos.count == 1, let m = mesa.central.medio(elegidos[0]) { FichaMedio(m: m) { elegidos = [] }.frame(width: 300).id(m.id) }
            }
        }
        .overlay { if encima { RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.ambar, lineWidth: 2) } }
        .onDrop(of: [.fileURL], isTargeted: $encima) { ps in Task { @MainActor in var u: [URL] = []; for p in ps { if let x = await p.direccion() { u.append(x) } }; _ = await mesa.central.importar(u, marca: mesa.marca) }; return true }
    }
}

struct Buscador: View {
    @Binding var q: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 13)).foregroundStyle(Tono.suave)
            TextField("", text: $q, prompt: Text("Buscar").foregroundStyle(Tono.suave)).textFieldStyle(.plain).font(Letra.std(14)).frame(width: 150)
        }.padding(.horizontal, 12).frame(height: 36).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1))
    }
}

struct FichaMedio: View {
    @Environment(Mesa.self) var mesa
    var m: Medio, cerrar: () -> Void
    private func campo(_ k: WritableKeyPath<Medio, String>) -> Binding<String> {
        Binding(get: { mesa.central.medio(m.id)?[keyPath: k] ?? "" }, set: { v in mesa.central.cambiar { d in if let i = d.medios.firstIndex(where: { $0.id == m.id }) { d.medios[i][keyPath: k] = v } } })
    }
    var body: some View {
        let usos = mesa.central.usos(m.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Foto(medio: m, segundo: m.clase == .video ? min(1, (m.duracion ?? 0) / 3) : 0, maximo: 900).aspectRatio(max(m.proporcion, 0.7), contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 4))
                Text("\(m.ancho) × \(m.alto), \(Formato.peso(m.peso))").font(Letra.mono(13)).foregroundStyle(Tono.suave)
                Campo(titulo: "Nombre", texto: campo(\.nombre))
                if m.clase == .imagen { Campo(titulo: "Descripción", ejemplo: "Qué se ve", ayuda: "Se usa como texto para lector de pantalla.", texto: campo(\.altBase)) }
                Campo(titulo: "Etiquetas", ejemplo: "salas, menú", texto: Binding(get: { (mesa.central.medio(m.id)?.etiquetas ?? []).joined(separator: ", ") }, set: { v in mesa.central.cambiar { d in if let i = d.medios.firstIndex(where: { $0.id == m.id }) { d.medios[i].etiquetas = v.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) } } } }))
                if usos.isEmpty { Text("Todavía no se usa en ninguna publicación.").font(Letra.std(14)).foregroundStyle(Tono.suave) }
                else { VStack(alignment: .leading, spacing: 8) { Text("Se usa en").font(Letra.std(14, 600)).foregroundStyle(Tono.tinta); ForEach(usos.prefix(5)) { p in Button(p.nombreVisible) { mesa.seccion = .calendario; mesa.elegida = p.id; if let f = p.fecha { mesa.ancla = f } }.buttonStyle(.texto).lineLimit(1) } } }
                Button("Quitar de la biblioteca") { cerrar(); mesa.central.quitarMedio(m) }.buttonStyle(EstiloTexto(color: Tono.alerta))
            }.padding(.bottom, 20)
        }.scrollIndicators(.never)
    }
}

/// Hoja para elegir archivos ya guardados, desde el editor.
struct ElegirMedios: View {
    @Environment(Mesa.self) var mesa
    @Environment(\.dismiss) var cerrar
    var soloVideo = false, soloImagen = false, varios = true
    var listo: ([Medio]) -> Void
    @State private var q = ""
    @State private var elegidos: [UUID] = []
    var body: some View {
        let ms = mesa.medios(soloVideo ? .videos : (soloImagen ? .fotos : .todos), q)
        VStack(spacing: 0) {
            HStack { Text("Biblioteca").font(Letra.std(24, 700)).foregroundStyle(Tono.tinta); Spacer(); Buscador(q: $q) }.padding(24)
            Raya()
            if ms.isEmpty { Vacio(titulo: "No hay archivos que sirvan aquí", detalle: "Agrega fotos o videos desde la Biblioteca o elígelos de la Mac.") }
            else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130, maximum: 180), spacing: 10)], spacing: 10) {
                        ForEach(ms) { m in
                            Button { if let i = elegidos.firstIndex(of: m.id) { elegidos.remove(at: i) } else if varios { elegidos.append(m.id) } else { elegidos = [m.id] } } label: { CuadroMedio(m: m, orden: elegidos.firstIndex(of: m.id).map { $0 + 1 }, ancho: 140) }.buttonStyle(.plain).accessibilityLabel(m.nombre)
                        }
                    }.padding(24)
                }
            }
            Raya()
            HStack { Button("Cancelar") { cerrar() }.buttonStyle(.secundario).keyboardShortcut(.cancelAction); Spacer(); Button(elegidos.count > 1 ? "Usar \(elegidos.count)" : "Usar") { listo(elegidos.compactMap { mesa.central.medio($0) }); cerrar() }.buttonStyle(.primario).disabled(elegidos.isEmpty).keyboardShortcut(.defaultAction) }.padding(20)
        }.frame(width: 820, height: 600).background(Tono.fondo)
    }
}

// MARK: - Textos y plantillas

struct TextosVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                grupo("Respuestas guardadas", "Se insertan desde Mensajes y las revisas antes de enviar.", .respuesta)
                grupo("Textos que se repiten", "Horario, dirección, contacto. Se insertan desde el editor.", .texto)
                grupo("Grupos de hashtags", "Instagram admite hasta 30 por publicación.", .hashtags)
            }.frame(maxWidth: 820, alignment: .leading).padding(.bottom, 24)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func grupo(_ t: String, _ d: String, _ c: TextoGuardado.Clase) -> some View {
        Bloque(titulo: t, detalle: d) {
            VStack(alignment: .leading, spacing: 0) {
                Raya()
                ForEach(mesa.central.datos.textos.filter { $0.clase == c && ($0.marca == nil || $0.marca == mesa.marca) }) { x in FilaTexto(t: x).id(x.id); Raya() }
                Button("Agregar") { mesa.central.cambiar { $0.textos.append(.init(nombre: "Nuevo", contenido: "", clase: c, marca: mesa.marca)) } }.buttonStyle(.texto).padding(.top, 16)
            }
        }
    }
}

struct FilaTexto: View {
    @Environment(Mesa.self) var mesa
    var t: TextoGuardado
    private func b(_ k: WritableKeyPath<TextoGuardado, String>) -> Binding<String> {
        Binding(get: { mesa.central.datos.textos.first { $0.id == t.id }?[keyPath: k] ?? "" }, set: { v in mesa.central.cambiar { d in if let i = d.textos.firstIndex(where: { $0.id == t.id }) { d.textos[i][keyPath: k] = v } } })
    }
    var body: some View {
        HStack(alignment: .top, spacing: 24) {
            TextField("Nombre", text: b(\.nombre)).textFieldStyle(.plain).font(Letra.std(15, 600)).foregroundStyle(Tono.tinta).frame(width: 190)
            TextField("Contenido", text: b(\.contenido), axis: .vertical).textFieldStyle(.plain).font(Letra.std(15)).lineSpacing(3).foregroundStyle(Tono.tinta).lineLimit(1...8)
            Button("Quitar") { let v = mesa.central.datos.textos; mesa.central.cambiar { $0.textos.removeAll { $0.id == t.id } }; mesa.central.decir("Se quitó «\(t.nombre)».") { mesa.central.cambiar { $0.textos = v } } }.buttonStyle(EstiloTexto(color: Tono.suave))
        }.padding(.vertical, 16)
    }
}

struct PlantillasVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        let ps = mesa.central.datos.plantillas.filter { $0.base.marca == mesa.marca }
        if ps.isEmpty { Vacio(titulo: "Sin plantillas todavía", detalle: "Guarda cualquier publicación como plantilla para repetir su formato, su texto y sus ajustes.") }
        else {
            ScrollView {
                VStack(spacing: 0) {
                    Raya()
                    ForEach(ps) { x in
                        HStack(spacing: 18) {
                            GlifoTipo(tipo: x.base.tipo, lado: 26)
                            VStack(alignment: .leading, spacing: 4) {
                                TextField("Nombre", text: Binding(get: { mesa.central.datos.plantillas.first { $0.id == x.id }?.nombre ?? "" }, set: { v in mesa.central.cambiar { d in if let i = d.plantillas.firstIndex(where: { $0.id == x.id }) { d.plantillas[i].nombre = v } } })).textFieldStyle(.plain).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta)
                                Text(x.base.texto.isEmpty ? x.base.tipo.nombre : x.base.texto.replacingOccurrences(of: "\n", with: " ")).font(Letra.std(14)).foregroundStyle(Tono.suave).lineLimit(1)
                            }
                            Spacer()
                            Button("Quitar") { let v = mesa.central.datos.plantillas; mesa.central.cambiar { $0.plantillas.removeAll { $0.id == x.id } }; mesa.central.decir("Se quitó «\(x.nombre)».") { mesa.central.cambiar { $0.plantillas = v } } }.buttonStyle(EstiloTexto(color: Tono.suave))
                            Button("Usar") { var n = x.base; n.id = UUID(); n.creada = Date(); n.fecha = mesa.central.siguienteFranja(mesa.marca); mesa.original = nil; mesa.editor = n }.buttonStyle(.secundario)
                        }.padding(.vertical, 16)
                        Raya()
                    }
                }.frame(maxWidth: 820).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
