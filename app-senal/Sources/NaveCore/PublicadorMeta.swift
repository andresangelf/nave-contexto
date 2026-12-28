import Foundation

/// Consigue una dirección pública para una imagen: Instagram no acepta que se la envíen, la va a buscar.
public protocol AlojaImagen: Sendable {
    func direccion(de archivo: URL) async throws -> String
}

/// Aloja la imagen como foto oculta de la página de Facebook y usa la dirección que devuelve Meta.
public struct AlojaEnPagina: AlojaImagen {
    let graph: Graph, pagina: String
    public init(graph: Graph, pagina: String) { self.graph = graph; self.pagina = pagina }
    public func direccion(de archivo: URL) async throws -> String {
        let r = try await graph.postArchivos("\(pagina)/photos", ["published": "false", "temporary": "true"], archivos: [("source", archivo, "image/jpeg")])
        guard let id = r["id"] as? String else { throw ErrorNave("Facebook no devolvió la foto.", reintentable: true) }
        let f = try await graph.get(id, ["fields": "images"])
        let todas = f["images"] as? [[String: Any]] ?? []
        guard let u = todas.max(by: { ($0["width"] as? Int ?? 0) < ($1["width"] as? Int ?? 0) })?["source"] as? String else {
            throw ErrorNave("Facebook no devolvió la dirección de la foto.", reintentable: true)
        }
        return u
    }
}

public struct Resultado: Sendable, Equatable {
    public var ids: [String] = []
    public var enlace: String?
    public var nota: String?
    public init(ids: [String] = [], enlace: String? = nil, nota: String? = nil) { self.ids = ids; self.enlace = enlace; self.nota = nota }
}

public enum Avance: Sendable, Equatable {
    case paso(String)
    case contenedor(String)     // se guarda antes de publicar, para reconocerlo si algo se corta
    case hecho(String)          // una pieza ya salió
}

public struct PublicadorMeta: Sendable {
    public var graph: Graph
    public var cuenta: CuentaMeta
    public var aloja: AlojaImagen
    public var pausa: Double          // segundos entre consultas; las pruebas la bajan
    public init(graph: Graph, cuenta: CuentaMeta, aloja: AlojaImagen, pausa: Double = 3) {
        self.graph = graph; self.cuenta = cuenta; self.aloja = aloja; self.pausa = pausa
    }

    public func publicar(_ q: Paquete, programar: Date? = nil, hechas: [String] = [], contenedores: [String] = [],
                         avance: @Sendable (Avance) async -> Void = { _ in }) async throws -> Resultado {
        switch q.red {
        case .instagram:
            guard programar == nil else { throw ErrorNave("Instagram no programa por su API.") }
            return try await instagram(q, hechas: hechas, contenedores: contenedores, avance: avance)
        case .facebook: return try await facebook(q, programar: programar, hechas: hechas, avance: avance)
        case .linkedin, .tiktok: throw ErrorNave("\(q.red.nombre) todavía no está conectada.")
        }
    }

    // MARK: Instagram

