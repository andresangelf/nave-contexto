import SwiftUI
import NaveCore
import UniformTypeIdentifiers

/// Los tres canales en una sola bandeja: a la izquierda las conversaciones, a la derecha la elegida.
struct MensajesVista: View {
    @Environment(Mesa.self) var mesa
    @Environment(\.controlActiveState) var foco
    var body: some View {
        let b = mesa.central.buzon, canales = b.canales(mesa.marca)
        Group {
            if canales.isEmpty, b.de(mesa.marca).isEmpty {
                Vacio(titulo: "Conecta \(mesa.marca.nombre)", detalle: "Aquí llegan los mensajes de Facebook, Instagram y WhatsApp, y desde aquí se responden.", boton: "Ir a Cuentas") { mesa.ajustes = .cuentas; mesa.seccion = .ajustes }
            } else {
                HStack(spacing: 0) {
                    ListaMensajes(canales: canales).frame(width: 424)
                    Rectangle().fill(Tono.linea).frame(width: 1)
                    if let c = b.conversacion(mesa.conversacion), c.marca == mesa.marca { Hilo(c: c).id(c.id) }
                    else { Vacio(titulo: "Elige una conversación", detalle: b.sinLeer(mesa.marca) == 0 ? "No hay nada sin leer." : "Tienes \(b.sinLeer(mesa.marca)) sin leer.") }
                }
            }
        }
        .onChange(of: foco, initial: true) { _, f in atender(f != .inactive) }
        .onChange(of: mesa.conversacion) { _, _ in atender(b.atento) }
        .onDisappear { b.atento = false; b.abierta = nil }
        .task { guard !mesa.demo else { return }; while !Task.isCancelled { if b.atento { await b.latido() }; try? await Task.sleep(for: .seconds(5)) } }
    }
    /// Solo cuenta como leído lo que está a la vista con la ventana al frente.
    private func atender(_ si: Bool) { let b = mesa.central.buzon; b.atento = si; b.abierta = si ? mesa.conversacion : nil; if si, let i = mesa.conversacion, (b.conversacion(i)?.sinLeer ?? 0) > 0 { b.marcarLeida(i) } }
}

extension String { /// Termina en punto sin duplicarlo después de «p. m.».
    var conPunto: String { hasSuffix(".") ? self : self + "." } }

// MARK: - Lista

