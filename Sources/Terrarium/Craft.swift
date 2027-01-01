import SceneKit

extension Node {
  func bakery() {
    let gable = add(0.49, 2.327, 0.765)
    let outline = NSBezierPath()
    outline.move(to: NSPoint(x: -0.838, y: -0.437))
    for (x, y) in [(0.838, -0.437), (0.838, 0.463), (0.0, 1.14), (-0.838, 0.463)] {
      outline.line(to: NSPoint(x: x, y: y))
    }
    outline.close()
    let plaster = SCNShape(path: outline, extrusionDepth: 1.118)
    plaster.chamferRadius = 0.014
    gable.add(0, 0, 0, plaster, "D6AE7D").geometry?.firstMaterial?.limewash()
    gable.box(0, 0.804, 0.568, 0.081, 0.563, 0.075, "72442B")
    for sign in [-1.0, 1] {
      let rake = gable.add(0.5 * sign, 0.78, 0.035)
      rake.eulerAngles.z = -sign * 0.68
      let tiles = rake.add(0, 0, 0)
      tiles.eulerAngles.y = sign * Double.pi / 2
      tiles.scale.z = 0.765
      tiles.box(0, 0, 0, 1.51, 0.104, 1.741, "693729")
      tiles.tiles(width: 1.54, tint: "A34F33")
      rake.box(0, 0, 0.784, 1.34, 0.146, 0.118, "773F27")
      rake.box(0, 0.047, 0.847, 1.37, 0.027, 0.023, "C4844B")
      gable.box(sign * 0.752, 0.038, 0.582, 0.121, 0.977, 0.083, "664032")
      gable.box(sign * 0.531, 0.507, 0.592, 0.084, 0.673, 0.075, "794632").eulerAngles.z =
        sign * 0.89
      for (x, y) in [(0.744, 0.336), (0.307, 0.68)] {
        gable.ball(sign * x, y, 0.636, 0.021, 0.021, 0.011, "CC9563")
      }
    }
    gable.box(0, -0.366, 0.61, 1.818, 0.117, 0.12, "663622")
    gable.ridge(1.765, 1.196, "A95935", alongZ: true)
    for wood in gable.childNodes {
      if let m = wood.geometry?.firstMaterial, let paint = m.diffuse.contents as? NSColor {
        m.emission.contents = paint.blended(withFraction: 0.58, of: .black)
      }
    }

    let sash = gable.add(0, 0.115, 0.63)
    for i in -7...7 {
      let x = Double(i) * 0.038
      let h = 0.29 + sqrt(0.29 * 0.29 - x * x)
      sash.box(x, h / 2 - 0.294, 0, 0.04, h, 0.051, "FFD487")
    }
    for j in 0...14 {
      let angle = Double(j) * Double.pi / 14
      sash.box(0.304 * cos(angle), 0.304 * sin(angle), 0.046, 0.067, 0.079, 0.077, "553322")
        .eulerAngles.z = angle
    }
    for x in [-0.305, 0.305] { sash.box(x, -0.154, 0.041, 0.064, 0.325, 0.073, "5E3424") }
    sash.box(0, -0.315, 0.059, 0.81, 0.068, 0.165, "6F402C")
    sash.box(0, -0.029, 0.059, 0.59, 0.032, 0.044, "593421")
    sash.box(0, 0, 0.059, 0.036, 0.586, 0.046, "593421")
    sash.haze(0, 0, 0.12, 1.45, "FFAB40", 0.23)
    box(0.59, 0.385, 1.297, 1.538, 0.577, 0.46, "7A4529")
    for x in [-0.168, 1.348] {
      box(x, 0.875, 1.535, 0.091, 1.68, 0.118, "76492F")
      box(x, 1.62, 1.678, 0.042, 0.312, 0.056, "4D342B").eulerAngles.x = -0.88
    }
    // Reflected oven light on the recesses under the eaves.
    for part in childNodes where part.position.z > 0.88 && part.position.y < 1.92 {
      guard let material = part.geometry?.firstMaterial,
        let paint = material.diffuse.contents as? NSColor,
        material.emission.contents as? NSColor != color("FFB552")
      else { continue }
      let tint = paint.usingColorSpace(.sRGB) ?? paint
      material.emission.contents = NSColor(
        srgbRed: tint.redComponent * 0.69, green: tint.greenComponent * 0.42,
        blue: tint.blueComponent * 0.23, alpha: 1)
    }
    // A forged bracket brings the light clear of the eaves and the climbing vine.
    let lantern = add(-1.111, 1.30, 1.532)
    lantern.box(0, 0, 0, 0.179, 0.236, 0.17, "FFD487")
    lantern.box(0, -0.133, 0, 0.24, 0.045, 0.222, "382419")
    lantern.box(0, 0.129, 0, 0.291, 0.041, 0.27, "33231D")
    let cap = SCNCone(topRadius: 0.046, bottomRadius: 0.182, height: 0.088)
    cap.radialSegmentCount = 8
    lantern.add(0, 0.193, 0, cap, "59331F")
    lantern.ball(0, 0.246, 0, 0.044, 0.045, 0.044, "DB9638")
    lantern.box(0, 0.303, -0.258, 0.045, 0.045, 0.642, "34251B")
    lantern.box(0, 0.263, 0, 0.036, 0.088, 0.036, "34251B")
    for side in [-1.0, 1] {
      lantern.box(side * 0.089, 0, 0.09, 0.031, 0.256, 0.029, "31211B")
    }
    lantern.haze(0, 0, 0.16, 1.62, "FFB54D", 0.41)
    let wall = box(-1.218, 0.935, 0.968, 0.554, 1.485, 0.074, "EDC98F")
    wall.geometry?.firstMaterial?.limewash()
    wall.geometry?.firstMaterial?.emission.contents = color("8E4F23")
    for y in [0.383, 0.752] {
      box(-0.748, y, 1.053, 0.251, 0.053, 0.03, "5C3925")
      ball(-0.659, y, 1.077, 0.016, 0.016, 0.013, "EFC080")
    }
    ball(-0.313, 0.757, 1.069, 0.045, 0.045, 0.037, "E9A640")
    // The vine climbs the edge of the oven wall and trails over the eave.
    let vine = Node()
    for j in 0..<52 {
      let u = Double(j) / 51
      let x = -1.46 + 0.877 * pow(u, 4)
      let y = 0.24 + 1.73 * sin(1.52 * u)
      let z = 1.097 + 0.195 * pow(u, 4)
      let a = Double(j) * 2.399
      let leaf = vine.ball(
        x + 0.088 * cos(a), y + 0.079 * sin(a), z, 0.056, 0.093, 0.035,
        j % 2 == 0 ? "66914C" : "45643B")
      leaf.eulerAngles.z = cos(a) * 0.94
      if j > 35 && j % 3 == 0 {
        for k in 0..<5 {
          let r = 0.047 - Double(k) * 0.006
          vine.ball(
            x + 0.022 * cos(Double(k) * 3), y - 0.052 * Double(k), z + 0.059, r, r * 1.22, r,
            k % 2 == 0 ? "A982BB" : "D4A7C6")
        }
      }
    }
    addChildNode(vine.flattenedClone())
    for x in [-0.88, -0.23] { box(x, 0.76, 1.09, 0.066, 1.15, 0.09, "60361E") }
    for j in 0...12 {
      let angle = Double(j) * Double.pi / 12
      let stone = box(
        -0.555 + 0.365 * cos(angle), 1.235 + 0.365 * sin(angle), 1.097, 0.097, 0.096, 0.11, "C78B53"
      )
      stone.eulerAngles.z = angle
      stone.geometry?.firstMaterial?.emission.contents = color("94532A")
    }
    for j in 0..<9 {
      let plank = box(
        -0.055 + Double(j) * 0.161, 0.374, 1.542, 0.156, 0.568, 0.063,
        j % 3 == 0 ? "92502E" : "A86334")
      plank.geometry?.firstMaterial?.emission.contents = color(j % 2 == 0 ? "542712" : "693315")
      for y in [0.178, 0.571] { ball(plank.position.x, y, 1.58, 0.012, 0.012, 0.009, "442F23") }
    }
    box(0.59, 0.103, 1.56, 1.595, 0.115, 0.085, "6A3924")
    box(0.59, 1.108, 1.115, 1.48, 0.979, 0.089, "C98542").geometry?.firstMaterial?.emission
      .contents = color("CF7425")
    for y in [0.661, 0.965, 1.268] {
      box(0.59, y, 1.407, 1.538, 0.062, 0.47, "6B3720")
      box(0.59, y + 0.01, 1.65, 1.564, 0.03, 0.031, "CA8952")
    }
    // The starter bay spans one loaf. A low basket arch shelters the other three.
    // Align the tenon with the gap between the live shelf slots.
    for (left, right, rise) in [(-0.168, 0.233, 0.212), (0.233, 1.348, 0.151)] {
      let half = (right - left) / 2
      let path = NSBezierPath()
      path.move(to: NSPoint(x: -half, y: 0.086))
      path.line(to: NSPoint(x: -half, y: -rise))
      for i in 0...24 {
        let a = Double(i) * .pi / 24
        path.line(to: NSPoint(x: -(half - 0.035) * cos(a), y: rise * (sin(a) - 1)))
      }
      path.line(to: NSPoint(x: half, y: -rise))
      path.line(to: NSPoint(x: half, y: 0.086))
      path.close()
      let arch = SCNShape(path: path, extrusionDepth: 0.091)
      arch.chamferRadius = 0.006
      add(left + half, 1.563, 1.661, arch, "67391F").geometry?.firstMaterial?.emission.contents =
        color("3F2013")
    }
    for x in [-0.168, 0.233, 1.348] {
      let width = x == 0.233 ? 0.061 : 0.091
      box(x, 1.051, 1.661, width, 0.898, 0.101, "62361F")
      box(x - width * 0.29, 1.051, 1.715, 0.012, 0.844, 0.012, "BE7644")
      for y in [0.669, 1.362] {
        box(x, y, 1.664, width + 0.045, 0.063, 0.135, "754125")
        ball(x, y, 1.735, 0.017, 0.017, 0.011, "D79B49")
      }
    }
    box(0.59, 0.606, 1.63, 1.637, 0.069, 0.145, "522D1A")
    box(0.59, 0.639, 1.701, 1.668, 0.024, 0.04, "BE7845")
    haze(0.63, 1.04, 1.68, 2.31, "FF9E28", 0.12)
    haze(-0.46, 0.18, 1.47, 1.81, "FFAA40", 0.076)
  }
}

