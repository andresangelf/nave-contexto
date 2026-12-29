import SwiftUI
import CoreText
import NaveCore

// MARK: - Color

extension Color {
    init(hex: String) {
        let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
        self.init(.sRGB, red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
    static func par(_ claro: Color, _ oscuro: Color) -> Color {
        Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(oscuro) : NSColor(claro) })
    }
}

/// Solo la paleta de NAVE. El naranja se reserva para lo que hace avanzar.
enum Tono {
    static let crema = Color(hex: "FFF5EE"), niebla = Color(hex: "D7E1E2"), espacio = Color(hex: "012436"), noche = Color(hex: "00131D")
    static let tueste = Color(hex: "210A05"), ignicion = Color(hex: "E55C41"), ambar = Color(hex: "EFA441"), acero = Color(hex: "798E91")
    static let petroleo = Color(hex: "005A88"), senal = Color(hex: "0067DE")

    static let fondo = Color.par(crema, noche)
    static let panel = Color.par(Color(hex: "FFFAF6"), espacio)
    static let tinta = Color.par(espacio, crema)
    static let suave = Color.par(espacio.opacity(0.70), niebla.opacity(0.78))
    static let linea = Color.par(espacio.opacity(0.16), niebla.opacity(0.20))
    static let toque = Color.par(espacio.opacity(0.05), niebla.opacity(0.07))
    /// Tablero oscuro del calendario, como en los paneles de NAVE.
    static let tablero = Color.par(noche, espacio)
    static let ficha = Color.par(espacio, noche)
    static let enlace = Color.par(petroleo, ambar)
    static let alerta = Color.par(Color(hex: "B23A22"), ignicion)
}

// MARK: - Letra

enum Letra {
    private static let eje = 2003265652            // «wght»
    nonisolated(unsafe) private static var guardadas: [String: Font] = [:]

    /// Standerd, la letra de títulos y textos.
    static func std(_ t: CGFloat, _ peso: CGFloat = 400, cursiva: Bool = false) -> Font {
        let k = "\(t)-\(peso)-\(cursiva)"
        if let f = guardadas[k] { return f }
        let d = CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: "Standerd", kCTFontVariationAttribute: [eje: peso]] as CFDictionary)
        let f = cursiva ? Font(nsStd(t, peso, cursiva: true) as CTFont) : Font(CTFontCreateWithFontDescriptor(d, t, nil)); guardadas[k] = f
        return f
    }
    /// Standerd no trae cursiva: se inclina la letra normal.
    static func nsStd(_ t: CGFloat, _ peso: CGFloat = 400, cursiva: Bool = false) -> NSFont {
        let d = CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: "Standerd", kCTFontVariationAttribute: [eje: peso]] as CFDictionary)
        var m = CGAffineTransform(a: 1, b: 0, c: 0.2, d: 1, tx: 0, ty: 0)
        return (cursiva ? CTFontCreateWithFontDescriptor(d, t, &m) : CTFontCreateWithFontDescriptor(d, t, nil)) as NSFont
    }
    static func nsMono(_ t: CGFloat) -> NSFont { NSFont(name: "LeniaMono-Regular", size: t) ?? .monospacedSystemFont(ofSize: t, weight: .regular) }
    /// Lenia Mono, para horas, datos y rótulos.
    static func mono(_ t: CGFloat = 13, _ peso: String = "Medium") -> Font { .custom("LeniaMono-\(peso)", fixedSize: t) }

    static func registrar() {
        let b = Bundle.main.resourceURL?.appendingPathComponent("Letras")
        let u = (try? FileManager.default.contentsOfDirectory(at: b ?? URL(fileURLWithPath: "/nada"), includingPropertiesForKeys: nil)) ?? []
        for f in u where f.pathExtension == "ttf" { CTFontManagerRegisterFontsForURL(f as CFURL, .process, nil) }
    }
}

