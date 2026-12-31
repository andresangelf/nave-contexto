import SwiftUI
import NaveCore
import UniformTypeIdentifiers

struct AjustesVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Ajustes").font(Letra.std(38, 700)).foregroundStyle(Tono.tinta).padding(.bottom, 22).accessibilityAddTraits(.isHeader)
                ForEach(SeccionAjustes.allCases, id: \.self) { s in
                    let si = mesa.ajustes == s
                    Button { mesa.ajustes = s } label: {
                        HStack(spacing: 12) { Rectangle().fill(si ? Tono.ignicion : .clear).frame(width: 3, height: 20); Text(s.nombre).font(Letra.std(16, si ? 650 : 450)).foregroundStyle(Tono.tinta); Spacer(minLength: 0) }.frame(height: 40).tocable()
                    }.buttonStyle(.plain).accessibilityAddTraits(si ? .isSelected : [])
                }
                Spacer()
            }.frame(width: 246).padding(.leading, 32).padding(.top, 26)
            Rectangle().fill(Tono.linea).frame(width: 1)
            ScrollView {
                VStack(alignment: .leading, spacing: 38) {
                    switch mesa.ajustes {
                    case .cuentas: CuentasAjustes()
                    case .mensajes: MensajesAjustes()
                    case .agente: AgenteAjustes()
                    case .nube: NubeAjustes()
                    case .horarios: HorariosAjustes()
                    case .fechas: FechasAjustes()
                    case .app: AppAjustes()
                    case .datos: DatosAjustes()
                    }
                }.frame(maxWidth: 780, alignment: .leading).padding(.horizontal, 48).padding(.vertical, 34).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Cuentas

struct CuentasAjustes: View {
    @Environment(Mesa.self) var mesa
    @State private var entrar = false
    @State private var token = ""
    @State private var secreto = ""
    var body: some View {
        @Bindable var mesa = mesa
        let c = mesa.central
        Bloque(titulo: "Facebook e Instagram", detalle: "Cada marca se vincula por separado.") {
            VStack(spacing: 0) { Raya(); ForEach(Marca.allCases) { m in fila(m); Raya() } }
        }.sheet(item: $mesa.vinculando) { m in VincularPagina(marca: m) }
        Bloque(titulo: "Conectar con Meta", detalle: "Se hace una vez. Tu contraseña la escribes en la página de Facebook; la app nunca la ve.") {
            VStack(alignment: .leading, spacing: 26) {
                paso("1", "Crea la app de NAVE en Meta", "Entra a Meta for Developers con el usuario que administra las páginas y crea una app con los casos de uso de páginas y de Instagram. La guía trae cada paso.") {
                    HStack(spacing: 18) {
                        Button("Abrir Meta for Developers") { NSWorkspace.shared.open(URL(string: "https://developers.facebook.com/apps/")!) }.buttonStyle(.texto)
                        if let g = Bundle.main.url(forResource: "Guia de conexion", withExtension: "html") { Button("Ver la guía") { NSWorkspace.shared.open(g) }.buttonStyle(.texto) }
                    }
                }
                paso("2", "Escribe los datos de la app", "Con la clave secreta la conexión no caduca. Se guarda en el Llavero de esta Mac.") {
                    HStack(alignment: .top, spacing: 24) {
                        Campo(titulo: "Identificador de la app", ejemplo: "123456789012345", texto: Binding(get: { c.preferencias.appID }, set: { v in c.preferir { $0.appID = v.filter(\.isNumber) } }))
                        VStack(alignment: .leading, spacing: 10) {
                            Campo(titulo: "Clave secreta", ejemplo: c.caja.leer("meta.secreto") == nil ? "Opcional" : "Guardada", secreto: true, texto: $secreto).onSubmit(guardarSecreto)
                            if !secreto.isEmpty { Button("Guardar clave", action: guardarSecreto).buttonStyle(.texto) }
                        }
                    }
                }
                paso("3", "Entra con Facebook", "Marca las páginas y las cuentas de Instagram de NAVE cuando Facebook lo pregunte.") {
                    VStack(alignment: .leading, spacing: 18) {
                        Button("Entrar con Facebook") { entrar = true }.buttonStyle(.primario).disabled(c.preferencias.appID.isEmpty)
                        HStack(alignment: .bottom, spacing: 16) {
                            Campo(titulo: "O pega un permiso (token)", ejemplo: "EAAB…", secreto: true, texto: $token)
                            Button("Buscar páginas") { let t = token; token = ""; Task { await c.buscarPaginas(token: t) } }.buttonStyle(.secundario).disabled(token.isEmpty)
                        }
                    }
                }
                permisosDados
                resultado
            }
        }.sheet(isPresented: $entrar) { EntradaMeta { t in entrar = false; Task { await c.buscarPaginas(token: t) } } }
        Bloque(titulo: "LinkedIn y TikTok", detalle: "Pendientes de aprobación. Mientras tanto la app te avisa a la hora, con el texto copiado y los archivos listos.") {
            VStack(spacing: 0) {
                Raya()
                pendiente(.linkedin, "LinkedIn pide acceso a su Community Management API, primero de desarrollo y después estándar.")
                Raya()
                pendiente(.tiktok, "TikTok revisa la app antes de permitir publicaciones públicas. Hasta entonces solo salen en privado.")
                Raya()
            }
        }
    }
    private func guardarSecreto() { guard !secreto.isEmpty else { return }; do { try mesa.central.caja.guardar("meta.secreto", secreto); secreto = ""; mesa.central.decir("La clave quedó en el Llavero.") } catch { mesa.central.decir("El Llavero no la guardó.", error: true) } }
    private func fila(_ m: Marca) -> some View {
        let c = mesa.central.cuenta(m)
        return HStack(spacing: 24) {
            Logo.marca(m).frame(width: 150, height: 20, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                Text(c?.paginaNombre ?? "Sin conectar").font(Letra.std(16, 600)).foregroundStyle(Tono.tinta)
                if let c { Text(c.instagramUsuario.map { "Instagram @\($0)" } ?? "Esta página no tiene Instagram vinculado").font(Letra.std(14)).foregroundStyle(Tono.suave)
                    if mesa.central.nubeActiva { Text(c.enNube ? "Publica desde la nube" : "Todavía no está en la nube").font(Letra.std(14)).foregroundStyle(Tono.suave) } }
            }
            Spacer()
            Button(c == nil ? "Vincular" : "Volver a vincular") { mesa.vinculando = m }.buttonStyle(.secundario).disabled(mesa.central.preferencias.appID.isEmpty && mesa.central.tokenPersona == nil).accessibilityLabel("\(c == nil ? "Vincular" : "Volver a vincular") \(m.nombre)")
            if c != nil {
                if mesa.central.nubeActiva, c?.enNube == false { Button("Llevar a la nube") { Task { await mesa.central.llevarCuentaANube(m) } }.buttonStyle(.texto) }
                Button("Desconectar") { mesa.confirmar = .init(titulo: "¿Desconectar \(m.nombre)?", detalle: "Lo que Facebook ya tiene programado sale igual. Lo demás espera hasta que conectes otra vez.", boton: "Desconectar") { Task { await mesa.central.desconectar(m) } } }.buttonStyle(EstiloTexto(color: Tono.alerta))
            }
        }.padding(.vertical, 20)
    }
    private func paso<C: View>(_ n: String, _ t: String, _ d: String, @ViewBuilder _ x: () -> C) -> Paso<C> { Paso(n, t, d, x) }
    private func pendiente(_ r: Red, _ t: String) -> some View {
        HStack(alignment: .top, spacing: 16) { Glifo(red: r, lado: 20).accessibilityHidden(true).padding(.top, 1); VStack(alignment: .leading, spacing: 4) { Text(r.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text(t).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }; Spacer() }.padding(.vertical, 16)
    }
    /// Qué quedó permitido en la última entrada, en palabras.
    @ViewBuilder private var permisosDados: some View {
        let c = mesa.central, dados = Set(c.datos.permisos)
        if !dados.isEmpty {
            let grupos = [("Publicar", ConexionMeta.paraPublicar), ("Mensajes", ConexionMeta.paraMensajes), ("Campañas y resultados", ConexionMeta.paraMedir), ("WhatsApp", ConexionMeta.paraWhatsApp)]
            VStack(alignment: .leading, spacing: 10) {
                ForEach(grupos, id: \.0) { n, ps in
                    let faltan = ps.filter { !dados.contains($0) }
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: faltan.isEmpty ? "checkmark" : "minus").font(.system(size: 12, weight: .bold)).foregroundStyle(faltan.isEmpty ? Tono.enlace : Tono.alerta).frame(width: 16)
                        Text(n).font(Letra.std(15, 550)).foregroundStyle(Tono.tinta)
                        if !faltan.isEmpty { Text("Falta \(faltan.joined(separator: ", "))").font(Letra.mono(13)).foregroundStyle(Tono.suave).textSelection(.enabled).fixedSize(horizontal: false, vertical: true) }
                    }
                }
            }.padding(.leading, 36)
        }
    }
    @ViewBuilder private var resultado: some View {
        switch mesa.central.conexion {
        case .nada: EmptyView()
        case .buscando: HStack(spacing: 10) { ProgressView().controlSize(.small); Text("Buscando tus páginas").font(Letra.std(15)).foregroundStyle(Tono.tinta) }
        case .error(let e): Text(e).font(Letra.std(15)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true)
        case .paginas(let ps):
            paso("4", "Elige la página de cada marca", "Una página puede servir para las dos.") {
                VStack(spacing: 0) {
                    Raya()
                    ForEach(ps) { p in
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) { Text(p.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text(p.instagramUsuario.map { "Instagram @\($0)" } ?? "Sin Instagram vinculado").font(Letra.std(14)).foregroundStyle(Tono.suave) }
                            Spacer()
                            ForEach(Marca.allCases) { m in
                                let ya = mesa.central.cuenta(m)?.paginaID == p.id
                                Button(ya ? "\(m.corto), lista" : "Usar en \(m.corto)") { Task { await mesa.central.asignar(p, a: m) } }.buttonStyle(.secundario).disabled(ya)
                            }
                        }.padding(.vertical, 14)
                        Raya()
                    }
                }
            }
        }
    }
}

