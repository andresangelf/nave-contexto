import Foundation

// MARK: - Período

public enum Periodo: String, Codable, CaseIterable, Identifiable, Sendable {
    case dias7, dias30, dias90, esteMes, mesPasado, propio
    public var id: String { rawValue }
    public var nombre: String { ["dias7": "7 días", "dias30": "30 días", "dias90": "90 días", "esteMes": "Este mes", "mesPasado": "Mes pasado", "propio": "Elegir fechas"][rawValue]! }
}

/// Días completos, con el primero y el último incluidos.
public struct Rango: Hashable, Sendable {
    public var desde: Date, hasta: Date
    public init(desde: Date, hasta: Date, _ cal: Calendar = .current) { let a = cal.startOfDay(for: min(desde, hasta)), b = cal.startOfDay(for: max(desde, hasta)); self.desde = a; self.hasta = b }

    /// Los períodos en días terminan ayer, porque hoy todavía no cierra. «Este mes» sí incluye hoy.
    public init(_ p: Periodo, hoy: Date, _ cal: Calendar = .current) {
        let h = cal.startOfDay(for: hoy), mes = cal.dateInterval(of: .month, for: h)!.start
        func d(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: h)! }
        switch p {
        case .dias7: desde = d(-7); hasta = d(-1)
        case .dias30, .propio: desde = d(-30); hasta = d(-1)
        case .dias90: desde = d(-90); hasta = d(-1)
        case .esteMes: desde = mes; hasta = h
        case .mesPasado: desde = cal.date(byAdding: .month, value: -1, to: mes)!; hasta = cal.date(byAdding: .day, value: -1, to: mes)!
        }
    }
    public func dias(_ cal: Calendar = .current) -> Int { (cal.dateComponents([.day], from: desde, to: hasta).day ?? 0) + 1 }
    /// Con qué se compara: los mismos días del mes anterior si es un mes, o el tramo igual que va justo antes.
    public func anterior(_ p: Periodo, _ cal: Calendar = .current) -> Rango {
        switch p {
        case .esteMes: return Rango(desde: cal.date(byAdding: .month, value: -1, to: desde)!, hasta: cal.date(byAdding: .month, value: -1, to: hasta)!, cal)
        case .mesPasado: return Rango(desde: cal.date(byAdding: .month, value: -1, to: desde)!, hasta: cal.date(byAdding: .day, value: -1, to: desde)!, cal)
        default: let n = dias(cal); return Rango(desde: cal.date(byAdding: .day, value: -n, to: desde)!, hasta: cal.date(byAdding: .day, value: -1, to: desde)!, cal)
        }
    }
    public func lista(_ cal: Calendar = .current) -> [Date] { (0..<max(dias(cal), 0)).compactMap { cal.date(byAdding: .day, value: $0, to: desde) } }
    static func dia(_ d: Date, _ cal: Calendar = .current) -> String { let c = cal.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!) }
    static func leer(_ s: String, _ cal: Calendar = .current) -> Date? {
        let n = s.prefix(10).split(separator: "-").compactMap { Int($0) }; guard n.count == 3 else { return nil }
        return cal.date(from: DateComponents(year: n[0], month: n[1], day: n[2]))
    }
    /// Instagram entrega totales en tramos de 30 días como máximo.
    func tramos(_ n: Int, _ cal: Calendar = .current) -> [Rango] {
        var r: [Rango] = [], a = desde
        while a <= hasta { let b = min(cal.date(byAdding: .day, value: n - 1, to: a)!, hasta); r.append(Rango(desde: a, hasta: b, cal)); a = cal.date(byAdding: .day, value: 1, to: b)! }
        return r
    }
}

// MARK: - Campañas

public struct Cifras: Codable, Hashable, Sendable {
    public var gasto = 0.0, impresiones = 0.0, alcance = 0.0, clics = 0.0, conversaciones = 0.0
    public init(gasto: Double = 0, impresiones: Double = 0, alcance: Double = 0, clics: Double = 0, conversaciones: Double = 0) { self.gasto = gasto; self.impresiones = impresiones; self.alcance = alcance; self.clics = clics; self.conversaciones = conversaciones }
    public var frecuencia: Double? { alcance > 0 ? impresiones / alcance : nil }
    public var costoPorClic: Double? { clics > 0 ? gasto / clics : nil }
    public var costoPorConversacion: Double? { conversaciones > 0 ? gasto / conversaciones : nil }
    /// Porcentaje de veces que alguien tocó el enlace al ver el anuncio.
    public var tasaDeClics: Double? { impresiones > 0 ? clics / impresiones * 100 : nil }
    public var costoPorMil: Double? { impresiones > 0 ? gasto / impresiones * 1000 : nil }
}