private struct ListaMensajes: View {
    @Environment(Mesa.self) var mesa
    var canales: [Canal]
    var body: some View {
        @Bindable var mesa = mesa
        let b = mesa.central.buzon, todas = b.de(mesa.marca), cs = todas.filter(cabe)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Mensajes").font(Letra.std(38, 700)).foregroundStyle(Tono.tinta).accessibilityAddTraits(.isHeader)
                        TimelineView(.periodic(from: .now, by: 30)) { _ in Text(situacion).font(Letra.std(15)).foregroundStyle(Tono.suave) }
                    }
                    Spacer(minLength: 0)
                    if !canales.isEmpty {
                        Button(b.sincronizando ? "Sincronizando" : "Sincronizar") { Task { await b.sincronizar() } }.buttonStyle(.secundario).disabled(b.sincronizando).fixedSize().padding(.top, 5)
                            .keyboardShortcut("r", modifiers: .command).help("Trae lo nuevo de WhatsApp, Facebook e Instagram en este momento. ⌘R")
                    }
                }
                Segmentos(opciones: [(nil, "Todos")] + Canal.allCases.map { (Optional($0), $0.nombre) }, valor: $mesa.canal)
                HStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.system(size: 13)).foregroundStyle(Tono.suave)
                        TextField("", text: $mesa.buscaMensajes, prompt: Text("Buscar").foregroundStyle(Tono.suave)).textFieldStyle(.plain).font(Letra.std(15)).foregroundStyle(Tono.tinta).accessibilityLabel("Buscar en los mensajes")
                    }.padding(.horizontal, 12).frame(height: 36).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1))
                    MenuPildora(titulo: mesa.cuales.rawValue) { ForEach(Mesa.Cuales.allCases, id: \.self) { x in Button(x.rawValue) { mesa.cuales = x } } }
                }
            }.padding(.leading, 32).padding(.trailing, 20).padding(.top, 26).padding(.bottom, 16)
            if let x = b.cortes[mesa.marca] {
                VStack(alignment: .leading, spacing: 8) {
                    Text("WhatsApp está desconectado").font(Letra.std(16, 600)).foregroundStyle(Tono.alerta)
                    Text("Meta cortó la conexión\(x.desde.map { " \(Self.momento($0, mesa.central.ahora()))" } ?? "")".conPunto + " Los mensajes nuevos están solo en el celular. Responde desde ahí mientras lo reconectas.").font(Letra.std(14)).foregroundStyle(Tono.tinta).fixedSize(horizontal: false, vertical: true)
                    Button("Cómo reconectarlo") { mesa.ajustes = .mensajes; mesa.seccion = .ajustes }.buttonStyle(.texto)
                }.padding(.leading, 32).padding(.trailing, 20).padding(.bottom, 16)
            }
            ForEach(Canal.allCases.filter { b.problemas[$0] != nil }) { k in
                Text("\(k.nombre) no se está leyendo. \(b.problemas[k]!)").font(Letra.std(14)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true).padding(.leading, 32).padding(.trailing, 20).padding(.bottom, 12)
            }
            Raya()
            if cs.isEmpty, mesa.canal == .instagram, mesa.buscaMensajes.isEmpty, let w = b.motivoInstagram(mesa.marca) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Instagram llega vacío").font(Letra.std(17, 600)).foregroundStyle(Tono.tinta)
                    Text(w).font(Letra.std(15)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
                    if b.instagramVacio[mesa.marca] != .some(true) { Button("Abrir el Centro de seguridad de Meta") { NSWorkspace.shared.open(URL(string: "https://business.facebook.com/settings/security")!) }.buttonStyle(.texto) }
                }.padding(.leading, 32).padding(.trailing, 20).padding(.top, 22); Spacer()
            } else if cs.isEmpty {
                Text(vacio(todas.isEmpty)).font(Letra.std(15)).foregroundStyle(Tono.suave).padding(.leading, 32).padding(.trailing, 20).padding(.top, 22).fixedSize(horizontal: false, vertical: true); Spacer()
            } else {
                ScrollView { LazyVStack(spacing: 0) { ForEach(cs) { c in fila(c); Raya().padding(.leading, 32) } } }
            }
            if mesa.canal == nil, b.motivoInstagram(mesa.marca) != nil {
                Raya()
                HStack { Text("Instagram llega vacío desde Meta.").font(Letra.std(14)).foregroundStyle(Tono.suave); Spacer(); Button("Ver por qué") { mesa.canal = .instagram }.buttonStyle(.texto) }.padding(.leading, 32).padding(.trailing, 20).frame(height: 52)
            }
            if !canales.contains(.whatsapp), mesa.canal == nil || mesa.canal == .whatsapp, mesa.marca == .cafe {
                Raya()
                HStack { Text("WhatsApp aún no está activo.").font(Letra.std(14)).foregroundStyle(Tono.suave); Spacer(); Button("Activar") { mesa.ajustes = .mensajes; mesa.seccion = .ajustes }.buttonStyle(.texto) }.padding(.leading, 32).padding(.trailing, 20).frame(height: 52)
            }
        }
    }
    private func fila(_ c: Conversacion) -> some View {
        let b = mesa.central.buzon, si = mesa.conversacion == c.id, n = c.sinLeer, u = c.ultimo, e = Etiqueta.de(c, b, mesa.central.ahora()), r = b.atencion(c)?.reserva.flatMap { $0.hecha && ($0.fin ?? $0.inicio) > mesa.central.ahora() ? $0 : nil }
        return Button { mesa.conversacion = c.id } label: {
            HStack(alignment: .top, spacing: 14) {
                GlifoCanal(canal: c.canal, lado: 19).padding(.top, 2)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(c.nombre).font(Letra.std(16, n > 0 ? 700 : 550)).foregroundStyle(Tono.tinta).lineLimit(1)
                        Spacer(minLength: 6)
                        Text(Self.cuando(c.actualizada, mesa.central.ahora())).font(Letra.mono(13)).foregroundStyle(Tono.suave).lineLimit(1).fixedSize()
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text((u.map { b.esDeIA($0, c) } == true ? "IA: " : (u?.mio == true ? "NAVE: " : "")) + (u?.resumen(c.canal) ?? "")).font(Letra.std(14, n > 0 ? 550 : 400)).foregroundStyle(n > 0 ? Tono.tinta : Tono.suave).lineLimit(2).multilineTextAlignment(.leading)
                        Spacer(minLength: 6)
                        if u?.estado == .fallido { Text("No salió").font(Letra.mono(13, "SemiBold")).foregroundStyle(Tono.alerta).fixedSize() }
                        else if n > 0 { Text("\(n)").font(Letra.mono(14, "Bold")).foregroundStyle(Tono.alerta) }
                    }
                    if e != nil || r != nil { HStack(spacing: 18) { if let e { e }; if r != nil { Etiqueta(.reserva, "Reserva hecha") } }.padding(.top, 3) }
                }
            }.padding(.leading, 32).padding(.trailing, 20).padding(.vertical, 14).background(si ? Tono.toque : .clear)
                .overlay(alignment: .leading) { Rectangle().fill(si ? Tono.ignicion : .clear).frame(width: 3) }.tocable()
        }.buttonStyle(.plain).accessibilityLabel("\(c.nombre), \(c.canal.nombre)\(n > 0 ? ", \(n) sin leer" : "")\(e.map { ", " + $0.texto.lowercased() } ?? "")\(r != nil ? ", reserva hecha" : "")").accessibilityAddTraits(si ? .isSelected : [])
            .contextMenu {
                Button(n > 0 ? "Marcar como leída" : "Marcar sin leer") { n > 0 ? mesa.central.buzon.marcarLeida(c.id) : mesa.central.buzon.marcarSinLeer(c.id) }
                Button(c.archivada ? "Sacar del archivo" : "Archivar") { mesa.archivar(c) }
            }
    }
    static func momento(_ d: Date, _ hoy: Date) -> String { (Calendar.nave.isDate(d, inSameDayAs: hoy) ? "" : "el \(Formato.con("d 'de' MMMM", d)) ") + "a las \(Formato.hora(d))" }
    private func cabe(_ c: Conversacion) -> Bool {
        guard mesa.canal == nil || c.canal == mesa.canal else { return false }
        if !mesa.buscaMensajes.isEmpty { let q = mesa.buscaMensajes; return c.nombre.localizedStandardContains(q) || (c.usuario ?? "").localizedStandardContains(q) || c.mensajes.contains { $0.texto.localizedStandardContains(q) } }
        switch mesa.cuales {
        case .todas: return !c.archivada
        case .sinLeer: return !c.archivada && c.sinLeer > 0
        case .sinResponder:
            // La IA pudo despedirse al pasarla a una persona: sigue faltando que alguien responda.
            if case .escalada = mesa.central.buzon.turno(c) { return !c.archivada }
            return !c.archivada && c.sinResponder
        case .archivadas: return c.archivada
        }
    }
    private func vacio(_ ninguna: Bool) -> String {
        if !mesa.buscaMensajes.isEmpty { return "Nada coincide con «\(mesa.buscaMensajes)»." }
        if ninguna { return mesa.central.buzon.trayendo ? "Trayendo las conversaciones." : "Todavía no hay conversaciones." }
        return ["Todas": "No hay conversaciones aquí.", "Sin leer": "No hay nada sin leer.", "Sin responder": "Todo está respondido.", "Archivadas": "No hay conversaciones archivadas."][mesa.cuales.rawValue]!
    }
    private var situacion: String {
        let b = mesa.central.buzon, n = b.sinLeer(mesa.marca), a = n == 0 ? "Nada sin leer" : (n == 1 ? "Una sin leer" : "\(n) sin leer")
        guard let r = b.revisado.values.max() else { return a + "." }
        let m = Int(mesa.central.ahora().timeIntervalSince(r) / 60)
        return a + (m < 1 ? ". Al día." : ". Revisado hace \(m) min.")
    }
    static func cuando(_ d: Date, _ ahora: Date) -> String {
        let c = Calendar.nave
        if c.isDate(d, inSameDayAs: ahora) { return Formato.hora(d) }
        if c.isDate(d, inSameDayAs: ahora.mas(-1)) { return "Ayer" }
        return Formato.con(ahora.timeIntervalSince(d) < 6 * 86400 ? "EEEE" : "d MMM", d).replacingOccurrences(of: ".", with: "").capitalizado
    }
}

