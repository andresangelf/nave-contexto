import SwiftUI
import NaveCore

/// El agente que propone respuestas en WhatsApp. Se guarda en la nube y vale para todos los que usan NAVE Señal.
struct AgenteAjustes: View {
    @Environment(Mesa.self) var mesa
    var body: some View {
        let b = mesa.central.buzon
        Bloque(titulo: "Respuestas sugeridas", detalle: "El agente lee los mensajes nuevos de WhatsApp y propone una respuesta dentro de la conversación. Tú decides si la usas, la cambias o la descartas. Nada se envía solo.") {
            if let a = b.agente {
                let todas = AgenteRespuestas.tipos.allSatisfy { a.modo($0.comando) != .apagado }
                Interruptor(titulo: "Proponer respuestas", detalle: "El texto de los mensajes nuevos se envía a OpenAI sin el nombre del contacto, teléfonos ni correos.", si: Binding(get: { a.encendido }, set: encender))
                Button(todas ? "Apagar las 14 respuestas" : "Sugerir las 14 respuestas") { let m: AgenteRespuestas.Modo = todas ? .apagado : .sugerir; Task { await b.cambiarAgente(modos: Dictionary(uniqueKeysWithValues: AgenteRespuestas.tipos.map { ($0.comando, m) })) } }.buttonStyle(.texto)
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
            Bloque(titulo: "Información fija", detalle: "El modo Automático está desactivado: falta confirmar los términos de WhatsApp.") {
                tabla(fijas, a)
            }
            Bloque(titulo: "Siempre las envía una persona", detalle: "Comprometen disponibilidad, dinero o una reserva. Se pueden sugerir, pero nunca saldrán solas.") { tabla(compromiso, a) }
            Bloque(titulo: "De dónde salen los textos") {
                Text("Son las respuestas aprobadas que están en la nube. Si editas una en la Biblioteca, la sugerida no cambia. Cuando ninguna encaja, el agente puede proponer un borrador propio y la conversación lo avisa.").font(Letra.std(15)).lineSpacing(3).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    private func encender(_ si: Bool) {
        let b = mesa.central.buzon
        guard si else { Task { await b.cambiarAgente(encendido: false) }; return }
        mesa.confirmar = .init(titulo: "¿Encender las respuestas sugeridas?", detalle: "El texto de los mensajes nuevos de WhatsApp se enviará a OpenAI, sin el nombre del contacto, teléfonos ni correos. Nada se responde solo.", boton: "Encender") { Task { await b.cambiarAgente(encendido: true) } }
    }
    private func tabla(_ l: [AgenteRespuestas.Tipo], _ a: AgenteRespuestas) -> some View {
        VStack(spacing: 0) {
            Raya()
            ForEach(l) { t in
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) { Text(t.titulo).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text(t.comando).font(Letra.mono(13)).foregroundStyle(Tono.suave) }
                    Spacer(minLength: 12)
                    Segmentos(opciones: t.modos.map { ($0, $0.nombre) }, valor: Binding(get: { a.modo(t.comando) }, set: { m in Task { await mesa.central.buzon.cambiarAgente(modos: [t.comando: m]) } }), bloqueadas: t.modos.filter { !AgenteRespuestas.permitidos.contains($0) }).accessibilityElement(children: .contain).accessibilityLabel(t.titulo)
                }.padding(.vertical, 12)
                Raya()
            }
        }
    }
}