public struct Campana: Identifiable, Hashable, Sendable {
    public var id: String, nombre: String, estado: String, objetivo: String
    public var cifras: Cifras
    public var resultados: Double?, costoPorResultado: Double?, tipoDeResultado: String?
    public init(id: String, nombre: String, estado: String, objetivo: String, cifras: Cifras, resultados: Double? = nil, costoPorResultado: Double? = nil, tipoDeResultado: String? = nil) {
        self.id = id; self.nombre = nombre; self.estado = estado; self.objetivo = objetivo; self.cifras = cifras; self.resultados = resultados; self.costoPorResultado = costoPorResultado; self.tipoDeResultado = tipoDeResultado
    }
    public var activa: Bool { estado == "ACTIVE" }
    public var estadoVisible: String {
        ["ACTIVE": "Activa", "PAUSED": "En pausa", "CAMPAIGN_PAUSED": "En pausa", "ADSET_PAUSED": "En pausa", "ARCHIVED": "Archivada", "DELETED": "Eliminada", "IN_PROCESS": "En proceso", "PENDING_REVIEW": "En revisión", "WITH_ISSUES": "Con problemas", "DISAPPROVED": "Rechazada"][estado] ?? "Sin estado"
    }
}

public struct DiaCampana: Hashable, Sendable {
    public var dia: Date, campana: String, nombre: String, cifras: Cifras
    public init(dia: Date, campana: String, nombre: String, cifras: Cifras) { self.dia = dia; self.campana = campana; self.nombre = nombre; self.cifras = cifras }
}

public struct InformeCampanas: Sendable {
    public var rango: Rango, anterior: Rango, moneda: String
    public var total: Cifras, previo: Cifras
    public var campanas: [Campana], dias: [DiaCampana], leido: Date
    public init(rango: Rango, anterior: Rango, moneda: String, total: Cifras, previo: Cifras, campanas: [Campana], dias: [DiaCampana], leido: Date) {
        self.rango = rango; self.anterior = anterior; self.moneda = moneda; self.total = total; self.previo = previo; self.campanas = campanas; self.dias = dias; self.leido = leido
    }
    public func porDia(_ v: (Cifras) -> Double, _ cal: Calendar = .current) -> [(Date, Double)] {
        let g = Dictionary(grouping: dias, by: \.dia); return rango.lista(cal).map { d in (d, (g[d] ?? []).reduce(0) { $0 + v($1.cifras) }) }
    }
}

/// Lee campañas. Nunca crea, pausa ni cambia presupuestos.
public struct LectorCampanas: Sendable {
    var graph: Graph, cuenta: CuentaAnuncios, cal: Calendar
    public init(graph: Graph, cuenta: CuentaAnuncios, cal: Calendar = .current) { self.graph = graph; self.cuenta = cuenta; self.cal = cal }

    static func num(_ x: Any?) -> Double { (x as? Double) ?? (x as? String).flatMap(Double.init) ?? 0 }
    static func cifras(_ r: [String: Any]) -> Cifras {
        let ac = r["actions"] as? [[String: Any]] ?? []
        func a(_ t: String) -> Double { num(ac.first { $0["action_type"] as? String == t }?["value"]) }
        return Cifras(gasto: num(r["spend"]), impresiones: num(r["impressions"]), alcance: num(r["reach"]), clics: num(r["inline_link_clicks"]), conversaciones: a("onsite_conversion.messaging_conversation_started_7d"))
    }
    /// «results» viene como lista de indicador y valores.
    static func resultado(_ x: Any?) -> (Double, String?)? {
        guard let r = (x as? [[String: Any]])?.first else { return nil }
        let v = (r["values"] as? [[String: Any]])?.first?["value"] ?? r["value"]
        guard v != nil else { return nil }
        return (num(v), r["indicator"] as? String)
    }
    public static func nombreDeResultado(_ i: String?) -> String {
        let k = (i ?? "").replacingOccurrences(of: "actions:", with: "")
        let n = ["link_click": "clics en el enlace", "onsite_conversion.messaging_conversation_started_7d": "conversaciones iniciadas", "post_engagement": "interacciones", "page_engagement": "interacciones", "reach": "personas alcanzadas",
                 "impressions": "impresiones", "lead": "clientes potenciales", "onsite_conversion.lead_grouped": "clientes potenciales", "landing_page_view": "visitas a la página web", "video_view": "reproducciones", "video_thruplay_watched_actions": "reproducciones completas",
                 "omni_purchase": "compras", "purchase": "compras", "profile_visit_view": "visitas al perfil", "instagram_profile_visits": "visitas al perfil", "like": "me gusta de la página", "estimated_ad_recallers": "personas que recordarían el anuncio"]
        return n[k] ?? (k.contains("purchase") ? "compras" : (k.contains("lead") ? "clientes potenciales" : (k.contains("profile_visit") ? "visitas al perfil" : "resultados")))
    }