// MARK: - Quién la lleva

/// El estado de una conversación en pocas palabras. El punto acompaña al texto: se entiende sin distinguir colores.
private struct Etiqueta: View {
    enum Clase { case persona, sugerida, responde, falta, ia, reserva, alDia }
    var clase: Clase, texto: String, tamano: CGFloat = 13
    init(_ c: Clase, _ t: String, tamano: CGFloat = 13) { clase = c; texto = t; self.tamano = tamano }
    var body: some View {
        HStack(spacing: 7) {
            // Encima de un hueco fijo, para que el símbolo no mueva el renglón.
            Color.clear.frame(width: 10, height: 8).overlay {
                switch clase {
                case .reserva: Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(Self.ia)
                case .responde: Circle().strokeBorder(Self.ia, lineWidth: 1.5).frame(width: 8, height: 8)
                default: Circle().fill(color).frame(width: 8, height: 8)
                }
            }.accessibilityHidden(true)
            Text(texto).font(Letra.std(tamano, 600)).foregroundStyle(clase == .persona ? Tono.alerta : Tono.tinta).lineLimit(1).fixedSize()
        }
    }
    private var color: Color { switch clase { case .persona: Tono.ignicion; case .sugerida, .falta: Tono.ambar; case .alDia: Tono.acero; default: Self.ia } }
    private static let ia = Color.par(Tono.petroleo, Tono.niebla)
    /// Lo que se ve en la lista. No lleva etiqueta lo que está al día con una persona, ni lo que Meta ya no deja contestar.
    @MainActor static func de(_ c: Conversacion, _ b: Buzon, _ ahora: Date) -> Etiqueta? {
        switch b.turno(c) {
        case .escalada: Etiqueta(.persona, "Necesita una persona")
        case .respondiendo: Etiqueta(.responde, "La IA está respondiendo")
        case .pendiente: c.ventana(ahora) == .cerrada ? nil : b.sugerencia(c)?.paraPersona == false ? Etiqueta(.sugerida, "Falta responder, hay sugerencia") : Etiqueta(.falta, "Falta responder")
        case .ia: Etiqueta(.ia, "La lleva la IA")
        case .persona: nil
        }
    }
}