extension View {
    func rotulo(_ c: Color = Tono.suave) -> some View { font(Letra.mono(13, "SemiBold")).tracking(1.1).textCase(.uppercase).foregroundStyle(c) }
    /// El puntero de mano dice que algo se puede tocar.
    func tocable() -> some View { contentShape(Rectangle()).pointerStyle(.link) }
}

// MARK: - Logo

struct LogoVectorial {
    struct Trazo { var acento: Bool; var parImpar: Bool; var d: String }
    var ancho: CGFloat, alto: CGFloat, trazos: [Trazo]
}

struct TrazoSVG: Shape {
    var d: String, ancho: CGFloat, alto: CGFloat
    func path(in r: CGRect) -> Path {
        let e = min(r.width / ancho, r.height / alto)
        let t = CGAffineTransform(translationX: r.midX - ancho * e / 2, y: r.midY - alto * e / 2).scaledBy(x: e, y: e)
        return Self.leer(d).applying(t)
    }
    nonisolated(unsafe) private static var leidos: [String: Path] = [:]
    static func leer(_ d: String) -> Path {
        if let p = leidos[d] { return p }
        var p = Path(), n: [CGFloat] = [], c: Character = "M", a = CGPoint.zero
        func soltar() {
            var i = 0
            switch c {
            case "M": while i + 1 < n.count { a = CGPoint(x: n[i], y: n[i + 1]); if i == 0 { p.move(to: a) } else { p.addLine(to: a) }; i += 2 }
            case "L": while i + 1 < n.count { a = CGPoint(x: n[i], y: n[i + 1]); p.addLine(to: a); i += 2 }
            case "H": for x in n { a.x = x; p.addLine(to: a) }
            case "V": for y in n { a.y = y; p.addLine(to: a) }
            case "C": while i + 5 < n.count { a = CGPoint(x: n[i + 4], y: n[i + 5]); p.addCurve(to: a, control1: CGPoint(x: n[i], y: n[i + 1]), control2: CGPoint(x: n[i + 2], y: n[i + 3])); i += 6 }
            case "Z": p.closeSubpath(); a = p.currentPoint ?? a
            default: break
            }
            n = []
        }
        var num = ""
        func cerrar() { if let v = Double(num) { n.append(v) }; num = "" }
        for ch in d {
            if ch.isLetter, ch != "e" { cerrar(); if ch != "M" || !n.isEmpty || c == "Z" || p.isEmpty == false { soltar() } else { n = [] }; c = ch }
            else if ch == " " || ch == "," { cerrar() }
            else if ch == "-", !num.isEmpty, !num.hasSuffix("e") { cerrar(); num = "-" }
            else if ch == ".", num.contains(".") { cerrar(); num = "." }
            else { num.append(ch) }
        }
        cerrar(); soltar(); leidos[d] = p
        return p
    }
}

struct Logo: View {
    var l: LogoVectorial, tinta: Color = Tono.tinta, acento: Color
    var body: some View {
        ZStack { ForEach(l.trazos.indices, id: \.self) { i in TrazoSVG(d: l.trazos[i].d, ancho: l.ancho, alto: l.alto).fill(l.trazos[i].acento ? acento : tinta, style: FillStyle(eoFill: l.trazos[i].parImpar)) } }
            .aspectRatio(l.ancho / l.alto, contentMode: .fit).accessibilityHidden(true)
    }
    static func marca(_ m: Marca) -> Logo {
        m == .cafe ? Logo(l: TrazosMarca.cafe, acento: Tono.ignicion) : Logo(l: TrazosMarca.systems, acento: Color.par(Tono.petroleo, Tono.niebla))
    }
    static func simbolo(_ c: Color) -> Logo { Logo(l: TrazosMarca.simbolo, tinta: c, acento: c) }
}

// MARK: - Formas propias

