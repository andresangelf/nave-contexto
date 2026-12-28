import SwiftUI
import NaveCore

/// Vuelve a vincular una sola marca: renueva el permiso de su página o la cambia por otra.
struct VincularPagina: View {
    @Environment(Mesa.self) var mesa
    @Environment(\.dismiss) var cerrar
    var marca: Marca
    enum Paso { case buscando, lista([PaginaDisponible]), cambiar(PaginaDisponible, [PaginaDisponible]), entrar, fallo(String) }
    @State private var paso: Paso = .buscando
    @State private var ocupada: String?
    private var otra: Marca { marca == .cafe ? .systems : .cafe }
    private var ahora: CuentaMeta? { mesa.central.cuenta(marca) }

    var body: some View {
        Group { if case .entrar = paso {
            EntradaMeta(listo: { t in paso = .buscando; Task { await entro(t) } }, cancelar: { Task { await buscar() } })
        } else {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    Text(ahora == nil ? "Vincular \(marca.nombre)" : "Volver a vincular \(marca.nombre)").font(Letra.std(23, 700)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Cerrar") { cerrar() }.buttonStyle(.secundario).keyboardShortcut(.cancelAction).disabled(ocupada != nil)
                }.padding(.horizontal, 28).padding(.vertical, 20)
                Raya()
                ScrollView { VStack(alignment: .leading, spacing: 22) { contenido }.padding(28).frame(maxWidth: .infinity, alignment: .leading) }
            }.frame(width: 680, height: 520).background(Tono.fondo)
        } }.task { await buscar() }
    }

    @ViewBuilder private var contenido: some View {
        switch paso {
        case .buscando: HStack(spacing: 10) { ProgressView().controlSize(.small); Text("Buscando tus páginas").font(Letra.std(15)).foregroundStyle(Tono.suave) }
        case .entrar: EmptyView()
        case .fallo(let e): Text(e).font(Letra.std(16)).foregroundStyle(Tono.tinta).fixedSize(horizontal: false, vertical: true); entrar("Tu contraseña la escribes en la página de Facebook; la app nunca la ve.")
        case .lista(let ps):
            texto(ahora == nil ? "Elige la página de \(marca.nombre). \(otra.nombre) no cambia." : "Renovar vuelve a pedir el permiso de la página de \(marca.corto) y lee otra vez su Instagram. \(otra.nombre) y lo que ya está programado siguen igual.")
            // Facebook retira el permiso de las páginas que se desmarcan al entrar.
            if let o = mesa.central.cuenta(otra), !ps.contains(where: { $0.id == o.paginaID }) { Text("La última entrada no incluyó «\(o.paginaNombre)», la página de \(otra.nombre). Entra otra vez y deja marcadas las dos.").font(Letra.std(15, 550)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true) }
            VStack(spacing: 0) { Raya(); ForEach(ps.sorted { a, b in a.id == ahora?.paginaID && b.id != ahora?.paginaID }) { p in fila(p, ps); Raya() } }
            entrar("Si la página no aparece, o si le acabas de vincular un Instagram, entra otra vez y deja marcadas las páginas de las dos marcas.")
        case .cambiar(let p, let ps):
            let n = mesa.central.programadasEnFacebook(marca).count
            Text("¿Cambiar \(marca.nombre) a «\(p.nombre)»?").font(Letra.std(19, 650)).foregroundStyle(Tono.tinta)
            texto("Hoy usa «\(ahora?.paginaNombre ?? "")». Desde ahora todo sale en la página nueva\(p.instagramUsuario.map { " y en Instagram @\($0)" } ?? ", que no tiene Instagram vinculado").\(n == 0 ? "" : n == 1 ? " La publicación que Facebook ya tiene programada se retira de la anterior y se programa en la nueva a la misma hora." : " Las \(n) publicaciones que Facebook ya tiene programadas se retiran de la anterior y se programan en la nueva a la misma hora.")")
            texto("Las conversaciones de Facebook e Instagram de la página anterior salen de esta app. En Meta siguen igual. \(otra.nombre) no cambia.")
            HStack(spacing: 14) {
                Button(ocupada == nil ? "Cambiar de página" : "Cambiando") { vincular(p) }.buttonStyle(.primario).disabled(ocupada != nil)
                Button("Volver") { paso = .lista(ps) }.buttonStyle(.secundario).disabled(ocupada != nil)
            }
        }
    }
    private func fila(_ p: PaginaDisponible, _ ps: [PaginaDisponible]) -> some View {
        let ya = ahora?.paginaID == p.id
        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) { Text(p.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); if ya { Text("En uso").font(Letra.std(14)).foregroundStyle(Tono.enlace) } }
                Text(p.puedePublicar ? (p.instagramUsuario.map { "Instagram @\($0)" } ?? "Sin Instagram vinculado") : "Tu usuario no puede publicar en esta página").font(Letra.std(14)).foregroundStyle(Tono.suave)
            }
            Spacer()
            let b = Button(ocupada == p.id ? "Vinculando" : (ya ? "Renovar" : (ahora == nil ? "Vincular" : "Cambiar a esta"))) { if ya || ahora == nil { vincular(p) } else { paso = .cambiar(p, ps) } }.disabled(ocupada != nil || !p.puedePublicar)
            if ya { b.buttonStyle(.primario) } else if p.puedePublicar { b.buttonStyle(.secundario) }
        }.padding(.vertical, 15)
    }
    private func texto(_ t: String) -> some View { Text(t).font(Letra.std(15)).lineSpacing(2).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
    private func entrar(_ t: String) -> some View { VStack(alignment: .leading, spacing: 12) { texto(t); Button("Entrar con Facebook") { paso = .entrar }.buttonStyle(.secundario).disabled(ocupada != nil || mesa.central.preferencias.appID.isEmpty) } }

    private func buscar() async {
        paso = .buscando
        do { let ps = try await mesa.central.paginasDisponibles(); paso = ps.isEmpty ? .fallo("Tu última entrada con Facebook no dio acceso a ninguna página.") : .lista(ps) } catch { paso = .fallo(ErrorNave.de(error).mensaje) }
    }
    private func entro(_ t: String) async {
        let c = mesa.central; await c.buscarPaginas(token: t)
        switch c.conexion { case .paginas(let ps): paso = .lista(ps); case .error(let e): paso = .fallo(e); default: await buscar() }
        c.conexion = .nada
    }
    private func vincular(_ p: PaginaDisponible) {
        ocupada = p.id
        Task { let bien = await mesa.central.vincular(p, a: marca); ocupada = nil; if bien { cerrar() } else { await buscar() } }
    }
}
