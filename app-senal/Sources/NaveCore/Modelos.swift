import Foundation

// MARK: - Marca, red y tipo

public enum Marca: String, Codable, CaseIterable, Identifiable, Sendable {
    case cafe, systems
    public var id: String { rawValue }
    public var nombre: String { self == .cafe ? "NAVE Café" : "NAVE Systems" }
    public var corto: String { self == .cafe ? "Café" : "Systems" }
}

public enum Red: String, Codable, CaseIterable, Identifiable, Sendable {
    case instagram, facebook, linkedin, tiktok
    public var id: String { rawValue }
    public var nombre: String {
        switch self {
        case .instagram: "Instagram"
        case .facebook: "Facebook"
        case .linkedin: "LinkedIn"
        case .tiktok: "TikTok"
        }
    }
    /// Redes que hoy publican solas. LinkedIn y TikTok quedan preparadas y funcionan con recordatorio.
    public var publicaSola: Bool { self == .instagram || self == .facebook }
}

public enum Tipo: String, Codable, CaseIterable, Identifiable, Sendable {
    case post, carrusel, reel, historia, texto
    public var id: String { rawValue }
    public var nombre: String {
        switch self {
        case .post: "Post"
        case .carrusel: "Carrusel"
        case .reel: "Reel"
        case .historia: "Historia"
        case .texto: "Texto o enlace"
        }
    }
    public var explicacion: String {
        switch self {
        case .post: "Una foto o un video en el feed."
        case .carrusel: "De 2 a 20 fotos o videos que se deslizan."
        case .reel: "Un video vertical con portada."
        case .historia: "Una o varias historias seguidas. Duran 24 horas."
        case .texto: "Solo palabras, con o sin enlace. Instagram no lo admite."
        }
    }
    public var usaTexto: Bool { self != .historia }
}

// MARK: - Medios

public enum ClaseMedio: String, Codable, Sendable { case imagen, video }

public enum Proporcion: String, Codable, CaseIterable, Identifiable, Sendable {
    case original, vertical45, cuadrado, horizontal, historia
    public var id: String { rawValue }
    public var valor: Double? {
        switch self {
        case .original: nil
        case .vertical45: 4.0 / 5.0
        case .cuadrado: 1
        case .horizontal: 1.91
        case .historia: 9.0 / 16.0
        }
    }
    public var nombre: String {
        switch self {
        case .original: "Original"
        case .vertical45: "4:5"
        case .cuadrado: "1:1"
        case .horizontal: "1.91:1"
        case .historia: "9:16"
        }
    }
}

/// Cómo se acomoda un archivo dentro de la proporción elegida.
public struct Encuadre: Codable, Hashable, Sendable {
    public enum Modo: String, Codable, Sendable { case llenar, ajustar }
    public var modo: Modo = .llenar
    public var acercamiento: Double = 1      // 1 a 3
    public var x: Double = 0                 // -1 a 1, desplazamiento dentro del sobrante
    public var y: Double = 0
    public var fondo: String = "012436"      // color sólido de marca para «ajustar»
    public init() {}
}

public struct PersonaEtiquetada: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var usuario: String
    public var x: Double
    public var y: Double
    public init(id: UUID = UUID(), usuario: String, x: Double = 0.5, y: Double = 0.5) {
        self.id = id; self.usuario = usuario; self.x = x; self.y = y
    }
}

/// Un archivo guardado en la biblioteca.
public struct Medio: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var archivo: String               // nombre dentro de la carpeta Medios
    public var nombre: String
    public var clase: ClaseMedio
    public var ancho: Int
    public var alto: Int
    public var peso: Int64
    public var duracion: Double?
    public var fps: Double?
    public var codec: String?
    public var tieneAudio: Bool
    public var agregado: Date
    public var marca: Marca?
    public var etiquetas: [String]
    public var altBase: String

    public init(id: UUID = UUID(), archivo: String, nombre: String, clase: ClaseMedio, ancho: Int, alto: Int,
                peso: Int64, duracion: Double? = nil, fps: Double? = nil, codec: String? = nil, tieneAudio: Bool = false,
                agregado: Date = Date(), marca: Marca? = nil, etiquetas: [String] = [], altBase: String = "") {
        self.id = id; self.archivo = archivo; self.nombre = nombre; self.clase = clase; self.ancho = ancho
        self.alto = alto; self.peso = peso; self.duracion = duracion; self.fps = fps; self.codec = codec
        self.tieneAudio = tieneAudio; self.agregado = agregado; self.marca = marca; self.etiquetas = etiquetas
        self.altBase = altBase
    }
    public var proporcion: Double { alto == 0 ? 1 : Double(ancho) / Double(alto) }
    public var esVertical: Bool { proporcion < 0.7 }
}