/// Dentro de la conversación: quién la lleva, qué falta y la reserva si ya se hizo.
private struct QuienLleva: View {
    @Environment(Mesa.self) var mesa
    var c: Conversacion
    var body: some View {
        let x = lectura, r = mesa.central.buzon.atencion(c)?.reserva
        if x != nil || r != nil {
            // La franja mide lo mismo con el botón y sin él, para que los mensajes no salten.
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    if let x { linea(x.0, x.1) }
                    if let r { linea(Etiqueta(r.hecha ? .reserva : .alDia, r.hecha ? "Reserva hecha" : "Reserva cancelada", tamano: 14), Self.cuando(r)) }
                }.frame(maxWidth: .infinity, alignment: .leading)
                if mesa.central.buzon.puedeDevolver(c) {
                    let ocupado = mesa.central.buzon.devolviendo.contains(c.id)
                    Button(ocupado ? "Devolviendo" : "Devolver a la IA") { Task { await mesa.central.buzon.devolverIA(c) } }.buttonStyle(.secundario).disabled(ocupado).fixedSize()
                        .help("La IA contesta sola desde el próximo mensaje de esta persona.")
                }
            }.frame(maxWidth: .infinity, minHeight: mesa.central.buzon.sabeDevolver.contains(c.canal) ? 38 : nil, alignment: .leading).padding(.horizontal, 32).padding(.vertical, 12).background(Tono.toque)
            Raya()
        }
    }
    private func linea(_ e: Etiqueta, _ t: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) { e; Text(t).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }.accessibilityElement(children: .combine)
    }
    private var lectura: (Etiqueta, String)? {
        let b = mesa.central.buzon, a = b.atencion(c), h = mesa.central.ahora(), activa = b.iaActiva == true
        let sola = "Si respondes tú, deja de contestar sola aquí."
        switch b.turno(c) {
        case let .escalada(d, razon): return (Etiqueta(.persona, "Necesita una persona", tamano: 14), "La IA dejó de contestar \(ListaMensajes.momento(d, h))".conPunto + (razon.isEmpty ? "" : " \(razon)".conPunto))
        case .respondiendo: return (Etiqueta(.responde, "La IA está respondiendo", tamano: 14), sola)
        case .ia: return (Etiqueta(.ia, "La lleva la IA", tamano: 14), a?.devuelta.map { d in (c.ultimoDelCliente ?? .distantPast) <= d } == true ? "Contesta desde el próximo mensaje. " + sola : sola)
        case .pendiente:
            let u = "Escribió \(ListaMensajes.momento(c.ultimoDelCliente ?? h, h))".conPunto
            if c.ventana(h) == .cerrada { return (Etiqueta(.alDia, "Quedó sin responder", tamano: 14), u) }
            return (Etiqueta(.falta, "Falta responder", tamano: 14), a == nil || !activa ? u : u + (a?.ia != true ? " La lleva una persona: la IA solo sugiere." : a?.devuelta.map { d in (c.ultimoDelCliente ?? h) <= d } == true ? " La IA contesta desde el próximo. Si respondes tú, la conversación vuelve a ser tuya." : " La IA no contestó este mensaje."))
        case .persona:
            guard let a else { return nil }
            let t = !activa ? "La IA no está contestando sola en este momento." : (a.motivo == .excluida ? "La IA no contesta en esta conversación." : (a.motivo == .anterior ? "Empezó antes de las respuestas automáticas, así que la IA solo sugiere." : "Alguien de NAVE ya respondió aquí, así que la IA solo sugiere."))
            return (Etiqueta(.alDia, "La lleva una persona", tamano: 14), t)
        }
    }
    static func cuando(_ r: Atencion.Reserva) -> String {
        let f = r.fin.map { Calendar.nave.isDate($0, inSameDayAs: r.inicio) ? ", de \(Formato.hora(r.inicio)) a \(Formato.hora($0))" : ", \(Formato.hora(r.inicio))" } ?? ", \(Formato.hora(r.inicio))"
        return ([r.sala, Formato.con("EEEE d 'de' MMMM", r.inicio)].compactMap { $0 }.joined(separator: ", ") + f).conPunto
    }
}

// MARK: - Conversación

private struct Hilo: View {
    @Environment(Mesa.self) var mesa
    var c: Conversacion
    var body: some View {
        let b = mesa.central.buzon
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(c.nombre).font(Letra.std(23, 700)).foregroundStyle(Tono.tinta).lineLimit(1).textSelection(.enabled)
                    HStack(spacing: 8) { GlifoCanal(canal: c.canal, lado: 14, color: Tono.suave); Text([c.canal.nombre, c.usuario == c.nombre ? nil : c.usuario].compactMap { $0 }.joined(separator: ", ")).font(Letra.std(14)).foregroundStyle(Tono.suave).textSelection(.enabled) }
                }
                Spacer(minLength: 12)
                Button(c.archivada ? "Sacar del archivo" : "Archivar") { mesa.archivar(c) }.buttonStyle(.secundario)
                MenuPildora(titulo: "Más") {
                    Button("Marcar sin leer") { b.marcarSinLeer(c.id); mesa.conversacion = nil }
                    if let u = c.usuario { Button(c.canal == .whatsapp ? "Copiar el teléfono" : "Copiar el usuario") { Sistema.copiar(u); mesa.central.decir("Copiado.") } }
                    Divider()
                    Button("Borrar la conversación…", role: .destructive) { mesa.confirmarBorrar(c) }
                }
            }.padding(.horizontal, 32).frame(height: 88)
            Raya()
            QuienLleva(c: c)
            ScrollViewReader { s in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(c.mensajes.enumerated()), id: \.element.id) { i, m in
                            let antes = i > 0 ? c.mensajes[i - 1] : nil, sigue = i + 1 < c.mensajes.count ? c.mensajes[i + 1] : nil
                            let otroDia = antes.map { !Calendar.nave.isDate($0.fecha, inSameDayAs: m.fecha) } ?? true
                            if otroDia { Text(dia(m.fecha)).font(Letra.mono(13)).foregroundStyle(Tono.suave).padding(.top, i == 0 ? 0 : 26).padding(.bottom, 16) }
                            Globo(m: m, c: c, pie: !junto(m, sigue)).padding(.top, otroDia ? 0 : (junto(antes, m) ? 4 : 14))
                        }
                        Color.clear.frame(height: 1).id("fin")
                    }.padding(.horizontal, 32).padding(.vertical, 24)
                }.defaultScrollAnchor(.bottom)
                    .onChange(of: c.mensajes.last?.id) { _, _ in withAnimation(.easeOut(duration: 0.2)) { s.scrollTo("fin", anchor: .bottom) } }
            }
            Raya()
            Respuesta(c: c).id(c.id)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear { if b.atento || mesa.demo { b.marcarLeida(c.id) } }
    }
    /// Mensajes seguidos de la misma persona comparten la hora.
    private func junto(_ a: Mensaje?, _ b: Mensaje?) -> Bool { guard let a, let b else { return false }; return a.autor == b.autor && a.estado != .fallido && b.fecha.timeIntervalSince(a.fecha) < 300 && Calendar.nave.isDate(a.fecha, inSameDayAs: b.fecha) }
    private func dia(_ d: Date) -> String {
        let h = mesa.central.ahora()
        return Calendar.nave.isDate(d, inSameDayAs: h) ? "Hoy" : (Calendar.nave.isDate(d, inSameDayAs: h.mas(-1)) ? "Ayer" : Formato.con("EEEE d 'de' MMMM", d).capitalizado)
    }
}