    private func instagram(_ q: Paquete, hechas: [String], contenedores: [String], avance: @Sendable (Avance) async -> Void) async throws -> Resultado {
        guard let ig = cuenta.instagramID else { throw ErrorNave("La página no tiene un Instagram profesional vinculado.", reconectar: true) }

        // Si un intento anterior ya publicó, no se repite.
        if q.clase != .historia, let ya = hechas.last {
            return Resultado(ids: hechas, enlace: try? await graph.get(ya, ["fields": "permalink"])["permalink"] as? String)
        }
        if let ultimo = contenedores.last, q.clase != .historia,
           let r = try? await graph.get(ultimo, ["fields": "status_code"]), r["status_code"] as? String == "PUBLISHED" {
            let m = try? await graph.get("\(ig)/media", ["fields": "id,permalink", "limit": "1"])
            let u = (m?["data"] as? [[String: Any]])?.first
            return Resultado(ids: [u?["id"] as? String ?? ultimo], enlace: u?["permalink"] as? String, nota: "Ya había salido en el intento anterior.")
        }

        var ids = hechas
        if q.clase == .historia {
            // Una historia que salió, pero cuya respuesta se perdió.
            if let c = contenedores.last, ids.count < q.archivos.count,
               let r = try? await graph.get(c, ["fields": "status_code"]), r["status_code"] as? String == "PUBLISHED" {
                let m = try? await graph.get("\(ig)/stories", ["fields": "id", "limit": "1"])
                let id = (m?["data"] as? [[String: Any]])?.first?["id"] as? String ?? c
                ids.append(id); await avance(.hecho(id))
            }
            for (i, a) in q.archivos.enumerated().dropFirst(ids.count) {
                await avance(.paso(q.archivos.count > 1 ? "Historia \(i + 1) de \(q.archivos.count)" : "Preparando la historia"))
                let c = try await contenedor(ig, a, clase: .historia, texto: "", extra: q.parametros, hijo: false)
                await avance(.contenedor(c))
                try await esperar(c)
                let id = try await soltar(ig, c)
                ids.append(id); await avance(.hecho(id))
            }
        } else {
            let c: String
            if q.clase == .carrusel {
                var hijos: [String] = []
                for (i, a) in q.archivos.enumerated() {
                    await avance(.paso("Subiendo \(i + 1) de \(q.archivos.count)"))
                    hijos.append(try await contenedor(ig, a, clase: .carrusel, texto: "", extra: [:], hijo: true))
                }
                for h in hijos { try await esperar(h) }
                var p = q.parametros
                p["media_type"] = "CAROUSEL"; p["children"] = hijos.joined(separator: ",")
                if !q.texto.isEmpty { p["caption"] = q.texto }
                c = try identificador(await graph.post("\(ig)/media", p))
            } else {
                guard let a = q.archivos.first else { throw ErrorNave("Falta el archivo.") }
                await avance(.paso(a.clase == .video ? "Subiendo el video" : "Subiendo la foto"))
                c = try await contenedor(ig, a, clase: q.clase, texto: q.texto, extra: q.parametros, hijo: false)
            }
            await avance(.contenedor(c)); await avance(.paso("Instagram está procesando"))
            try await esperar(c)
            let id = try await soltar(ig, c)
            ids.append(id); await avance(.hecho(id))
        }

        let u = ids.last ?? ""
        let enlace = try? await graph.get(u, ["fields": "permalink"])["permalink"] as? String
        var r = Resultado(ids: ids, enlace: enlace)
        if !q.primerComentario.isEmpty {
            do { try await graph.post("\(u)/comments", ["message": q.primerComentario]) }
            catch { r.nota = "Salió, pero no se pudo dejar el primer comentario: \(ErrorNave.de(error).mensaje)" }
        }
        return r
    }

    private func contenedor(_ ig: String, _ a: Paquete.Archivo, clase: Paquete.Clase, texto: String, extra: [String: String], hijo: Bool) async throws -> String {
        var p = extra
        if !texto.isEmpty { p["caption"] = texto }
        if hijo { p["is_carousel_item"] = "true" }
        let archivo = URL(fileURLWithPath: a.ruta)
        if a.clase == .imagen {
            p["image_url"] = try await aloja.direccion(de: archivo)
            if clase == .historia { p["media_type"] = "STORIES" }
            else if !a.alt.isEmpty { p["alt_text"] = a.alt }
            if !a.etiquetas.isEmpty { p["user_tags"] = Paquete.json(a.etiquetas) }
            return try identificador(await graph.post("\(ig)/media", p))
        }
        p["upload_type"] = "resumable"
        p["media_type"] = clase == .historia ? "STORIES" : (hijo ? "VIDEO" : "REELS")
        if !hijo, clase != .historia {
            if let portada = a.portada { p["cover_url"] = try await aloja.direccion(de: URL(fileURLWithPath: portada)) }
            else if let ms = a.portadaMs { p["thumb_offset"] = "\(ms)" }
        }
        if !a.etiquetas.isEmpty { p["user_tags"] = Paquete.json(a.etiquetas.map { Paquete.Etiqueta(username: $0.username, x: nil, y: nil) }) }
        let r = try await graph.post("\(ig)/media", p)
        let id = try identificador(r)
        let destino = r["uri"] as? String ?? "https://rupload.facebook.com/ig-api-upload/\(graph.version)/\(id)"
        try await graph.subir(destino, archivo: archivo)
        return id
    }

