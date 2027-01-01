import SceneKit
import Village

/// Lathe the crown, hatband and brim together. An optional offset at each
/// course lets the peak project forward and the soft crown lean to one side.
/// All the coloured fabric and piping share a single draw.
private struct HatForm {
  typealias V = SIMD3<Float>
  private var points = [SCNVector3]()
  private var normals = [SCNVector3]()
  private var uv = [CGPoint]()
  private var tints = [SIMD4<Float>]()
  private var indices = [Int32]()
  private let n = 64

  mutating func ring(
    _ r: Double, _ y: Double, _ tint: String,
    peak: Double = 0, folds: Int = 8, gather: Double = 0,
    ripple: Double = 0, tilt: Double = 0
  ) {
    let rgb = color(tint)
    let shade = SIMD4<Float>(
      pow(Float(rgb.redComponent), 2.2),
      pow(Float(rgb.greenComponent), 2.2),
      pow(Float(rgb.blueComponent), 2.2), 1)
    let row = points.count
    for i in 0...n {
      let u = Double(i) / Double(n)
      let a = 2 * Double.pi * u
      let front = max(0, cos(a))
      let fold = pow(0.5 + 0.5 * cos(Double(folds) * a), 3)
      let radius = r - gather * fold
      let height =
        y + ripple * (0.6 * sin(2 * a + 0.3) - 0.4 * cos(3 * a))
        - peak * 0.21 * front * front - gather * 0.25 * fold
      let p = SCNVector3(tilt + radius * sin(a), height, radius * cos(a) + peak * front * front)
      points.append(p)
      var v = 0.0
      if row > 0 {
        let prev = points.count - 2 - n
        v = uv[prev].y + Double(simd_distance(V(points[prev]), V(p)))
        if i > 0 {
          let k = Int32(row + i)
          let j = Int32(prev)
          indices += [j - 1, j, k, j - 1, k, k - 1]
        }
      }
      uv.append(CGPoint(x: u, y: v))
      let shadow = Float(min(0.36, gather * 24) * fold)
      tints.append(SIMD4<Float>(SIMD3<Float>(shade.x, shade.y, shade.z) * (1 - shadow), 1))
    }
  }

  mutating func mesh() -> SCNGeometry {
    let stride = n + 1
    for i in points.indices {
      let u = i % stride
      let a = V(points[u == 0 ? i + n - 1 : i - 1])
      let b = V(points[u == n ? i - n + 1 : i + 1])
      let c = V(points[i >= stride ? i - stride : i])
      let d = V(points[i + stride < points.count ? i + stride : i])
      normals.append(SCNVector3(simd_normalize(simd_cross(b - a, d - c))))
    }
    let colors = SCNGeometrySource(
      data: tints.withUnsafeBytes { Data($0) }, semantic: .color, vectorCount: tints.count,
      usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: 4, dataOffset: 0,
      dataStride: MemoryLayout<SIMD4<Float>>.stride)
    let mesh = SCNGeometry(
      sources: [
        .init(vertices: points), .init(normals: normals),
        .init(textureCoordinates: uv), colors,
      ],
      elements: [SCNGeometryElement(indices: indices, primitiveType: .triangles)])
    let cloth = SCNMaterial()
    cloth.diffuse.contents = NSColor.white
    cloth.lightingModel = .lambert
    cloth.shaderModifiers = [
      .surface: """
      #pragma body
      float2 st = _surface.diffuseTexcoord;
      float weft = sin(354.0*st.y + 0.28*sin(st.x*100.53));
      float slub = sin(238.76*st.x + 133.0*st.y) * cos(157.08*st.x - 87.0*st.y);
      _surface.diffuse.rgb *= 0.99 + 0.037*weft + 0.052*slub;
      _surface.emission.rgb = 0.11 * _surface.diffuse.rgb;
      """
    ]
    mesh.firstMaterial = cloth
    return mesh
  }
}

