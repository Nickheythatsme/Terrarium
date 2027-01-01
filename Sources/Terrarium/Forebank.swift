import SceneKit

extension Node {
  /// Sunlit edges on the shoulder of the left bank. Keep the hollow behind
  /// this ridge open for the two near lily beds as the camera moves east.
  func forebank(_ line: inout Waterline, flowers: Node, leaves: inout [SCNMaterial]) {
    var state: UInt64 = 4141
    func unit() -> Double {
      state = state &* 6_364_136_223_846_793_005 &+ 1
      return Double(state >> 32) / 4_294_967_296
    }
    for (x, y, z, r) in [
      (-4.04, 0.10, 7.71, 0.55), (-3.79, 0.06, 8.41, 0.66),
      (-3.34, 0.10, 8.00, 0.52), (-3.17, 0.07, 7.71, 0.37),
      (-2.90, -0.04, 7.74, 0.27), (-3.98, -0.05, 8.91, 0.47),
    ] {
      line.add(x, y, z, r, moss: true, random: unit)
    }

    // Backlit sedge fans at the water's edge give way to dark broad leaves
    // close to the lens. All stems use the bank's wind and seasonal palette.
    var blades = [EdgeLeaves(), EdgeLeaves()]
    for (x, z, scale) in [
      (-4.20, 7.60, 0.72), (-3.76, 7.90, 0.87), (-3.27, 7.77, 0.74),
      (-2.72, 7.81, 0.59), (-3.65, 8.50, 0.78), (-3.94, 8.92, 1.10),
    ] {
      for i in 0..<19 {
        let a = 2.4 * Double(i) + unit() * 0.58
        let h = scale * (0.63 + unit() * 0.56)
        let broad = z > 8.3 || i % 5 == 0
        let width = h * (broad ? 0.10 : 0.025) * (0.78 + 0.55 * unit())
        blades[broad ? 0 : 1].blade(
          x + 0.09 * cos(a), 0, z + 0.09 * sin(a), a, h, width, broad)
      }
    }
    blades[0].shoot(-3.89, 8.60, 1.09, 0.38, phase: 1.4)
    blades[0].shoot(-3.64, 8.66, 0.82, 0.43, phase: 4.2)
    for (batch, tint) in zip(blades, ["355C45", "BEB960"]) {
      let geometry = batch.geometry(tint)
      leaves.append(geometry.firstMaterial!)
      let node = Node(geometry: geometry)
      node.categoryBitMask = 2
      node.castsShadow = false
      addChildNode(node)
    }

    // Butter-yellow hearts and ivory petals open toward the pond light.
    typealias V = SIMD3<Float>
    let up = V(0, 1, 0)
    var stem = PetalMesh()
    var petal = PetalMesh()
    var heart = PetalMesh()
    for (x, z, h) in [(-3.34, 8.13, 0.66), (-3.83, 7.92, 0.85), (-3.59, 8.56, 0.65)] {
      let base = V(Float(x), 0, Float(z))
      for j in 0..<5 {
        let a = Double(j) * 2.4
        let tip = V(Float(0.19 * cos(a)), Float(h * (0.77 + 0.29 * unit())), Float(0.16 * sin(a)))
        let turn = simd_quatf(from: up, to: simd_normalize(tip))
        stem.ellipsoid(base + tip * 0.5, V(0.009, simd_length(tip) * 0.51, 0.009), turn)
        let face = simd_normalize(V(Float(0.41 * cos(a) + 0.29), Float(unit() + 0.4), 0.94))
        let tilt = simd_quatf(from: V(0, 0, 1), to: face)
        let r = Float(0.035 + 0.016 * unit())
        for i in 0..<5 {
          let spin = simd_quatf(angle: Float(a) + Float(i) * 2 * .pi / 5, axis: [0, 0, 1])
          let rotation = tilt * spin
          petal.ellipsoid(base + tip + rotation.act(up * r), V(0.55, 0.79, 0.24) * r, rotation)
        }
        heart.ellipsoid(base + tip + face * 0.012, V(0.53, 0.53, 0.42) * r, tilt)
      }
    }
    for (batch, tint) in [(stem, "75823B"), (petal, "FFF5DA"), (heart, "FFB025")] {
      let material = SCNMaterial()
      material.diffuse.contents = color(tint)
      material.lightingModel = .lambert
      let node = batch.node(material)
      node.castsShadow = false
      node.categoryBitMask = 2
      flowers.addChildNode(node)
    }
  }
}
