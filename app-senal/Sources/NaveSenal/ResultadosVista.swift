import SwiftUI
import NaveCore
import UniformTypeIdentifiers

/// Qué dejaron las campañas y las redes en un período, contra el período anterior. Solo lee: nunca crea, pausa ni cambia presupuestos.
struct ResultadosVista: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        @Bindable var mesa = mesa
        let md = mesa.central.medidor, r = mesa.rango, hay = mesa.queMedir == .campanas ? md.campanas.valor != nil : md.redes.valor != nil
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Resultados").font(Letra.std(38, 700)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                    Text(subtitulo(r)).font(Letra.std(15)).foregroundStyle(Tono.suave)
                }
                Spacer()
                Button("Actualizar") { Task { await leer(true) } }.buttonStyle(.secundario).disabled(!hay)
                MenuPildora(titulo: "Exportar") {
                    Button("Resumen del período (CSV)") { exportar(porDia: false) }
                    Button("Día por día (CSV)") { exportar(porDia: true) }
                }.disabled(!hay).opacity(hay ? 1 : 0.4)
            }
            HStack(spacing: 16) {
                Segmentos(opciones: Mesa.QueMedir.allCases.map { ($0, $0.rawValue) }, valor: $mesa.queMedir)
                Spacer(minLength: 0)
                if mesa.periodo == .propio {
                    SelectorFecha(titulo: "", fecha: $mesa.desde, conHora: false); Text("a").font(Letra.std(15)).foregroundStyle(Tono.suave); SelectorFecha(titulo: "", fecha: $mesa.hasta, conHora: false)
                    Button("Volver") { mesa.periodo = .dias30 }.buttonStyle(.texto)
                } else { Segmentos(opciones: Periodo.allCases.map { ($0, $0.nombre) }, valor: $mesa.periodo) }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 34) { if mesa.queMedir == .campanas { campanas(md.campanas) } else { redes(md.redes) } }.padding(.bottom, 32).frame(maxWidth: .infinity, alignment: .leading)
            }
        }.padding(.horizontal, 32).padding(.top, 26).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .task(id: "\(mesa.marca)\(mesa.queMedir)\(r.desde)\(r.hasta)\(mesa.central.datos.anuncios[mesa.marca.rawValue]?.id ?? "")\(mesa.central.cuenta(mesa.marca)?.paginaID ?? "")") { await leer(false) }
    }

    private func leer(_ forzar: Bool) async {
        guard !mesa.demo else { return }
        if mesa.queMedir == .campanas { await mesa.central.medidor.leerCampanas(mesa.marca, mesa.rango, mesa.periodo, forzar: forzar) } else { await mesa.central.medidor.leerRedes(mesa.marca, mesa.rango, mesa.periodo, forzar: forzar) }
    }
    private func subtitulo(_ r: Rango) -> String {
        let a = r.anterior(mesa.periodo)
        return "Del \(Self.fecha(r.desde)) al \(Self.fecha(r.hasta)), comparado con el tramo del \(Self.fecha(a.desde)) al \(Self.fecha(a.hasta))."
    }
    static func fecha(_ d: Date) -> String { Formato.con(Calendar.nave.isDate(d, equalTo: Date(), toGranularity: .year) ? "d 'de' MMMM" : "d 'de' MMMM 'de' yyyy", d) }

    // MARK: Campañas

    @ViewBuilder private func campanas(_ l: Medidor.Lectura<InformeCampanas>) -> some View {
        switch l {
        case .nada:
            Bloque(titulo: "Elige la cuenta publicitaria de \(mesa.marca.nombre)", detalle: "La app solo la lee. No crea, pausa ni cambia presupuestos.") { ElegirAnuncios(marca: mesa.marca) }.frame(maxWidth: 780)
        case .leyendo: espera
        case .error(let e): fallo(e)
        case .listo(let i):
            if i.total.impresiones == 0, i.previo.impresiones == 0, i.campanas.isEmpty { Text("No hubo campañas en este período.").font(Letra.std(17)).foregroundStyle(Tono.suave).padding(.top, 20) }
            else {
                Totales(datos: [
                    .init("Inversión", dinero(i.total.gasto, i.moneda), i.total.gasto, i.previo.gasto, dinero(i.previo.gasto, i.moneda)),
                    .init("Personas alcanzadas", Self.n(i.total.alcance), i.total.alcance, i.previo.alcance, Self.n(i.previo.alcance)),
                    .init("Clics en el enlace", Self.n(i.total.clics), i.total.clics, i.previo.clics, Self.n(i.previo.clics)),
                    .init("Costo por clic", i.total.costoPorClic.map { dinero($0, i.moneda) }, i.total.costoPorClic, i.previo.costoPorClic, i.previo.costoPorClic.map { dinero($0, i.moneda) }),
                    .init("Conversaciones iniciadas", Self.n(i.total.conversaciones), i.total.conversaciones, i.previo.conversaciones, Self.n(i.previo.conversaciones)),
                ])
                VStack(alignment: .leading, spacing: 18) {
                    HStack { Text("Día por día").font(Letra.std(21, 650)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader); Spacer(); Segmentos(opciones: Mesa.Serie.allCases.map { ($0, $0.rawValue) }, valor: Bindable(mesa).serie, alto: 32) }
                    BarrasPorDia(datos: i.porDia(mesa.serie.valor), formato: { v in mesa.serie == .inversion ? dinero(v, i.moneda) : Self.n(v) }, nombre: mesa.serie.rawValue, entero: mesa.serie != .inversion)
                }
                VStack(alignment: .leading, spacing: 14) {
                    Text(i.campanas.count == 1 ? "Una campaña" : "\(i.campanas.count) campañas").font(Letra.std(21, 650)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                        filaCampana(["Campaña", "Inversión", "Resultados", "Costo por resultado", "Alcance", "Clics", "Costo por clic"].map { ($0, nil) }, titulo: true); Raya()
                        ForEach(i.campanas) { c in
                            filaCampana([(c.nombre, c.estadoVisible), (dinero(c.cifras.gasto, i.moneda), nil), (c.resultados.map(Self.n) ?? "Sin dato", c.tipoDeResultado), (c.costoPorResultado.map { dinero($0, i.moneda) } ?? "Sin dato", nil), (Self.n(c.cifras.alcance), nil), (Self.n(c.cifras.clics), nil), (c.cifras.costoPorClic.map { dinero($0, i.moneda) } ?? "Sin clics", nil)], activa: c.activa); Raya()
                        }
                    }
                }
                Text("Las cifras vienen de Meta y pueden ajustarse durante los primeros días. Una persona que vio dos campañas cuenta una sola vez en el total de personas alcanzadas.").font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func filaCampana(_ xs: [(String, String?)], titulo: Bool = false, activa: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 20) {
            ForEach(xs.indices, id: \.self) { k in
                VStack(alignment: k == 0 ? .leading : .trailing, spacing: 4) {
                    Text(xs[k].0).font(titulo ? Letra.std(14) : (k == 0 ? Letra.std(16, 600) : Letra.std(15, 500))).monospacedDigit().foregroundStyle(titulo ? Tono.suave : Tono.tinta).lineLimit(k == 0 ? 2 : 1).fixedSize(horizontal: false, vertical: true)
                    if let d = xs[k].1 { Text(d).font(Letra.std(14)).foregroundStyle(k == 0 && activa ? Tono.enlace : Tono.suave).lineLimit(2).multilineTextAlignment(k == 0 ? .leading : .trailing) }
                }.frame(width: k == 0 ? nil : (k == 2 ? 176 : (k == 3 ? 150 : 104)), alignment: .trailing).frame(maxWidth: k == 0 ? .infinity : nil, alignment: k == 0 ? .leading : .trailing)
            }
        }.padding(.vertical, titulo ? 10 : 16).accessibilityElement(children: .combine)
    }

    // MARK: Redes

    @ViewBuilder private func redes(_ l: Medidor.Lectura<InformeRedes>) -> some View {
        switch l {
        case .nada: Vacio(titulo: "Conecta \(mesa.marca.nombre)", detalle: "Los números de Instagram y Facebook aparecen al conectar la página.", boton: "Ir a Cuentas") { mesa.ajustes = .cuentas; mesa.seccion = .ajustes }
        case .leyendo: espera
        case .error(let e): fallo(e)
        case .listo(let i):
            ForEach(i.redes, id: \.red) { r in
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 10) { Glifo(red: r.red, lado: 20).accessibilityHidden(true); Text(r.red.nombre).font(Letra.std(23, 680)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader) }
                    Totales(datos: r.medidas.map { m in .init(m.clase.nombre, m.valor.map(Self.n), m.valor, m.previo, m.previo.map(Self.n), nota: m.nota, sinComparar: m.clase == .seguidores) })
                    if r.serie.contains(where: { $0.1 > 0 }) {
                        VStack(alignment: .leading, spacing: 14) { Text(r.nombreSerie).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); BarrasPorDia(datos: r.serie, formato: Self.n, nombre: r.nombreSerie, alto: 150) }
                    }
                }
                Raya()
            }
            if !i.mejores.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Lo que más movió a la gente").font(Letra.std(21, 650)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                        Raya()
                        ForEach(i.mejores) { p in
                            HStack(spacing: 18) {
                                Glifo(red: p.red, lado: 18)
                                Text(p.texto.isEmpty ? "Publicación sin texto" : p.texto.replacingOccurrences(of: "\n", with: " ")).font(Letra.std(15, 550)).foregroundStyle(Tono.tinta).lineLimit(1)
                                Spacer(minLength: 20)
                                Text("\(Self.n(Double(p.meGusta))) me gusta").font(Letra.std(14)).foregroundStyle(Tono.suave).frame(width: 110, alignment: .trailing)
                                Text("\(Self.n(Double(p.comentarios))) comentarios").font(Letra.std(14)).foregroundStyle(Tono.suave).frame(width: 124, alignment: .trailing)
                                Text(Formato.con("d MMM", p.fecha).replacingOccurrences(of: ".", with: "")).font(Letra.mono(13)).foregroundStyle(Tono.suave).frame(width: 60, alignment: .trailing)
                                if let u = p.enlace.flatMap(URL.init), u.scheme == "https" { Button("Ver") { NSWorkspace.shared.open(u) }.buttonStyle(.texto) }
                            }.padding(.vertical, 14)
                            Raya()
                        }
                    }
                }
            }
        }
    }

    private var espera: some View { HStack(spacing: 12) { ProgressView().controlSize(.small); Text("Leyendo los datos de Meta").font(Letra.std(15)).foregroundStyle(Tono.suave) }.padding(.top, 24) }
    private func fallo(_ e: String) -> some View {
        VStack(alignment: .leading, spacing: 14) { Text(e).font(Letra.std(16)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true); Button("Intentar de nuevo") { Task { await leer(true) } }.buttonStyle(.secundario) }.frame(maxWidth: 640, alignment: .leading).padding(.top, 20)
    }
    static func n(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "es_SV"))) }
    private func dinero(_ v: Double, _ m: String) -> String { let s = v.formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "es_SV"))); return m == "USD" ? "$\(s)" : "\(s) \(m)" }

    private func exportar(porDia: Bool) {
        let md = mesa.central.medidor, r = mesa.rango, c = Calendar.current
        let t: String?, que: String
        if mesa.queMedir == .campanas { t = md.campanas.valor.map { porDia ? Exportar.campanasPorDia($0) : Exportar.campanas($0) }; que = "campañas" } else { t = md.redes.valor.map { porDia ? Exportar.redesPorDia($0) : Exportar.redes($0) }; que = "redes" }
        guard let t else { return }
        func f(_ d: Date) -> String { let k = c.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", k.year!, k.month!, k.day!) }
        let p = NSSavePanel(); p.allowedContentTypes = [.commaSeparatedText]; p.nameFieldStringValue = "\(mesa.marca.nombre) \(que)\(porDia ? " por día" : "") \(f(r.desde)) a \(f(r.hasta)).csv"
        guard p.runModal() == .OK, let u = p.url else { return }
        do { try t.write(to: u, atomically: true, encoding: .utf8); mesa.central.decir("Se guardó el CSV. Se abre en Excel, Numbers o Google Sheets.") } catch { mesa.central.decir("No se pudo guardar el archivo.", error: true) }
    }
}

