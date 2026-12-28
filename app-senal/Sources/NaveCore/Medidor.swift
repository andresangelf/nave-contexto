import Foundation
import Observation

/// Guarda en memoria los informes ya leídos. Cambiar de período y volver no repite la consulta.
@MainActor @Observable
public final class Medidor {
    public enum Lectura<T: Sendable>: Sendable { case nada, leyendo, listo(T), error(String)
        public var valor: T? { if case .listo(let x) = self { x } else { nil } }
    }
    public private(set) var campanas: Lectura<InformeCampanas> = .nada
    public private(set) var redes: Lectura<InformeRedes> = .nada
    @ObservationIgnored private var guardadasC: [String: InformeCampanas] = [:]
    @ObservationIgnored private var guardadasR: [String: InformeRedes] = [:]
    @ObservationIgnored private var pedidaC = ""
    @ObservationIgnored private var pedidaR = ""
    @ObservationIgnored private unowned let central: Central
    @ObservationIgnored public var cal = Calendar.current
    init(_ c: Central) { central = c }

    private func fresco(_ d: Date) -> Bool { central.ahora().timeIntervalSince(d) < 900 }

    public func leerCampanas(_ m: Marca, _ r: Rango, _ p: Periodo, forzar: Bool = false) async {
        guard let cuenta = central.datos.anuncios[m.rawValue], let t = central.tokenPersona else { campanas = .nada; pedidaC = ""; return }
        let k = "\(cuenta.id)|\(Rango.dia(r.desde, cal))|\(Rango.dia(r.hasta, cal))"; pedidaC = k
        if !forzar, let g = guardadasC[k], fresco(g.leido) { campanas = .listo(g); return }
        campanas = .leyendo
        do {
            let i = try await LectorCampanas(graph: central.hacerGraph(t, central.preferencias.versionAPI), cuenta: cuenta, cal: cal).leer(r, anterior: r.anterior(p, cal), ahora: central.ahora())
            guardadasC[k] = i; if pedidaC == k { campanas = .listo(i) }
        } catch { if pedidaC == k { campanas = .error(ErrorNave.de(error).mensaje) } }
    }

    public func leerRedes(_ m: Marca, _ r: Rango, _ p: Periodo, forzar: Bool = false) async {
        guard let cuenta = central.cuenta(m), let t = central.caja.leer("meta.\(m.rawValue)") else { redes = .nada; pedidaR = ""; return }
        let k = "\(cuenta.paginaID)|\(Rango.dia(r.desde, cal))|\(Rango.dia(r.hasta, cal))"; pedidaR = k
        if !forzar, let g = guardadasR[k], fresco(g.leido) { redes = .listo(g); return }
        redes = .leyendo
        do {
            let i = try await LectorRedes(graph: central.hacerGraph(t, central.preferencias.versionAPI), cuenta: cuenta, cal: cal).leer(r, anterior: r.anterior(p, cal), ahora: central.ahora())
            guardadasR[k] = i; if pedidaR == k { redes = .listo(i) }
        } catch { if pedidaR == k { redes = .error(ErrorNave.de(error).mensaje) } }
    }

    /// Solo para datos de muestra.
    public func cargar(_ c: InformeCampanas?, _ r: InformeRedes?) { if let c { campanas = .listo(c) }; if let r { redes = .listo(r) } }
}