/// Un archivo dentro de una publicación, con su encuadre y sus detalles.
public struct Pieza: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var medio: UUID
    public var encuadre: Encuadre
    public var alt: String
    public var etiquetados: [PersonaEtiquetada]
    public var inicio: Double                // recorte de video, en segundos
    public var fin: Double?
    public var portada: Double               // segundo que se usa como portada
    public var sinAudio: Bool
    public var portadaMedio: UUID?           // imagen propia para la portada del reel
    public init(id: UUID = UUID(), medio: UUID, encuadre: Encuadre = Encuadre(), alt: String = "",
                etiquetados: [PersonaEtiquetada] = [], inicio: Double = 0, fin: Double? = nil,
                portada: Double = 0, sinAudio: Bool = false) {
        self.id = id; self.medio = medio; self.encuadre = encuadre; self.alt = alt
        self.etiquetados = etiquetados; self.inicio = inicio; self.fin = fin; self.portada = portada
        self.sinAudio = sinAudio
    }
    public func duracionFinal(_ m: Medio) -> Double? {
        guard let d = m.duracion else { return nil }
        return max(0, (fin ?? d) - inicio)
    }
}

// MARK: - Detalles por red

public struct AjustesInstagram: Codable, Hashable, Sendable {
    public enum ReelPrueba: String, Codable, CaseIterable, Sendable { case no, manual, automatico }
    public var colaboradores: [String] = []
    public var ubicacionID = ""
    public var ubicacionNombre = ""
    public var mostrarEnFeed = true
    public var nombreAudio = ""
    public var reelPrueba: ReelPrueba = .no
    public var hechoConIA = false
    public var asociacionPagada = false
    public var patrocinadores: [String] = []
    public var primerComentario = ""
    public var encuestaA = ""
    public var encuestaB = ""
    public var encuestaLarga = false
    public var invitarAComentar = false
    public init() {}
}

public struct AjustesFacebook: Codable, Hashable, Sendable {
    public var enlace = ""
    public var titulo = ""
    public var ubicacionID = ""
    public var ubicacionNombre = ""
    public var hechoConIA = false
    public var primerComentario = ""
    public init() {}
}

public struct AjustesLinkedIn: Codable, Hashable, Sendable {
    public enum Visibilidad: String, Codable, CaseIterable, Sendable { case publico, conexiones }
    public var visibilidad: Visibilidad = .publico
    public var enlace = ""
    public var titulo = ""
    public var permitirCompartir = true
    public init() {}
}

/// TikTok exige que la persona elija cada opción: nada viene marcado.
public struct AjustesTikTok: Codable, Hashable, Sendable {
    public enum Privacidad: String, Codable, CaseIterable, Sendable { case todos, amigos, seguidores, soloYo }
    public var privacidad: Privacidad?
    public var permitirComentarios = false
    public var permitirDuo = false
    public var permitirPegar = false
    public var contenidoComercial = false
    public var tuMarca = false
    public var contenidoDeMarca = false
    public var hechoConIA = false
    public var aceptaMusica = false
    public init() {}
}

// MARK: - Publicación

public enum Estado: String, Codable, CaseIterable, Sendable {
    case borrador, planificada, programada, publicando, publicada, parcial, conError
    public var nombre: String {
        switch self {
        case .borrador: "Borrador"
        case .planificada: "Planificada"
        case .programada: "Programada"
        case .publicando: "Publicando"
        case .publicada: "Publicada"
        case .parcial: "Publicada en parte"
        case .conError: "Con error"
        }
    }
}

/// Quién dispara el envío a la hora fijada.
public enum Motor: String, Codable, Sendable {
    case meta, nube, mac, recordatorio
    public var nombre: String {
        switch self {
        case .meta: "Meta"
        case .nube: "Nube"
        case .mac: "Esta Mac"
        case .recordatorio: "Recordatorio"
        }
    }
    public var explicacion: String {
        switch self {
        case .meta: "Queda programada en Facebook. Sale aunque apagues la Mac."
        case .nube: "La publica el servicio de NAVE en la nube. Sale aunque apagues la Mac."
        case .mac: "La publica esta Mac. Tiene que estar encendida y sin dormir a esa hora."
        case .recordatorio: "Te avisamos a la hora, con el texto copiado y el archivo listo."
        }
    }
}

