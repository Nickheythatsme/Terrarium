import SceneKit

/// All three joints are measured from the waterline. The caller supplies the
/// path and course while the bird can still swivel its neck to watch a neighbour.
final class Mallard {
  let root = Node()
  private let body: Node
  private let head: Node
  private let tail: Node
  private let offset: Double

  init(drake: Bool) {
    offset = drake ? 0 : 2.91
    body = Plumage.body(drake)
    head = Plumage.head(drake)
    tail = Plumage.tail(drake)
    root.name = drake ? "Mallard drake" : "Mallard hen"
    root.addChildNode(body)
    body.addChildNode(head)
    body.addChildNode(tail)
    head.position = SCNVector3(0, 0.134, 0.131)
    tail.position = SCNVector3(0, 0.082, -0.152)
    pose(time: 0, dabble: 0, glance: 0)
  }

  func pose(time: Double, dabble: Double, glance: Double) {
    let t = time + offset
    let dip = min(1, max(0, dabble))
    let reach = sin(.pi * dip)
    body.position.y = 0.005 * sin(2.1 * t) - 0.029 * dip
    body.eulerAngles.x = 0.021 * sin(2.43 * t) + 1.22 * dip
    body.eulerAngles.z = 0.032 * sin(3.8 * t) + 0.043 * dip * sin(8.5 * t)
    head.eulerAngles.x = 0.041 * sin(2.43 * t + 1.2) + 0.41 * reach + 0.24 * dip
    head.eulerAngles.y = glance * (1 - dip) + 0.078 * sin(1.63 * t)
    tail.eulerAngles.x = 0.039 * sin(2.74 * t) - 0.27 * dip
    tail.eulerAngles.y = (0.044 + 0.11 * dip) * sin(8.4 * t)
  }
}

/// Bake the markings into vertex colours, including the eye catchlights and
/// pale feather margins. One material per moving part even for the mottled hen.
private struct Plumage {
  typealias V = SIMD3<Float>
  private var mesh = PetalMesh()
  private var colours = [SIMD4<Float>]()
  private static let dark = V(0.021, 0.015, 0.019)
  private static let buff = V(0.87, 0.54, 0.24)
  private static let umber = V(0.164, 0.065, 0.026)
  private static let ivory = V(0.97, 0.89, 0.69)
  private static let green = V(0.014, 0.227, 0.13)
  private static let slate = V(0.12, 0.112, 0.114)

  private mutating func oval(_ p: V, _ size: V, _ paint: V, _ pitch: Float = 0) {
    mesh.ellipsoid(p, size, simd_quatf(angle: pitch, axis: [1, 0, 0]))
    colours.append(contentsOf: repeatElement(SIMD4<Float>(paint, 1), count: mesh.points.count - colours.count))
  }

  /// Cross sections along the keel. Use the tangent of the neighbouring
  /// rings for the slope of the rump, crown, breast and spoon-shaped bill.
  private mutating func loft(_ sections: [(z: Float, y: Float, width: Float, height: Float, tint: V)]) {
    let sides = 16
    for (i, s) in sections.enumerated() {
      let back = sections[max(i-1, 0)]
      let front = sections[min(i+1, sections.count-1)]
      let start = Int32(mesh.points.count)
      for j in 0..<sides {
        let a = Float(j) * 2 * .pi / Float(sides)
        let x = cos(a), y = sin(a)
        let along = V(x * (front.width - back.width),
                      front.y - back.y + y * (front.height - back.height), front.z - back.z)
        let across = V(-s.width * y, s.height * x, 0)
        let n = simd_normalize(simd_cross(across, along))
        mesh.points.append(SCNVector3(V(x * s.width, s.y + y * s.height, s.z)))
        mesh.normals.append(SCNVector3(n))
        colours.append(SIMD4<Float>(s.tint * (0.83 + 0.17 * y), 1))
        guard i > 0 else { continue }
        let k = start + Int32(j), h = start + Int32((j + 1) % sides), stride = Int32(sides)
        mesh.indices += [k-stride, h-stride, k, h-stride, h, k]
      }
    }
  }

  private func node() -> Node {
    let tint = SCNGeometrySource(data: colours.withUnsafeBytes { Data($0) }, semantic: .color,
      vectorCount: colours.count, usesFloatComponents: true, componentsPerVector: 4,
      bytesPerComponent: 4, dataOffset: 0, dataStride: MemoryLayout<SIMD4<Float>>.stride)
    let geo = SCNGeometry(sources: [.init(vertices: mesh.points), .init(normals: mesh.normals), tint],
      elements: [SCNGeometryElement(indices: mesh.indices, primitiveType: .triangles)])
    let mat = SCNMaterial()
    mat.diffuse.contents = NSColor.white
    mat.lightingModel = .lambert
    mat.shaderModifiers = [.surface: """
      #pragma body
      _surface.emission.rgb = 0.32 * _surface.diffuse.rgb;
      """]
    geo.firstMaterial = mat
    return Node(geometry: geo)
  }