/// Trama de puntos de NAVE. Nunca va detrás de un texto.
struct Trama: View {
    var color: Color = Tono.niebla.opacity(0.22), paso: CGFloat = 7
    var body: some View {
        Canvas { c, t in
            var y = paso / 2, fila = 0
            while y < t.height {
                var x = paso / 2 + (fila % 2 == 0 ? 0 : paso / 2)
                while x < t.width { c.fill(Path(ellipseIn: CGRect(x: x - 0.8, y: y - 0.8, width: 1.6, height: 1.6)), with: .color(color)); x += paso }
                y += paso; fila += 1
            }
        }.accessibilityHidden(true)
    }
}

/// Glifos sencillos, de una sola tinta, para reconocer cada red.
struct Glifo: View {
    var red: Red, lado: CGFloat = 16, color: Color = Tono.tinta
    var body: some View {
        Canvas { c, t in
            let s = t.width, g = s * 0.105
            switch red {
            case .instagram:
                let m = g / 2 + s * 0.04
                c.stroke(Path(roundedRect: CGRect(x: m, y: m, width: s - 2 * m, height: s - 2 * m), cornerRadius: s * 0.27), with: .color(color), lineWidth: g)
                c.stroke(Path(ellipseIn: CGRect(x: s * 0.30, y: s * 0.30, width: s * 0.40, height: s * 0.40)), with: .color(color), lineWidth: g)
                c.fill(Path(ellipseIn: CGRect(x: s * 0.695, y: s * 0.205, width: s * 0.11, height: s * 0.11)), with: .color(color))
            case .facebook:
                var p = Path(ellipseIn: CGRect(x: s * 0.03, y: s * 0.03, width: s * 0.94, height: s * 0.94))
                var f = Path()
                f.move(to: .init(x: s * 0.43, y: s * 0.97)); f.addLine(to: .init(x: s * 0.43, y: s * 0.63)); f.addLine(to: .init(x: s * 0.31, y: s * 0.63))
                f.addLine(to: .init(x: s * 0.31, y: s * 0.49)); f.addLine(to: .init(x: s * 0.43, y: s * 0.49)); f.addLine(to: .init(x: s * 0.43, y: s * 0.39))
                f.addCurve(to: .init(x: s * 0.61, y: s * 0.21), control1: .init(x: s * 0.43, y: s * 0.27), control2: .init(x: s * 0.50, y: s * 0.21))
                f.addLine(to: .init(x: s * 0.70, y: s * 0.22)); f.addLine(to: .init(x: s * 0.70, y: s * 0.34)); f.addLine(to: .init(x: s * 0.635, y: s * 0.34))
                f.addCurve(to: .init(x: s * 0.57, y: s * 0.405), control1: .init(x: s * 0.59, y: s * 0.34), control2: .init(x: s * 0.57, y: s * 0.365))
                f.addLine(to: .init(x: s * 0.57, y: s * 0.49)); f.addLine(to: .init(x: s * 0.70, y: s * 0.49)); f.addLine(to: .init(x: s * 0.675, y: s * 0.63))
                f.addLine(to: .init(x: s * 0.57, y: s * 0.63)); f.addLine(to: .init(x: s * 0.57, y: s * 0.97)); f.closeSubpath()
                p = p.subtracting(f); c.fill(p, with: .color(color))
            case .linkedin:
                var p = Path(roundedRect: CGRect(x: s * 0.05, y: s * 0.05, width: s * 0.9, height: s * 0.9), cornerRadius: s * 0.14)
                p = p.subtracting(Path(ellipseIn: CGRect(x: s * 0.20, y: s * 0.19, width: s * 0.15, height: s * 0.15)))
                p = p.subtracting(Path(CGRect(x: s * 0.215, y: s * 0.41, width: s * 0.12, height: s * 0.38)))
                var n = Path(CGRect(x: s * 0.43, y: s * 0.41, width: s * 0.12, height: s * 0.38))
                n.move(to: .init(x: s * 0.55, y: s * 0.53)); n.addCurve(to: .init(x: s * 0.68, y: s * 0.60), control1: .init(x: s * 0.57, y: s * 0.49), control2: .init(x: s * 0.68, y: s * 0.49))
                n.addLine(to: .init(x: s * 0.68, y: s * 0.79)); n.addLine(to: .init(x: s * 0.80, y: s * 0.79)); n.addLine(to: .init(x: s * 0.80, y: s * 0.57))
                n.addCurve(to: .init(x: s * 0.55, y: s * 0.45), control1: .init(x: s * 0.80, y: s * 0.38), control2: .init(x: s * 0.62, y: s * 0.36)); n.closeSubpath()
                c.fill(p.subtracting(n), with: .color(color))
            case .tiktok:
                var p = Path(); p.move(to: .init(x: s * 0.55, y: s * 0.08)); p.addLine(to: .init(x: s * 0.55, y: s * 0.67))
                p.addArc(center: .init(x: s * 0.38, y: s * 0.70), radius: s * 0.17, startAngle: .degrees(-10), endAngle: .degrees(-88), clockwise: false)
                p.move(to: .init(x: s * 0.55, y: s * 0.10)); p.addCurve(to: .init(x: s * 0.84, y: s * 0.36), control1: .init(x: s * 0.57, y: s * 0.26), control2: .init(x: s * 0.69, y: s * 0.35))
                c.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: s * 0.14, lineCap: .butt, lineJoin: .round))
            }
        }.frame(width: lado, height: lado).accessibilityLabel(red.nombre)
    }
}