// MARK: - Totales

private struct Totales: View {
    struct Dato: Identifiable {
        var nombre: String, visible: String?, valor: Double?, previo: Double?, antes: String?, nota: String?, sinComparar: Bool
        var id: String { nombre }
        init(_ n: String, _ v: String?, _ x: Double?, _ p: Double?, _ a: String?, nota: String? = nil, sinComparar: Bool = false) { nombre = n; visible = v; valor = x; previo = p; antes = a; self.nota = nota; self.sinComparar = sinComparar }
        /// La dirección se dice con palabras. Que suba o baje no siempre es bueno, así que no lleva color.
        var cambio: String {
            if let nota { return nota }
            if sinComparar { return "En total, hoy" }
            guard let v = valor else { return "Meta no entregó el dato" }
            guard let p = previo, let antes else { return "Sin dato para comparar" }
            if p == 0 { return v == 0 ? "Igual que antes" : "Antes no hubo" }
            let c = (v - p) / p * 100
            if abs(c) < 0.5 { return "Igual que antes" }
            return "\(abs(c) >= 1000 ? "Más de 10 veces" : "\(Int(abs(c).rounded())) %") \(c > 0 ? "más" : "menos") que antes (\(antes))"
        }
    }
    var datos: [Dato]
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(datos) { d in
                VStack(alignment: .leading, spacing: 7) {
                    Text(d.nombre).font(Letra.std(14, 550)).foregroundStyle(Tono.suave).lineLimit(1).minimumScaleFactor(0.93)
                    Text(d.visible ?? "Sin dato").font(Letra.std(d.visible == nil ? 21 : 31, 680)).monospacedDigit().foregroundStyle(d.visible == nil ? Tono.suave : Tono.tinta).lineLimit(1).minimumScaleFactor(0.7).frame(height: 38, alignment: .leading)
                    Text(d.cambio).font(Letra.std(14)).foregroundStyle(Tono.suave).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                }.padding(.trailing, 18).padding(.leading, d.id == datos.first?.id ? 0 : 18).frame(maxWidth: .infinity, alignment: .topLeading).accessibilityElement(children: .combine)
                    .overlay(alignment: .leading) { if d.id != datos.first?.id { Rectangle().fill(Tono.linea).frame(width: 1) } }
            }
        }.fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - Gráfica