    private func todas(_ ruta: String, _ p: [String: String]) async throws -> [[String: Any]] {
        var t: [[String: Any]] = [], q = p, vueltas = 0
        repeat {
            let r = try await graph.get(ruta, q); t += r["data"] as? [[String: Any]] ?? []
            let g = r["paging"] as? [String: Any]
            guard g?["next"] != nil, let d = (g?["cursors"] as? [String: Any])?["after"] as? String else { break }
            q["after"] = d; vueltas += 1
        } while vueltas < 40
        return t
    }
    private func tramo(_ r: Rango) -> String { "{\"since\":\"\(Rango.dia(r.desde, cal))\",\"until\":\"\(Rango.dia(r.hasta, cal))\"}" }

    public func leer(_ r: Rango, anterior: Rango, ahora: Date) async throws -> InformeCampanas {
        let base = "spend,impressions,reach,inline_link_clicks,actions", ruta = "\(cuenta.id)/insights"
        let fichas = try await todas("\(cuenta.id)/campaigns", ["fields": "id,name,objective,effective_status", "limit": "200"])
        var filas: [[String: Any]]
        do { filas = try await todas(ruta, ["level": "campaign", "time_range": tramo(r), "fields": "campaign_id,campaign_name,objective,results,cost_per_result,\(base)", "limit": "200"]) }
        catch let e as ErrorNave where e.detalle?.hasPrefix("Meta 100") == true {
            filas = try await todas(ruta, ["level": "campaign", "time_range": tramo(r), "fields": "campaign_id,campaign_name,objective,\(base)", "limit": "200"])
        }
        // El alcance de la cuenta no es la suma de las campañas: una persona puede ver varias.
        let total = try await todas(ruta, ["level": "account", "time_range": tramo(r), "fields": base]).first.map(Self.cifras) ?? Cifras()
        let previo = try await todas(ruta, ["level": "account", "time_range": tramo(anterior), "fields": base]).first.map(Self.cifras) ?? Cifras()
        let dias = try await todas(ruta, ["level": "campaign", "time_range": tramo(r), "time_increment": "1", "fields": "campaign_id,campaign_name,\(base)", "limit": "500"])
        let porID = Dictionary(fichas.compactMap { f in (f["id"] as? String).map { ($0, f) } }, uniquingKeysWith: { a, _ in a })
        let cs: [Campana] = filas.compactMap { f in
            guard let id = f["campaign_id"] as? String else { return nil }
            let c = Self.cifras(f), x = Self.resultado(f["results"])
            return Campana(id: id, nombre: f["campaign_name"] as? String ?? "Sin nombre", estado: porID[id]?["effective_status"] as? String ?? "", objetivo: f["objective"] as? String ?? "", cifras: c,
                           resultados: x?.0, costoPorResultado: Self.resultado(f["cost_per_result"])?.0 ?? x.flatMap { $0.0 > 0 ? c.gasto / $0.0 : nil }, tipoDeResultado: x.map { Self.nombreDeResultado($0.1) })
        }.sorted { $0.cifras.gasto > $1.cifras.gasto }
        return InformeCampanas(rango: r, anterior: anterior, moneda: cuenta.moneda, total: total, previo: previo, campanas: cs, dias: dias.compactMap { f in
            guard let id = f["campaign_id"] as? String, let d = (f["date_start"] as? String).flatMap({ Rango.leer($0, cal) }) else { return nil }
            return DiaCampana(dia: d, campana: id, nombre: f["campaign_name"] as? String ?? "", cifras: Self.cifras(f))
        }, leido: ahora)
    }
}

// MARK: - Redes