public enum EstadoEnvio: String, Codable, Sendable { case pendiente, programado, enviando, publicado, fallido, avisado }

public struct Envio: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var red: Red
    public var motor: Motor
    public var estado: EstadoEnvio
    public var idsRemotos: [String]          // lo que ya quedó publicado o programado
    public var contenedores: [String]        // pasos intermedios, para no publicar dos veces al reintentar
    public var enlace: String?
    public var error: String?
    public var intentos: Int
    public var proximoIntento: Date?
    public var publicadoEl: Date?
    public var nota: String?
    public var meGusta: Int?
    public var comentarios: Int?
    public init(id: UUID = UUID(), red: Red, motor: Motor, estado: EstadoEnvio = .pendiente) {
        self.id = id; self.red = red; self.motor = motor; self.estado = estado
        self.idsRemotos = []; self.contenedores = []; self.intentos = 0
    }
}

public enum Repeticion: String, Codable, CaseIterable, Identifiable, Sendable {
    case no, diaria, semanal, quincenal, mensual
    public var id: String { rawValue }
    public var nombre: String {
        switch self {
        case .no: "No se repite"
        case .diaria: "Cada día"
        case .semanal: "Cada semana"
        case .quincenal: "Cada dos semanas"
        case .mensual: "Cada mes"
        }
    }
}

public struct Publicacion: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var marca: Marca
    public var tipo: Tipo
    public var titulo: String
    public var texto: String
    public var redes: Set<Red>
    public var textosPropios: [String: String]
    public var piezas: [Pieza]
    public var proporcion: Proporcion
    public var fecha: Date?
    public var estado: Estado
    public var soloRecordar: Bool
    public var etiquetas: [String]
    public var notas: String
    public var instagram: AjustesInstagram
    public var facebook: AjustesFacebook
    public var linkedin: AjustesLinkedIn
    public var tiktok: AjustesTikTok
    public var envios: [Envio]
    public var creada: Date
    public var modificada: Date

    public init(id: UUID = UUID(), marca: Marca, tipo: Tipo = .post, titulo: String = "", texto: String = "",
                redes: Set<Red> = [.instagram, .facebook], piezas: [Pieza] = [], fecha: Date? = nil,
                estado: Estado = .borrador) {
        self.id = id; self.marca = marca; self.tipo = tipo; self.titulo = titulo; self.texto = texto
        self.redes = redes; self.textosPropios = [:]; self.piezas = piezas
        self.proporcion = (tipo == .historia || tipo == .reel) ? .historia : .vertical45
        self.fecha = fecha; self.estado = estado; self.soloRecordar = false; self.etiquetas = []; self.notas = ""
        self.instagram = .init(); self.facebook = .init(); self.linkedin = .init(); self.tiktok = .init()
        self.envios = []; self.creada = Date(); self.modificada = Date()
    }

    public func texto(para red: Red) -> String { textosPropios[red.rawValue] ?? texto }

    public var redesOrdenadas: [Red] { Red.allCases.filter { redes.contains($0) } }

    public var nombreVisible: String {
        if !titulo.trimmingCharacters(in: .whitespaces).isEmpty { return titulo }
        let primera = texto.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        if !primera.trimmingCharacters(in: .whitespaces).isEmpty { return primera }
        return "\(tipo.nombre) sin título"
    }

    public var proporcionEfectiva: Proporcion { (tipo == .historia || tipo == .reel) ? .historia : proporcion }

    /// Resume el estado general a partir de lo que pasó en cada red.
    public mutating func recalcularEstado() {
        guard !envios.isEmpty else { return }
        let e = envios.map(\.estado)
        let hechos = e.filter { $0 == .publicado || $0 == .avisado }.count
        if hechos == e.count { estado = .publicada }
        else if e.contains(.enviando) { estado = .publicando }
        else if e.contains(.fallido) { estado = hechos > 0 ? .parcial : .conError }
        else if e.contains(.programado) || e.contains(.pendiente) { estado = .programada }
    }

    public var yaSalio: Bool { estado == .publicada || estado == .parcial }
    public var editable: Bool { estado != .publicada && estado != .publicando && estado != .parcial }
}

// MARK: - Material reutilizable

