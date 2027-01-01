import SceneKit
import Village

/// One mesh per harvest stop. The second texture coordinate records the
/// plant's root height so stems stay planted on the sloping stream bank.
final class Wheat {
  let node = Node()
  private var crops = [Node]()
  private let stack = Node()
  private let bundle = Node()
  private var shown = -1
  init() {
    for strip in 0..<3 {
      for section in 0..<GrainMill.sections {
        let row = makeRow(strip, section)
        crops.append(row)
        node.addChildNode(row)
      }
    }
    node.addChildNode(stack)
    node.addChildNode(bundle)
    stack.position = SCNVector3(-5.32, 0.17, -0.51)
    bundle.position = SCNVector3(-5.62, 0.28, -0.52)
    bundle.cargo("sheaf")
    bundle.eulerAngles.z = 0.24
  }

  private func makeRow(_ strip: Int, _ section: Int) -> Node {
    var verts = [SCNVector3]()
    var uv = [CGPoint]()
    var faces = [Int32]()
    var seed = UInt64(197 + strip * 4 + section)
    func rand() -> Double {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1
      return Double(seed >> 11) / 9_007_199_254_740_992
    }
    for i in (section * 21)..<((section + 1) * 21) {
      let row = 6.008 + Double(strip) * 0.218 + rand() * 0.19
      let z = -0.61 - (Double(i) + rand()) * 0.023
      // Leave the approach to the brook clear, with stalks along the east edge.
      let x = row + max(0, 6.30 - row) * 0.92 * Ground.fade((z + 1.86) / 0.38)
      let base = Ground.height(x, z) - 0.028
      let h = 0.39 + rand() * 0.27
      let lean = 0.095 * (rand() - 0.5)
      let shade = rand() * 0.35 - 0.14
      func ribbon(
        _ low: Double, _ high: Double, _ width: Double, _ reach: Double, _ tint: Double,
        _ angle: Double
      ) {
        let start = Int32(verts.count)
        for step in 0...3 {
          let f = Double(step) / 3
          let y = low + (high - low) * f
          let r = width * (step == 3 ? 0.07 : step == 0 ? 0.43 : 1.0)
          for sign in [-1.0, 1] {
            let u = reach * f * f
            verts.append(
              SCNVector3(
                x + lean * y * y + u * cos(angle) + sign * r * sin(angle), base + h * y,
                z + u * sin(angle) - sign * r * cos(angle)))
            uv.append(CGPoint(x: tint + shade, y: base))
          }
          if step > 0 { faces += [0, 1, 2, 2, 1, 3].map { start + Int32((step - 1) * 2 + $0) } }
        }
      }
      ribbon(0, 1, 0.009, 0, 0.19, 1.57)
      for side in [-1.0, 1] {
        ribbon(0.18, 0.62, 0.024, side * 0.128, 0.04, rand() * 0.48)
        ribbon(0.52, 0.81, 0.018, side * 0.083, 0.26, rand() * 2)
      }
      ribbon(0.82, 1.11, 0.015, 0, 0.58, 1.57)
      for k in 0..<5 {
        let f = Double(k) * 0.045
        let s = k % 2 == 0 ? -1.0 : 1.0
        ribbon(0.82 + f, 0.9 + f, 0.01, s * 0.022, 0.71 + f, 1.24)
      }
      ribbon(0.99, 1.21, 0.009, 0, 0.77, 1.57)
    }
    let geo = SCNGeometry(
      sources: [.init(vertices: verts), .init(textureCoordinates: uv)],
      elements: [SCNGeometryElement(indices: faces, primitiveType: .triangles)])
    let mat = SCNMaterial()
    mat.isDoubleSided = true
    mat.lightingModel = .constant
    mat.shaderModifiers = [
      .geometry: """
      #pragma arguments
      float growth;
      float breeze;
      #pragma body
      float rootY=_geometry.texcoords[0].y;
      float h=(_geometry.position.y-rootY)*growth;
      _geometry.position.y=rootY+h;
      _geometry.position.x+=0.18*h*h*sin(2.3*breeze+4.0*_geometry.position.z+_geometry.position.x);
      """,
      .fragment: """
      #pragma arguments
      float gold;
      #pragma body
      float hue=_surface.diffuseTexcoord.x;
      float3 leaf=mix(float3(0.043,0.091,0.022),float3(0.23,0.315,0.062),hue);
      float3 head=mix(float3(0.067,0.039,0.012),float3(0.48,0.245,0.044),hue);
      _output.color.rgb=mix(leaf,head,gold);
      """,
    ]
    geo.firstMaterial = mat
    return Node(geometry: geo)
  }
  func update(_ world: World) {
    guard let mill = world.mill else { return }
    for (i, crop) in crops.enumerated() {
      let strip = i / GrainMill.sections
      let row = mill.rows[strip]
      let growth = row.growth(world.time)
      crop.isHidden = growth == 0 || mill.cut(strip, i % GrainMill.sections)
      guard !crop.isHidden, let m = crop.geometry?.firstMaterial else { continue }
      m.setValue(Float(growth), forKey: "growth")
      m.setValue(Float(world.time), forKey: "breeze")
      m.setValue(Float(Ground.fade((growth - 0.65) / 0.35)), forKey: "gold")
    }
    bundle.isHidden = mill.hopper?.received == nil
    let count = mill.waiting
    if count != shown {
      shown = count
      stack.childNodes.forEach { $0.removeFromParentNode() }
      for i in 0..<min(6, count) {
        stack.add(Double(i % 2) * 0.29, Double(i / 2) * 0.314, 0).cargo("flour")
      }
    }
  }
}