/// Una barra por día. Al pasar el puntero se lee la fecha y el valor.
struct BarrasPorDia: View {
    var datos: [(Date, Double)], formato: (Double) -> String, nombre: String, alto: CGFloat = 190, entero = true
    @State private var sobre: Int?
    private var margen: CGFloat { 64 }
    private static let tinta = Color.par(Tono.petroleo, Tono.ambar)
    var body: some View {
        let tope = Self.redondo(datos.map(\.1).max() ?? 0, entero), n = max(datos.count, 1)
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .trailing, spacing: 0) { Text(formato(tope)); Spacer(); Text(formato(tope / 2)); Spacer(); Text(formato(0)) }.font(Letra.std(13)).monospacedDigit().foregroundStyle(Tono.suave).lineLimit(1).frame(width: margen, alignment: .trailing).frame(height: alto + 14).offset(y: -7)
                GeometryReader { g in
                    let paso = g.size.width / CGFloat(n), ancho = min(max(paso - 2, 1), 24)
                    ZStack(alignment: .bottomLeading) {
                        ForEach(0..<3) { k in Rectangle().fill(Tono.linea).frame(height: 1).offset(y: -CGFloat(k) * (alto - 1) / 2) }
                        ForEach(datos.indices, id: \.self) { i in
                            let h = tope > 0 ? CGFloat(datos[i].1 / tope) * alto : 0
                            if h > 0 { UnevenRoundedRectangle(topLeadingRadius: min(4, ancho / 2), topTrailingRadius: min(4, ancho / 2)).fill(Self.tinta).opacity(sobre == nil || sobre == i ? 1 : 0.4).frame(width: ancho, height: max(h, 2)).offset(x: paso * CGFloat(i) + (paso - ancho) / 2) }
                        }
                        if let i = sobre, datos.indices.contains(i) {
                            let x = paso * (CGFloat(i) + 0.5)
                            VStack(alignment: .leading, spacing: 3) { Text(formato(datos[i].1)).font(Letra.std(16, 680)).monospacedDigit().foregroundStyle(Tono.crema); Text(Formato.con("EEEE d 'de' MMMM", datos[i].0).capitalizado).font(Letra.std(13)).foregroundStyle(Tono.niebla) }
                                .fixedSize().padding(.horizontal, 13).padding(.vertical, 9).background(Tono.ficha, in: RoundedRectangle(cornerRadius: 5)).overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Tono.niebla.opacity(0.25), lineWidth: 1))
                                .frame(width: 220, alignment: x < 110 ? .leading : (x > g.size.width - 110 ? .trailing : .center)).offset(x: min(max(x - 110, 0), g.size.width - 220), y: -alto + 44).allowsHitTesting(false)
                        }
                    }.frame(width: g.size.width, height: alto, alignment: .bottomLeading).contentShape(Rectangle())
                        .onContinuousHover { f in if case .active(let p) = f { sobre = min(max(Int(p.x / paso), 0), n - 1) } else { sobre = nil } }
                }.frame(height: alto)
            }
            GeometryReader { g in
                let paso = g.size.width / CGFloat(n)
                ForEach(marcas(n), id: \.self) { k in
                    Text(Formato.con("d MMM", datos[k].0).replacingOccurrences(of: ".", with: "")).font(Letra.std(13)).foregroundStyle(Tono.suave).frame(width: 70).offset(x: paso * (CGFloat(k) + 0.5) - 35)
                }
            }.frame(height: 18).padding(.leading, margen + 14)
        }.accessibilityElement(children: .ignore).accessibilityLabel("\(nombre), día por día").accessibilityValue(resumen)
    }
    private func marcas(_ n: Int) -> [Int] { guard !datos.isEmpty else { return [] }; if n <= 7 { return Array(0..<n) }; return (0..<5).map { $0 * (n - 1) / 4 } }
    private var resumen: String { guard let m = datos.max(by: { $0.1 < $1.1 }), m.1 > 0 else { return "Sin datos" }; return "El día más alto fue el \(Formato.con("d 'de' MMMM", m.0)), con \(formato(m.1))" }
    /// Un tope que se lee fácil. Si se cuentan cosas enteras, la mitad también debe ser entera.
    static func redondo(_ v: Double, _ entero: Bool) -> Double {
        guard v > 0 else { return entero ? 2 : 1 }
        let p = pow(10, floor(log10(v))); return [1, 1.2, 1.6, 2, 2.4, 3, 4, 5, 6, 8, 10, 20].map { ($0 * p * 100).rounded() / 100 }.first { x in v <= x && (!entero || (x / 2).truncatingRemainder(dividingBy: 1) == 0) } ?? v
    }
}