// MARK: - Nube

struct NubeAjustes: View {
    @Environment(Mesa.self) var mesa
    @State private var url = ""
    @State private var ocupada = false
    @State private var prueba: [String] = []
    @State private var fallo: String?
    var body: some View {
        let c = mesa.central
        Bloque(titulo: "Publicar con la Mac apagada", detalle: "Instagram no guarda publicaciones programadas. Este servicio las recibe, espera la hora y las publica. También las historias.") {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 11) {
                    Circle().fill(c.nubeActiva ? (c.nubeBien ? Tono.enlace : Tono.ignicion) : Tono.acero).frame(width: 10, height: 10)
                    Text(!c.nubeActiva ? "Sin vincular" : (c.nubeEstado ?? "Vinculada")).font(Letra.std(17, 600)).foregroundStyle(Tono.tinta)
                    Spacer()
                    if c.nubeActiva { Button("Actualizar") { Task { await c.sincronizarNube(forzar: true) } }.buttonStyle(.texto) }
                }
                if !c.nubeActiva || !c.nubeBien {
                    HStack(alignment: .bottom, spacing: 16) {
                        Campo(titulo: "Dirección del servicio", ejemplo: "https://….supabase.co", texto: $url)
                        Button(ocupada ? "Vinculando" : "Vincular esta Mac") { ocupada = true; Task { _ = await c.vincularNube(url: url.trimmingCharacters(in: .whitespacesAndNewlines), nombre: Host.current().localizedName ?? "Mac"); ocupada = false } }.buttonStyle(.secundario).disabled(url.isEmpty || ocupada)
                    }
                    if let e = c.nubeEstado, !c.nubeBien { Text(e).font(Letra.std(14)).foregroundStyle(Tono.alerta) }
                }
            }
        }.onAppear { url = c.preferencias.nubeURL }
        Bloque(titulo: "Probar la nube", detalle: "Sube una imagen, la programa para dentro de unos segundos y confirma que el servicio la despacha. No publica nada en tus redes.") {
            VStack(alignment: .leading, spacing: 14) {
                Button(ocupada ? "Probando" : "Probar la nube") { Task { await probar() } }.buttonStyle(.secundario).disabled(!c.nubeActiva || ocupada)
                ForEach(prueba, id: \.self) { t in HStack(spacing: 10) { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Tono.enlace); Text(t).font(Letra.std(15)).foregroundStyle(Tono.tinta) } }
                if let fallo { Text(fallo).font(Letra.std(15)).foregroundStyle(Tono.alerta) }
            }
        }
        Bloque(titulo: "Lo que conviene saber") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(["El plan gratuito cuesta $0 al mes y acepta archivos de hasta 50 MB. Los videos se comprimen solos para caber.", "Lo que se programa directo en la nube, sin esta app, aparece solo en el calendario en unos minutos.", "Los archivos se borran de la nube cuando la publicación sale.", "El permiso de Meta se guarda cifrado y solo lo usa el servicio."], id: \.self) { Text($0).font(Letra.std(15)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
            }
        }
    }
    private func probar() async {
        ocupada = true; prueba = []; fallo = nil; defer { ocupada = false }
        do { try await PruebaNube.correr(mesa.central) { prueba.append($0) } } catch { fallo = ErrorNave.de(error).mensaje }
    }
}

