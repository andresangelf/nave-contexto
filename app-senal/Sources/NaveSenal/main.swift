import SwiftUI
import NaveCore

Letra.registrar()
let argumentos = CommandLine.arguments
func valor(_ n: String) -> String? { argumentos.firstIndex(of: n).flatMap { argumentos.indices.contains($0 + 1) ? argumentos[$0 + 1] : nil } }

// Una opción mal escrita no debe abrir la app con los datos de verdad.
let opciones: Set = ["--instantanea", "--icono-lleno", "--icono", "--vincular", "--recorrido", "--medios", "--meta", "--respuestas", "--solo", "--llaves"]
if let mala = argumentos.dropFirst().first(where: { $0.hasPrefix("--") && !opciones.contains($0) }) { print("No conozco la opción \(mala)."); exit(2) }

MainActor.assumeIsolated {
    if let d = valor("--instantanea") { Instantaneas.correr(a: URL(fileURLWithPath: d), medios: valor("--medios").map { URL(fileURLWithPath: $0) }, solo: valor("--solo")) }
    else if let d = valor("--icono-lleno") { Instantaneas.iconoLleno(a: URL(fileURLWithPath: d)) }
    else if let d = valor("--icono") { Instantaneas.icono(a: URL(fileURLWithPath: d)) }
    else if let q = valor("--llaves") { LineaDeComandos.llaves(q) }
    else if let u = valor("--vincular") { LineaDeComandos.vincular(u) }
    else { NaveSenalApp.main() }
}
