import Foundation

public enum Horario {
    /// Ventana de la programación nativa de Facebook: de 10 minutos a 29 días (el límite más corto, el de reels).
    static let minimoMeta: TimeInterval = 11 * 60
    static let maximoMeta: TimeInterval = 28.5 * 86400

    /// Decide quién dispara cada red a la hora fijada.
    public static func motor(_ red: Red, _ p: Publicacion, nube: Bool, ahora: Date = Date()) -> Motor {
        if p.soloRecordar || !red.publicaSola { return .recordatorio }
        // Meta programa sola las publicaciones de Facebook, salvo historias. Si lleva primer comentario, la nube hace las dos cosas.
        if red == .facebook, p.tipo != .historia, !(nube && !p.facebook.primerComentario.isEmpty), let f = p.fecha {
            let d = f.timeIntervalSince(ahora)
            if d >= minimoMeta && d <= maximoMeta { return .meta }
        }
        return nube ? .nube : .mac
    }

    /// Próxima franja libre de la marca: sin otra publicación a menos de 30 minutos y sin caer en día cerrado.
    public static func siguienteFranja(marca: Marca, franjas: [Franja], ocupadas: [Date], cerradas: [FechaClave],
                                       desde: Date = Date(), cal: Calendar = .current) -> Date? {
        let propias = franjas.filter { $0.marca == marca }
        guard !propias.isEmpty else { return nil }
        let minimo = desde.addingTimeInterval(15 * 60)
        for d in 0..<60 {
            guard let dia = cal.date(byAdding: .day, value: d, to: cal.startOfDay(for: desde)) else { continue }
            if cerradas.contains(where: { $0.cerrado && ($0.marca == nil || $0.marca == marca) && $0.cae(en: dia, cal) }) { continue }
            let semana = cal.component(.weekday, from: dia)
            let horas = propias.filter { $0.dia == semana }.compactMap { cal.date(bySettingHour: $0.hora, minute: $0.minuto, second: 0, of: dia) }.sorted()
            for h in horas where h >= minimo && !ocupadas.contains(where: { abs($0.timeIntervalSince(h)) < 30 * 60 }) { return h }
        }
        return nil
    }

    public static func fechas(desde: Date, _ r: Repeticion, veces: Int, cal: Calendar = .current) -> [Date] {
        guard r != .no, veces > 1 else { return [desde] }
        return (0..<veces).compactMap { i in
            switch r {
            case .no: desde
            case .diaria: cal.date(byAdding: .day, value: i, to: desde)
            case .semanal: cal.date(byAdding: .weekOfYear, value: i, to: desde)
            case .quincenal: cal.date(byAdding: .weekOfYear, value: i * 2, to: desde)
            case .mensual: cal.date(byAdding: .month, value: i, to: desde)
            }
        }
    }

    /// Espera antes de reintentar: 1, 5, 15 y 30 minutos.
    public static func espera(intento: Int) -> TimeInterval { [60, 300, 900, 1800][min(max(intento - 1, 0), 3)] }
    public static let intentosMaximos = 4
}