struct GlifoTipo: View {
    var tipo: Tipo, lado: CGFloat = 22, color: Color = Tono.tinta
    var body: some View {
        Canvas { c, t in
            let s = t.width, g = max(1.4, s * 0.075)
            func caja(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double = 0.06) -> Path { Path(roundedRect: CGRect(x: s * x, y: s * y, width: s * w, height: s * h), cornerRadius: s * r) }
            switch tipo {
            case .post: c.stroke(caja(0.16, 0.10, 0.68, 0.80), with: .color(color), lineWidth: g)
                var p = Path(); p.move(to: .init(x: s * 0.18, y: s * 0.74)); p.addLine(to: .init(x: s * 0.42, y: s * 0.48)); p.addLine(to: .init(x: s * 0.58, y: s * 0.64)); p.addLine(to: .init(x: s * 0.68, y: s * 0.55)); p.addLine(to: .init(x: s * 0.83, y: s * 0.70)); c.stroke(p, with: .color(color), lineWidth: g)
            case .carrusel: c.stroke(caja(0.06, 0.18, 0.54, 0.66), with: .color(color), lineWidth: g)
                var p = Path(); p.move(to: .init(x: s * 0.74, y: s * 0.24)); p.addLine(to: .init(x: s * 0.74, y: s * 0.78)); p.move(to: .init(x: s * 0.89, y: s * 0.31)); p.addLine(to: .init(x: s * 0.89, y: s * 0.71)); c.stroke(p, with: .color(color), lineWidth: g)
            case .reel: c.stroke(caja(0.23, 0.06, 0.54, 0.88), with: .color(color), lineWidth: g)
                var p = Path(); p.move(to: .init(x: s * 0.42, y: s * 0.36)); p.addLine(to: .init(x: s * 0.64, y: s * 0.50)); p.addLine(to: .init(x: s * 0.42, y: s * 0.64)); p.closeSubpath(); c.fill(p, with: .color(color))
            case .historia: c.stroke(caja(0.23, 0.06, 0.54, 0.88), with: .color(color), lineWidth: g)
                c.fill(caja(0.33, 0.17, 0.15, 0.05, 0), with: .color(color)); c.fill(caja(0.52, 0.17, 0.15, 0.05, 0), with: .color(color))
            case .texto: for (i, w) in [0.72, 0.72, 0.72, 0.42].enumerated() { c.fill(caja(0.14, 0.22 + Double(i) * 0.17, w, 0.065, 0), with: .color(color)) }
            }
        }.frame(width: lado, height: lado).accessibilityHidden(true)
    }
}
