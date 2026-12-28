import SwiftUI
import NaveCore

/// Cómo se ve en cada red. Es una aproximación fiel del encuadre y del texto, no una copia de la app.
struct Previa: View {
    @Environment(Mesa.self) var mesa
    var p: Publicacion, red: Red
    @State private var i = 0
    @State private var todo = false
    @State private var suena = false
    private var usuario: String {
        let c = mesa.central.cuenta(p.marca)
        switch red { case .instagram: return c?.instagramUsuario ?? (p.marca == .cafe ? "nave.cafesv" : "nave"); case .facebook: return c?.paginaNombre ?? p.marca.nombre; case .tiktok: return "nave.cafe"; case .linkedin: return p.marca.nombre }
    }
    var body: some View {
        let e = Reglas.especificacion(red, p.tipo)
        if !e.admite { Text(e.motivo ?? "").font(Letra.std(15)).foregroundStyle(Tono.suave).frame(maxWidth: .infinity, minHeight: 160) }
        else if p.tipo == .historia || p.tipo == .reel || red == .tiktok { vertical } else { feed }
    }
    private var indice: Int { min(i, max(0, p.piezas.count - 1)) }
    private var avatar: some View { ZStack { Circle().fill(Tono.espacio); Logo.simbolo(p.marca == .cafe ? Tono.ignicion : Tono.niebla).padding(8) }.frame(width: 34, height: 34) }

