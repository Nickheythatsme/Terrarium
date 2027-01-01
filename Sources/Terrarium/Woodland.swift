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
        let z = -9.45 - Double(layer) * 2.58 - rand() * 1.64
        let ridge = 0.66 * sin(0.45 * x + Double(layer) * 2.6) + 0.42 * cos(0.69 * x)
        let saddle = (2.25 - 0.47 * Double(layer)) * exp(-pow((x - 5.0) / 4.3, 2))
        let skyline = layer == 2 ? 0.44 + 0.51 * sin(0.97 * x) : (layer == 1 ? 0.87 : 0)
        let height = 3.85 + 1.38 * Double(layer) + ridge + pow(rand(), 2) * 1.87 - saddle + skyline
        let radius = height * (0.068 + rand() * 0.046)
        let tilt = rand() * 0.37 - 0.18
        let shade = Int(rand() * 2)
        for tier in 0..<12 {
          let u = Double(tier) / 12
          let y = height * (0.21 + 0.79 * u + 0.022 * sin(x * 9 + Double(tier) * 3.73))
          let spread = radius * pow(1 - u, 0.65) * (1 + 0.157 * cos(x * 6.2 + u * 35))
          let tip = SCNVector3(x + tilt * u, y, z)
          // The central leader joins staggered tiers even on narrow crowns.
          let stem = spread * 0.34
          mesh[shade] += [
            tip, SCNVector3(x + tilt * u - stem, y - height * 0.164, z),
            SCNVector3(x + tilt * u + stem, y - height * 0.164, z),
          ]
          for j in 0..<10 {
            let a = Double(j) * Double.pi / 5 + u * 9
            let extent = spread * (0.82 + 0.38 * rand())
            let low = y - height * (0.083 + rand() * 0.029)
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
                end(b, extent * 0.44, low + 0.25), end(b - 0.12, extent * 0.87, low + 0.026),
                end(b, extent * (1.03 + rand() * 0.68), low + rand() * 0.21 - 0.114),
              ]
            }
          }
        }
      }
    }
    // Beyond the individual firs the ridgeline reads as one continuous forest.
    // Stitch the shoulders together below a ragged line of small treetops.
    func crest(_ x: Double) -> Double {
      6.61 + 0.54 * sin(0.64 * x + 1.65) + 0.15 * sin(2.37 * x) + 0.044 * cos(8.4 * x)
    }
    for i in -132..<132 {
      let x = 0.135 * Double(i)
      let z = -16.62
      let y = crest(x)
      let left = SCNVector3(x, y, z)
      let right = SCNVector3(x + 0.135, crest(x + 0.135), z)
      let base = SCNVector3(x, 0, z)
      let corner = SCNVector3(x + 0.135, 0, z)
      mesh[0] += [left, base, right, right, base, corner]
      let tip = SCNVector3(x + 0.05 + rand() * 0.04, y + 0.06 + 0.36 * pow(rand(), 2), z)
      mesh[0] += [
        SCNVector3(x - 0.026, y - 0.09, z), tip,
        SCNVector3(x + 0.163, y - 0.09, z),
      ]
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