extension Landscape {
  func plantBank() {
    let meadow = Node()
    let shades = ["557E48", "6F8946", "829B48", "3E663F", "A77FA5", "FFE8A7"].map { hex in
      let m = SCNMaterial()
      m.diffuse.contents = color(hex)
      m.lightingModel = .lambert
      return m
    }
    for _ in 0..<240 {
      let sample = rand() * 20 - 10
      let x = Ground.plantingX(sample)
      if (3.2...6.1).contains(sample) || abs(x + 4) < 0.68 || abs(x + 6.3) < 1.25 { continue }
      let z = 0.7 + rand() * 0.5
      for i in 0..<6 {
        let leaf = meadow.ball(
          x + rand() * 0.21, 0.08, z + rand() * 0.13, 0.043, 0.1 + rand() * 0.16, 0.05, "648346")
        leaf.eulerAngles.z = rand() * 2 - 1
        leaf.geometry?.firstMaterial = shades[i % 4]
      }
      if rand() < 0.4 {
        let flower = bankFlowers.ball(x, 0.25, z, 0.046, 0.068, 0.044, "EFEAD0")
        flower.geometry?.firstMaterial = shades[rand() < 0.5 ? 4 : 5]
      }
    }
    root.addChildNode(meadow.flattenedClone())
    // Advance past the old random pads so saved villages keep their trees.
    for _ in 0..<54 { _ = rand() }
  }
}

extension Node {
  func loft(_ roof: String, wide: Bool, glazed: Bool) {
    let width = wide ? 1.61 : 1.04
    let gable = add(0.12, 2.29, 0.66)
    gable.box(0, 0, 0, width, 0.9, 0.92, "DEB884")
    gable.canopy(roof, run: width * 0.5, rise: 0.51, eave: 0.355, depth: 1.31)
    for side in [-1.0, 1] {
      gable.box(side * width * 0.46, 0, 0.47, 0.083, 0.9, 0.089, "5B3A2F")
    }
    for k in 0...6 {
      let f = Double(k - 3) / 3
      let h = 0.42 * (1 - abs(f))
      if h > 0 { gable.box(f * width / 2, 0.45 + h / 2, 0, width / 6, h, 0.92, "DEB884") }
    }
    for x in wide ? [-0.39, 0, 0.39] : [0] {
      gable.box(x, 0.06, 0.51, 0.38, 0.67, 0.06, "684031")
      if glazed {
        for y in [-0.08, 0.2] { gable.box(x, y, 0.55, 0.284, 0.234, 0.023, "FFD487") }
      }
    }
    if glazed { gable.haze(0, 0.1, 0.61, 1.9, "FF9D34", 0.22) }
  }
}