private struct Globo: View {
    @Environment(Mesa.self) var mesa
    var m: Mensaje, c: Conversacion, pie: Bool
    var body: some View {
        let mio = m.mio, falla = m.estado == .fallido
        VStack(alignment: mio ? .trailing : .leading, spacing: 6) {
            ForEach(Array(m.adjuntos.enumerated()), id: \.offset) { _, a in AdjuntoVista(a: a, marca: c.marca, canal: c.canal, mio: mio) }
            if !m.texto.isEmpty || m.adjuntos.isEmpty {
                Text(m.texto.isEmpty ? AttributedString("Mensaje sin texto") : (c.canal == .whatsapp ? FormatoWhatsApp.vista(m.texto) : AttributedString(m.texto))).font(Letra.std(15)).lineSpacing(3).foregroundStyle(mio ? Tono.crema : Tono.tinta).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 15).padding(.vertical, 10).background(mio ? Self.nuestro.opacity(falla ? 0.55 : 1) : Self.suyo, in: RoundedRectangle(cornerRadius: 6))
            }
            if falla {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("No salió. \(m.error ?? "")").font(Letra.std(14)).foregroundStyle(Tono.alerta).multilineTextAlignment(.trailing).fixedSize(horizontal: false, vertical: true)
                    Button("Volver a escribir") { let b = mesa.central.buzon; b.devolver(c.id, m.texto, m.adjuntos.compactMap(\.local)); b.descartar(m.id, de: c.id) }.buttonStyle(.texto)
                    Button("Quitar") { mesa.central.buzon.descartar(m.id, de: c.id) }.buttonStyle(EstiloTexto(color: Tono.suave))
                }
            } else if pie { Text(detalle).font(Letra.std(13)).foregroundStyle(Tono.suave) }
        }.frame(maxWidth: 560, alignment: mio ? .trailing : .leading).frame(maxWidth: .infinity, alignment: mio ? .trailing : .leading).accessibilityElement(children: .contain)
    }
    static let nuestro = Color.par(Tono.espacio, Tono.petroleo), suyo = Color.par(Tono.niebla.opacity(0.62), Tono.espacio)
    private var detalle: String {
        let quien = mesa.central.buzon.esDeIA(m, c) ? "La envió la IA" : m.autor == .telefono ? "Desde el celular" : (m.autor == .otro ? "Fuera de esta app" : nil)
        return [quien, Formato.hora(m.fecha), m.autor == .app ? m.estado?.nombre : nil].compactMap { $0 }.joined(separator: ", ")
    }
}

// MARK: - Archivos recibidos

