// recorte <foto> <mascara.png> objeto|persona : mascara de primer plano con Vision (en la propia Mac)
import Foundation
import Vision
import CoreImage
import ImageIO
import UniformTypeIdentifiers
let a = CommandLine.arguments
let url = URL(fileURLWithPath: a[1]), out = URL(fileURLWithPath: a[2]), modo = a[3]
let opts: [CIImageOption: Any] = [.applyOrientationProperty: true]
guard let ci = CIImage(contentsOf: url, options: opts) else { fatalError("no abre la foto") }
let h = VNImageRequestHandler(ciImage: ci, options: [:]); let ctx = CIContext()
func save(_ b: CVPixelBuffer) {
  var m = CIImage(cvPixelBuffer: b); let e = m.extent
  let sx = ci.extent.width / e.width, sy = ci.extent.height / e.height
  if sx != 1 || sy != 1 { m = m.samplingLinear().transformed(by: CGAffineTransform(scaleX: sx, y: sy)) }
  let cg = ctx.createCGImage(m, from: CGRect(origin: .zero, size: ci.extent.size), format: .L8, colorSpace: CGColorSpace(name: CGColorSpace.linearGray)!)!
  let d = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(d, cg, nil); CGImageDestinationFinalize(d)
  print("mascara", Int(e.width), "x", Int(e.height), "->", cg.width, "x", cg.height)
}
if modo == "persona" {
  let r = VNGeneratePersonSegmentationRequest(); r.qualityLevel = .accurate; r.outputPixelFormat = kCVPixelFormatType_OneComponent8
  try h.perform([r]); save(r.results!.first!.pixelBuffer)
} else {
  let r = VNGenerateForegroundInstanceMaskRequest(); try h.perform([r])
  guard let o = r.results?.first else { fatalError("sin primer plano") }
  print("instancias", o.allInstances.map { $0 })
  let idx = a.count > 4 ? IndexSet(a[4].split(separator: ",").map { Int($0)! }) : o.allInstances
  save(try o.generateScaledMaskForImage(forInstances: idx, from: h))
}