    private func pieza(_ prop: Double) -> some View {
        let z = p.piezas.indices.contains(indice) ? p.piezas[indice] : nil
        return Group {
            if let z { Foto(medio: z.portadaMedio.flatMap { mesa.central.medio($0) } ?? mesa.central.medio(z.medio), encuadre: z.portadaMedio == nil ? z.encuadre : Encuadre(), proporcion: prop, segundo: z.portada, maximo: 900) }
            else { ZStack { Tono.toque; GlifoTipo(tipo: p.tipo, lado: 40, color: Tono.suave) } }
        }.aspectRatio(prop, contentMode: .fit)
            .overlay { if suena, let z, let m = mesa.central.medio(z.medio), m.clase == .video { Reproductor(url: mesa.central.ruta(m), inicio: z.inicio, fin: z.fin, silencio: z.sinAudio, llenar: z.encuadre.modo == .llenar) } }
            .overlay { if let z, mesa.central.medio(z.medio)?.clase == .video { Button { suena.toggle() } label: { Image(systemName: "play.fill").font(.system(size: 20)).foregroundStyle(Tono.noche).frame(width: 54, height: 54).background(Tono.crema.opacity(0.92), in: Circle()).opacity(suena ? 0 : 1).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel(suena ? "Pausar" : "Reproducir") } }
    }
    private var flechas: some View {
        HStack {
            if indice > 0 { flecha("chevron.left") { i = indice - 1; suena = false } }
            Spacer()
            if indice < p.piezas.count - 1 { flecha("chevron.right") { i = indice + 1; suena = false } }
        }.padding(.horizontal, 8)
    }
    private func flecha(_ s: String, _ a: @escaping () -> Void) -> some View { Button(action: a) { Image(systemName: s).font(.system(size: 12, weight: .bold)).foregroundStyle(Tono.noche).frame(width: 28, height: 28).background(Tono.crema.opacity(0.92), in: Circle()) }.buttonStyle(.plain).tocable().accessibilityLabel(s.hasSuffix("left") ? "Anterior" : "Siguiente") }

    private var vertical: some View {
        VStack(spacing: 12) {
            pieza(9.0 / 16).overlay { if mesa.central.preferencias.mostrarZonasSeguras { zonas } }
                .overlay(alignment: .top) {
                    if p.tipo == .historia {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 3) { ForEach(0..<max(1, p.piezas.count), id: \.self) { k in Capsule().fill(Tono.crema.opacity(k <= indice ? 0.95 : 0.4)).frame(height: 2) } }
                            HStack(spacing: 8) { avatar; Text(usuario).font(Letra.std(13, 600)).foregroundStyle(Tono.crema) }.padding(.trailing, 12).background(Tono.noche.opacity(0.6), in: Capsule(style: .circular))
                        }.padding(10)
                    }
                }
                .overlay(alignment: .bottomLeading) {
                    if p.tipo != .historia {
                        VStack(alignment: .leading, spacing: 6) { HStack(spacing: 8) { avatar; Text(usuario).font(Letra.std(13, 600)) }; Text(p.texto(para: red)).font(Letra.std(13)).lineLimit(2) }.foregroundStyle(Tono.crema).padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading).background(Tono.noche.opacity(p.piezas.isEmpty ? 0 : 0.55))
                    }
                }
                .overlay { if p.piezas.count > 1 { flechas } }.clipShape(RoundedRectangle(cornerRadius: 8)).frame(width: 248)
            Button(mesa.central.preferencias.mostrarZonasSeguras ? "Ocultar zonas seguras" : "Ver zonas seguras") { mesa.central.preferir { $0.mostrarZonasSeguras.toggle() } }.buttonStyle(.texto)
        }.frame(maxWidth: .infinity)
    }
    /// Meta recomienda dejar libre el 14 % de arriba y el 20 % de abajo en historias; en reels, el 35 % de abajo.
    private var zonas: some View {
        GeometryReader { g in
            let a = g.size.height * 0.14, b = g.size.height * (p.tipo == .historia ? 0.20 : 0.35)
            Path { q in q.move(to: .init(x: 0, y: a)); q.addLine(to: .init(x: g.size.width, y: a)); q.move(to: .init(x: 0, y: g.size.height - b)); q.addLine(to: .init(x: g.size.width, y: g.size.height - b)) }
                .stroke(Tono.ambar, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }.allowsHitTesting(false)
    }

    private var feed: some View {
        let t = p.texto(para: red), m = p.piezas.first.flatMap { mesa.central.medio($0.medio) }, prop = p.proporcionEfectiva.valor ?? m?.proporcion ?? 0.8
        let largo = t.count > (red == .instagram ? 125 : 220) || t.filter(\.isNewline).count > 2
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                avatar
                VStack(alignment: .leading, spacing: 1) {
                    Text(usuario).font(Letra.std(14, 650)).foregroundStyle(Tono.tinta)
                    let l = red == .instagram ? p.instagram.ubicacionNombre : (p.facebook.ubicacionNombre)
                    if !l.isEmpty { Text(l).font(Letra.std(13)).foregroundStyle(Tono.suave) } else if red != .instagram { Text(p.fecha.map(Formato.fechaHora) ?? "Ahora").font(Letra.std(13)).foregroundStyle(Tono.suave) }
                }
            }
            if red != .instagram, !t.isEmpty { textoVivo(t, largo) }
            if p.tipo != .texto {
                pieza(prop).overlay { if p.piezas.count > 1 { flechas } }.clipShape(RoundedRectangle(cornerRadius: 4))
                if p.piezas.count > 1 { HStack(spacing: 5) { ForEach(p.piezas.indices, id: \.self) { k in Circle().fill(k == indice ? Tono.enlace : Tono.linea).frame(width: 6, height: 6) } }.frame(maxWidth: .infinity) }
            } else if !p.facebook.enlace.isEmpty, red == .facebook {
                VStack(alignment: .leading, spacing: 4) { Text(URL(string: p.facebook.enlace)?.host() ?? p.facebook.enlace).font(Letra.mono(13)).foregroundStyle(Tono.suave); Text("Facebook toma el título y la imagen de la página.").font(Letra.std(14)).foregroundStyle(Tono.tinta) }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Tono.toque, in: RoundedRectangle(cornerRadius: 4))
            }
            if red == .instagram, !t.isEmpty { textoVivo("\(usuario) \(t)", largo) }
            let c = red == .instagram ? p.instagram.primerComentario : (red == .facebook ? p.facebook.primerComentario : "")
            if !c.isEmpty { (Text(usuario).font(Letra.std(13, 650)) + Text(" \(c)").font(Letra.std(13))).foregroundStyle(Tono.suave) }
        }
    }
    private func textoVivo(_ t: String, _ largo: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(colorear(t)).font(Letra.std(14)).lineSpacing(3).foregroundStyle(Tono.tinta).lineLimit(largo && !todo ? 3 : nil).fixedSize(horizontal: false, vertical: true)
            if largo { Button(todo ? "Ver menos" : "Ver más") { todo.toggle() }.buttonStyle(EstiloTexto(color: Tono.suave)) }
        }
    }
    private func colorear(_ t: String) -> AttributedString {
        var a = AttributedString(t)
        for x in Set(Reglas.hashtags(t) + Reglas.menciones(t)) { var r = a.startIndex..<a.endIndex; while let f = a[r].range(of: x) { a[f].foregroundColor = Tono.enlace; r = f.upperBound..<a.endIndex } }
        if red == .instagram, t.hasPrefix(usuario), let f = a.range(of: usuario) { a[f].font = Letra.std(14, 650) }
        return a
    }
}
