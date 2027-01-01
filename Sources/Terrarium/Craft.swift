import SceneKit

extension Node {
  func tiles(width: Double, tint: String) {
    let slate = Node()
    let count = Int(width / 0.29)
    let size = width / Double(count)
    let shades = [tint, tint, tint, tint, tint].enumerated().map { index, hex in
      let material = SCNMaterial()
      material.name = "shingle" + hex
      material.diffuse.contents = color(hex).blended(
        withFraction: Double(index) * 0.027, of: .white)
      material.lightingModel = .lambert
      material.grain()
      return material
    }
    for row in 0..<6 {
      for col in 0..<count {
        let i = (row * 19 + col * 7 + row * col * 3) % 5
        let x = (Double(col) + (row % 2 == 0 ? 0.5 : 0.26)) * size - width / 2
        let tile = slate.box(
          x, 0.11, Double(row) * 0.28 - 0.68 + Double(i) * 0.008, size - 0.007, 0.07, 0.35, tint)
        tile.eulerAngles.x = 0.14
        tile.geometry?.firstMaterial = shades[i]
      }
    }
    addChildNode(slate.flattenedClone())
  }

  func bakery() {
    let gable = add(-0.19, 2.38, 0.73)
    gable.box(0, 0, 0, 1.23, 1.09, 0.85, "EAC18B")
    for a in [-1.0, 1] {
      gable.box(0.39 * a, 0.55, 0, 1.14, 0.16, 1.12, "965038").eulerAngles.z = -a * 0.78
      gable.box(0.15 * a, 0.12, 0.45, 0.24, 0.51, 0.05, "FFD487")
      gable.box(0.56 * a, 0, 0.45, 0.09, 1.07, 0.08, "663829")
    }
    gable.box(0, -0.2, 0.46, 0.84, 0.1, 0.14, "72422F")
    box(0.59, 0.51, 1.32, 1.52, 0.51, 0.45, "A0562B")
    for x in [-0.19, 1.38] { box(x, 0.85, 1.78, 0.069, 1.59, 0.069, "76492F") }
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
    for a in [-1.0, 1] {
      gable.box(0.15 * a, 0.09, 0.49, 0.26, 0.031, 0.035, "613D2B")
      let trim = gable.box(0.39 * a, 0.55, 0.573, 1.14, 0.115, 0.093, "AC6037")
      trim.eulerAngles.z = -a * 0.78
      trim.geometry?.firstMaterial?.emission.contents = color("662F1C")
    }
    gable.haze(0, 0.12, 0.61, 1.95, "FFB35F", 0.24)
    let lantern = add(-1.094, 1.185, 1.205)
    lantern.box(0, 0, 0, 0.155, 0.265, 0.146, "FFD487")
    for y in [-0.147, 0.147] { lantern.box(0, y, 0, 0.237, 0.045, 0.225, "4C3124") }
    lantern.add(0, 0.221, 0, SCNTorus(ringRadius: 0.065, pipeRadius: 0.018), "734529").eulerAngles
      .x = .pi / 2
    lantern.haze(0, 0, 0.15, 1.65, "FFB54D", 0.44)
    for x in [-0.88, -0.23] { box(x, 0.76, 1.09, 0.066, 1.15, 0.09, "60361E") }
    for j in 0...12 {
      let angle = Double(j) * Double.pi / 12
      let stone = box(
        -0.555 + 0.365 * cos(angle), 1.235 + 0.365 * sin(angle), 1.097, 0.097, 0.096, 0.11, "C78B53"
      )
      stone.eulerAngles.z = angle
      stone.geometry?.firstMaterial?.emission.contents = color("94532A")
    }
    for j in 0..<6 {
      let plank = box(0.01 + Double(j) * 0.235, 0.48, 1.555, 0.228, 0.46, 0.044, "9C522B")
      plank.geometry?.firstMaterial?.emission.contents = color(j % 2 == 0 ? "653218" : "702F12")
    }
    box(0.59, 0.726, 1.525, 1.59, 0.075, 0.24, "743B20")
    haze(0.63, 1.04, 1.72, 2.21, "FFA32B", 0.27)
    haze(-0.46, 0.18, 1.47, 1.81, "FFAA40", 0.15)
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
      let x = rand() * 20 - 10
      if (3.2...6.1).contains(x) || abs(x + 4) < 0.68 || abs(x + 6.3) < 1.25 { continue }
      let z = 0.7 + rand() * 0.5
      for i in 0..<6 {
        let leaf = meadow.ball(
          x + rand() * 0.21, 0.08, z + rand() * 0.13, 0.043, 0.1 + rand() * 0.16, 0.05, "648346")
        leaf.eulerAngles.z = rand() * 2 - 1
        leaf.geometry?.firstMaterial = shades[i % 4]
      }
      if rand() < 0.4 {
        let flower = meadow.ball(x, 0.25, z, 0.046, 0.068, 0.044, "EFEAD0")
        flower.geometry?.firstMaterial = shades[rand() < 0.5 ? 4 : 5]
      }
    }
    root.addChildNode(meadow.flattenedClone())
    for _ in 0..<27 {
      let x = rand() * 3 + 4
      let z = rand() * 3 + 4
      root.ball(x, -0.204, z, 0.16, 0.023, 0.17, "6C8948")
    }
  }
}

extension Landscape {
  func woodland() {
    let grove = Node()
    let greens = ["3E6857", "285248", "314E40", "638452", "546E47", "48674A"].map { c in
      let material = SCNMaterial()
      material.name = "canopy" + c
      material.diffuse.contents = color(c)
      material.lightingModel = .lambert
      material.grain()
      return material
    }
    for i in 0..<80 {
      let x = rand() * 24 - 12
      let z = -7.2 - rand() * 5
      let size = rand() * 1.6 + 0.9
      grove.add(x, size / 2, z, SCNCylinder(radius: 0.094, height: size), "594237")
      if i % 3 == 0 {
        for k in 0..<5 {
          let cone = SCNCone(
            topRadius: 0, bottomRadius: size * (0.35 - Double(k) * 0.043), height: size * 0.72)
          cone.radialSegmentCount = 9
          grove.add(x, size * (0.46 + Double(k) * 0.2), z, cone).geometry?.firstMaterial =
            greens[i % 5]
        }
      } else {
        for _ in 0..<17 {
          let spread = rand() * 0.85
          let a = rand() * Double.pi * 2
          let clump = grove.ball(
            x + cos(a) * spread, size - spread + rand() * 0.28, z + sin(a) * spread, 0.43, 0.52,
            0.42, "427358")
          clump.geometry?.firstMaterial = greens[(i + Int(rand() * 2)) % greens.count]
        }
      }
    }
    root.addChildNode(grove.flattenedClone())
  }
}

extension Node {
  func loft(_ roof: String, wide: Bool, glazed: Bool) {
    let width = wide ? 1.61 : 1.04
    let gable = add(0.12, 2.29, 0.66)
    gable.box(0, 0, 0, width, 0.9, 0.92, "DEB884")
    for side in [-1.0, 1] {
      let pitch = atan(0.51 / (width * 0.5))
      gable.box(side * width * 0.25, 0.61, 0, hypot(width * 0.5, 0.51) + 0.28, 0.14, 1.31, roof)
        .eulerAngles.z = -side * pitch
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