  static func body(_ drake: Bool) -> Node {
    var bird = Plumage()
    let breast = drake ? V(0.39, 0.093, 0.042) : buff * 0.74
    let flank = drake ? V(0.67, 0.63, 0.52) : V(0.59, 0.30, 0.114)
    let rump = drake ? dark : umber
    bird.loft([
      (-0.218, 0.082, 0.003, 0.004, rump), (-0.194, 0.059, 0.064, 0.052, rump),
      (-0.145, 0.043, 0.098, 0.081, rump), (-0.125, 0.043, 0.105, 0.087, flank),
      (-0.075, 0.042, 0.116, 0.095, flank), (0.005, 0.041, 0.126, 0.100, flank),
      (0.068, 0.044, 0.118, 0.099, flank), (0.089, 0.050, 0.114, 0.097, breast),
      (0.139, 0.057, 0.093, 0.097, breast), (0.180, 0.061, 0.069, 0.079, breast),
      (0.204, 0.066, 0.042, 0.052, breast), (0.211, 0.064, 0.002, 0.003, breast)
    ])
    bird.oval([0, 0.116, -0.038], [0.098, 0.047, 0.152], drake ? slate : umber)
    for side: Float in [-1, 1] {
      // The blue speculum sits between two narrow white bars underneath
      // overlapping mantle feathers on both sexes.
      bird.oval([0.080 * side, 0.086, -0.047], [0.052, 0.055, 0.15], drake ? slate : umber, 0.061)
      bird.oval([0.109 * side, 0.072, -0.092], [0.026, 0.026, 0.067], ivory, 0.14)
      bird.oval([0.113 * side, 0.073, -0.09], [0.024, 0.022, 0.053], V(0.036, 0.089, 0.46), 0.14)
      for i in 0..<4 {
        let f = Float(i)
        let x = (0.055 + 0.018 * f) * side
        let y = 0.137 - 0.011 * f
        let tint = drake ? V(0.40, 0.36, 0.30) : buff
        bird.oval([x, y, -0.042], [0.028, 0.019, 0.133], tint, 0.046)
        bird.oval([x, y+0.004, -0.031], [0.027, 0.018, 0.119], drake ? slate * 1.7 : umber, 0.046)
        if !drake {
          for j in 0..<4 {
            let z = 0.067 - Float(j) * 0.048 - 0.009 * Float(i % 2)
            bird.oval([x, y+0.022-0.046*z, z], [0.009, 0.002, 0.016], buff * 0.77, 0.046)
          }
        }
      }
    }
    return bird.node()
  }

  static func head(_ drake: Bool) -> Node {
    var bird = Plumage()
    let cheek = drake ? green : buff
    let cap = drake ? V(0.009, 0.094, 0.086) : umber
    let bill = drake ? V(1, 0.59, 0.042) : V(0.94, 0.29, 0.048)
    bird.oval([0, 0.018, 0.006], [0.058, 0.075, 0.055], cheek, 0.21)
    if drake { bird.oval([0, 0.015, 0.002], [0.061, 0.014, 0.059], ivory) }
    bird.loft([
      (-0.058, 0.095, 0.003, 0.003, cap), (-0.046, 0.100, 0.039, 0.047, cap),
      (-0.020, 0.102, 0.058, 0.062, cheek), (0.012, 0.104, 0.068, 0.072, cheek),
      (0.041, 0.103, 0.066, 0.070, cheek), (0.068, 0.10, 0.055, 0.056, cheek),
      (0.088, 0.094, 0.035, 0.036, cheek), (0.094, 0.09, 0.002, 0.003, cheek)
    ])
    bird.oval([0, 0.138, 0.012], [0.058, 0.042, 0.069], cap)
    bird.loft([
      (0.065, 0.088, 0.037, 0.025, bill), (0.093, 0.083, 0.034, 0.021, bill),
      (0.126, 0.074, 0.032, 0.013, bill), (0.148, 0.071, 0.035, 0.012, bill),
      (0.166, 0.07, 0.026, 0.009, bill), (0.174, 0.068, 0.002, 0.002, dark)
    ])
    if !drake { bird.oval([0, 0.09, 0.113], [0.019, 0.008, 0.031], umber, 0.26) }
    for side: Float in [-1, 1] {
      if !drake {
        bird.oval([0.063 * side, 0.109, 0.016], [0.008, 0.011, 0.050], umber, -0.06)
      }
      bird.oval([0.063 * side, 0.115, 0.044], V(repeating: 0.013), dark)
      bird.oval([0.074 * side, 0.119, 0.049], V(repeating: 0.0036), ivory)
      bird.oval([0.021 * side, 0.095, 0.101], [0.004, 0.003, 0.008], umber, 0.24)
    }
    return bird.node()
  }

  static func tail(_ drake: Bool) -> Node {
    var bird = Plumage()
    for i in -3...3 {
      let f = Float(i)
      let feather = drake ? ivory : buff
      bird.oval([0.017*f, 0.015, -0.055], [0.021, 0.012, 0.078], feather, 0.31)
      bird.oval([0.017*f, 0.024, -0.047], [0.02, 0.013, 0.073], drake ? dark : umber, 0.31)
    }
    if drake {
      for i in 0..<6 {
        let a = Float(i) * 0.72
        bird.oval([0, 0.061 - 0.023*cos(a), -0.081 - 0.022*sin(a)],
                  [0.013, 0.008, 0.016], dark, a)
      }
    }
    return bird.node()
  }
}
