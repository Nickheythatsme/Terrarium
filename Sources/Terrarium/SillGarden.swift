import SceneKit

extension SCNNode {
  /// A single installable window box. The timber stays on the wall in winter.
  func sillGarden(width: Double, roof: String) {
    let seed = (Int(roof, radix: 16) ?? 0) ^ Int(width * 10_000)
    let garden = add(0.62, 0.6, 1.1)
    garden.name = "Sill garden"
    let boards = Node()
    let oak = sillPaint("8B4F30"), lip = sillPaint("B07A48"), iron = sillPaint("47332B")
    let brass = sillPaint("D4A65E", glow: 0.46)
    oak.grain()
    lip.grain()
    func board(_ x: Double, _ y: Double, _ z: Double, _ w: Double, _ h: Double,
               _ d: Double, _ material: SCNMaterial) {
      boards.box(x, y, z, w, h, d, "70402A").geometry?.firstMaterial = material
    }
    board(0, -0.012, 0, 0.956, 0.136, 0.239, oak)
    board(0, 0.052, 0, 0.996, 0.038, 0.264, lip)
    board(0, -0.067, 0, 0.964, 0.033, 0.247, lip)
    board(0, 0.069, 0, 0.924, 0.013, 0.213, iron)
    for s in [-1.0, 1] {
      let x = 0.358 * s
      board(x, -0.095, -0.021, 0.071, 0.044, 0.309, oak)
      board(x, -0.044, 0.128, 0.049, 0.139, 0.024, iron)
      boards.ball(x, -0.004, 0.141, 0.013, 0.013, 0.009, "D4A65E")
        .geometry?.firstMaterial = brass
    }
    garden.addChildNode(boards.flattenedClone())
    let plants = garden.add(0, 0.075, 0)
    plants.name = "Sill planting"
    plants.plantFlowers(seed: seed)
  }

  private func sillPaint(_ hex: String, glow: CGFloat = 0.14) -> SCNMaterial {
    let m = SCNMaterial()
    m.diffuse.contents = color(hex)
    m.emission.contents = color(hex).blended(withFraction: 1 - glow, of: .black)
    m.lightingModel = .lambert
    return m
  }

  func plantFlowers(seed: Int, colour: String? = nil) {
    typealias V = SIMD3<Float>
    let green = sillPaint("476231", glow: 0.29)
    let lime = sillPaint("8CA23C", glow: 0.36)
    let bright = sillPaint(colour ?? ["EB684E", "DA6386", "B18ADC", "F5AD4D"][seed % 4], glow: 0.66)
    let cream = sillPaint("FFF1CF", glow: 0.56)
    let gold = sillPaint("F2AD40", glow: 0.59)
    let up = V(0, 1, 0)
    let front = V(0, 0, 1)
    var masses = Array(repeating: PetalMesh(), count: 5)
    // Each stem bends toward daylight. Shorter front shoots spill over the lip.
    let phase = Float(seed % 701) * 0.17
    for i in 0..<15 {
      let a = Float(i) * 2.4 + phase
      let x = -0.421 + Float(i) * 0.06 + 0.014 * cos(a)
      let base = V(x, 0, 0.032 + 0.032 * sin(a))
      let dy = i % 3 == 1 ? 0.024 : 0.126 + 0.054 * sin(a)
      let delta = V(0.039 * cos(a), dy, 0.097 + 0.031 * sin(a))
      let stalk = simd_quatf(from: up, to: simd_normalize(delta))
      masses[0].ellipsoid(base + delta / 2, [0.008, simd_length(delta) / 2, 0.008], stalk)
      for j in 0..<5 {
        let turn = a + Float(j) * 2.4
        let root = base + delta * (0.08 + 0.13 * Float(j))
        let axis = V(cos(turn), 0.26 + 0.45 * sin(turn * 3), 0.66 * sin(turn))
        let d = simd_normalize(axis)
        masses[j % 2].ellipsoid(root + d * 0.046, [0.027, 0.065, 0.019],
          simd_quatf(from: up, to: d))
      }
      let bud = base + delta
      let orientation = simd_quatf(angle: cos(a) * 0.56, axis: up)
        * simd_quatf(angle: 0.36 * sin(a) - 0.41, axis: [1, 0, 0])
      let r: Float = 0.026 + 0.008 * cos(3 * a)
      let hue = (i + seed) % 3 == 0 ? 3 : 2
      for k in 0..<6 {
        let spin = orientation * simd_quatf(angle: a + Float(k) * .pi / 3, axis: front)
        let petal = spin * simd_quatf(angle: -0.32, axis: up)
        masses[hue].ellipsoid(bud + petal.act(V(r, 0, 0)), [r, r * 0.68, 0.009], petal)
      }
      masses[4].ellipsoid(bud + orientation.act(front * 0.012), [0.016, 0.016, 0.013], orientation)
    }
    for (mesh, tint) in zip(masses, [green, lime, bright, cream, gold]) {
      addChildNode(mesh.node(tint))
    }
  }
}