public struct TextoGuardado: Codable, Hashable, Identifiable, Sendable {
    public enum Clase: String, Codable, Sendable { case texto, hashtags, respuesta }
    public var id: UUID
    public var nombre: String
    public var contenido: String
    public var clase: Clase
    public var marca: Marca?
    public init(id: UUID = UUID(), nombre: String, contenido: String, clase: Clase, marca: Marca?) {
        self.id = id; self.nombre = nombre; self.contenido = contenido; self.clase = clase; self.marca = marca
    }
}

public struct Plantilla: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var nombre: String
    public var base: Publicacion
    public init(id: UUID = UUID(), nombre: String, base: Publicacion) { self.id = id; self.nombre = nombre; self.base = base }
}

public struct FechaClave: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var nombre: String
    public var mes: Int
    public var dia: Int
    public var anio: Int?            // vacío: todos los años
    public var cerrado: Bool
    public var marca: Marca?
    public init(id: UUID = UUID(), nombre: String, mes: Int, dia: Int, anio: Int? = nil, cerrado: Bool = false, marca: Marca? = nil) {
        self.id = id; self.nombre = nombre; self.mes = mes; self.dia = dia; self.anio = anio; self.cerrado = cerrado; self.marca = marca
    }
    public func cae(en fecha: Date, _ cal: Calendar = .current) -> Bool {
        let c = cal.dateComponents([.year, .month, .day], from: fecha)
        return c.month == mes && c.day == dia && (anio == nil || anio == c.year)
    }
}

/// Hora habitual de publicación. `dia`: 1 domingo … 7 sábado.
public struct Franja: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var marca: Marca
    public var dia: Int
    public var hora: Int
    public var minuto: Int
    public init(id: UUID = UUID(), marca: Marca, dia: Int, hora: Int, minuto: Int) {
        self.id = id; self.marca = marca; self.dia = dia; self.hora = hora; self.minuto = minuto
    }
}

// MARK: - Cuentas y preferencias

/// La cuenta conectada de una marca. El permiso (token) nunca se guarda aquí: vive en el Llavero.
public struct CuentaMeta: Codable, Hashable, Sendable {
    public var paginaID: String
    public var paginaNombre: String
    public var instagramID: String?
    public var instagramUsuario: String?
    public var conectada: Date
    public var enNube: Bool
    public init(paginaID: String, paginaNombre: String, instagramID: String?, instagramUsuario: String?, conectada: Date = Date(), enNube: Bool = false) {
        self.paginaID = paginaID; self.paginaNombre = paginaNombre; self.instagramID = instagramID
        self.instagramUsuario = instagramUsuario; self.conectada = conectada; self.enNube = enNube
    }
}

/// Cuenta publicitaria de una marca. Solo se lee: la app no crea ni cambia campañas.
public struct CuentaAnuncios: Codable, Hashable, Identifiable, Sendable {
    public var id: String            // act_…
    public var nombre: String
    public var moneda: String
    public init(id: String, nombre: String, moneda: String) { self.id = id; self.nombre = nombre; self.moneda = moneda }
}

public struct CuentaWhatsApp: Codable, Hashable, Identifiable, Sendable {
    public var id: String            // identificador del número
    public var cuenta: String        // identificador de la cuenta de WhatsApp Business
    public var numero: String
    public var nombre: String
    /// Verdadero cuando ya se completó el último paso y Meta manda los avisos a esta app.
    public var recibe: Bool?
    public init(id: String, cuenta: String, numero: String, nombre: String) { self.id = id; self.cuenta = cuenta; self.numero = numero; self.nombre = nombre }
}

public enum SiSeAtrasa: String, Codable, CaseIterable, Identifiable, Sendable {
    case publicar, preguntar
    public var id: String { rawValue }
    public var nombre: String { self == .publicar ? "Publicar al despertar" : "Preguntarme antes" }
}