private struct AdjuntoVista: View {
    @Environment(Mesa.self) var mesa
    var a: Adjunto, marca: Marca, canal: Canal, mio: Bool
    @State private var imagen: NSImage?
    @State private var ocupado = false
    @State private var fallo = false
    nonisolated(unsafe) private static let guardadas = NSCache<NSString, NSImage>()
    private var clave: NSString { (a.referencia ?? a.url ?? "") as NSString }
    var body: some View {
        Group {
            if a.clase == .imagen, !fallo {
                Button(action: abrir) {
                    if let imagen { Image(nsImage: imagen).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 6)).frame(maxWidth: 300, maxHeight: 320, alignment: mio ? .trailing : .leading) }
                    else { RoundedRectangle(cornerRadius: 6).fill(Tono.toque).frame(width: 220, height: 160).overlay { ProgressView().controlSize(.small) } }
                }.buttonStyle(.plain).tocable().accessibilityLabel("Foto. Abrir")
            } else {
                HStack(spacing: 12) {
                    Text(a.titulo(canal)).font(Letra.std(15, 500)).foregroundStyle(Tono.tinta).lineLimit(2)
                    if a.clase != .otro, a.url != nil || a.referencia != nil { Button(ocupado ? "Abriendo" : (a.clase == .archivo ? "Guardar" : "Abrir"), action: abrir).buttonStyle(.texto).disabled(ocupado) }
                }.padding(.horizontal, 15).padding(.vertical, 11).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.linea, lineWidth: 1))
            }
        }.task(id: clave) {
            guard a.clase == .imagen, imagen == nil else { return }
            if let i = Self.guardadas.object(forKey: clave) { imagen = i; return }
            guard !mesa.demo || a.local != nil else { fallo = true; return }
            if let d = try? await mesa.central.buzon.adjunto(a, marca: marca), let i = NSImage(data: d) { Self.guardadas.setObject(i, forKey: clave); imagen = i } else { fallo = true }
        }
    }
    private func abrir() {
        // Una ubicación, una historia o algo compartido es un enlace. Solo se abren direcciones web seguras.
        if [.ubicacion, .historia, .compartido].contains(a.clase) { if let u = a.url.flatMap(URL.init), u.scheme == "https" { NSWorkspace.shared.open(u) }; return }
        ocupado = true
        Task {
            defer { ocupado = false }
            do {
                let d = try await mesa.central.buzon.adjunto(a, marca: marca)
                // Un documento de un cliente nunca se abre solo: se guarda donde tú elijas y macOS lo revisa al abrirlo.
                if a.clase == .archivo {
                    let p = NSSavePanel(); p.nameFieldStringValue = (a.nombre ?? "Archivo recibido").replacingOccurrences(of: "/", with: "-")
                    guard p.runModal() == .OK, let u = p.url else { return }
                    try d.write(to: u); Self.cuarentena(u); mesa.central.decir("Se guardó el archivo."); return
                }
                let u = Sistema.temporales.appendingPathComponent(UUID().uuidString).appendingPathExtension(a.clase == .imagen ? Self.tipo(d) : (a.clase == .video ? "mp4" : (d.starts(with: Data("OggS".utf8)) ? "ogg" : "m4a")))
                try FileManager.default.createDirectory(at: Sistema.temporales, withIntermediateDirectories: true); try d.write(to: u); Self.cuarentena(u)
                if !NSWorkspace.shared.open(u) { mesa.central.decir("Esta Mac no tiene con qué abrir este archivo.", error: true) }
            } catch { mesa.central.decir(ErrorNave.de(error).mensaje, error: true) }
        }
    }
    private static func tipo(_ d: Data) -> String { d.starts(with: [0x89, 0x50]) ? "png" : (d.starts(with: [0x52, 0x49]) ? "webp" : "jpg") }
    private static func cuarentena(_ u: URL) { var u = u, v = URLResourceValues(); v.quarantineProperties = [kLSQuarantineAgentNameKey as String: "NAVE Señal", kLSQuarantineTypeKey as String: kLSQuarantineTypeInstantMessageAttachment as String]; try? u.setResourceValues(v) }
}

// MARK: - Responder

