import Foundation

public enum Exportar {
    public static func csv(_ pubs: [Publicacion], zona: TimeZone = .current) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "es_SV"); f.timeZone = zona
        func c(_ s: String) -> String {
            // Un texto que empieza con = + - @ se interpretaría como fórmula en una hoja de cálculo.
            let limpio = s.first.map { "=+-@\t".contains($0) } == true ? "'" + s : s
            return "\"" + limpio.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        var l = ["Fecha,Hora,Marca,Tipo,Redes,Estado,Título,Texto,Enlaces"]
        for p in pubs.sorted(by: { ($0.fecha ?? .distantFuture) < ($1.fecha ?? .distantFuture) }) {
            var d = "", h = ""
            if let x = p.fecha { f.dateFormat = "yyyy-MM-dd"; d = f.string(from: x); f.dateFormat = "HH:mm"; h = f.string(from: x) }
            l.append([d, h, p.marca.nombre, p.tipo.nombre, p.redesOrdenadas.map(\.nombre).joined(separator: " + "), p.estado.nombre,
                      p.titulo, p.texto, p.envios.compactMap(\.enlace).joined(separator: " ")].map(c).joined(separator: ","))
        }
        return "\u{FEFF}" + l.joined(separator: "\r\n") + "\r\n"
    }
}
