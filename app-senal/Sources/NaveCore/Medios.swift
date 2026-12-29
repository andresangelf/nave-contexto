import Foundation
import AVFoundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

public struct Fotograma: @unchecked Sendable { public let imagen: CGImage; public init(_ i: CGImage) { imagen = i } }

public enum GeometriaEncuadre {
    /// Parte del original que se ve, en proporción de 0 a 1. Solo aplica a «llenar».
    public static func recorte(ancho: Double, alto: Double, proporcion: Double, _ e: Encuadre) -> CGRect {
        guard ancho > 0, alto > 0 else { return CGRect(x: 0, y: 0, width: 1, height: 1) }
        let origen = ancho / alto
        var w = 1.0, h = 1.0
        if origen > proporcion { w = proporcion / origen } else { h = origen / proporcion }
        let z = min(max(e.acercamiento, 1), 4)
        w /= z; h /= z
        let x = (1 - w) / 2 * (1 + min(max(e.x, -1), 1))
        let y = (1 - h) / 2 * (1 + min(max(e.y, -1), 1))
        return CGRect(x: x, y: y, width: w, height: h)
    }
    /// Tamaño final en píxeles. Nunca agranda más de lo necesario y respeta los 1080 que piden las redes.
    public static func lienzo(_ proporcion: Double, anchoDisponible: Double) -> CGSize {
        let ancho = min(max(1080, anchoDisponible), 1440)
        func par(_ v: Double) -> Double { (v / 2).rounded() * 2 }
        if abs(proporcion - 9.0 / 16.0) < 0.001 { return CGSize(width: 1080, height: 1920) }
        return CGSize(width: par(ancho), height: par(ancho / proporcion))
    }
}

public enum Medios {
    public static let extensionesImagen: Set<String> = ["jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "webp", "bmp", "gif"]
    public static let extensionesVideo: Set<String> = ["mp4", "mov", "m4v"]
    public static func admite(_ u: URL) -> Bool { let e = u.pathExtension.lowercased(); return extensionesImagen.contains(e) || extensionesVideo.contains(e) }

    // MARK: Leer

    public static func inspeccionar(_ u: URL, archivo: String, marca: Marca?) async throws -> Medio {
        let peso = (try? FileManager.default.attributesOfItem(atPath: u.path)[.size] as? Int64) ?? 0
        let nombre = u.deletingPathExtension().lastPathComponent
        if extensionesVideo.contains(u.pathExtension.lowercased()) {
            let a = AVURLAsset(url: u)
            guard let v = try await a.loadTracks(withMediaType: .video).first else { throw ErrorNave("Ese archivo no tiene video.") }
            let (t, tr, fps, fd) = try await v.load(.naturalSize, .preferredTransform, .nominalFrameRate, .formatDescriptions)
            let r = CGRect(origin: .zero, size: t).applying(tr)
            let d = try await a.load(.duration).seconds
            let audio = !(try await a.loadTracks(withMediaType: .audio)).isEmpty
            let codec = fd.first.map { cuatro(CMFormatDescriptionGetMediaSubType($0)) }
            return Medio(archivo: archivo, nombre: nombre, clase: .video, ancho: Int(abs(r.width)), alto: Int(abs(r.height)), peso: peso,
                         duracion: d, fps: Double(fps), codec: codec, tieneAudio: audio, marca: marca)
        }
        guard let s = CGImageSourceCreateWithURL(u as CFURL, nil), let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any],
              let w = p[kCGImagePropertyPixelWidth] as? Int, let h = p[kCGImagePropertyPixelHeight] as? Int else { throw ErrorNave("No se pudo abrir la imagen.") }
        let girada = (p[kCGImagePropertyOrientation] as? Int ?? 1) >= 5
        return Medio(archivo: archivo, nombre: nombre, clase: .imagen, ancho: girada ? h : w, alto: girada ? w : h, peso: peso, marca: marca)
    }

    private static func cuatro(_ c: FourCharCode) -> String {
        String(bytes: [24, 16, 8, 0].map { UInt8((c >> $0) & 0xFF) }, encoding: .ascii)?.trimmingCharacters(in: .whitespaces) ?? ""
    }

