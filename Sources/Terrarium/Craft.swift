import SceneKit

extension Node {
  func tiles(width: Double, tint: String) {
    let slate = Node()
    let count = Int(width / 0.29)
    let size = width / Double(count)
    let shades = [tint, tint, tint, tint, tint].enumerated().map { index, hex in
      let material = SCNMaterial()
      material.diffuse.contents = color(hex).blended(
        withFraction: Double(index) * 0.045, of: .white)
      material.lightingModel = .lambert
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
    for i in 0..<7 {
      ball(0.04 + Double(i) * 0.185, 0.85, 1.32, 0.115, 0.102, 0.19, "F8AB4E")
    }
    for a in [-1.0, 1] { box(a * 1.24, 0.85, 1.68, 0.07, 1.59, 0.07, "76492F") }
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
      material.diffuse.contents = color(c)
      material.lightingModel = .lambert
      return material
    }
    for i in 0..<80 {
      let x = rand() * 24 - 12
      let z = -4.5 - rand() * 6
      let size = rand() * 2.7 + 1.2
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
    for x in [-9.0, 9] {
      for _ in 0..<120 {
        let angle = rand() * Double.pi * 2
        let distance = rand() * 2.6
        let b = grove.ball(
          x + distance * cos(angle), 0.45 + rand() * 0.28 - distance * 0.2,
          8 + distance * sin(angle), 0.52, 0.6, 0.55, "385139")
        b.geometry?.firstMaterial = greens[Int(rand() * 6)]
      }
    }
    root.addChildNode(grove.flattenedClone())
  }
}
