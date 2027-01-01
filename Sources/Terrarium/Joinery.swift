import SceneKit

extension Node {
  func chimney(_ offset: Double) {
    let stack = add(offset, 2.49, -0.30)
    stack.name = "Chimney"
    stack.scale.y = 1.01 + 0.12 * sin(18 * offset)
    stack.box(0, 0.298, 0, 0.382, 1.06, 0.395, "746356")
    let brick = ["A78972", "B79275", "B59280", "988574", "CEAA8C"]
    for row in 0..<7 {
      let count = row == 5 ? 1 : 2
      let y = Double(row) * 0.159 - 0.147
      for i in 0..<count {
        let split = row % 2 == 0 ? 0.61 : 0.39
        let size = 0.444 * (count == 1 ? 1 : (i == 0 ? split : 1 - split))
        let block = stack.box(
          (i == 0 ? -1.0 : 1.0) * (0.222 - size / 2), y, 0, size - 0.004, 0.157, 0.44,
          brick[(row * 7 + i) % 5])
        let m = block.geometry?.firstMaterial
        m?.limewash()
        m?.emission.contents = color(brick[(row * 7 + i) % 5]).blended(
          withFraction: 0.55, of: .black)
        block.eulerAngles.y = 0.04 * sin(Double(row) * 2.7)
      }
    }
    let coping = stack.box(0, 0.956, 0, 0.534, 0.134, 0.54, "BBA28F")
    coping.geometry?.firstMaterial?.limewash()
    coping.geometry?.firstMaterial?.emission.contents = color("634A39")
    let pot = stack.add(
      0, 1.10, 0, SCNCone(topRadius: 0.082, bottomRadius: 0.111, height: 0.188), "AE5539")
    pot.geometry?.firstMaterial?.emission.contents = color("512D1D")
    stack.add(0, 1.181, 0, SCNTorus(ringRadius: 0.092, pipeRadius: 0.024), "C78356")
    stack.add(0, 1.195, 0, SCNCylinder(radius: 0.075, height: 0.008), "382923")
  }

  func climber(_ x: Double, _ z: Double, height: Double) {
    let bush = add(x, 0, z)
    let greens = ["4A733D", "668449", "85954B", "385B37", "647F43"]
    let palette = greens.map { tint in
      let m = SCNMaterial()
      m.name = "canopy" + tint
      m.diffuse.contents = color(tint)
      m.emission.contents = color(tint).blended(withFraction: 0.62, of: .black)
      return m
    }
    let growth = Node()
    for k in 0..<48 {
      let f = Double(k) / 47
      let u = f * height
      let a = Double(k) * 2.39996
      let spread = 0.154 + 0.12 * sin(f * 9.8) + 0.23 * f * f
      let px = cos(a) * spread + 0.27 * pow(f, 6)
      let pz = 0.09 * sin(a) + 0.07
      let blade = growth.ball(px, u, pz, 0.063, 0.104, 0.042, greens[k % 5])
      blade.eulerAngles.z = sin(a) * 0.91
      blade.geometry?.firstMaterial = palette[k % 5]
      if k % 7 == 0 && k > 6 {
        let blossom = growth.ball(
          px, u, pz + 0.073, 0.053, 0.051, 0.036, k % 2 == 1 ? "FFA6A8" : "ECD7C3")
        blossom.geometry?.firstMaterial?.emission.contents = color("87413C")
      }
    }
    bush.addChildNode(growth.flattenedClone())
  }

  /// The old grain store projects beyond the wheel house.
  func millGable() {
    let wing = add(-1.012, 0, 1.23)
    let dark = "664637"
    let stone = ["7F7363", "938776", "A69A82", "A79580"]
    wing.box(0, 0.556, 0, 1.32, 1.32, 1.72, "544C40")
    for i in 0..<7 {
      let count = 3 + i % 2
      let w = 1.46 / Double(count)
      let h = Double(i) * 0.204 - 0.08
      for j in 0..<count {
        let x = (Double(j) + 0.5) * w - 0.73
        wing.box(x, h, 0.84, w - 0.008, 0.195, 0.18, stone[(i * 3 + j) % 4]).geometry?
          .firstMaterial?.granite()
      }
      for j in 0..<5 {
        wing.box(0.674, h, Double(j) * 0.347 - 0.75, 0.17, 0.198, 0.336, stone[(i + j) % 4])
          .geometry?.firstMaterial?.granite()
      }
    }
    for j in -5...5 {
      let x = Double(j) * 0.129
      let h = 1.06 + (0.74 - abs(x)) * 0.86
      wing.box(x, 1.12 + h / 2, 0.026, 0.125, h, 1.74, j % 2 == 0 ? "835D43" : "79553A")
    }
    for y in [1.133, 2.106] { wing.box(0, y, 0.928, 1.62, 0.127, 0.099, dark) }
    for side in [-1.0, 1] {
      wing.box(side * 0.678, 1.59, 0.95, 0.089, 1.01, 0.098, dark)
      let plane = wing.add(side * 0.445, 2.533, 0.01)
      plane.eulerAngles.z = -side * 0.70
      let layer = plane.add(0, 0, 0)
      layer.eulerAngles.y = side * Double.pi / 2
      layer.scale.z = 0.739
      layer.box(0, 0, 0, 2.27, 0.135, 1.73, "46586B")
      layer.tiles(width: 2.29, tint: "516D86")
      plane.box(0, 0, 1.173, 1.31, 0.132, 0.083, dark)
    }
    wing.ridge(2.38, 2.94, "516D86", alongZ: true)
    wing.box(0, 1.712, 0.934, 0.642, 0.724, 0.096, "503223")
    for x in [-0.126, 0.126] {
      for y in [1.576, 1.855] { wing.box(x, y, 0.996, 0.216, 0.245, 0.047, "FFD487") }
    }
    wing.haze(0, 1.72, 1.092, 1.53, "FFAE5D", 0.286)
    wing.climber(0.54, 1.045, height: 1.43)
  }
}