private struct Respuesta: View {
    @Environment(Mesa.self) var mesa
    var c: Conversacion
    @State private var enviando = false
    @State private var preparando = false
    @State private var caja = CajaRespuesta()
    /// La franja de arriba ya dice que la IA la dejó para una persona.
    private var escalada: Bool { if case .escalada = mesa.central.buzon.turno(c) { true } else { false } }
    var body: some View {
        let b = mesa.central.buzon, v = c.ventana(mesa.central.ahora()), fotos = b.imagenes[c.id] ?? []
        let texto = Binding<String>(get: { b.borradores[c.id] ?? "" }, set: { b.borradores[c.id] = $0 })
        let largo = c.canal.largo(texto.wrappedValue), vacio = fotos.isEmpty && texto.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let faltan = Atajos.huecos(texto.wrappedValue).count
        VStack(alignment: .leading, spacing: 12) {
            aviso(v)
            if puede(v) {
                if let x = b.sugerencia(c), !(x.paraPersona && escalada) {
                    let t = Atajos.preparar(x.texto, para: c, ahora: mesa.central.ahora())
                    Propuesta(s: x, texto: t, usar: { b.tomar(x, en: c.id, texto: t); caja.agregar(t) }, descartar: { Task { await b.descartar(x) } })
                }
                VStack(alignment: .leading, spacing: 10) {
                    if !fotos.isEmpty || preparando { tira(fotos) }
                    CampoRespuesta(texto: texto, caja: caja, conFormato: c.canal == .whatsapp).frame(height: caja.alto)
                        .overlay(alignment: .topLeading) { if texto.wrappedValue.isEmpty { Text("Responder a \(c.nombre)").font(Letra.std(15)).foregroundStyle(Tono.suave).padding(.horizontal, 5).allowsHitTesting(false) } }
                    if c.canal == .whatsapp { BarraFormato(caja: caja).padding(.horizontal, -4) }
                }.padding(.horizontal, 10).padding(.vertical, 10).background(Tono.panel, in: RoundedRectangle(cornerRadius: 6)).overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(caja.conFoco ? Tono.ambar : Tono.linea, lineWidth: 1))
                    .overlay(alignment: .top) { Color.clear.frame(height: 0).overlay(alignment: .bottomLeading) { if caja.abierta { ListaAtajos(caja: caja).fixedSize(horizontal: false, vertical: true).padding(.bottom, 8) } } }
                HStack(spacing: 14) {
                    guardadas(texto)
                    Button("Adjuntar imagen") { agregar(mesa.elegirArchivos(soloImagen: true)) }.buttonStyle(EstiloPildora()).disabled(preparando)
                    if largo > c.canal.maximo * 8 / 10 { Text("\(largo) de \(c.canal.maximo)").font(Letra.mono(13)).foregroundStyle(largo > c.canal.maximo ? Tono.alerta : Tono.suave) }
                    Spacer(minLength: 0)
                    if faltan > 0 { Text(faltan == 1 ? "Falta 1 dato. Tab lo busca." : "Faltan \(faltan) datos. Tab pasa al siguiente.").font(Letra.std(13)).foregroundStyle(Tono.suave).lineLimit(1) }
                    else { Text("⌘ + Retorno").font(Letra.std(13)).foregroundStyle(Tono.suave).lineLimit(1) }
                    Button(enviando ? "Enviando" : "Enviar") { enviar(texto, fotos) }.buttonStyle(.primario).keyboardShortcut(.return, modifiers: .command).disabled(vacio || enviando || preparando || largo > c.canal.maximo)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 32).padding(.top, 16).padding(.bottom, 20)
            .onAppear {
                caja.proveer = { q in
                    guard let c = mesa.central.buzon.conversacion(c.id) else { return [] }
                    return q.signo == "/" ? Atajos.respuestas(textos, consulta: q.consulta, para: c, ahora: mesa.central.ahora()) : Atajos.filtrar(Atajos.datos(c, ahora: mesa.central.ahora()), q.consulta)
                }
                caja.recibir = agregar
            }
            .onDrop(of: [.fileURL], isTargeted: nil) { ps in Task { @MainActor in var u: [URL] = []; for p in ps { if let x = await p.direccion() { u.append(x) } }; agregar(u) }; return true }
    }
    private func tira(_ fotos: [URL]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(fotos, id: \.self) { u in
                    FotoAdjunta(u: u).overlay(alignment: .topTrailing) {
                        Button { mesa.central.buzon.imagenes[c.id]?.removeAll { $0 == u } } label: { Image(systemName: "xmark").font(.system(size: 10, weight: .bold)).foregroundStyle(Tono.crema).frame(width: 22, height: 22).background(Tono.espacio, in: RoundedRectangle(cornerRadius: 4)).tocable() }.buttonStyle(.plain).padding(4).accessibilityLabel("Quitar la foto")
                    }
                }
                if preparando { ProgressView().controlSize(.small).frame(width: 72, height: 72) }
            }
        }
    }
    private static let maximoFotos = 10
    private func agregar(_ u: [URL]) {
        let b = mesa.central.buzon, id = c.id, caben = Self.maximoFotos - (b.imagenes[id]?.count ?? 0), si = u.filter { Medios.extensionesImagen.contains($0.pathExtension.lowercased()) }
        guard !u.isEmpty else { return }
        guard !si.isEmpty else { mesa.central.decir("Aquí solo se pueden adjuntar imágenes.", error: true); return }
        if si.count > caben { mesa.central.decir("Caben hasta \(Self.maximoFotos) imágenes por respuesta.", error: true) }
        guard caben > 0 else { return }
        preparando = true; let carpeta = Sistema.temporales
        Task {
            for x in si.prefix(caben) {
                do { let f = try await Task.detached { try Buzon.prepararFoto(x, en: carpeta) }.value; b.imagenes[id, default: []].append(f) } catch { mesa.central.decir(ErrorNave.de(error).mensaje, error: true) }
            }
            preparando = false; caja.enfocar()
        }
    }
    private func puede(_ v: Ventana) -> Bool { switch v { case .abierta, .persona: true; default: false } }
    @ViewBuilder private func aviso(_ v: Ventana) -> some View {
        if let u = mesa.central.buzon.respondieronHacePoco(c), puede(v) {
            let m = max(1, Int(mesa.central.ahora().timeIntervalSince(u.fecha) / 60))
            Text(u.autor == .telefono ? "Alguien respondió desde el celular hace \(m) min." : "Houston u otra persona respondió fuera de esta app hace \(m) min.").font(Letra.std(14, 550)).foregroundStyle(Tono.alerta)
        } else {
            Group {
                switch v {
                case .abierta(let h): Text("\(c.canal.nombre) permite responder hasta \(limite(h))".conPunto)
                case .persona(let h): Text("Pasaron 24 horas. Meta permite que una persona responda hasta \(limite(h))".conPunto)
                case .cerrada: Text(c.canal == .whatsapp ? "Pasaron más de 24 horas y WhatsApp ya no permite responder desde aquí. Desde el celular de NAVE sí puedes escribirle." : "Pasaron más de 7 días y \(c.canal.nombre) ya no permite responder. Se abre de nuevo si \(c.nombre) vuelve a escribir.")
                case .sinMensajes: Text("Se puede responder cuando \(c.nombre) escriba.")
                }
            }.font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
        }
    }
    private func limite(_ d: Date) -> String {
        let h = mesa.central.ahora(), hora = Formato.hora(d), a = hora.hasPrefix("1:") ? "la" : "las"
        if Calendar.nave.isDate(d, inSameDayAs: h) { return "hoy a \(a) \(hora)" }
        if Calendar.nave.isDate(d, inSameDayAs: h.mas(1)) { return "mañana a \(a) \(hora)" }
        return "el \(Formato.con("EEEE d", d)) a \(a) \(hora)"
    }
    private var textos: [TextoGuardado] {
        mesa.central.datos.textos.filter { ($0.clase == .respuesta || $0.clase == .texto) && ($0.marca == nil || $0.marca == c.marca) }.sorted { ($0.clase == .respuesta ? 0 : 1, $0.nombre) < ($1.clase == .respuesta ? 0 : 1, $1.nombre) }
    }
    private func guardadas(_ t: Binding<String>) -> some View {
        let l = textos
        return MenuPildora(titulo: "Respuestas guardadas") {
            ForEach(l) { x in Button(x.nombre) { caja.agregar(Atajos.preparar(x.contenido, para: c, ahora: mesa.central.ahora())) } }
            if l.isEmpty { Text("Aún no hay ninguna") }
            Divider()
            Button("Guardar lo escrito") { let s = t.wrappedValue; mesa.central.cambiar { $0.textos.append(.init(nombre: String(s.prefix(30)), contenido: s, clase: .respuesta, marca: c.marca)) }; mesa.central.decir("Quedó en Biblioteca, Textos.") }.disabled(t.wrappedValue.isEmpty)
            Button("Editar en la Biblioteca") { mesa.seccion = .biblioteca }
        }
    }
    private func enviar(_ t: Binding<String>, _ fotos: [URL]) {
        let s = t.wrappedValue, b = mesa.central.buzon, puesta = b.enCaja[c.id]; t.wrappedValue = ""; b.imagenes[c.id] = nil; enviando = true
        Task { _ = await b.responder(c.id, s, imagenes: fotos, sugerencia: puesta); enviando = false; caja.enfocar() }
    }
}

