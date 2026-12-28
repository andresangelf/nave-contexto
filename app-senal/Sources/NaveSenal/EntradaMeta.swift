import SwiftUI
import WebKit
import NaveCore

/// Entrada con Facebook en una ventana propia. No guarda cookies ni ve la contraseña:
/// solo lee el permiso que Facebook devuelve en la dirección final.
struct EntradaMeta: View {
    @Environment(Mesa.self) var mesa
    @Environment(\.dismiss) var cerrar
    var listo: (String) -> Void
    var cancelar: (() -> Void)?
    @State private var sitio = "www.facebook.com"
    @State private var error: String?
    @State private var soloPublicar = false
    private let estado = UUID().uuidString
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("Entrar con Facebook").font(Letra.std(18, 650)).foregroundStyle(Tono.tinta)
                Text(sitio).font(Letra.mono(13)).foregroundStyle(Tono.suave)
                Spacer()
                if !soloPublicar { Button("Pedir solo publicación") { error = nil; soloPublicar = true }.buttonStyle(.texto).help("Úsalo si Facebook dice que un permiso no es válido. Los mensajes y las campañas se agregan después.") }
                Button("Cancelar") { cancelar?() ?? cerrar() }.buttonStyle(.secundario).keyboardShortcut(.cancelAction)
            }.padding(16)
            Raya()
            if let error { Vacio(titulo: "No se completó la conexión", detalle: error, boton: "Cerrar") { cancelar?() ?? cerrar() } }
            else if let u = ConexionMeta.entrada(appID: mesa.central.preferencias.appID, version: mesa.central.preferencias.versionAPI, estado: estado, soloPublicar: soloPublicar) {
                Navegador(url: u, estado: estado, sitio: $sitio, error: $error, listo: listo).id(soloPublicar)
            }
        }.frame(width: 780, height: 720).background(Tono.fondo)
    }
}

private struct Navegador: NSViewRepresentable {
    var url: URL, estado: String
    @Binding var sitio: String
    @Binding var error: String?
    var listo: (String) -> Void
    func makeCoordinator() -> Guia { Guia(self) }
    func makeNSView(context: Context) -> WKWebView {
        let c = WKWebViewConfiguration(); c.websiteDataStore = .nonPersistent()
        let w = WKWebView(frame: .zero, configuration: c); w.navigationDelegate = context.coordinator; w.load(URLRequest(url: url))
        return w
    }
    func updateNSView(_ v: WKWebView, context: Context) {}

    final class Guia: NSObject, WKNavigationDelegate {
        let p: Navegador
        private var hecho = false
        init(_ p: Navegador) { self.p = p }
        func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let u = a.request.url else { return .cancel }
            if u.host() == "www.facebook.com", u.path() == "/connect/login_success.html" { terminar(u); return .cancel }
            return u.scheme == "https" || u.scheme == "about" ? .allow : .cancel
        }
        func webView(_ w: WKWebView, didCommit n: WKNavigation!) { p.sitio = w.url?.host() ?? "" }
        func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { if !hecho, (e as NSError).code != NSURLErrorCancelled, (e as NSError).code != 102 { p.error = "No hay conexión con Facebook. Revisa el internet e intenta otra vez." } }
        private func terminar(_ u: URL) {
            guard !hecho else { return }; hecho = true
            var c = URLComponents(); c.percentEncodedQuery = [u.fragment(percentEncoded: true), u.query(percentEncoded: true)].compactMap { $0 }.joined(separator: "&")
            let v = Dictionary((c.queryItems ?? []).map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { a, _ in a })
            guard v["state"] == p.estado else { p.error = "La respuesta no corresponde a esta ventana. Intenta otra vez."; return }
            if let t = v["access_token"], !t.isEmpty { p.listo(t) } else { p.error = v["error_description"]?.replacingOccurrences(of: "+", with: " ") ?? "Facebook no entregó el permiso." }
        }
    }
}
