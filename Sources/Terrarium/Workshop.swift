import SceneKit
import Village

/// Each resident cares for one public object. Later generations of work
/// leave another recipient's colour in the slats, ribbons or flower pots.
final class Workshop {
  let node = Node()
  private var last = [String: Int]()
  private var gardens = [String: Node]()
  func update(_ world: World, growth: Double) {
    for person in world.people {
      guard let life = person.life else { continue }
      let key = life.made.count * 50000 + (life.made.last?.day ?? 0) * 3 + (life.stage == 3 ? 1 : 0)
      if last[person.name] == key { continue }
      last[person.name] = key
      gardens[person.name] = nil
      node.childNode(withName: person.name, recursively: false)?.removeFromParentNode()
      guard let work = life.made.last ?? (life.stage == 3 ? life.promise : nil) else { continue }
      let location = world.craftPoint(person)
      let x = location.x
      let z = location.z
      let bench = work.item == "carved bench"
      let scene = node.add(x, bench ? Ground.benchHeight : Ground.height(x, z), z)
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
        scene.carvedBench(inlays: colours, paint: work.color)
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
        scene.arbour(colours: colours)
        gardens[person.name] = scene.childNode(withName: "Arbour growth", recursively: true)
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
        for (i, hue) in colours.enumerated() {
          let badge = scene.box(-0.3 + 0.15 * Double(i), 0.17, 0.214, 0.093, 0.093, 0.024, hue)
          badge.eulerAngles.z = .pi / 4
        }
        let plants = scene.add(0, 0.35, 0)
        plants.scale = SCNVector3(0.89, 1.55, 1.35)
        plants.plantFlowers(seed: work.day, colour: work.color)
        gardens[person.name] = plants
      }
    }
    for plants in gardens.values {
      plants.isHidden = growth < 0.04
      plants.opacity = growth
    }
  }
}
