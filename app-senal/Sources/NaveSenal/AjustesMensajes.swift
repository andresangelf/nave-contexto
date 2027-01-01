import SwiftUI
import NaveCore

/// Avisos de mensajes, WhatsApp y cuenta publicitaria.
struct MensajesAjustes: View {
    @Environment(Mesa.self) var mesa
    @State private var numeros: [CuentaWhatsApp]?
    @State private var fallo: String?
    @State private var ocupado = false
    @State private var secreto = ""
    @State private var sistema = ""
    var body: some View {
        let c = mesa.central, b = c.buzon, m = mesa.marca, ya = c.datos.whatsapp[m.rawValue]
        if b.cortes[m] != nil, let ya { reconectar(ya) }
        Bloque(titulo: "Canales de \(m.nombre)") {
            VStack(spacing: 0) { Raya(); ForEach(Canal.allCases) { k in canal(k); Raya() } }
            Interruptor(titulo: "Avisar cuando llegue un mensaje", detalle: "También muestra en el ícono de la app cuántas conversaciones hay sin leer.", si: Binding(get: { c.preferencias.avisarMensajes }, set: { v in c.preferir { $0.avisarMensajes = v } }))
        }
        Bloque(titulo: ya == nil ? "Activar WhatsApp" : "WhatsApp", detalle: "El celular y Houston siguen funcionando igual. WhatsApp no entrega las conversaciones anteriores: aquí aparece lo que llegue desde que lo actives.") {
            if !c.nubeActiva { HStack(spacing: 16) { Text("Los mensajes de WhatsApp se reciben en la nube.").font(Letra.std(15)).foregroundStyle(Tono.tinta); Button("Vincular la nube") { mesa.ajustes = .nube }.buttonStyle(.texto) } }
            else if c.tokenPersona == nil { HStack(spacing: 16) { Text("Primero entra con Facebook.").font(Letra.std(15)).foregroundStyle(Tono.tinta); Button("Ir a Cuentas") { mesa.ajustes = .cuentas }.buttonStyle(.texto) } }
            else {
                VStack(alignment: .leading, spacing: 28) {
                    Paso("1", ya == nil ? "Elige el número" : ya!.numero, ya == nil ? "Al elegirlo se guardan en tu nube, cifrados, el permiso y la clave secreta de la app de Meta. Con esa clave se comprueba que cada aviso viene de Meta." : "\(ya!.nombre). El permiso y la clave están cifrados en tu nube.") { eleccion(ya) }
                    if ya != nil {
                        Paso("2", "Pega estos dos datos en Meta", "En la app «Nave Señal» de Meta for Developers, entra a WhatsApp, Configuración. Pega la dirección y la palabra, y guarda. Después suscribe los campos messages y smb_message_echoes.") {
                            if let s = b.situacion { VStack(alignment: .leading, spacing: 16) { copiable("URL de devolución de llamada", s.aviso); copiable("Token de verificación", s.verificacion) } }
                            else { Button("Mostrar los datos") { Task { await b.revisarWhatsApp() } }.buttonStyle(.texto) }
                            Button("Abrir Meta for Developers") { NSWorkspace.shared.open(URL(string: "https://developers.facebook.com/apps/\(c.preferencias.appID)/")!) }.buttonStyle(.texto)
                        }
                        Paso("3", ya?.recibe == true ? "Recibiendo mensajes" : "Empieza a recibir", ya?.recibe == true ? "Si dejan de llegar mensajes, actívalo otra vez." : "Cuando Meta acepte la dirección, activa la recepción. Si algo no quedó bien, puedes repetir este paso.") {
                            let activar = { ocupado = true; Task { _ = await b.recibirWhatsApp(m); await b.latido(forzar: true); ocupado = false }; () }
                            if ya?.recibe == true { Button(ocupado ? "Activando" : "Activar otra vez", action: activar).buttonStyle(.secundario).disabled(ocupado) }
                            else { Button(ocupado ? "Activando" : "Empezar a recibir", action: activar).buttonStyle(.primario).disabled(ocupado) }
                        }
                        Button("Dejar de leer WhatsApp en esta app") { mesa.confirmar = .init(titulo: "¿Dejar de leer WhatsApp?", detalle: "Se quita el permiso de la nube y dejan de llegar mensajes nuevos aquí. El celular y Houston siguen igual.", boton: "Dejar de leer") { Task { await b.quitarWhatsApp(m) } } }.buttonStyle(EstiloTexto(color: Tono.alerta)).padding(.leading, 36)
                    }
                }
            }
        }
        Bloque(titulo: "Cuenta publicitaria de \(m.nombre)", detalle: "De aquí salen los números de Resultados, Campañas. La app solo la lee.") { ElegirAnuncios(marca: m) }
        Bloque(titulo: "Permiso de Facebook", detalle: permiso) {
            VStack(alignment: .leading, spacing: 12) {
                Campo(titulo: "Permiso permanente (opcional)", ejemplo: c.caja.leer("meta.sistema") == nil ? "Token de un usuario del sistema" : "Guardado", ayuda: "Se crea en Configuración del negocio de Meta, Usuarios del sistema. Con él no hay que volver a entrar.", secreto: true, texto: $sistema)
                HStack(spacing: 18) {
                    if !sistema.isEmpty { Button("Guardar") { guardar("meta.sistema", $sistema) }.buttonStyle(.texto) }
                    if c.caja.leer("meta.sistema") != nil { Button("Quitar") { c.caja.borrar("meta.sistema"); c.decir("Se quitó. La app usa otra vez tu entrada con Facebook.") }.buttonStyle(EstiloTexto(color: Tono.suave)) }
                    Button("Volver a entrar con Facebook") { mesa.ajustes = .cuentas }.buttonStyle(.texto)
                }
            }
        }
        Bloque(titulo: "Privacidad") {
            Text("Los mensajes se guardan \(Buzon.conservar) días y después se borran solos. Los de WhatsApp pasan por tu nube, porque WhatsApp los entrega ahí. Los de Facebook e Instagram se leen directo de Meta, y los nuevos también pasan por la nube para que la IA pueda contestar. No entran en los respaldos ni se envían a ningún otro servicio, salvo el texto de la conversación si enciendes las respuestas con IA. Si alguien anula un mensaje, lo que decía se borra de la nube y de esta Mac. Borrar una conversación de WhatsApp la quita de los dos lados. Una de Facebook o Instagram se quita de esta Mac.").font(Letra.std(15)).lineSpacing(3).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Los mismos pasos con los que se conectó la primera vez. El número nunca sale del celular.
    private func reconectar(_ ya: CuentaWhatsApp) -> some View {
        let b = mesa.central.buzon, m = mesa.marca
        return Bloque(titulo: "Reconectar WhatsApp", detalle: "Meta desconectó el \(ya.numero) de la nube. En el celular sigue funcionando igual. Lo que llegue mientras tanto no aparece aquí después.") {
            VStack(alignment: .leading, spacing: 28) {
                Paso("1", "Abre la configuración en Meta", "Ten el celular a mano. En el paso 2 de esa página, presiona Agregar número de teléfono.") {
                    Button("Abrir Meta") { NSWorkspace.shared.open(URL(string: m == .cafe ? "https://developers.facebook.com/apps/1966151797856511/use_cases/customize/wa-configurations-v2/?business_id=1932513604388128&use_case_enum=WHATSAPP_BUSINESS_MESSAGING" : "https://developers.facebook.com/apps/")!) }.buttonStyle(.primario)
                }
                Paso("2", "Elige la cuenta que ya existe", "Es \(ya.nombre), con el número \(ya.numero). No crees otra.") { EmptyView() }
                Paso("3", "Confirma en el celular", "Toca Conectar en el mensaje de Facebook Business y sigue los pasos. Si te pide eliminar la cuenta o migrar el número, detente.") {
                    Button(ocupado ? "Revisando" : "Ya lo reconecté") { ocupado = true; Task { await b.revisarConexion(); if b.cortes[m] != nil { mesa.central.decir("Meta todavía lo marca como desconectado. Puede tardar unos minutos.") }; ocupado = false } }.buttonStyle(.secundario).disabled(ocupado)
                }
            }
        }
    }

    private var permiso: String {
        let c = mesa.central
        if c.caja.leer("meta.sistema") != nil { return "La app usa el permiso permanente." }
        guard let v = c.datos.permisoVence else { return "Campañas y WhatsApp usan el permiso de tu entrada con Facebook." }
        return "Campañas y WhatsApp usan tu entrada con Facebook, que vence el \(Formato.con("d 'de' MMMM 'de' yyyy", v)). Entrar otra vez lo renueva por 60 días. Publicar y leer Facebook e Instagram no vence."
    }
    private func canal(_ k: Canal) -> some View {
        let b = mesa.central.buzon, falta = k == .whatsapp && mesa.central.datos.whatsapp[mesa.marca.rawValue].map { $0.recibe != true } == true
        let si = b.canales(mesa.marca).contains(k), p = b.problemas[k] ?? (k == .whatsapp && b.cortes[mesa.marca] != nil ? "Meta desconectó el número. Los mensajes nuevos están solo en el celular." : nil)
        return HStack(alignment: .top, spacing: 16) {
            GlifoCanal(canal: k, lado: 20).accessibilityHidden(true).padding(.top, 1)
            VStack(alignment: .leading, spacing: 4) {
                Text(k.nombre).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta)
                Text(p ?? (k == .instagram ? b.motivoInstagram(mesa.marca) : nil) ?? (falta ? "Número elegido. Faltan los pasos 2 y 3." : si ? (b.revisado[k].map { "Se está leyendo. Última revisión a las \(Formato.hora($0))".conPunto } ?? "Conectado.") : (k == .instagram && mesa.central.cuenta(mesa.marca) != nil ? "La página no tiene Instagram vinculado." : "Sin conectar."))).font(Letra.std(14)).foregroundStyle(p == nil ? Tono.suave : Tono.alerta).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }.padding(.vertical, 16)
    }
    @ViewBuilder private func eleccion(_ ya: CuentaWhatsApp?) -> some View {
        let c = mesa.central
        if c.caja.leer("meta.secreto") == nil {
            HStack(alignment: .bottom, spacing: 16) { Campo(titulo: "Falta la clave secreta de la app de Meta", ejemplo: "Está en Configuración, Básica", secreto: true, texto: $secreto); Button("Guardar") { guardar("meta.secreto", $secreto) }.buttonStyle(.secundario).disabled(secreto.isEmpty) }
        }
        if let l = numeros {
            if l.isEmpty { Text("Tu usuario no tiene acceso a ninguna cuenta de WhatsApp Business.").font(Letra.std(15)).foregroundStyle(Tono.suave) }
            VStack(spacing: 0) {
                Raya()
                ForEach(l) { w in
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 4) { Text(w.numero).font(Letra.std(16, 600)).foregroundStyle(Tono.tinta); Text(w.nombre).font(Letra.std(14)).foregroundStyle(Tono.suave) }
                        Spacer()
                        Button(ya?.id == w.id ? "En uso" : "Usar este") { ocupado = true; Task { if await c.buzon.activarWhatsApp(w, mesa.marca) { numeros = nil }; ocupado = false } }.buttonStyle(.secundario).disabled(ocupado || ya?.id == w.id)
                    }.padding(.vertical, 14)
                    Raya()
                }
            }
        } else { Button(ocupado ? "Buscando" : (ya == nil ? "Buscar números" : "Cambiar de número")) { Task { await buscar() } }.buttonStyle(EstiloSecundario()).disabled(ocupado) }
        if let fallo { Text(fallo).font(Letra.std(15)).foregroundStyle(Tono.alerta).fixedSize(horizontal: false, vertical: true) }
    }
    private func buscar() async {
        guard !mesa.demo, let g = mesa.graphPersona else { return }
        ocupado = true; fallo = nil; defer { ocupado = false }
        do { numeros = try await ConexionMeta.numerosWhatsApp(g) } catch { fallo = ErrorNave.de(error).mensaje }
    }
    private func guardar(_ k: String, _ t: Binding<String>) {
        do { try mesa.central.caja.guardar(k, t.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)); t.wrappedValue = ""; mesa.central.decir("Quedó en el Llavero de esta Mac.") } catch { mesa.central.decir("El Llavero no lo guardó.", error: true) }
    }
    private func copiable(_ t: String, _ v: String) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) { Text(t).font(Letra.std(14, 600)).foregroundStyle(Tono.tinta); Text(v).font(Letra.mono(13)).foregroundStyle(Tono.suave).lineLimit(1).truncationMode(.middle).textSelection(.enabled) }
            Spacer(minLength: 12)
            Button("Copiar") { Sistema.copiar(v); mesa.central.decir("Copiado.") }.buttonStyle(.secundario).accessibilityLabel("Copiar \(t)")
        }
    }
}

/// Un paso numerado, como en Cuentas.
struct Paso<C: View>: View {
    var n: String, titulo: String, detalle: String, contenido: C
    init(_ n: String, _ t: String, _ d: String, @ViewBuilder _ c: () -> C) { self.n = n; titulo = t; detalle = d; contenido = c() }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 18) {
            Text(n).font(Letra.mono(18, "Bold")).foregroundStyle(Tono.enlace).frame(width: 18, alignment: .leading)
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) { Text(titulo).font(Letra.std(17, 600)).foregroundStyle(Tono.tinta); Text(detalle).font(Letra.std(14)).foregroundStyle(Tono.suave).fixedSize(horizontal: false, vertical: true) }
                contenido
            }
        }
    }
}