    /// Imagen con la orientación correcta y un lado máximo.
    public static func imagen(_ u: URL, maximo: Int) -> CGImage? {
        guard let s = CGImageSourceCreateWithURL(u as CFURL, nil) else { return nil }
        let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                  kCGImageSourceThumbnailMaxPixelSize: maximo, kCGImageSourceShouldCacheImmediately: true]
        return CGImageSourceCreateThumbnailAtIndex(s, 0, o as CFDictionary)
    }

    public static func cuadro(_ u: URL, segundo: Double, maximo: CGFloat) async -> Fotograma? {
        let g = AVAssetImageGenerator(asset: AVURLAsset(url: u))
        g.appliesPreferredTrackTransform = true
        g.maximumSize = CGSize(width: maximo, height: maximo)
        g.requestedTimeToleranceBefore = CMTime(seconds: 0.15, preferredTimescale: 600)
        g.requestedTimeToleranceAfter = CMTime(seconds: 0.15, preferredTimescale: 600)
        if let r = try? await g.image(at: CMTime(seconds: max(0, segundo), preferredTimescale: 600)) { return Fotograma(r.image) }
        g.requestedTimeToleranceBefore = .positiveInfinity; g.requestedTimeToleranceAfter = .positiveInfinity
        return (try? await g.image(at: .zero)).map { Fotograma($0.image) }
    }

    // MARK: Preparar

    public static func color(_ hex: String) -> CGColor {
        let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0x012436
        return CGColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    /// Deja una imagen lista: orientación, encuadre, sRGB y JPEG por debajo del peso pedido.
    public static func prepararImagen(_ u: URL, proporcion: Double?, encuadre: Encuadre, pesoMaximo: Int64, destino: URL) throws -> Int64 {
        guard let cg = imagen(u, maximo: 4096) else { throw ErrorNave("No se pudo abrir la imagen.") }
        let w = Double(cg.width), h = Double(cg.height)
        let r = proporcion ?? (w / h)
        let zona = encuadre.modo == .llenar ? GeometriaEncuadre.recorte(ancho: w, alto: h, proporcion: r, encuadre) : CGRect(x: 0, y: 0, width: 1, height: 1)
        let lienzo = GeometriaEncuadre.lienzo(r, anchoDisponible: zona.width * w)
        guard let c = CGContext(data: nil, width: Int(lienzo.width), height: Int(lienzo.height), bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw ErrorNave("No hay memoria para preparar la imagen.") }
        c.interpolationQuality = .high
        c.setFillColor(encuadre.modo == .ajustar ? color(encuadre.fondo) : color("FFFFFF"))
        c.fill(CGRect(origin: .zero, size: lienzo))
        if encuadre.modo == .llenar {
            let e = lienzo.width / (zona.width * w)
            let alto = h * e
            // CoreGraphics cuenta desde abajo
            c.draw(cg, in: CGRect(x: -zona.minX * w * e, y: lienzo.height - alto + zona.minY * h * e, width: w * e, height: alto))
        } else {
            let e = min(lienzo.width / w, lienzo.height / h)
            c.draw(cg, in: CGRect(x: (lienzo.width - w * e) / 2, y: (lienzo.height - h * e) / 2, width: w * e, height: h * e))
        }
        guard let final = c.makeImage() else { throw ErrorNave("No se pudo preparar la imagen.") }
        return try guardarJPEG(final, pesoMaximo: pesoMaximo, destino: destino)
    }
    /// Una foto para un mensaje: completa, sin agrandarla, sobre blanco si era transparente. Los datos de la cámara y la ubicación no pasan.
    public static func prepararFoto(_ u: URL, ladoMaximo: Int, pesoMaximo: Int64, destino: URL) throws -> Int64 {
        guard let cg = imagen(u, maximo: ladoMaximo) else { throw ErrorNave("No se pudo abrir la imagen.") }
        let r = CGRect(x: 0, y: 0, width: cg.width, height: cg.height)
        guard let c = CGContext(data: nil, width: cg.width, height: cg.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw ErrorNave("No hay memoria para preparar la imagen.") }
        c.setFillColor(color("FFFFFF")); c.fill(r); c.draw(cg, in: r)
        guard let final = c.makeImage() else { throw ErrorNave("No se pudo preparar la imagen.") }
        return try guardarJPEG(final, pesoMaximo: pesoMaximo, destino: destino)
    }
    private static func guardarJPEG(_ final: CGImage, pesoMaximo: Int64, destino: URL) throws -> Int64 {
        for calidad in [0.92, 0.85, 0.78, 0.7, 0.6, 0.5] {
            let d = NSMutableData()
            guard let t = CGImageDestinationCreateWithData(d, UTType.jpeg.identifier as CFString, 1, nil) else { break }
            CGImageDestinationAddImage(t, final, [kCGImageDestinationLossyCompressionQuality: calidad] as CFDictionary)
            guard CGImageDestinationFinalize(t) else { break }
            if Int64(d.length) <= pesoMaximo { try (d as Data).write(to: destino); return Int64(d.length) }
        }
        throw ErrorNave("La imagen no baja del peso que pide la red.")
    }

    /// Deja un video listo: recorte de tiempo, encuadre, sin audio si se pide, MP4 y por debajo del peso.
    public static func prepararVideo(_ u: URL, medio: Medio, pieza: Pieza, proporcion: Double?, pesoMaximo: Int64, destino: URL,
                                     progreso: (@Sendable (Double) -> Void)? = nil) async throws -> Int64 {
        let a = AVURLAsset(url: u)
        guard let vt = try await a.loadTracks(withMediaType: .video).first else { throw ErrorNave("Ese archivo no tiene video.") }
        let total = try await a.load(.duration).seconds
        let ini = min(max(0, pieza.inicio), max(0, total - 0.1)), fin = min(pieza.fin ?? total, total)
        let rango = CMTimeRange(start: CMTime(seconds: ini, preferredTimescale: 600), end: CMTime(seconds: max(fin, ini + 0.1), preferredTimescale: 600))

        let comp = AVMutableComposition()
        guard let cv = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else { throw ErrorNave("No se pudo preparar el video.") }
        try cv.insertTimeRange(rango, of: vt, at: .zero)
        let (tam, tr, fps) = try await vt.load(.naturalSize, .preferredTransform, .nominalFrameRate)
        cv.preferredTransform = tr
        if !pieza.sinAudio, let at = try await a.loadTracks(withMediaType: .audio).first,
           let ca = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
            try? ca.insertTimeRange(rango, of: at, at: .zero)
        }

        let w = Double(medio.ancho), h = Double(medio.alto)
        let r = proporcion ?? (w / h)
        let sinCambios = abs(w / h - r) < 0.01 && pieza.encuadre.acercamiento <= 1.001
        let duracion = rango.duration.seconds
        let pesoEstimado = total > 0 ? Double(medio.peso) * duracion / total : Double(medio.peso)
        let codecBueno = ["avc1", "avc3", "hvc1", "hev1"].contains(medio.codec ?? "")
        let ligero = sinCambios && codecBueno && w <= 1920 && h <= 1920 && pesoEstimado < Double(pesoMaximo) * 0.95 && (fps >= 23 && fps <= 60.5)

        try? FileManager.default.removeItem(at: destino)
        let preset = ligero ? AVAssetExportPresetPassthrough : AVAssetExportPresetHighestQuality
        guard let s = AVAssetExportSession(asset: comp, presetName: preset) else { throw ErrorNave("Esta Mac no puede convertir el video.") }
        s.shouldOptimizeForNetworkUse = true
        if !ligero {
            s.fileLengthLimit = Int64(Double(pesoMaximo) * 0.94)
            var lienzo = GeometriaEncuadre.lienzo(r, anchoDisponible: min(w, 1080))
            if lienzo.width > 1080 { lienzo = CGSize(width: 1080, height: (1080 / r / 2).rounded() * 2) }
            let vc = AVMutableVideoComposition()
            vc.renderSize = lienzo
            vc.frameDuration = CMTime(value: 1, timescale: CMTimeScale(min(max(Int(fps.rounded()), 24), 60)))
            vc.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
            vc.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
            vc.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
            let ins = AVMutableVideoCompositionInstruction()
            ins.timeRange = CMTimeRange(start: .zero, duration: comp.duration)
            ins.backgroundColor = color(pieza.encuadre.fondo)
            let capa = AVMutableVideoCompositionLayerInstruction(assetTrack: cv)
            let caja = CGRect(origin: .zero, size: tam).applying(tr)
            var t = tr.concatenating(CGAffineTransform(translationX: -caja.minX, y: -caja.minY))
            if pieza.encuadre.modo == .llenar {
                let z = GeometriaEncuadre.recorte(ancho: w, alto: h, proporcion: r, pieza.encuadre)
                let e = lienzo.width / (z.width * w)
                t = t.concatenating(CGAffineTransform(scaleX: e, y: e)).concatenating(CGAffineTransform(translationX: -z.minX * w * e, y: -z.minY * h * e))
            } else {
                let e = min(lienzo.width / w, lienzo.height / h)
                t = t.concatenating(CGAffineTransform(scaleX: e, y: e)).concatenating(CGAffineTransform(translationX: (lienzo.width - w * e) / 2, y: (lienzo.height - h * e) / 2))
            }
            capa.setTransform(t, at: .zero)
            ins.layerInstructions = [capa]
            vc.instructions = [ins]
            s.videoComposition = vc
        }
        nonisolated(unsafe) let sesion = s
        let vigia = progreso.map { p in Task { for await e in sesion.states(updateInterval: 0.3) { if case .exporting(let g) = e { p(g.fractionCompleted) } } } }
        defer { vigia?.cancel() }
        do { try await sesion.export(to: destino, as: .mp4) } catch { throw ErrorNave("No se pudo convertir el video.", detalle: error.localizedDescription) }
        let peso = (try? FileManager.default.attributesOfItem(atPath: destino.path)[.size] as? Int64) ?? 0
        guard peso > 0 else { throw ErrorNave("La conversión del video quedó vacía.") }
        if let d = try? await AVURLAsset(url: destino).load(.duration).seconds, d < duracion - 1 {
            throw ErrorNave("El video es demasiado largo para el límite de \(pesoMaximo / 1_000_000) MB. Recórtalo.")
        }
        return peso
    }
}