    private func esperar(_ c: String) async throws {
        for i in 0..<200 {
            let r = try await graph.get(c, ["fields": "status_code,status"])
            switch r["status_code"] as? String {
            case "FINISHED", "PUBLISHED": return
            case "ERROR": throw ErrorNave("Instagram no pudo procesar el archivo.", reintentable: false, detalle: r["status"] as? String)
            case "EXPIRED": throw ErrorNave("El archivo preparado caducó.", reintentable: true)
            default: try await Task.sleep(for: .seconds(min(pausa * (1 + Double(i) / 6), pausa * 5)))
            }
        }
        throw ErrorNave("Instagram sigue procesando el archivo después de varios minutos.", reintentable: true)
    }

    private func soltar(_ ig: String, _ c: String) async throws -> String {
        try identificador(await graph.post("\(ig)/media_publish", ["creation_id": c]))
    }

    private func identificador(_ r: [String: Any]) throws -> String {
        guard let id = r["id"] as? String else { throw ErrorNave("Meta no devolvió un identificador.", reintentable: true) }
        return id
    }

    // MARK: Facebook

    private func facebook(_ q: Paquete, programar: Date?, hechas: [String], avance: @Sendable (Avance) async -> Void) async throws -> Resultado {
        let pag = cuenta.paginaID
        var fecha: [String: String] = [:]
        if let d = programar { fecha = ["published": "false", "scheduled_publish_time": "\(Int(d.timeIntervalSince1970))"] }
        var r = Resultado(ids: hechas)
        if q.clase != .historia, !hechas.isEmpty { return r }

        switch q.clase {
        case .texto:
            var p = q.parametros.merging(fecha) { $1 }
            if !q.texto.isEmpty { p["message"] = q.texto }
            if !q.enlace.isEmpty { p["link"] = q.enlace }
            await avance(.paso("Enviando a Facebook"))
            r.ids = [try identificador(await final { try await graph.post("\(pag)/feed", p) })]

        case .imagen, .carrusel:
            var p = q.parametros.merging(fecha) { $1 }
            for (i, a) in q.archivos.enumerated() {
                await avance(.paso(q.archivos.count > 1 ? "Subiendo \(i + 1) de \(q.archivos.count)" : "Subiendo la foto"))
                let id = try await fotoOculta(pag, a, temporal: programar != nil)
                p["attached_media[\(i)]"] = "{\"media_fbid\":\"\(id)\"}"
            }
            if !q.texto.isEmpty { p["message"] = q.texto }
            if programar != nil { p["unpublished_content_type"] = "SCHEDULED" }
            r.ids = [try identificador(await final { try await graph.post("\(pag)/feed", p) })]

        case .video:
            guard let a = q.archivos.first else { throw ErrorNave("Falta el video.") }
            var p = q.parametros.merging(fecha) { $1 }
            if !q.texto.isEmpty { p["description"] = q.texto }
            if !q.titulo.isEmpty { p["title"] = q.titulo }
            var arch: [(campo: String, url: URL, mime: String)] = [("source", URL(fileURLWithPath: a.ruta), "video/mp4")]
            if let c = a.portada { arch.append(("thumb", URL(fileURLWithPath: c), "image/jpeg")) }
            await avance(.paso("Subiendo el video"))
            r.ids = [try identificador(await final { try await graph.postArchivos("\(pag)/videos", p, archivos: arch, video: true) })]

        case .reel:
            guard let a = q.archivos.first else { throw ErrorNave("Falta el video.") }
            await avance(.paso("Subiendo el reel"))
            let video = try await subirPorFases("\(pag)/video_reels", a)
            await avance(.contenedor(video))
            if let c = a.portada {
                _ = try? await graph.postArchivos("\(video)/thumbnails", ["is_preferred": "true"], archivos: [("source", URL(fileURLWithPath: c), "image/jpeg")])
            }
            var p = q.parametros
            p["upload_phase"] = "finish"; p["video_id"] = video
            p["video_state"] = programar == nil ? "PUBLISHED" : "SCHEDULED"
            if let d = programar { p["scheduled_publish_time"] = "\(Int(d.timeIntervalSince1970))" }
            if !q.texto.isEmpty { p["description"] = q.texto }
            if !q.titulo.isEmpty { p["title"] = q.titulo }
            _ = try await final { try await graph.post("\(pag)/video_reels", p) }
            r.ids = [video]; if programar == nil { await avance(.hecho(video)) }
            if programar == nil { try await esperarVideo(video) }

        case .historia:
            guard programar == nil else { throw ErrorNave("Facebook no programa historias por su API.") }
            for (i, a) in q.archivos.enumerated().dropFirst(hechas.count) {
                await avance(.paso(q.archivos.count > 1 ? "Historia \(i + 1) de \(q.archivos.count)" : "Subiendo la historia"))
                let id: String
                if a.clase == .imagen {
                    let foto = try await fotoOculta(pag, a, temporal: false)
                    let x = try await final { try await graph.post("\(pag)/photo_stories", ["photo_id": foto].merging(q.parametros) { $1 }) }
                    id = x["post_id"] as? String ?? foto
                } else {
                    let video = try await subirPorFases("\(pag)/video_stories", a)
                    let x = try await final { try await graph.post("\(pag)/video_stories", ["upload_phase": "finish", "video_id": video].merging(q.parametros) { $1 }) }
                    id = x["post_id"] as? String ?? video
                }
                r.ids.append(id); await avance(.hecho(id))
            }
        }

        guard let id = r.ids.last else { return r }
        if programar == nil {
            if q.clase == .video || q.clase == .reel {
                if let u = try? await graph.get(id, ["fields": "permalink_url"])["permalink_url"] as? String {
                    r.enlace = u.hasPrefix("/") ? "https://www.facebook.com\(u)" : u
                }
            } else if q.clase != .historia { r.enlace = "https://www.facebook.com/\(id)" }
            if !q.primerComentario.isEmpty {
                do { try await graph.post("\(id)/comments", ["message": q.primerComentario]) }
                catch { r.nota = "Salió, pero no se pudo dejar el primer comentario: \(ErrorNave.de(error).mensaje)" }
            }
        }
        return r
    }

