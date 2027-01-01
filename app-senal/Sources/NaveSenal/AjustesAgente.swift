import SwiftUI
import NaveCore

/// La IA que propone y envía respuestas en WhatsApp, Facebook e Instagram. Se guarda en la nube y vale para todos los que usan NAVE Señal.
struct AgenteAjustes: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        let b = mesa.central.buzon
        Bloque(titulo: "Respuestas con IA", detalle: "La IA lee los mensajes nuevos de WhatsApp, Facebook e Instagram. En conversaciones nuevas, y en las que le devuelvas, contesta sola lo que esté en Automático. En las demás propone una respuesta y tú decides si la usas, la cambias o la descartas.") {
            if let a = b.agente {
                let todas = AgenteRespuestas.tipos.allSatisfy { a.modo($0.comando) != .apagado }
                Interruptor(titulo: "Usar la IA en los mensajes", detalle: "El texto de la conversación en curso, de las últimas 24 horas como máximo, se envía a OpenAI sin el nombre del contacto, teléfonos ni correos. Al apagarla, tampoco sale nada en automático.", si: Binding(get: { a.encendido }, set: encender))
                if a.encendido, let si = b.iaActiva { Text(si ? "Está contestando sola en conversaciones nuevas y en las que le devuelves." : "En este momento no contesta sola: solo sugiere.").font(Letra.std(15)).foregroundStyle(Tono.tinta) }
                // Encender el resto no toca lo que ya está en Automático.
                Button(todas ? "Apagar las \(AgenteRespuestas.tipos.count) respuestas" : "Sugerir las que están apagadas") { let l = AgenteRespuestas.tipos.filter { todas || a.modo($0.comando) == .apagado }; Task { await b.cambiarAgente(modos: Dictionary(uniqueKeysWithValues: l.map { ($0.comando, todas ? .apagado : .sugerir) })) } }.buttonStyle(.texto)
            } else if !mesa.central.nubeActiva || mesa.central.datos.whatsapp.isEmpty {
                HStack(spacing: 16) { Text("Primero activa WhatsApp.").font(Letra.std(15)).foregroundStyle(Tono.tinta); Button("Ir a Mensajes") { mesa.ajustes = .mensajes }.buttonStyle(.texto) }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 16) {
                    Text(b.problemaAgente ?? "Consultando la nube.").font(Letra.std(15)).foregroundStyle(b.problemaAgente == nil ? Tono.suave : Tono.alerta).fixedSize(horizontal: false, vertical: true)
                    if b.problemaAgente != nil { Button("Volver a intentar") { Task { await b.revisarAgente() } }.buttonStyle(.texto) }
                }
            }
        }.task { if !mesa.demo, mesa.central.nubeActiva { await b.revisarAgente() } }
        if let a = b.agente {
            let fijas = AgenteRespuestas.tipos.filter { !$0.soloPersona }, compromiso = AgenteRespuestas.tipos.filter(\.soloPersona)
            Bloque(titulo: "Información fija", detalle: "En Automático la IA la envía sin que nadie la revise. Solo pasa si la conversación es nueva y nadie de NAVE ha respondido, o si se la devolviste. Hay un límite por hora.") {
                tabla(fijas, a)
            }
            Bloque(titulo: "Siempre las envía una persona", detalle: "Comprometen disponibilidad, dinero o una reserva. Se pueden sugerir, pero nunca salen solas.") { tabla(compromiso, a) }
            Bloque(titulo: "De dónde salen los textos") {
                Text("Son las respuestas aprobadas que están en la nube. Si editas una en la Biblioteca, la sugerida no cambia. Cuando ninguna encaja, la IA puede proponer un borrador propio y la conversación lo avisa.").font(Letra.std(15)).lineSpacing(3).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func encender(_ si: Bool) {
        let b = mesa.central.buzon
        guard si else { Task { await b.cambiarAgente(encendido: false) }; return }
        let solas = b.agente?.modos.values.contains(.automatico) == true
        mesa.confirmar = .init(titulo: "¿Encender la IA en WhatsApp, Facebook e Instagram?", detalle: "El texto de la conversación en curso, de las últimas 24 horas como máximo, se enviará a OpenAI, sin el nombre del contacto, teléfonos ni correos. \(solas ? "Lo que está en Automático saldrá solo en conversaciones nuevas y en las que le devuelvas." : "Nada se responde solo: no hay respuestas en Automático.")", boton: "Encender") { Task { await b.cambiarAgente(encendido: true) } }
    }
    private func poner(_ m: AgenteRespuestas.Modo, _ t: AgenteRespuestas.Tipo) {
        let b = mesa.central.buzon
        guard m == .automatico, b.agente?.modo(t.comando) != .automatico else { Task { await b.cambiarAgente(modos: [t.comando: m]) }; return }
        mesa.confirmar = .init(titulo: "¿Enviar sola «\(t.titulo)»?", detalle: "La IA la enviará en conversaciones nuevas sin que nadie la revise. Puedes volver a Sugerir cuando quieras.", boton: "Activar") { Task { await b.cambiarAgente(modos: [t.comando: .automatico]) } }
    }
    private func tabla(_ l: [AgenteRespuestas.Tipo], _ a: AgenteRespuestas) -> some View {
        VStack(spacing: 0) {
            Raya()
            ForEach(l) { t in
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) { Text(t.titulo).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text(t.comando).font(Letra.mono(13)).foregroundStyle(Tono.suave) }
                    Spacer(minLength: 12)
                    Segmentos(opciones: t.modos.map { ($0, $0.nombre) }, valor: Binding(get: { a.modo(t.comando) }, set: { m in poner(m, t) })).accessibilityElement(children: .contain).accessibilityLabel(t.titulo)
                }.padding(.vertical, 12)
                Raya()
            }
        }
    }
}