public struct MedidaRed: Identifiable, Hashable, Sendable {
    public enum Clase: String, CaseIterable, Sendable { case visualizaciones, alcance, interacciones, visitas, seguidoresNuevos, seguidores
        public var nombre: String { ["visualizaciones": "Visualizaciones", "alcance": "Personas alcanzadas", "interacciones": "Interacciones", "visitas": "Visitas al perfil", "seguidoresNuevos": "Seguidores nuevos", "seguidores": "Seguidores"][rawValue]! }
    }
    public var clase: Clase, valor: Double?, previo: Double?, nota: String?
    public var id: String { clase.rawValue }
    public init(clase: Clase, valor: Double?, previo: Double? = nil, nota: String? = nil) { self.clase = clase; self.valor = valor; self.previo = previo; self.nota = nota }
}
public struct PublicacionMedida: Identifiable, Hashable, Sendable {
    public var id: String, red: Red, texto: String, fecha: Date, enlace: String?, meGusta: Int, comentarios: Int
    public var interacciones: Int { meGusta + comentarios }
    public init(id: String, red: Red, texto: String, fecha: Date, enlace: String?, meGusta: Int, comentarios: Int) { self.id = id; self.red = red; self.texto = texto; self.fecha = fecha; self.enlace = enlace; self.meGusta = meGusta; self.comentarios = comentarios }
}
public struct InformeRed: Sendable {
    public var red: Red, medidas: [MedidaRed], serie: [(Date, Double)], nombreSerie: String
    public init(red: Red, medidas: [MedidaRed], serie: [(Date, Double)], nombreSerie: String) { self.red = red; self.medidas = medidas; self.serie = serie; self.nombreSerie = nombreSerie }
}
public struct InformeRedes: Sendable {
    public var rango: Rango, anterior: Rango, redes: [InformeRed], mejores: [PublicacionMedida], leido: Date
    public init(rango: Rango, anterior: Rango, redes: [InformeRed], mejores: [PublicacionMedida], leido: Date) { self.rango = rango; self.anterior = anterior; self.redes = redes; self.mejores = mejores; self.leido = leido }
}

public struct LectorRedes: Sendable {
    var graph: Graph, cuenta: CuentaMeta, cal: Calendar
    public init(graph: Graph, cuenta: CuentaMeta, cal: Calendar = .current) { self.graph = graph; self.cuenta = cuenta; self.cal = cal }

    private func tiempo(_ r: Rango) -> [String: String] { ["since": String(Int(r.desde.timeIntervalSince1970)), "until": String(Int(cal.date(byAdding: .day, value: 1, to: r.hasta)!.timeIntervalSince1970))] }

    /// Suma una medida de Instagram en tramos. Las personas alcanzadas no se suman: la misma persona contaría dos veces.
    private func instagram(_ ig: String, _ metrica: String, _ r: Rango, unico: Bool = false) async throws -> Double? {
        let ts = r.tramos(30, cal); if unico, ts.count > 1 { return nil }
        var s = 0.0, hay = false
        for t in ts {
            let d = try await graph.get("\(ig)/insights", ["metric": metrica, "period": "day", "metric_type": "total_value"].merging(tiempo(t)) { a, _ in a })
            for m in d["data"] as? [[String: Any]] ?? [] { if let v = (m["total_value"] as? [String: Any])?["value"] { s += LectorCampanas.num(v); hay = true } }
        }
        return hay ? s : nil
    }
    private func serie(_ ruta: String, _ metrica: String, _ r: Rango, _ extra: [String: String] = [:], hoy: Date) async throws -> [(Date, Double)] {
        var o: [Date: Double] = [:]
        for t in r.tramos(extra.isEmpty ? 85 : 27, cal) {
            // Meta cierra sus días en otra zona horaria, así que se pide un poco más y se guarda solo lo del período.
            var q = tiempo(t); q["until"] = String(Int(min(cal.date(byAdding: .day, value: 2, to: t.hasta)!, hoy).timeIntervalSince1970))
            let d = try await graph.get("\(ruta)/insights", ["metric": metrica, "period": "day"].merging(extra) { a, _ in a }.merging(q) { a, _ in a })
            for v in (d["data"] as? [[String: Any]])?.first?["values"] as? [[String: Any]] ?? [] {
                guard let f = MensajeroMeta.fecha(v["end_time"]) else { continue }        // el final del día que mide
                o[cal.startOfDay(for: f.addingTimeInterval(-12 * 3600))] = LectorCampanas.num(v["value"])
            }
        }
        return r.lista(cal).map { ($0, o[$0] ?? 0) }
    }
    /// Una medida que falla no tumba el informe: se muestra sin dato. Un permiso vencido sí se avisa.
    private func intento<T>(_ f: () async throws -> T?) async throws -> T? {
        do { return try await f() } catch { let e = ErrorNave.de(error); if e.detalle?.hasPrefix("Meta 190") == true || e.reintentable { throw e }; return nil }
    }

