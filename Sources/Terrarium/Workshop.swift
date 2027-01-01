import SceneKit
import Village

/// Each resident cares for one public object. Later generations of work
/// leave another recipient's colour in the slats, ribbons or flower pots.
final class Workshop {
  let node = Node()
  private var last = [String: Int]()
  func update(_ world: World) {
    for person in world.people {
      guard let life = person.life else { continue }
      let key = life.made.count * 50000 + (life.made.last?.day ?? 0) * 3 + (life.stage == 3 ? 1 : 0)
      if last[person.name] == key { continue }
      last[person.name] = key
      node.childNode(withName: person.name, recursively: false)?.removeFromParentNode()
      guard let work = life.made.last ?? (life.stage == 3 ? life.promise : nil) else { continue }
      let location = world.craftPoint(person)
      let x = location.x
      let z = location.z
      let scene = node.add(x, Ground.height(x, z), z)
      scene.name = person.name
      let timber = "955D3A"
      let oak = "694331"
      let colours = life.made.suffix(5).map(\.color)
      if life.made.isEmpty {
        for i in 0..<3 { scene.box(0, 0.046 + Double(i) * 0.085, 0, 0.72, 0.07, 0.19, timber) }
        continue
      }
      switch work.item {
      case "carved bench":
        for x in [-0.39, 0.39] {
          scene.box(x, 0.15, 0, 0.1, 0.31, 0.36, oak)
          scene.box(x, 0.44, -0.16, 0.073, 0.52, 0.068, timber)
          scene.ball(x, 0.74, -0.16, 0.062, 0.073, 0.062, work.color)
        }
        for z in [-0.12, 0, 0.12] { scene.box(0, 0.32, z, 1.03, 0.071, 0.107, timber) }
        scene.box(0, 0.58, -0.16, 1.03, 0.18, 0.058, timber)
        for (i, c) in colours.enumerated() {
          scene.box(Double(i) * 0.14 - 0.28, 0.58, -0.123, 0.085, 0.085, 0.035, c).eulerAngles.z =
            0.785
        }
      case "bread cart":
        scene.eulerAngles.y = 0.2
        for x in [-0.38, 0.38] {
          scene.add(x, 0.235, 0, SCNTorus(ringRadius: 0.207, pipeRadius: 0.043), oak).eulerAngles
            .z = .pi / 2
          for k in 0..<4 {
            scene.box(x, 0.235, 0, 0.04, 0.41, 0.042, timber).eulerAngles.x = Double(k) * 0.785
          }
        }
        scene.box(0, 0.45, 0, 0.93, 0.25, 0.49, work.color)
        for i in 0..<7 {
          let loaf = scene.ball(Double(i) * 0.117 - 0.35, 0.616, 0, 0.061, 0.091, 0.21, "DF8C38")
          loaf.geometry?.firstMaterial?.emission.contents = color("734124")
        }
        for (i, c) in colours.enumerated() {
          scene.box(-0.31 + Double(i) * 0.15, 0.45, 0.253, 0.09, 0.22, 0.023, c)
        }
      case "flowering arch":
        for x in [-0.55, 0.55] {
          scene.box(x, 0.62, 0, 0.064, 1.32, 0.073, timber)
          for k in 0..<9 {
            scene.ball(
              x + 0.043 * sin(Double(k) * 2), 0.19 + 0.136 * Double(k), 0.05, 0.083, 0.11, 0.069,
              "57753B")
          }
        }
        for k in 0...18 {
          let angle = Double(k) * .pi / 18
          let x = 0.55 * cos(angle)
          let y = 1.25 + 0.48 * sin(angle)
          scene.ball(x, y, 0, 0.108, 0.095, 0.127, "6E8A43")
          let blossom = scene.ball(
            x, y, 0.124, 0.075, 0.076, 0.071, k % 3 == 0 ? "FFDBB6" : colours[k % colours.count])
          blossom.geometry?.firstMaterial?.emission.contents = color("622F31")
        }
      case "harbour beacon":
        scene.box(0, 0.76, 0, 0.127, 1.65, 0.127, oak)
        scene.add(0, 1.78, 0, SCNCylinder(radius: 0.135, height: 0.341), "FFD487")
        for y in [1.59, 1.96] {
          scene.add(0, y, 0, SCNCylinder(radius: 0.177, height: 0.081), timber)
        }
        scene.add(
          0, 2.105, 0, SCNCone(topRadius: 0.018, bottomRadius: 0.236, height: 0.25), work.color)
        scene.haze(0, 1.8, 0.19, 2.34, "FFA443", 0.31)
        for (i, c) in colours.enumerated() {
          scene.box(0.154, 1.47 - Double(i) * 0.124, 0, 0.37, 0.095, 0.061, c)
        }
      default:
        scene.box(0, 0.18, 0, 0.83, 0.36, 0.42, timber)
        for y in [0.056, 0.29] { scene.box(0, y, 0, 0.86, 0.053, 0.46, oak) }
        for k in 0..<17 {
          let x = Double(k) * 0.047 - 0.38
          let y = 0.51 + 0.108 * sin(Double(k) * 2.7)
          scene.ball(x, 0.39, 0, 0.091, 0.149, 0.122, "436338")
          scene.ball(
            x, y, 0.12, 0.074, 0.089, 0.073, k % 3 == 0 ? "FFD690" : colours[k % colours.count])
        }
      }
    }
  }
}
