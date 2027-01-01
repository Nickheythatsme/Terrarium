import SceneKit

extension Landscape {
  /// Stepped evergreen ridges. Each tier has a ragged drooping fringe
  /// and a lighter leading edge. Batch by shade across the entire valley.
  func ridges() {
    let saved = seed
    defer { seed = saved }
    var mesh = Array(repeating: [SCNVector3](), count: 4)
    for layer in 0..<3 {
      for i in 0..<74 {
        let x = Double(i) * 0.58 - 21 + rand() * 0.49
        let z = -9.8 - Double(layer) * 3.35 - rand() * 1.9
        let ridge = 0.66 * sin(0.45 * x + Double(layer) * 2.6) + 0.42 * cos(0.69 * x)
        let height = 2.17 + 0.79 * Double(layer) + ridge + rand() * 1.69
        let radius = height * (0.099 + rand() * 0.075)
        let tilt = rand() * 0.37 - 0.18
        let shade = Int(rand() * 2)
        for tier in 0..<12 {
          let u = Double(tier) / 12
          let y = height * (0.21 + 0.79 * u)
          let spread = radius * pow(1 - u, 0.76)
          let tip = SCNVector3(x + tilt * u, y, z)
          for j in 0..<10 {
            let a = Double(j) * Double.pi / 5 + u * 9
            let extent = spread * (0.82 + 0.38 * rand())
            let low = y - height * (0.072 + rand() * 0.025)
            func end(_ angle: Double, _ r: Double, _ level: Double) -> SCNVector3 {
              SCNVector3(x + tilt * u + cos(angle) * r, level, z + sin(angle) * r)
            }
            let left = end(a - 0.46, spread * 0.79, low + 0.084)
            let right = end(a + 0.46, spread * 0.79, low + 0.084)
            let mid = end(a, extent, low)
            let c = shade + (rand() < 0.26 ? 1 : 0)
            mesh[c] += [tip, left, mid, tip, mid, right]
            for k in -1...1 {
              let b = a + Double(k) * 0.23
              mesh[c + 1] += [
                tip, end(b - 0.12, extent * 0.87, low + 0.06),
                end(b, extent * (0.89 + rand() * 0.49), low - rand() * 0.12),
              ]
            }
          }
        }
      }
    }
    for (i, vertices) in mesh.enumerated() {
      let geo = SCNGeometry(
        sources: [SCNGeometrySource(vertices: vertices)],
        elements: [
          SCNGeometryElement(
            indices: (0..<vertices.count).map(Int32.init), primitiveType: .triangles)
        ])
      let node = root.add(0, 0, 0, geo, ["102B36", "163540", "204654", "265355"][i])
      geo.firstMaterial?.lightingModel = .constant
      geo.firstMaterial?.isDoubleSided = true
      node.castsShadow = false
    }
  }
}