/// Ensayo completo de la nube con una imagen propia. Lo usan Ajustes y la línea de comandos.
enum PruebaNube {
    @MainActor static func correr(_ c: Central, paso: (String) -> Void) async throws {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("ensayo-\(UUID().uuidString).jpg")
        defer { try? FileManager.default.removeItem(at: u) }
        let v = ZStack { Tono.espacio; Logo.simbolo(Tono.ignicion).frame(width: 420) }.frame(width: 1080, height: 1350)
        let r = ImageRenderer(content: v); r.scale = 1
        guard let i = r.cgImage, let d = NSBitmapImageRep(cgImage: i).representation(using: .jpeg, properties: [.compressionFactor: 0.85]) else { throw ErrorNave("No se pudo crear la imagen de prueba.") }
        try d.write(to: u)
        let id = try await c.ensayarNube(con: u, en: 5)
        paso("La imagen subió y quedó programada.")
        for _ in 0..<45 {
            try await Task.sleep(for: .seconds(3))
            guard let e = try await c.consultarEnsayo(id) else { continue }
            if e.estado == "publicado" { paso("El servicio la despachó solo, sin ayuda de esta Mac."); return }
            if e.estado == "fallido" { throw ErrorNave(e.error ?? "El servicio no pudo despacharla.") }
        }
        throw ErrorNave("Pasaron más de dos minutos y el servicio no la despachó.")
    }
}

