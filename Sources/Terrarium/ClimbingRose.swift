import SceneKit

extension SCNNode {
  /// Keep the same cane joints when the cutting grows or loses its leaves.
  /// Local origin is the centre of the pot at ground level.
  func climbingRose(stage: Int, variety: Int, seed: Int, winter: Bool, bloom: Bool) {
    guard stage > 0 else { return }
    typealias V = SIMD3<Float>
    let flowers = [
      ["FFD9CF", "F98993", "BD405B"],
      ["FFF2B8", "FFCC57", "DF842C"],
      ["FF9F78", "EA4941", "A02C3A"],
    ]
    let colours = ["785038", "365832", "68853D", "94A84B"]
      + flowers[min(2, max(0, variety))] + ["FFD976"]
    var batches = Array(repeating: PetalMesh(), count: colours.count)
    let phase = Float(seed % 991) * 0.073
    let front = V(0, 0, 1)
    let up = V(0, 1, 0)
    for cane in 0..<(stage == 1 ? 1 : 2) {
      let side: Float = cane == 0 ? 1 : -1
      let tip = stage == 1 ? 4 : (stage == 2 ? 17 : 36) - cane * 3
      for j in 0...tip {
        let t = Float(j)
        let arc = max(0, t - 31)
        let rise = 0.166 + 0.046 * t - 0.0058 * arc * arc
        let reach = min(t / 6, 1) * side
        let bend = 0.069 + 0.045 * sin(t * 0.46 + phase) + 0.016 * sin(t * 0.85)
        let x = reach * bend + side * 0.018 * arc
        let z = 0.034 + 0.017 * sin(t * 0.66 + phase) * side
        let point = V(x, rise, z)
        let radius = (0.014 - 0.00025 * t) * (stage == 1 ? 0.54 : 1)
        batches[0].roseJoint(point, radius: radius, join: j > 0)
        guard j > 0, j > cane * 3 else { continue }
        let a = t * 2.39996 + phase + Float(cane)
        let slip = V(0.042 * cos(a), 0.022 + 0.014 * sin(a), 0.024)
        let fork = point + slip
        if j % 2 == 0 || !winter {
          batches[0].ellipsoid((point + fork) / 2, [0.004, simd_length(slip) * 0.56, 0.004],
            simd_quatf(from: up, to: simd_normalize(slip)))
        }
        guard !winter else { continue }
        // A terminal leaflet and two smaller ones, with lit and shaded folds.
        for k in -1...1 {
          let angle = a + Float(k) * 1.12
          let axis = simd_normalize(V(cos(angle), sin(angle) * 0.88 + 0.12, 0.32))
          let size: Float = (k == 0 ? 0.098 : 0.074) * (stage == 1 ? 0.7 : 1)
          let tint = j > tip - 3 ? 3 : (j + k + cane) % 3 + 1
          batches[tint].roseLeaf(fork, axis: axis, length: size)
        }
        guard bloom, stage > 1, j >= 5, (j + cane * 2) % 5 == 0 else { continue }
        let axis = simd_normalize(V(0.49 * cos(a), 0.25 + 0.37 * sin(a), 1))
        let bud = fork + axis * 0.029
        let tilt = simd_quatf(from: front, to: axis)
        batches[1].ellipsoid(bud, [0.024, 0.022, 0.032], tilt)
        let size = 0.053 + 0.015 * sin(t * 4.1 + phase)
        for ring in 0..<3 {
          let count = 6 - ring
          let r = size * (1 - 0.295 * Float(ring))
          for petal in 0..<count {
            let spin = a + Float(ring) * 1.31 + Float(petal) * 2 * .pi / Float(count)
            let turn = tilt * simd_quatf(angle: spin, axis: front)
            let base = bud + axis * (0.014 * Float(ring))
            batches[4 + ring].rosePetal(base, turn: turn, radius: r * (1 + 0.09 * cos(spin * 3)))
          }
        }
        batches[7].ellipsoid(bud + axis * 0.044, [0.011, 0.011, 0.007], tilt)
      }
    }
    for (i, mesh) in batches.enumerated() where !mesh.indices.isEmpty {
      let surface = SCNMaterial()
      let tint = color(colours[i])
      surface.diffuse.contents = tint
      surface.emission.contents = tint.blended(withFraction: i < 4 ? 0.62 : 0.37, of: .black)
      surface.lightingModel = .lambert
      surface.isDoubleSided = true
      let part = mesh.node(surface)
      part.name = i == 0 ? "Rose canes" : i < 4 ? "Rose leaves" : "Rose petals"
      addChildNode(part)
    }
  }
}

private extension PetalMesh {
  mutating func roseJoint(_ p: V, radius: Float, join: Bool) {
    let start = Int32(points.count)
    for i in 0..<6 {
      let angle = Float(i) * .pi / 3
      let out = V(cos(angle), 0, sin(angle))
      points.append(SCNVector3(p + out * radius))
      normals.append(SCNVector3(out))
      if join {
        let a = start + Int32(i), b = start + Int32((i + 1) % 6)
        indices += [a-6, a, b, a-6, b, b-6]
      }
    }
  }

  mutating func roseLeaf(_ p: V, axis: V, length: Float) {
    let across = simd_normalize(V(-axis.y, axis.x, 0))
    let normal = simd_cross(axis, across)
    for row in 0...4 {
      let t = Float(row) * 0.25
      let mid = p + axis * (length * t) - V(0, 0.026 * t * t, 0)
      let width = length * 0.32 * sin(t * .pi)
      for col in -1...1 {
        let u = Float(col)
        let point = mid + (across * u - normal * (0.45 * abs(u))) * width
        points.append(SCNVector3(point))
        normals.append(SCNVector3(simd_normalize(normal + across * (0.52 * u))))
        if row > 0 && col > -1 {
          let b = Int32(points.count - 1)
          indices += [b-4, b-1, b, b-4, b, b-3]
        }
      }
    }
  }

  /// Rounded outer rim, raised cup and a small curl on one lip of each petal.
  mutating func rosePetal(_ p: V, turn: simd_quatf, radius: Float) {
    for row in 0...2 {
      let t = Float(row) / 2
      for col in -2...2 {
        let u = Float(col) / 2
        let x = (1 - 0.24 * u * u) * t
        let y = u * (0.12 + 0.58 * t)
        let z = t * (0.44 + 0.17 * u + 0.21 * u * u) + (row == 1 ? -0.14 : 0)
        points.append(SCNVector3(p + turn.act(V(x, y, z) * radius)))
        normals.append(SCNVector3(turn.act(simd_normalize(V(-0.12 - t * 0.66, -u * 0.52, 1)))))
        if row > 0 && col > -2 {
          let b = Int32(points.count - 1)
          indices += [b-6, b-1, b, b-6, b, b-5]
        }
      }
    }
  }
}
