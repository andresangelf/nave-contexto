import SwiftUI
import AVFoundation
import NaveCore

/// Reproduce el tramo elegido de un video, en bucle y sin controles del sistema.
struct Reproductor: NSViewRepresentable {
    var url: URL, inicio: Double, fin: Double?, silencio: Bool, llenar: Bool
    final class Vista: NSView {
        let jugador = AVPlayer(), capa = AVPlayerLayer()
        var clave = "", vigia: Any?, tope: Any?
        override init(frame f: NSRect) { super.init(frame: f); wantsLayer = true; capa.player = jugador; layer = capa }
        required init?(coder: NSCoder) { nil }
        func parar() { jugador.pause(); if let v = vigia { NotificationCenter.default.removeObserver(v) }; if let t = tope { jugador.removeTimeObserver(t) }; vigia = nil; tope = nil }
    }
    func makeNSView(context: Context) -> Vista { Vista() }
    func updateNSView(_ v: Vista, context: Context) {
        v.capa.videoGravity = llenar ? .resizeAspectFill : .resizeAspect; v.jugador.isMuted = silencio
        let k = "\(url.path)-\(inicio)-\(fin ?? -1)"
        guard v.clave != k else { return }
        v.parar(); v.clave = k
        let i = AVPlayerItem(url: url), a = CMTime(seconds: inicio, preferredTimescale: 600)
        if let fin { i.forwardPlaybackEndTime = CMTime(seconds: fin, preferredTimescale: 600) }
        v.jugador.replaceCurrentItem(with: i); v.jugador.seek(to: a, toleranceBefore: .zero, toleranceAfter: .zero); v.jugador.play()
        v.vigia = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: i, queue: .main) { [weak v] _ in MainActor.assumeIsolated { v?.jugador.seek(to: a, toleranceBefore: .zero, toleranceAfter: .zero); v?.jugador.play() } }
    }
    static func dismantleNSView(_ v: Vista, coordinator: ()) { v.parar() }
}