    /// Si nadie contesta justo al publicar, no se repite solo: podría salir dos veces.
    private func final(_ f: () async throws -> [String: Any]) async throws -> [String: Any] {
        let duda = "Se cortó la conexión justo al publicar en Facebook. Revisa la página antes de reintentar, por si ya salió."
        do { return try await f() }
        catch let e as URLError where ![.notConnectedToInternet, .cannotFindHost, .cannotConnectToHost].contains(e.code) { throw ErrorNave(duda, detalle: e.localizedDescription) }
        catch let e as ErrorNave where e.dudoso { throw ErrorNave(duda, detalle: e.detalle) }
    }

    private func fotoOculta(_ pag: String, _ a: Paquete.Archivo, temporal: Bool) async throws -> String {
        var p = ["published": "false"]
        if temporal { p["temporary"] = "true" }
        if !a.alt.isEmpty { p["alt_text_custom"] = a.alt }
        return try identificador(await graph.postArchivos("\(pag)/photos", p, archivos: [("source", URL(fileURLWithPath: a.ruta), "image/jpeg")]))
    }

    private func subirPorFases(_ ruta: String, _ a: Paquete.Archivo) async throws -> String {
        let ini = try await graph.post(ruta, ["upload_phase": "start"])
        guard let video = ini["video_id"] as? String else { throw ErrorNave("Facebook no abrió la subida del video.", reintentable: true) }
        let destino = ini["upload_url"] as? String ?? "https://rupload.facebook.com/video-upload/\(graph.version)/\(video)"
        try await graph.subir(destino, archivo: URL(fileURLWithPath: a.ruta))
        return video
    }