// MARK: - Horarios

struct HorariosAjustes: View {
    @Environment(Mesa.self) var mesa
    @State private var agregar: Int?
    @State private var hora = Calendar.nave.date(bySettingHour: 12, minute: 0, second: 0, of: Date())!
    var body: some View {
        Bloque(titulo: "Horas habituales de \(mesa.marca.nombre)", detalle: "«Próxima hora libre» y los espacios punteados de la semana salen de aquí. Los días cerrados se saltan.") {
            VStack(spacing: 0) {
                Raya()
                ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { d in
                    let fs = mesa.central.datos.franjas.filter { $0.marca == mesa.marca && $0.dia == d }.sorted { ($0.hora, $0.minuto) < ($1.hora, $1.minuto) }
                    HStack(alignment: .top, spacing: 16) {
                        Text(["", "Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"][d]).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta).frame(width: 110, alignment: .leading).padding(.top, 6)
                        Fluir(espacio: 18) {
                            ForEach(fs) { f in
                                HStack(spacing: 8) {
                                    Text(Formato.hora(Calendar.nave.date(bySettingHour: f.hora, minute: f.minuto, second: 0, of: Date())!)).font(Letra.mono(14)).foregroundStyle(Tono.tinta)
                                    Button { mesa.central.cambiar { $0.franjas.removeAll { $0.id == f.id } } } label: { Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(Tono.suave).frame(width: 20, height: 28) }.buttonStyle(.plain).tocable().accessibilityLabel("Quitar esta hora")
                                }
                            }
                            if fs.isEmpty { Text("Sin horas").font(Letra.std(14)).foregroundStyle(Tono.suave).frame(height: 28) }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        if agregar == d {
                            SelectorFecha(titulo: "", fecha: $hora, conFecha: false)
                            Button("Listo") { let k = Calendar.nave.dateComponents([.hour, .minute], from: hora); mesa.central.cambiar { if !fs.contains(where: { $0.hora == k.hour && $0.minuto == k.minute }) { $0.franjas.append(.init(marca: mesa.marca, dia: d, hora: k.hour!, minuto: k.minute!)) } }; agregar = nil }.buttonStyle(.texto).padding(.top, 5)
                        } else { Button("Agregar") { agregar = d }.buttonStyle(.texto).padding(.top, 5) }
                    }.padding(.vertical, 12)
                    Raya()
                }
            }
        }
    }
}

