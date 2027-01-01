import SceneKit

extension SCNNode {
  /// Elowen twists two lengths of willow around the bow and ties a ribbon
  /// for each of the last five gifts. The bindings remain after leaf fall.
  func arbour(colours: [String]) {
    typealias V = SIMD3<Float>
    let front = V(0, 0, 1)
    let up = V(0, 1, 0)
    func finish(_ tint: String, glow: CGFloat) -> SCNMaterial {
      let material = SCNMaterial()
      material.diffuse.contents = color(tint)
      material.emission.contents = color(tint).blended(withFraction: 1 - glow, of: .black)
      material.lightingModel = .lambert
      return material
    }
    // Parameterise both uprights and the arch with a continuous tangent.
    func path(_ t: Float) -> (V, V) {
      if t <= 0 { return (V(0.55, 1.25 + t, 0), V(1, 0, 0)) }
      if t >= 1 { return (V(-0.55, 2.25 - t, 0), V(-1, 0, 0)) }
      let a = t * Float.pi
      return (V(0.55 * cos(a), 1.25 + 0.48 * sin(a), 0),
              simd_normalize(V(0.48 * cos(a), 0.55 * sin(a), 0)))
    }
    var bow = PetalMesh(), willow = PetalMesh()
    for k in 0...180 {
      let t = Float(k - 65) / 50
      let (point, out) = path(t)
      let twist = t * 24.5
      let braid = out * (0.046 * cos(twist)) + front * (0.046 * sin(twist))
      bow.arbourRing(point, out, radius: 0.038, join: k > 0)
      willow.arbourRing(point + braid, out, radius: 0.012, join: k > 0)
    }
    for k in 0...180 {
      let t = Float(k - 65) / 50
      let (point, out) = path(t)
      let twist = 1.3 - t * 20
      let braid = out * (0.055 * cos(twist)) + front * (0.055 * sin(twist))
      willow.arbourRing(point + braid, out, radius: 0.009, join: k > 0)
    }
    let oak = finish("905B37", glow: 0.27)
    oak.grain()
    addChildNode(bow.node(oak))
    addChildNode(willow.node(finish("CA8C52", glow: 0.31)))

    for (i, tint) in colours.suffix(5).enumerated() {
      let t = Float([0.5, 0.26, 0.74, 0.08, 0.92][i])
      let (point, out) = path(t)
      let knot = point + front * 0.084
      let tangent = V(-out.y, out.x, 0)
      var ribbon = PetalMesh()
      ribbon.ellipsoid(point + front * 0.038, [0.031, 0.031, 0.049], simd_quatf(angle: t, axis: front))
      ribbon.ellipsoid(knot, [0.034, 0.029, 0.032], simd_quatf(angle: t, axis: front))
      for side: Float in [-1, 1] {
        let loop = simd_normalize(tangent * side + out * 0.32)
        ribbon.ellipsoid(knot + loop * 0.049, [0.026, 0.053, 0.021], simd_quatf(from: up, to: loop))
        for j in 0...8 {
          let f = Float(j) / 8
          let edge = knot + V(side * (0.017 + f * 0.035), -f * (0.148 + side * 0.027),
                              0.012 * sin(f * 7 + side) + 0.027 * f)
          let b = Int32(ribbon.points.count)
          for lip: Float in [-1, 1] {
            let notch: Float = j == 8 ? 0.018 * side * lip : 0
            ribbon.points.append(SCNVector3(edge + V(0.018 * lip, notch, 0)))
            ribbon.normals.append(SCNVector3(0, 0, 1))
          }
          if j > 0 { ribbon.indices += [b-2, b, b+1, b-2, b+1, b-1] }
        }
      }
      let silk = finish(tint, glow: 0.69)
      silk.isDoubleSided = true
      addChildNode(ribbon.node(silk))
    }

    let growth = add(0, 0, 0)
    growth.name = "Arbour growth"
    var foliage = Array(repeating: PetalMesh(), count: 5)
    for k in 0..<67 {
      let t = Float(k) * 0.05 - 1.15
      let (point, out) = path(t)
      let a = Float(k) * 2.39996
      let tangent = V(-out.y, out.x, 0)
      let base = point + front * (0.033 * sin(a))
      for side: Float in [-1, 1] {
        let axis = simd_normalize(out * side + tangent * cos(a) + front * (0.74 * sin(a)))
        let tip = base + axis * 0.055
        foliage[(k + (side > 0 ? 1 : 0)) % 2].ellipsoid(
          tip, [0.034, 0.078, 0.016], simd_quatf(from: up, to: axis))
      }
      guard k % 3 == 0 || (t > 0 && t < 1 && k % 2 == 1) else { continue }
      let bud = point + out * (0.074 + 0.025 * sin(a)) + front * 0.062
      let stem = bud - base
      foliage[0].ellipsoid((base + bud) / 2, [0.008, simd_length(stem) / 2, 0.008],
                           simd_quatf(from: up, to: simd_normalize(stem)))
      let turn = simd_quatf(angle: cos(a) * 0.64, axis: up)
      for j in 0..<5 {
        let spin = turn * simd_quatf(angle: a + Float(j) * 1.257, axis: front)
        foliage[k % 4 == 0 ? 2 : 3].ellipsoid(bud + spin.act([0.031, 0, 0]),
          [0.037, 0.024, 0.014], spin)
      }
      foliage[4].ellipsoid(bud + turn.act(front * 0.013), [0.021, 0.021, 0.015], turn)
    }
    let shades = ["426031", "829442", "FFE4C3", "E96882", "FFC74A"]
    for (i, mesh) in foliage.enumerated() {
      growth.addChildNode(mesh.node(finish(shades[i], glow: i < 2 ? 0.32 : 0.61)))
    }
  }
}

private extension PetalMesh {
  mutating func arbourRing(_ at: V, _ axis: V, radius: Float, join: Bool) {
    let start = Int32(points.count)
    for j in 0..<8 {
      let a = Float(j) * .pi / 4
      let normal = axis * cos(a) + V(0, 0, sin(a))
      points.append(SCNVector3(at + normal * radius))
      normals.append(SCNVector3(normal))
      if join {
        let u = start + Int32(j)
        let v = start + Int32((j + 1) % 8)
        indices += [u-8, u, v, u-8, v, v-8]
      }
    }
  }
}