    private func esperarVideo(_ id: String) async throws {
        for i in 0..<100 {
            let e = try await graph.get(id, ["fields": "status"])["status"] as? [String: Any]
            let pub = e?["publishing_phase"] as? [String: Any]
            if (pub?["status"] as? String) == "complete" || (pub?["publish_status"] as? String) == "published" { return }
            for fase in ["uploading_phase", "processing_phase", "publishing_phase"] {
                if let f = e?[fase] as? [String: Any], f["status"] as? String == "error" {
                    let m = (f["error"] as? [String: Any])?["message"] as? String
                    throw ErrorNave("Facebook no pudo procesar el reel.", detalle: m)
                }
            }
            try await Task.sleep(for: .seconds(min(pausa * (1 + Double(i) / 6), pausa * 5)))
        }
        // Meta ya lo aceptó: seguir esperando no cambia el resultado.
    }

    // MARK: Cambios sobre lo ya programado en Meta

    public func moverProgramada(_ id: String, a fecha: Date) async throws {
        try await graph.post(id, ["scheduled_publish_time": "\(Int(fecha.timeIntervalSince1970))"])
    }
    public func quitar(_ id: String) async throws { try await graph.borrar(id) }
    public func comentar(_ id: String, _ texto: String) async throws { try await graph.post("\(id)/comments", ["message": texto]) }

    /// Consulta si una publicación programada en Facebook ya salió.
    public func yaSalio(_ id: String, clase: Tipo) async throws -> (Bool, String?) {
        if clase == .reel || (clase == .post && !id.contains("_")) {
            let r = try await graph.get(id, ["fields": "published,permalink_url"])
            let u = r["permalink_url"] as? String
            return (r["published"] as? Bool ?? false, u.map { $0.hasPrefix("/") ? "https://www.facebook.com\($0)" : $0 })
        }
        let r = try await graph.get(id, ["fields": "is_published,permalink_url"])
        return (r["is_published"] as? Bool ?? false, r["permalink_url"] as? String)
    }

    public func reacciones(_ id: String, red: Red) async throws -> (meGusta: Int?, comentarios: Int?) {
        if red == .instagram {
            let r = try await graph.get(id, ["fields": "like_count,comments_count"])
            return (r["like_count"] as? Int, r["comments_count"] as? Int)
        }
        let r = try await graph.get(id, ["fields": "likes.summary(true).limit(0),comments.summary(true).limit(0)"])
        func total(_ k: String) -> Int? { ((r[k] as? [String: Any])?["summary"] as? [String: Any])?["total_count"] as? Int }
        return (total("likes"), total("comments"))
    }
}

// MARK: - Conexión de cuentas

public struct PaginaDisponible: Identifiable, Hashable, Sendable {
    public var id: String
    public var nombre: String
    public var token: String
    public var instagramID: String?
    public var instagramUsuario: String?
    public var puedePublicar: Bool
}