    public func leer(_ r: Rango, anterior a: Rango, ahora: Date) async throws -> InformeRedes {
        var redes: [InformeRed] = [], pubs: [PublicacionMedida] = []
        if let ig = cuenta.instagramID {
            var ms: [MedidaRed] = []
            for (c, k) in [(MedidaRed.Clase.visualizaciones, "views"), (.alcance, "reach"), (.interacciones, "total_interactions"), (.visitas, "profile_views")] {
                let unico = c == .alcance
                ms.append(.init(clase: c, valor: try await intento { try await instagram(ig, k, r, unico: unico) }, previo: try await intento { try await instagram(ig, k, a, unico: unico) },
                                nota: unico && r.dias(cal) > 30 ? "Instagram solo cuenta personas en períodos de hasta 30 días" : nil))
            }
            let s = try await intento { LectorCampanas.num(try await graph.get(ig, ["fields": "followers_count"])["followers_count"]) }
            ms.append(.init(clase: .seguidores, valor: s))
            let d = try await intento { try await serie(ig, "reach", r, ["metric_type": "time_series"], hoy: ahora) } ?? []
            redes.append(.init(red: .instagram, medidas: ms, serie: d, nombreSerie: "Personas alcanzadas por día"))
            pubs += try await intento { try await publicacionesInstagram(ig, r) } ?? []
        }
        var ms: [MedidaRed] = [], vistas: [(Date, Double)] = []
        for (c, k) in [(MedidaRed.Clase.visualizaciones, "page_media_view"), (.interacciones, "page_post_engagements"), (.visitas, "page_views_total"), (.seguidoresNuevos, "page_daily_follows_unique")] {
            let s = try await intento { try await serie(cuenta.paginaID, k, r, hoy: ahora) }, p = try await intento { try await serie(cuenta.paginaID, k, a, hoy: ahora) }
            if c == .visualizaciones { vistas = s ?? [] }
            ms.append(.init(clase: c, valor: s?.reduce(0) { $0 + $1.1 }, previo: p?.reduce(0) { $0 + $1.1 }))
        }
        let f = try await intento { LectorCampanas.num(try await graph.get(cuenta.paginaID, ["fields": "followers_count"])["followers_count"]) }
        ms.append(.init(clase: .seguidores, valor: f))
        redes.append(.init(red: .facebook, medidas: ms, serie: vistas, nombreSerie: "Visualizaciones por día"))
        pubs += try await intento { try await publicacionesFacebook(r) } ?? []
        guard redes.contains(where: { $0.medidas.contains { $0.valor != nil } }) else { throw ErrorNave("Meta no entregó ninguna medida. Revisa en Ajustes, Cuentas, que la conexión tenga los permisos de resultados.") }
        return InformeRedes(rango: r, anterior: a, redes: redes, mejores: Array(pubs.sorted { $0.interacciones == $1.interacciones ? $0.fecha > $1.fecha : $0.interacciones > $1.interacciones }.prefix(6)), leido: ahora)
    }

    private func publicacionesInstagram(_ ig: String, _ r: Rango) async throws -> [PublicacionMedida] {
        let d = try await graph.get("\(ig)/media", ["fields": "id,caption,permalink,timestamp,like_count,comments_count", "limit": "100"].merging(tiempo(r)) { a, _ in a })
        return (d["data"] as? [[String: Any]] ?? []).compactMap { p in
            guard let id = p["id"] as? String, let f = MensajeroMeta.fecha(p["timestamp"]), dentro(f, r) else { return nil }
            return .init(id: id, red: .instagram, texto: p["caption"] as? String ?? "", fecha: f, enlace: p["permalink"] as? String, meGusta: p["like_count"] as? Int ?? 0, comentarios: p["comments_count"] as? Int ?? 0)
        }
    }
    private func publicacionesFacebook(_ r: Rango) async throws -> [PublicacionMedida] {
        let d = try await graph.get("\(cuenta.paginaID)/published_posts", ["fields": "id,message,created_time,permalink_url,likes.summary(true).limit(0),comments.summary(true).limit(0)", "limit": "100"].merging(tiempo(r)) { a, _ in a })
        func n(_ x: Any?) -> Int { ((x as? [String: Any])?["summary"] as? [String: Any])?["total_count"] as? Int ?? 0 }
        return (d["data"] as? [[String: Any]] ?? []).compactMap { p in
            guard let id = p["id"] as? String, let f = MensajeroMeta.fecha(p["created_time"]), dentro(f, r) else { return nil }
            return .init(id: id, red: .facebook, texto: p["message"] as? String ?? "", fecha: f, enlace: p["permalink_url"] as? String, meGusta: n(p["likes"]), comentarios: n(p["comments"]))
        }
    }
    private func dentro(_ f: Date, _ r: Rango) -> Bool { f >= r.desde && f < cal.date(byAdding: .day, value: 1, to: r.hasta)! }
}