extension Node {
  func sheaf() {
    let stems = Node()
    for i in 0..<19 {
      let a = Double(i) * 2.4
      let stem = stems.add(0.067 * cos(a), 0, 0.064 * sin(a))
      stem.eulerAngles.z = 0.29 * cos(a)
      stem.eulerAngles.x = 0.28 * sin(a)
      stem.box(0, 0, 0, 0.028, 0.535, 0.028, i % 2 == 0 ? "B4782C" : "D39A3B")
      for j in 0..<5 {
        let kernel = stem.ball(
          j % 2 == 0 ? 0.014 : -0.014, 0.215 + 0.028 * Double(j) + 0.046 * sin(a * 3), 0, 0.022,
          0.036, 0.021, i % 3 == 0 ? "C58427" : "EAB456")
        kernel.geometry?.firstMaterial?.emission.contents = color("895529")
        kernel.eulerAngles.z = j % 2 == 0 ? -0.51 : 0.51
      }
    }
    for i in 0..<3 {
      stems.add(
        0, Double(i) * 0.027 - 0.03, 0, SCNTorus(ringRadius: 0.081, pipeRadius: 0.015), "885536")
    }
    // Flatten only direct children. SceneKit can discard nested stalks
    // while keeping the three ties when flattening the entire bundle.
    let parts = Node()
    for piece in stems.childNodes {
      if piece.geometry != nil {
        parts.addChildNode(piece)
      } else {
        for part in piece.childNodes {
          part.simdTransform = piece.simdTransform * part.simdTransform
          parts.addChildNode(part)
        }
      }
    }
    let mesh = parts.flattenedClone()
    addChildNode(mesh.boundingSphere.radius > 0.29 ? mesh : parts)
    eulerAngles = SCNVector3(0.48, 0.25, -0.58)
  }
  func flourSack() {
    ball(0, -0.021, 0, 0.158, 0.185, 0.132, "E5CA90")
    add(0, 0.145, 0, SCNCone(topRadius: 0.094, bottomRadius: 0.044, height: 0.103), "DBC190")
    add(0, 0.116, 0, SCNTorus(ringRadius: 0.065, pipeRadius: 0.016), "704836")
    for s in [-1.0, 1] {
      box(0.042 * s, 0, 0.127, 0.015, 0.14, 0.011, "4D7281")
    }
    ball(0, 0, 0.13, 0.023, 0.047, 0.009, "AC6025").eulerAngles.z = -0.3
  }
}