/// Lo que propone el agente. El borde punteado dice que todavía no se ha enviado.
private struct Propuesta: View {
    var s: Sugerencia, texto: String, usar: () -> Void, descartar: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(s.paraPersona ? "Sin respuesta sugerida" : "Respuesta sugerida").font(Letra.std(14, 650)).foregroundStyle(Tono.tinta)
                if !s.paraPersona {
                    if s.comando.isEmpty { Text("No viene de tus respuestas guardadas. Revísala bien.").font(Letra.std(13)).foregroundStyle(Tono.alerta) }
                    else { Text(s.comando).font(Letra.mono(13, "SemiBold")).foregroundStyle(Tono.enlace) }
                }
            }
            if s.paraPersona {
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    Text("El agente la dejó para una persona. \(s.razon)".conPunto).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0); Button("Descartar", action: descartar).buttonStyle(EstiloTexto(color: Tono.suave))
                }
            } else {
                Text(FormatoWhatsApp.vista(texto)).font(Letra.std(15)).lineSpacing(3).foregroundStyle(Tono.tinta).lineLimit(5).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 18) { Button("Usar", action: usar).buttonStyle(EstiloPildora()); Button("Descartar", action: descartar).buttonStyle(EstiloTexto(color: Tono.suave)); Text("Pasa a la caja para que la edites. No se envía.").font(Letra.std(13)).foregroundStyle(Tono.suave).lineLimit(1) }
            }
        }.padding(.horizontal, 15).padding(.vertical, 13).frame(maxWidth: .infinity, alignment: .leading)
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Tono.acero, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))).accessibilityElement(children: .contain).accessibilityLabel("Respuesta sugerida")
    }
}

private struct FotoAdjunta: View {
    var u: URL
    @State private var i: CGImage?
    var body: some View {
        Group { if let i { Image(decorative: i, scale: 1).resizable().scaledToFill() } else { Tono.toque } }.frame(width: 72, height: 72).clipShape(RoundedRectangle(cornerRadius: 4)).accessibilityLabel("Foto adjunta")
            .task(id: u) { let u = u; i = await Task.detached { Medios.imagen(u, maximo: 220) }.value }
    }
}

// MARK: - Glifo

struct GlifoCanal: View {
    var canal: Canal, lado: CGFloat = 16, color: Color = Tono.tinta
    var body: some View {
        if canal != .whatsapp { Glifo(red: canal == .facebook ? .facebook : .instagram, lado: lado, color: color) }
        else {
            Canvas { c, t in
                let s = t.width, g = s * 0.1
                var p = Path(); p.addArc(center: .init(x: s * 0.52, y: s * 0.48), radius: s * 0.41, startAngle: .degrees(152), endAngle: .degrees(118), clockwise: false)
                p.addLine(to: .init(x: s * 0.07, y: s * 0.93)); p.closeSubpath()
                c.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: g, lineJoin: .round))
                var f = Path(); f.move(to: .init(x: s * 0.385, y: s * 0.315)); f.addCurve(to: .init(x: s * 0.685, y: s * 0.615), control1: .init(x: s * 0.36, y: s * 0.49), control2: .init(x: s * 0.51, y: s * 0.64))
                c.stroke(f, with: .color(color), style: StrokeStyle(lineWidth: s * 0.115, lineCap: .round))
                for (x, y) in [(0.405, 0.35), (0.65, 0.595)] { c.fill(Path(ellipseIn: CGRect(x: s * (x - 0.082), y: s * (y - 0.082), width: s * 0.164, height: s * 0.164)), with: .color(color)) }
            }.frame(width: lado, height: lado).accessibilityLabel(canal.nombre)
        }
    }
}