// MARK: - Fechas clave

struct FechasAjustes: View {
    @Environment(Mesa.self) var mesa
    @State private var nombre = ""
    @State private var fecha = Date()
    @State private var cada = true
    @State private var cerrado = false
    var body: some View {
        let fs = mesa.central.datos.fechas.filter { $0.marca == nil || $0.marca == mesa.marca }.sorted { ($0.mes, $0.dia) < ($1.mes, $1.dia) }
        Bloque(titulo: "Agregar una fecha") {
            HStack(alignment: .bottom, spacing: 20) {
                Campo(titulo: "Nombre", ejemplo: "Día del café", texto: $nombre)
                SelectorFecha(titulo: "", fecha: $fecha, conHora: false)
                Button("Agregar") { let k = Calendar.nave.dateComponents([.year, .month, .day], from: fecha); mesa.central.cambiar { $0.fechas.append(.init(nombre: nombre, mes: k.month!, dia: k.day!, anio: cada ? nil : k.year, cerrado: cerrado, marca: nil)) }; nombre = "" }.buttonStyle(.secundario).disabled(nombre.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Interruptor(titulo: "Cada año", si: $cada)
            Interruptor(titulo: "NAVE cierra ese día", detalle: "El calendario lo marca y la app avisa si programas algo que invite a visitar.", si: $cerrado)
        }
        Bloque(titulo: "En el calendario") {
            VStack(spacing: 0) {
                Raya()
                ForEach(fs) { f in
                    HStack(spacing: 18) {
                        Text(Formato.con("d MMM", Calendar.nave.date(from: DateComponents(year: f.anio ?? 2024, month: f.mes, day: f.dia))!).replacingOccurrences(of: ".", with: "")).font(Letra.mono(14)).foregroundStyle(Tono.suave).frame(width: 74, alignment: .leading)
                        Text(f.nombre).font(Letra.std(16, 550)).foregroundStyle(Tono.tinta)
                        Spacer()
                        Text([f.cerrado ? "Cerrado" : nil, f.anio.map(String.init)].compactMap { $0 }.joined(separator: ", ")).font(Letra.std(14)).foregroundStyle(Tono.suave)
                        Button("Quitar") { let v = mesa.central.datos.fechas; mesa.central.cambiar { $0.fechas.removeAll { $0.id == f.id } }; mesa.central.decir("Se quitó «\(f.nombre)».") { mesa.central.cambiar { $0.fechas = v } } }.buttonStyle(EstiloTexto(color: Tono.suave))
                    }.padding(.vertical, 13)
                    Raya()
                }
            }
        }
    }
}

// MARK: - App y datos

struct AppAjustes: View {
    @Environment(Mesa.self) var mesa
    private func b<T>(_ k: WritableKeyPath<Preferencias, T>) -> Binding<T> { Binding(get: { mesa.central.preferencias[keyPath: k] }, set: { v in mesa.central.preferir { $0[keyPath: k] = v } }) }
    var body: some View {
        Bloque(titulo: "Avisos") {
            Interruptor(titulo: "Avisarme cuando algo se publica", detalle: "Los errores se avisan siempre.", si: b(\.avisarAlPublicar))
            HStack(spacing: 16) { Text("Avisarme antes de que salga").font(Letra.std(15, 500)).foregroundStyle(Tono.tinta); Spacer(); Segmentos(opciones: [(0, "No"), (10, "10 min"), (30, "30 min"), (60, "1 hora")], valor: b(\.avisarAntes), alto: 32) }
        }
        Bloque(titulo: "Si la Mac estaba dormida", detalle: "Aplica solo a lo que publica esta Mac, sin la nube.") {
            Segmentos(opciones: SiSeAtrasa.allCases.map { ($0, $0.nombre) }, valor: b(\.siSeAtrasa))
            if mesa.central.preferencias.siSeAtrasa == .publicar { HStack(spacing: 16) { Text("Con un atraso de hasta").font(Letra.std(15, 500)).foregroundStyle(Tono.tinta); Segmentos(opciones: [(30, "30 min"), (60, "1 hora"), (180, "3 horas")], valor: b(\.tolerancia), alto: 32) } }
        }
        Bloque(titulo: "Apariencia") { Segmentos(opciones: [(Preferencias.Apariencia.claro, "Clara"), (.oscuro, "Oscura"), (.sistema, "Como la Mac")], valor: b(\.apariencia)) }
        Bloque(titulo: "Arranque") {
            Interruptor(titulo: "Abrir al iniciar sesión", detalle: "La app queda en la barra de menús y atiende los recordatorios.", si: Binding(get: { mesa.central.preferencias.abrirAlEntrar }, set: { v in if Sistema.arranque(v) { mesa.central.preferir { $0.abrirAlEntrar = v } } else { mesa.central.decir("macOS no permitió el cambio. Mueve la app a Aplicaciones e intenta otra vez.", error: true) } }))
        }
    }
}

struct DatosAjustes: View {
    @Environment(Mesa.self) var mesa
    @State private var espacio: Int64 = 0
    var body: some View {
        let c = mesa.central
        Bloque(titulo: "Tu información", detalle: "Vive en esta Mac. Las publicaciones y los archivos ocupan \(Formato.peso(espacio)).") {
            HStack(spacing: 12) {
                Button("Abrir la carpeta") { NSWorkspace.shared.open(c.almacen.raiz) }.buttonStyle(.secundario)
                Button("Exportar respaldo") { exportar() }.buttonStyle(.secundario)
                Button("Restaurar respaldo") { elegir() }.buttonStyle(.secundario)
            }
        }.onAppear { espacio = c.almacen.espacioUsado() }
        Bloque(titulo: "Respaldos automáticos", detalle: "Uno por día. Se conservan 14. Las cuentas conectadas no se incluyen.") {
            VStack(spacing: 0) {
                Raya()
                ForEach(c.almacen.respaldos(), id: \.self) { u in
                    HStack { Text(u.deletingPathExtension().lastPathComponent).font(Letra.mono(14)).foregroundStyle(Tono.tinta); Spacer(); Button("Restaurar") { preguntar(u) }.buttonStyle(.texto) }.padding(.vertical, 12)
                    Raya()
                }
            }
        }
    }
    private func preguntar(_ u: URL) { mesa.confirmar = .init(titulo: "¿Restaurar este respaldo?", detalle: "Reemplaza el calendario y la biblioteca de hoy. Puedes deshacerlo justo después.", boton: "Restaurar") { do { try mesa.central.restaurar(desde: u) } catch { mesa.central.decir(ErrorNave.de(error).mensaje, error: true) } } }
    private func exportar() {
        let p = NSSavePanel(); p.allowedContentTypes = [.json]; p.nameFieldStringValue = "NAVE Señal \(Formato.con("yyyy-MM-dd", Date())).json"
        if p.runModal() == .OK, let u = p.url { do { try mesa.central.exportarRespaldo(a: u); mesa.central.decir("Se guardó el respaldo.") } catch { mesa.central.decir("No se pudo guardar el respaldo.", error: true) } }
    }
    private func elegir() { let p = NSOpenPanel(); p.allowedContentTypes = [.json]; if p.runModal() == .OK, let u = p.url { preguntar(u) } }
}
