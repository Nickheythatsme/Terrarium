import SceneKit

/// Folded leaves share a small number of meshes and one wind uniform per palette.
private struct Leaves {
  typealias V = SIMD3<Float>
  var positions = [SCNVector3]()
  var normals = [SCNVector3]()
  var triangles = [Int32]()
  mutating func blade(
    _ x: Double, _ y: Double, _ z: Double, _ a: Double, _ length: Double, _ width: Double,
    _ lift: Double
  ) {
    let base = V(Float(x), Float(y), Float(z))
    let outward = V(Float(cos(a)), 0, Float(sin(a)))
    let up = V(0, 1, 0)
    let reach = outward * Float(length)
    let wing = V(-outward.z, 0, outward.x) * Float(width)
    let middle = base + reach * 0.44 + up * Float(lift * 0.71)
    let apex = middle + up * Float(width * 0.43)
    let tip = base + reach + up * Float(lift)
    let first = Int32(positions.count)
    let n = simd_normalize(up - outward * Float(lift / length))
    let left = simd_normalize(n + simd_normalize(wing) * 0.42)
    let right = simd_normalize(n - simd_normalize(wing) * 0.42)
    for v in [base, middle + wing, apex, middle - wing, tip] { positions.append(SCNVector3(v)) }
    for v in [n, left, n, right, simd_normalize(n + outward * 0.28)] {
      normals.append(SCNVector3(v))
    }
    triangles += [0, 1, 2, 0, 2, 3, 2, 1, 4, 2, 4, 3].map { first + Int32($0) }
  }
  func mesh(_ tint: String) -> SCNGeometry {
    let geometry = SCNGeometry(
      sources: [SCNGeometrySource(vertices: positions), SCNGeometrySource(normals: normals)],
      elements: [SCNGeometryElement(indices: triangles, primitiveType: .triangles)])
    let m = SCNMaterial()
    m.lightingModel = .lambert
    m.isDoubleSided = true
    m.name = "canopy" + tint
    m.diffuse.contents = color(tint)
    m.emission.contents = color(tint).blended(withFraction: 0.7, of: .black)
    m.shaderModifiers = [
      .geometry: """
      #pragma arguments
      float breeze;
      #pragma body
      float3 pt=_geometry.position.xyz;
      float flow=sin(1.31*breeze+pt.x*1.6+pt.z*0.64)+0.48*sin(3.4*breeze-pt.x*3.1);
      _geometry.position.x+=0.021*flow*min(1.0,abs(pt.y*2.0));
      _geometry.position.y+=0.008*flow;
      """
    ]
    geometry.materials = [m]
    return geometry
  }
}

extension Landscape {
  func foliage() {
    let tones = ["395941", "628345", "8D9F4F", "35634D", "83A661", "4B7050", "75894E", "223E39"]
    var batches = tones.map { _ in Leaves() }
    func tuft(_ x: Double, _ y: Double, _ z: Double, _ scale: Double, _ reeds: Bool = false) {
      for j in 0..<(reeds ? 10 : 22) {
        let a = rand() * 2 * Double.pi
        let d = rand() * scale
        let dx = cos(a) * d
        let dz = sin(a) * d
        let rise = reeds ? (0.36 + rand()) * scale : (0.20 + rand() * 0.22) * scale
        let l = (0.26 + rand() * 0.55) * scale
        let tint = (Int(rand() * 4) + j % 3) % tones.count
        batches[tint].blade(
          x + dx * 0.58, y - d * 0.28, z + dz * 0.58, a, l, scale * (reeds ? 0.064 : 0.21), rise)
      }
    }
    for side in [-1.0, 1] {
      for _ in 0..<190 {
        let x = side * (4.05 + rand() * 3.6)
        let z = 7.2 + rand() * 3.7
        let radius = hypot(abs(x) - 7.33, z - 9.88)
        if radius > 3.14 { continue }
        let y = 0.48 - 0.22 * radius
        root.ball(x, y - 0.24, z, 0.4, 0.34, 0.4, "374B37")
        tuft(x, y, z, rand() * 0.35 + 0.22, rand() < 0.5)
        if rand() < 0.13 {
          root.ball(x, y + 0.21, z, 0.07, 0.067, 0.07, "F5DDB7")
        }
      }
    }
    for _ in 0..<145 {
      let x = rand() * 21 - 10.5
      if abs(x - 4.6) < 1.48 || abs(x + 6.3) < 1.27 || abs(x + 4) < 0.61 { continue }
      let z = Ground.shore(x) - 0.4
      tuft(x, Ground.height(x, z) + 0.09, z, rand() * 0.22 + 0.14, true)
      if rand() < 0.28 {
        for i in 0..<6 {
          root.ball(
            x + 0.052 * sin(Double(i) * 1.9), 0.15 + Double(i) * 0.06, z, 0.043, 0.065, 0.04,
            "BA9FCE")
        }
      }
    }
    // Break the silhouettes of the near woodland into overlapping crowns.
    for _ in 0..<115 {
      let x = rand() * 25 - 12.5
      let z = -7 - rand() * 5
      let y = rand() * (x < -2 ? 3.8 : 1.53) + 0.78
      let size = 0.66 + rand() * 0.84
      root.add(x, y * 0.5, z, SCNCylinder(radius: size * 0.122, height: y), "4E4237")
      root.ball(x, y, z, size, size * 0.89, size, "366150")
      for _ in 0..<15 {
        let a = rand() * Double.pi * 2
        let ring = rand() * 0.85
        tuft(
          x + cos(a) * size * ring, y + 0.82 * size * sqrt(1 - ring * ring),
          z + sin(a) * size * ring, 0.48)
      }
    }
    for side in [-1.0, 1] {
      let base = side * 9.58
      for branch in 0..<6 {
        let length = side < 0 ? 4.5 : 2.96
        for j in 0..<17 {
          let f = Double(j) / 16
          let x = base - side * f * (length + 0.28 * sin(Double(branch)))
          let y = 2.38 + 2.54 * sqrt(f) + Double(branch) * 0.22
          let z = 3.7 + 0.45 * Double(branch)
          let radius = 0.07 + 0.23 * (1 - f)
          root.ball(x, y, z, radius * 1.4, radius * 1.41, radius, "493627")
          if f > 0.32 {
            for _ in 0..<4 {
              tuft(
                x + rand() * 0.74 - 0.37, y + rand() * 0.84 - 0.4, z + rand(), 0.35 + rand() * 0.25)
            }
          }
        }
      }
    }
    for _ in 0..<60 {
      let x = rand() * 20 - 10
      let z = -5.7 - rand() * 1.5
      let scale = 0.45 + rand() * 0.93
      let crown = root.ball(x, 0.36, z, scale, scale, scale, "355541")
      for i in 0..<14 {
        let a = Double(i) * 0.45
        tuft(x + cos(a) * scale * 0.82, scale * 0.6 + 0.38, z + scale * 0.82 * sin(a), 0.38)
      }
      crown.castsShadow = false
    }
    for (i, batch) in batches.enumerated() where !batch.positions.isEmpty {
      let node = Node(geometry: batch.mesh(tones[i]))
      node.castsShadow = false
      leaves.append(node.geometry!.firstMaterial!)
      root.addChildNode(node)
    }
  }
}