extension Villager {
  func hat(_ p: Person, trim: String) {
    let crown = head.add(0, 0.112, -0.009)
    crown.eulerAngles.z = p.name == "Alden" ? 0.1 : -0.045
    var form = HatForm()
    let details = Node()
    switch p.name {
    case "Alden", "Kit":
      // Soft eight-panel cap, with a short curved leather bill. Kit's
      // indigo and ochre echo the coat and scarf seen from the far shore.
      let kit = p.name == "Kit"
      let wool = kit ? "506981" : "906548"
      let shade = kit ? "293F54" : "553A2C"
      let rim = kit ? "7690A0" : "B98A60"
      let tilt = kit ? -0.009 : 0.021
      form.ring(0.163, -0.012, shade)
      form.ring(0.199, -0.018, shade)
      form.ring(0.203, -0.015, shade, peak: 0.067)
      form.ring(0.207, -0.008, rim, peak: 0.066)
      form.ring(0.201, 0.001, shade, peak: 0.045)
      form.ring(0.202, 0.008, shade)
      form.ring(0.204, 0.014, rim)
      form.ring(0.216, 0.017, shade, gather: 0.003)
      form.ring(0.225, 0.043, wool, peak: 0.014, gather: 0.006)
      form.ring(0.209, 0.077, wool, peak: 0.012, gather: 0.007)
      form.ring(0.157, 0.114, wool, gather: 0.006, tilt: tilt)
      form.ring(0.091, 0.132, wool, gather: 0.004, tilt: tilt)
      form.ring(0.016, 0.137, wool, tilt: tilt)
      form.ring(0.021, 0.142, shade, tilt: tilt)
      form.ring(0.015, 0.15, rim, tilt: tilt)
      form.ring(0.0001, 0.151, wool, tilt: tilt)
    case "Bram":
      form.ring(0.168, -0.009, "AB7951")
      form.ring(0.201, -0.014, "D3B185")
      form.ring(0.203, -0.007, trim)
      form.ring(0.198, 0.042, trim)
      form.ring(0.201, 0.051, "D0AC82")
      form.ring(0.231, 0.074, trim, folds: 16, gather: 0.018)
      form.ring(0.238, 0.118, trim, folds: 16, gather: 0.021, ripple: 0.012)
      form.ring(0.218, 0.165, trim, folds: 16, gather: 0.012, ripple: 0.016)
      form.ring(0.154, 0.199, trim, gather: 0.008, ripple: 0.01)
      form.ring(0.071, 0.205, trim, tilt: -0.02)
      form.ring(0.0001, 0.207, trim, tilt: -0.02)
    case "Elowen":
      form.ring(0.157, -0.004, "895834")
      form.ring(0.241, -0.019, "C08B48", ripple: 0.015)
      form.ring(0.278, -0.014, "B8843E", ripple: 0.022)
      form.ring(0.281, -0.006, "FFF2B1", ripple: 0.022)
      form.ring(0.274, 0.001, "EABE6E", ripple: 0.021)
      form.ring(0.197, 0.015, "EABE6E")
      form.ring(0.194, 0.021, p.coat)
      form.ring(0.19, 0.063, p.coat)
      form.ring(0.183, 0.067, "DFAD5D")
      form.ring(0.17, 0.115, "EABE6E")
      form.ring(0.143, 0.143, "F2CA78")
      form.ring(0.099, 0.15, "F2CA78")
      form.ring(0.0001, 0.143, "D8A054")
      for j in 0..<7 {
        let a = Double(j) * 2 * .pi / 7
        details.ball(
          0.13 + 0.029 * cos(a), 0.063 + 0.039 * sin(a), 0.151 - 0.027 * cos(a),
          0.023, 0.026, 0.022, "FFF3DA")
      }
      details.ball(0.144, 0.063, 0.164, 0.026, 0.026, 0.026, "FDA02E")
    default:
      details.ball(0, 0.076, -0.124, 0.11, 0.107, 0.11, "513028")
      form.ring(0.162, -0.018, "5C3231")
      form.ring(0.197, -0.021, p.coat)
      form.ring(0.201, -0.012, p.coat)
      form.ring(0.201, 0.001, trim)
      form.ring(0.2, 0.005, p.coat)
      form.ring(0.188, 0.034, p.coat)
      form.ring(0.143, 0.041, p.coat)
      for side in [-1.0, 1] {
        details.ball(
          -0.121 + side * 0.039, 0.034, 0.157 + side * 0.027,
          0.056, 0.033, 0.031, p.coat
        ).eulerAngles.z = side * 0.47
      }
      details.ball(-0.122, 0.021, 0.175, 0.028, 0.03, 0.025, trim)
    }
    crown.geometry = form.mesh()
    if !details.childNodes.isEmpty { crown.addChildNode(details.flattenedClone()) }
  }
}
