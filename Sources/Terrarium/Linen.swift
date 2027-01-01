import SceneKit
import Village

/// One repeat spans a place setting. Both hems share the same thread chart
/// and the same surface as the linen, even in the reflection.
enum Linen {
  private static let charts = [
    "apple": [
      "....k...ggg.", ".....k.ggg..", ".....k......", "..rrr.rrrr..",
      ".rrwrrrrrrr.", "rrwrrrrrrrrr", "rrwrrrrrrrrr", "rrrrrrrrrrrr",
      ".rrrrrrrrrr.", ".rrrrrrrrrr.", "..rrrrrrrr..", "...rr..rr...",
    ],
    "bee": [
      "....www..www....", "...wbbwwwwbbw...", "...wbbwwwwbbw...", ".k..wwwwwwww..k.",
      "..k..kkkkkk..k..", "...kkkyykkyykk..", "..kwkkyykkyykky.", "..kkkkyykkyykkyk",
      "...kkkyykkyykk..", ".....kkkkkk.....", ".....k..k..k....", "....k..k..k.....",
    ],
    "wave": [
      "..........www...", "...y....wwbbww..", "..yyy..wbbbbbw..", "...y..wbbbw.....",
      ".....wbbbw...w..", "....wbbbbbw.....", "...wbbtttbbw....", "..wbbtttttbbww..",
      "wwbbttttttttbbww", "bbbttttttttttbbb", "ttttttwwwwtttttt", ".wwww......wwww.",
    ],
  ]

  private static func weave(_ meal: Gathering, _ fabric: String) -> CGImage? {
    guard
      let c = CGContext(
        data: nil, width: 240, height: 520, bitsPerComponent: 8,
        bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    let trim = meal.thread ?? "BD733A"
    let ivory = "FFEBC0"
    func band(
      _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ tint: String, _ alpha: Double = 1
    ) {
      c.setFillColor(color(tint).withAlphaComponent(alpha).cgColor)
      c.fill(CGRect(x: x, y: y, width: w, height: h))
    }
    band(0, 0, 240, 520, fabric)
    for x in stride(from: 0.0, to: 240, by: 48) {
      band(x, 0, 24, 520, ivory, 0.1)
      band(x + 26, 0, 2, 520, ivory, 0.3)
    }
    for y in stride(from: 0.0, to: 520, by: 40) {
      band(0, y, 240, 20, ivory, 0.11)
      band(0, y + 22, 240, 2, ivory, 0.26)
    }
    // Soft contact under the plate, painted into the weave.
    c.setFillColor(color("351E19").withAlphaComponent(0.08).cgColor)
    for r in stride(from: 79.0, through: 99, by: 4) {
      c.fillEllipse(in: CGRect(x: 120 - r, y: 260 - r, width: r * 2, height: r * 2))
    }
    let yarn: [Character: String] = [
      "g": "499041", "r": "D73F21", "w": "FFFCED", "y": "FFB81D", "k": "492B22",
      "b": "68CDE3", "t": "227A88",
    ]
    for _ in 0..<2 {
      for y in [4.0, 86] {
        band(0, y, 240, 17, ivory)
        band(0, y + 3, 240, 11, trim)
        for x in stride(from: 2.0, to: 240, by: 10) { band(x, y + 7, 6, 3, ivory) }
      }
      // Leave the central embroidery absent on old cloth of unknown origin.
      if let motive = meal.hem, let chart = charts[motive] {
        for (row, line) in chart.enumerated() {
          let y = 81 - Double(row + 1) * 4.5
          let inset = 120 - Double(line.count) * 2.25
          for (column, cell) in line.enumerated() {
            guard let tint = yarn[cell] else { continue }
            let x = inset + Double(column) * 4.5
            band(x - 1, y - 1, 6.5, 6.5, "432E25", 0.65)
            band(x, y, 4.5, 4.5, tint)
            band(x, y + 3, 3, 1, ivory, 0.45)
          }
        }
      }
      for x in [0.0, 34, 63, 177, 206, 240] {
        let radius = x == 0 || x == 240 ? 18.0 : 9.0
        c.saveGState()
        c.translateBy(x: x, y: 53)
        c.rotate(by: .pi / 4)
        band(-radius, -radius, 2 * radius, 2 * radius, ivory)
        band(3 - radius, 3 - radius, 2 * radius - 6, 2 * radius - 6, trim)
        band(-3, -3, 6, 6, "FFBE5A")
        c.restoreGState()
      }
      c.translateBy(x: 0, y: 520)
      c.scaleBy(x: 1, y: -1)
    }
    for x in stride(from: 0.0, to: 240, by: 3) { band(x, 0, 1, 520, "543B34", 0.11) }
    for y in stride(from: 0.0, to: 520, by: 3) { band(0, y, 240, 1, ivory, 0.13) }
    return c.makeImage()
  }

  static func drape(_ meal: Gathering, fabric: String) -> SCNGeometry {
    typealias V = SIMD3<Float>
    var points = [SCNVector3]()
    var normals = [SCNVector3]()
    var uv = [CGPoint]()
    var indices = [Int32]()
    let across = 120
    for row in -26...26 {
      let travel = Double(abs(row)) * 0.02
      let side = row < 0 ? -1.0 : 1.0
      let curl = min(.pi / 2, max(0, travel - 0.28) / 0.04)
      let fall = max(0, travel - 0.28 - 0.04 * curl)
      for i in 0...across {
        let x = Double(i) * 0.02 - 1.2
        let fold = sin(34 * x + 3 * fall) + 0.43 * cos(53 * x)
        let sag = 0.032 * cos(13.09 * x) + 0.022 * fold
        let y = 0.04 * (cos(curl) - 1) - fall * (1 + sag)
        let z = min(0.28, travel) + 0.04 * sin(curl) + fall * (0.08 + 0.1 * fold)
        points.append(SCNVector3(x, y, side * z))
        uv.append(CGPoint(x: Double(i) / 24, y: Double(row + 26) / 52))
        if i > 0 && row > -26 {
          let b = Int32(points.count - 1)
          let a = b - Int32(across + 1)
          indices += [a - 1, b - 1, a, a, b - 1, b]
        }
      }
    }
    let stride = across + 1
    for i in points.indices {
      let dx = V(points[i % stride == across ? i : i + 1]) - V(points[i % stride == 0 ? i : i - 1])
      let dz =
        V(points[i + stride < points.count ? i + stride : i])
        - V(points[i < stride ? i : i - stride])
      normals.append(SCNVector3(simd_normalize(simd_cross(dz, dx))))
    }
    let mesh = SCNGeometry(
      sources: [.init(vertices: points), .init(normals: normals), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.lightingModel = .lambert
    m.isDoubleSided = true
    m.diffuse.contents = weave(meal, fabric)
    m.diffuse.wrapS = .repeat
    m.diffuse.mipFilter = .linear
    m.shaderModifiers = [
      .surface: """
      #pragma body
      _surface.emission.rgb = 0.21 * _surface.diffuse.rgb;
      """
    ]
    mesh.firstMaterial = m
    return mesh
  }
}