public struct Preferencias: Codable, Hashable, Sendable {
    public enum Apariencia: String, Codable, CaseIterable, Sendable { case sistema, claro, oscuro }
    public var apariencia: Apariencia = .claro
    public var marcaActiva: Marca = .cafe
    public var siSeAtrasa: SiSeAtrasa = .preguntar
    public var tolerancia: Int = 60                 // minutos de atraso que se publican sin preguntar
    public var avisarAlPublicar = true
    public var avisarAntes = 0                      // minutos; 0 no avisa
    public var abrirAlEntrar = false
    public var appID = ""
    public var versionAPI = "v27.0"
    public var nubeURL = ""
    public var nubeActiva = false
    public var mostrarZonasSeguras = true
    public var avisarMensajes = true
    public init() {}

    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        let b = Preferencias()
        apariencia = try c.decodeIfPresent(Apariencia.self, forKey: .apariencia) ?? b.apariencia
        marcaActiva = try c.decodeIfPresent(Marca.self, forKey: .marcaActiva) ?? b.marcaActiva
        siSeAtrasa = try c.decodeIfPresent(SiSeAtrasa.self, forKey: .siSeAtrasa) ?? b.siSeAtrasa
        tolerancia = try c.decodeIfPresent(Int.self, forKey: .tolerancia) ?? b.tolerancia
        avisarAlPublicar = try c.decodeIfPresent(Bool.self, forKey: .avisarAlPublicar) ?? b.avisarAlPublicar
        avisarAntes = try c.decodeIfPresent(Int.self, forKey: .avisarAntes) ?? b.avisarAntes
        abrirAlEntrar = try c.decodeIfPresent(Bool.self, forKey: .abrirAlEntrar) ?? b.abrirAlEntrar
        appID = try c.decodeIfPresent(String.self, forKey: .appID) ?? b.appID
        versionAPI = try c.decodeIfPresent(String.self, forKey: .versionAPI) ?? b.versionAPI
        nubeURL = try c.decodeIfPresent(String.self, forKey: .nubeURL) ?? b.nubeURL
        nubeActiva = try c.decodeIfPresent(Bool.self, forKey: .nubeActiva) ?? b.nubeActiva
        mostrarZonasSeguras = try c.decodeIfPresent(Bool.self, forKey: .mostrarZonasSeguras) ?? b.mostrarZonasSeguras
        avisarMensajes = try c.decodeIfPresent(Bool.self, forKey: .avisarMensajes) ?? b.avisarMensajes
    }
}

/// Todo lo que la app guarda en disco.
public struct Datos: Codable, Sendable {
    public var version = 1
    public var publicaciones: [Publicacion] = []
    public var medios: [Medio] = []
    public var textos: [TextoGuardado] = []
    public var plantillas: [Plantilla] = []
    public var fechas: [FechaClave] = []
    public var franjas: [Franja] = []
    public var cuentas: [String: CuentaMeta] = [:]
    public var anuncios: [String: CuentaAnuncios] = [:]
    public var whatsapp: [String: CuentaWhatsApp] = [:]
    public var permisos: [String] = []              // lo que se aceptó en la última entrada
    public var permisoVence: Date?                  // solo afecta anuncios y WhatsApp; el de las páginas no caduca
    public var preferencias = Preferencias()
    public var nubeSoltados: [UUID] = []            // envíos que se retiraron aquí: si la nube los menciona, no vuelven al calendario
    public init() {}

    /// Cada campo es opcional al leer: un archivo de una versión anterior se abre igual.
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        publicaciones = try c.decodeIfPresent([Publicacion].self, forKey: .publicaciones) ?? []
        medios = try c.decodeIfPresent([Medio].self, forKey: .medios) ?? []
        textos = try c.decodeIfPresent([TextoGuardado].self, forKey: .textos) ?? []
        plantillas = try c.decodeIfPresent([Plantilla].self, forKey: .plantillas) ?? []
        fechas = try c.decodeIfPresent([FechaClave].self, forKey: .fechas) ?? []
        franjas = try c.decodeIfPresent([Franja].self, forKey: .franjas) ?? []
        cuentas = try c.decodeIfPresent([String: CuentaMeta].self, forKey: .cuentas) ?? [:]
        anuncios = try c.decodeIfPresent([String: CuentaAnuncios].self, forKey: .anuncios) ?? [:]
        whatsapp = try c.decodeIfPresent([String: CuentaWhatsApp].self, forKey: .whatsapp) ?? [:]
        permisos = try c.decodeIfPresent([String].self, forKey: .permisos) ?? []
        permisoVence = try c.decodeIfPresent(Date.self, forKey: .permisoVence)
        preferencias = try c.decodeIfPresent(Preferencias.self, forKey: .preferencias) ?? Preferencias()
        nubeSoltados = try c.decodeIfPresent([UUID].self, forKey: .nubeSoltados) ?? []
    }
    mutating func soltar(_ ids: [UUID]) { nubeSoltados = Array((nubeSoltados.filter { !ids.contains($0) } + ids).suffix(500)) }
}