// MARK: - Exportar

extension Exportar {
    static func celda(_ s: String) -> String {
        // Un texto que empieza con = + - @ se interpretaría como fórmula en una hoja de cálculo. Los números negativos quedan como están.
        let limpio = s.first.map { "=+-@\t".contains($0) } == true && Double(s) == nil ? "'" + s : s
        return "\"" + limpio.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
    static func tabla(_ filas: [[String]]) -> String { "\u{FEFF}" + filas.map { $0.map(celda).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n" }
    static func n(_ v: Double?, _ d: Int = 0) -> String { v.map { String(format: "%.\(d)f", $0) } ?? "" }

    public static func campanas(_ i: InformeCampanas, _ cal: Calendar = .current) -> String {
        func fila(_ nombre: String, _ estado: String, _ c: Cifras, _ x: Campana?) -> [String] {
            [Rango.dia(i.rango.desde, cal), Rango.dia(i.rango.hasta, cal), nombre, estado, i.moneda, n(c.gasto, 2), n(x?.resultados), x?.tipoDeResultado ?? "", n(x?.costoPorResultado, 2), n(c.alcance), n(c.impresiones), n(c.frecuencia, 2), n(c.clics), n(c.tasaDeClics, 2), n(c.costoPorClic, 2), n(c.costoPorMil, 2), n(c.conversaciones), n(c.costoPorConversacion, 2)]
        }
        var f = [["Desde", "Hasta", "Campaña", "Estado", "Moneda", "Inversión", "Resultados", "Tipo de resultado", "Costo por resultado", "Alcance", "Impresiones", "Frecuencia", "Clics en el enlace", "% de clics", "Costo por clic", "Costo por mil impresiones", "Conversaciones iniciadas", "Costo por conversación"]]
        f += i.campanas.map { fila($0.nombre, $0.estadoVisible, $0.cifras, $0) }
        f.append(fila("Total de la cuenta", "", i.total, nil))
        var p = fila("Total del período anterior", "", i.previo, nil); p[0] = Rango.dia(i.anterior.desde, cal); p[1] = Rango.dia(i.anterior.hasta, cal); f.append(p)
        return tabla(f)
    }
    public static func campanasPorDia(_ i: InformeCampanas, _ cal: Calendar = .current) -> String {
        tabla([["Fecha", "Campaña", "Moneda", "Inversión", "Alcance", "Impresiones", "Clics en el enlace", "Conversaciones iniciadas"]] + i.dias.sorted { $0.dia == $1.dia ? $0.nombre < $1.nombre : $0.dia < $1.dia }.map {
            [Rango.dia($0.dia, cal), $0.nombre, i.moneda, n($0.cifras.gasto, 2), n($0.cifras.alcance), n($0.cifras.impresiones), n($0.cifras.clics), n($0.cifras.conversaciones)]
        })
    }
    public static func redes(_ i: InformeRedes, _ cal: Calendar = .current) -> String {
        var f = [["Desde", "Hasta", "Red", "Medida", "Valor", "Período anterior"]]
        for r in i.redes { for m in r.medidas { f.append([Rango.dia(i.rango.desde, cal), Rango.dia(i.rango.hasta, cal), r.red.nombre, m.clase.nombre, n(m.valor), n(m.previo)]) } }
        return tabla(f)
    }
    public static func redesPorDia(_ i: InformeRedes, _ cal: Calendar = .current) -> String {
        tabla([["Fecha", "Red", "Medida", "Valor"]] + i.redes.flatMap { r in r.serie.map { [Rango.dia($0.0, cal), r.red.nombre, r.nombreSerie.replacingOccurrences(of: " por día", with: ""), n($0.1)] } })
    }
}