public enum ConexionMeta {
    /// Incluye lo que Meta exige por dependencia: instagram_basic y pages_manage_engagement necesitan pages_read_user_content.
    public static let paraPublicar = ["pages_show_list", "pages_read_engagement", "pages_read_user_content", "pages_manage_posts", "pages_manage_engagement",
                                      "instagram_basic", "instagram_content_publish", "instagram_manage_comments", "business_management"]
    public static let paraMensajes = ["pages_messaging", "pages_manage_metadata", "instagram_manage_messages"]
    public static let paraMedir = ["ads_read", "read_insights", "instagram_manage_insights"]
    public static let paraWhatsApp = ["whatsapp_business_management", "whatsapp_business_messaging"]
    public static var permisos: [String] { paraPublicar + paraMensajes + paraMedir + paraWhatsApp }

    /// Si la app de Meta no tiene alguno de los permisos, Facebook rechaza la entrada completa. `soloPublicar` sirve de salida.
    public static func entrada(appID: String, version: String, estado: String, soloPublicar: Bool = false) -> URL? {
        var c = URLComponents(string: "https://www.facebook.com/\(version)/dialog/oauth")
        c?.queryItems = [.init(name: "client_id", value: appID),
                         .init(name: "redirect_uri", value: "https://www.facebook.com/connect/login_success.html"),
                         .init(name: "state", value: estado), .init(name: "response_type", value: "token"),
                         .init(name: "scope", value: (soloPublicar ? paraPublicar : permisos).joined(separator: ",")),
                         .init(name: "auth_type", value: "rerequest")]
        return c?.url
    }

    /// Cambia un permiso corto por uno largo. Los permisos de página que salen de uno largo no caducan.
    public static func alargar(_ graph: Graph, appID: String, secreto: String) async throws -> String {
        let r = try await graph.get("oauth/access_token", ["grant_type": "fb_exchange_token", "client_id": appID, "client_secret": secreto, "fb_exchange_token": graph.token])
        guard let t = r["access_token"] as? String else { throw ErrorNave("Meta no entregó el permiso largo.") }
        return t
    }

    /// Los permisos que la persona aceptó de verdad. Puede quitar alguno en la ventana de Facebook.
    public static func concedidos(_ graph: Graph) async throws -> Set<String> {
        let r = try await graph.get("me/permissions", ["limit": "200"])
        return Set((r["data"] as? [[String: Any]] ?? []).compactMap { $0["status"] as? String == "granted" ? $0["permission"] as? String : nil })
    }

    public static func paginas(_ graph: Graph) async throws -> [PaginaDisponible] {
        var todas: [PaginaDisponible] = []
        var despues: String?
        repeat {
            var q = ["fields": "id,name,access_token,tasks,instagram_business_account{id,username}", "limit": "100"]
            if let despues { q["after"] = despues }
            let r = try await graph.get("me/accounts", q)
            for p in r["data"] as? [[String: Any]] ?? [] {
                guard let id = p["id"] as? String, let n = p["name"] as? String, let t = p["access_token"] as? String else { continue }
                let ig = p["instagram_business_account"] as? [String: Any]
                let tareas = p["tasks"] as? [String] ?? []
                todas.append(.init(id: id, nombre: n, token: t, instagramID: ig?["id"] as? String, instagramUsuario: ig?["username"] as? String,
                                   puedePublicar: tareas.isEmpty || tareas.contains("CREATE_CONTENT")))
            }
            let pag = r["paging"] as? [String: Any]
            despues = pag?["next"] != nil ? (pag?["cursors"] as? [String: Any])?["after"] as? String : nil
        } while despues != nil
        return todas
    }

    /// Busca lugares para etiquetar la ubicación.
    public static func lugares(_ graph: Graph, _ texto: String) async throws -> [(id: String, nombre: String, detalle: String)] {
        let r = try await graph.get("pages/search", ["q": texto, "fields": "id,name,location"])
        return (r["data"] as? [[String: Any]] ?? []).compactMap { p in
            guard let id = p["id"] as? String, let n = p["name"] as? String, let l = p["location"] as? [String: Any] else { return nil }
            return (id, n, [l["street"], l["city"], l["country"]].compactMap { $0 as? String }.joined(separator: ", "))
        }
    }
}