// MARK: - Cuenta publicitaria

/// Lista las cuentas a las que tiene acceso el permiso de Facebook y deja elegir una por marca.
struct ElegirAnuncios: View {
    @Environment(Mesa.self) var mesa
    var marca: Marca
    @State private var cuentas: [CuentaAnuncios]?
    @State private var fallo: String?
    var body: some View {
        let c = mesa.central, ya = c.datos.anuncios[marca.rawValue]
        VStack(alignment: .leading, spacing: 16) {
            if let ya, cuentas == nil {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) { Text(ya.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text("\(ya.id.replacingOccurrences(of: "act_", with: "")), en \(ya.moneda)").font(Letra.std(14)).foregroundStyle(Tono.suave) }
                    Spacer(); Button("Cambiar") { Task { await buscar() } }.buttonStyle(.texto)
                }
            } else if c.tokenPersona == nil {
                Button("Entrar con Facebook") { mesa.ajustes = .cuentas; mesa.seccion = .ajustes }.buttonStyle(.secundario)
            } else if let l = cuentas {
                if l.isEmpty { Text("Tu usuario de Facebook no tiene acceso a ninguna cuenta publicitaria.").font(Letra.std(15)).foregroundStyle(Tono.suave) }
                VStack(spacing: 0) {
                    Raya()
                    ForEach(l) { x in
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) { Text(x.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text("\(x.id.replacingOccurrences(of: "act_", with: "")), en \(x.moneda)").font(Letra.std(14)).foregroundStyle(Tono.suave) }
                            Spacer()
                            Button(ya?.id == x.id ? "En uso" : "Usar esta") { c.cambiar { $0.anuncios[marca.rawValue] = x }; cuentas = nil }.buttonStyle(.secundario).disabled(ya?.id == x.id)
                        }.padding(.vertical, 14)
                        Raya()
                    }
                }
            } else if fallo == nil { HStack(spacing: 10) { ProgressView().controlSize(.small); Text("Buscando las cuentas").font(Letra.std(15)).foregroundStyle(Tono.suave) } }
            if let fallo { Text(fallo).font(Letra.std(15)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true); Button("Intentar de nuevo") { Task { await buscar() } }.buttonStyle(.secundario) }
        }.task(id: marca) { cuentas = nil; fallo = nil; if c.datos.anuncios[marca.rawValue] == nil { await buscar() } }
    }
    private func buscar() async {
        fallo = nil; guard !mesa.demo, let g = mesa.graphPersona else { return }
        do { cuentas = try await ConexionMeta.cuentasAnuncios(g) } catch { fallo = ErrorNave.de(error).mensaje }
    }
}
