import SwiftUI
import NaveCore
import UniformTypeIdentifiers

struct ActividadVista: View {
    enum Cual: String, CaseIterable { case todas = "Todas", errores = "Con error", tuyas = "Te toca a ti" }
    @Environment(Mesa.self) var mesa
    @State private var cual: Cual = .todas
    @State private var actualizando = false
    var body: some View {
        let c = mesa.central, propias = c.publicaciones.filter { $0.marca == mesa.marca && !$0.envios.isEmpty }
        let ps = propias.filter { p in
            switch cual {
            case .todas: p.yaSalio || p.estado == .conError || p.estado == .publicando || p.envios.contains { $0.estado == .avisado }
            case .errores: p.envios.contains { $0.estado == .fallido }
            case .tuyas: p.envios.contains { $0.estado == .avisado }
            }
        }.sorted { ($0.fecha ?? .distantPast) > ($1.fecha ?? .distantPast) }
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Actividad").font(Letra.std(38, 700)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                        Text(resumen(propias)).font(Letra.std(15)).foregroundStyle(Tono.suave)
                    }
                    Spacer()
                    Button(actualizando ? "Actualizando" : "Actualizar números") { actualizando = true; Task { await c.actualizarReacciones(mesa.marca); actualizando = false } }.buttonStyle(.secundario).disabled(actualizando || c.cuenta(mesa.marca) == nil)
                    Button("Exportar CSV") { exportar() }.buttonStyle(.secundario)
                }
                Segmentos(opciones: Cual.allCases.map { ($0, $0.rawValue) }, valor: $cual)
                if ps.isEmpty { Vacio(titulo: cual == .errores ? "Sin errores" : (cual == .tuyas ? "Nada pendiente de tu lado" : "Aún no sale nada"), detalle: cual == .todas ? "Aquí queda cada envío, con su enlace y sus números." : "Cuando pase algo, lo ves aquí.") }
                else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            Raya()
                            ForEach(ps) { p in FilaPublicacion(p: p) { derecha(p) } }
                        }.padding(.bottom, 20)
                    }
                }
            }.padding(.horizontal, 32).padding(.top, 26).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if let id = mesa.elegida, let p = c.publicacion(id) { Rectangle().fill(Tono.linea).frame(width: 1); Detalle(p: p).frame(width: 384).id(id) }
        }
    }
    private func derecha(_ p: Publicacion) -> some View {
        let g = p.envios.compactMap(\.meGusta), k = p.envios.compactMap(\.comentarios)
        return HStack(spacing: 28) {
            if !g.isEmpty { Text("\(g.reduce(0, +)) me gusta").font(Letra.std(14)).foregroundStyle(Tono.suave); Text("\(k.reduce(0, +)) comentarios").font(Letra.std(14)).foregroundStyle(Tono.suave) }
            Text(p.fecha.map { Formato.con("d MMM", $0).replacingOccurrences(of: ".", with: "") } ?? "").font(Letra.mono(13)).foregroundStyle(Tono.suave).frame(width: 60, alignment: .leading)
            SelloEstado(estado: p.estado).frame(width: 150, alignment: .trailing)
        }
    }
    private func resumen(_ ps: [Publicacion]) -> String {
        let m = ps.filter { $0.fecha.map { Calendar.nave.isDate($0, equalTo: mesa.central.ahora(), toGranularity: .month) } ?? false }
        let a = m.filter(\.yaSalio).count, b = m.filter { $0.estado == .programada }.count, e = ps.filter { p in p.envios.contains { $0.estado == .fallido } }.count
        return "Este mes: \(a) \(a == 1 ? "publicada" : "publicadas") y \(b) \(b == 1 ? "programada" : "programadas")." + (e > 0 ? " \(e) \(e == 1 ? "necesita" : "necesitan") atención." : "")
    }
    private func exportar() {
        let p = NSSavePanel(); p.allowedContentTypes = [.commaSeparatedText]; p.nameFieldStringValue = "\(mesa.marca.nombre) publicaciones.csv"
        guard p.runModal() == .OK, let u = p.url else { return }
        do { try Exportar.csv(mesa.central.publicaciones.filter { $0.marca == mesa.marca }).write(to: u, atomically: true, encoding: .utf8); mesa.central.decir("Se guardó el CSV.") } catch { mesa.central.decir("No se pudo guardar el archivo.", error: true) }
    }
}
