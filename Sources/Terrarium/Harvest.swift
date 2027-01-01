import SceneKit
import Village

final class HarvestScene {
  let node = Node()
  private var saplings = [Node]()
  private var foliage = [Node]()
  private var fruits = [Node]()
  private let bakery = Node()

  private var lastCount = -1
  private var occasion: String?
  private var season: Season?
  private var graft: Int?
  private var feast = Node()
  init() {
    node.addChildNode(bakery)
    node.addChildNode(feast)

    bakery.position = SCNVector3(-2.06, 0.21, -0.55)
    feast.position = SCNVector3(-0.84, 0, -0.12)
  }

  private func plant(_ tree: FruitTree, _ index: Int) {
    let x = tree.place.x
    let z = tree.place.z
    let sapling = node.add(x, Ground.height(x, z) - 0.04, z)
    sapling.name = "orchard"
    let trunk = sapling.add(
      0, 0.54, 0, SCNCone(topRadius: 0.049, bottomRadius: 0.106, height: 1.16), "68402A")
    trunk.eulerAngles.z = sin(Double(index)) * 0.1
    for i in 0..<6 {
      let arm = sapling.add(0, 0.58 + Double(i) * 0.076, 0)
      arm.eulerAngles.y = Double(i) * 2.36
      arm.add(0.19, 0.23, 0, SCNCylinder(radius: 0.039, height: 0.66), "805030").eulerAngles.z =
        -0.69
      arm.add(0.39, 0.57, 0, SCNCylinder(radius: 0.024, height: 0.34), "7C4932").eulerAngles.z =
        -0.14
    }
    saplings.append(sapling)
    foliage.append(sapling.add(0, 0, 0))
    fruits.append(sapling.add(0, 0, 0))
    for k in 0..<9 {
      let angle = Double(k) * 2.4
      let apple = fruits[index].ball(
        0.57 * cos(angle), 1.2 + 0.22 * sin(2 * angle), 0.56 * sin(angle), 0.079, 0.09, 0.079,
        k % 3 == 0 ? "F39C3B" : "D93B27")
      apple.geometry?.firstMaterial?.emission.contents = color("812A13")
    }
  }

  private func dress(_ index: Int, _ tree: FruitTree, _ phase: Season, _ grafted: Bool) {
    let crown = foliage[index]
    crown.childNodes.forEach { $0.removeFromParentNode() }
    if phase == .winter {
      for k in 0..<6 {
        let angle = Double(k) * 2.36
        crown.ball(
          0.38 * cos(angle), 1.05 + Double(k) * 0.076, -0.38 * sin(angle), 0.12, 0.048, 0.09,
          "DEE4EB")
      }
      return
    }
    let shades =
      phase == .autumn
      ? ["A95620", "EB9932", "BF7029", "C68C33"] : ["49803D", "7A9846", "628A38", "8DAB45"]
    let m = shades.map { c in
      let mat = SCNMaterial()
      mat.diffuse.contents = color(c)
      mat.emission.contents = color(c).blended(withFraction: 0.76, of: .black)
      mat.lightingModel = .lambert
      return mat
    }
    let leaves = Node()
    for k in 0..<48 {
      let angle = Double(k) * 2.398 + Double(index) * 0.2
      let y = Double(k) / 47
      let radius = 0.42 * sqrt(1 - pow(2 * y - 1, 2))
      let x = radius * cos(angle)
      let z = radius * sin(angle)
      let leaf = leaves.ball(x, 1.13 + y * 0.68, z, 0.18, 0.193, 0.179, shades[k % 4])
      leaf.geometry?.firstMaterial = m[k % 4]
      if phase == .spring && k % 2 == 0 {
        leaves.ball(
          x * 1.38, 1.06 + y * 0.89, z * 1.38, 0.082, 0.072, 0.072,
          tree.gifted || grafted ? "FFABC1" : "F8EADB")
      }
    }
    crown.addChildNode(leaves.flattenedClone())
    if grafted {
      crown.box(0, 0.42, 0, 0.19, 0.09, 0.19, "AD4E2F")
    }
  }

  private func setTable(_ gathering: Gathering) {
    let dyed = gathering.blue
    let market = gathering.occasion == "Harvest market"
    let picnic = gathering.occasion == "Lantern picnic"
    let fabric = dyed ? "3884BE" : (market ? "BF6839" : picnic ? "865C94" : "A84032")
    let top = picnic ? 0.09 : 0.365
    if !picnic {
      for side in [-1.0, 1] {
        feast.box(side * 0.93, 0.18, 0, 0.13, 0.35, 0.39, "804531")
      }
    }
    feast.box(0, top, 0, 2.39, 0.082, 0.6, fabric)
    for i in 0..<5 {
      let x = Double(i - 2) * 0.48
      feast.box(x, top + 0.043, 0, 0.19, 0.014, 0.61, "F0D9A7")
      feast.add(x, top + 0.075, 0, SCNCylinder(radius: 0.169, height: 0.04), "FBE4BF")
      let pie = feast.ball(x, top + 0.113, 0, 0.15, 0.079, 0.15, "CB7235")
      pie.geometry?.firstMaterial?.emission.contents = color("9A471E")
    }
    for sign in [-1.0, 1] {
      feast.box(sign * 1.32, 0.91, 0, 0.066, 1.88, 0.065, "885538")
      feast.haze(sign * 1.32, 1.88, 0.1, 1.51, "FFAF3C", 0.31)
    }
    for i in 0...16 {
      let f = Double(i) / 16
      let y = 1.88 - 0.23 * sin(f * Double.pi)
      let x = (f - 0.5) * 2.64
      feast.box(x, y, 0, 0.19, 0.021, 0.02, "654536").eulerAngles.z = -0.38 * cos(f * Double.pi)
      if i % 2 == 0 {
        feast.ball(x, y - 0.09, 0, picnic ? 0.094 : 0.055, picnic ? 0.128 : 0.075, 0.067, "FFD487")
      } else {
        feast.add(
          x, y - 0.115, 0, SCNCone(topRadius: 0.09, bottomRadius: 0, height: 0.23),
          i % 4 == 1 ? fabric : "E7BD5C")
      }
    }
    if market {
      for i in 0..<12 {
        feast.box(
          Double(i) * 0.255 - 1.4, 2.02, -0.08, 0.254, 0.08, 0.97, i % 2 == 0 ? fabric : "FFE3AE"
        ).eulerAngles.x = 0.24
      }
    }
  }

  func update(_ world: World) {
    guard let orchard = world.orchard else { return }
    for (index, tree) in orchard.trees.enumerated() {
      let fresh = index >= saplings.count
      if fresh { plant(tree, index) }
      if fresh || season != world.season || graft != orchard.lastGraft {
        dress(index, tree, world.season, index == orchard.lastGraft)
      }
      let growth = tree.growth(at: world.time)
      saplings[index].scale = SCNVector3(growth, growth, growth)
      fruits[index].isHidden = !tree.ripe(at: world.time)
      foliage[index].eulerAngles.z = 0.019 * sin(world.time * 1.7 + Double(index))
    }
    season = world.season
    graft = orchard.lastGraft
    if orchard.baskets.count != lastCount {
      bakery.childNodes.forEach { $0.removeFromParentNode() }
      for i in orchard.baskets.indices {
        bakery.add(Double(i % 2) * 0.36, Double(i / 2) * 0.29, 0).cargo("apples")
      }
      lastCount = orchard.baskets.count
    }
    if occasion != orchard.feast?.occasion {
      feast.childNodes.forEach { $0.removeFromParentNode() }
      if let gathering = orchard.feast { setTable(gathering) }
      occasion = orchard.feast?.occasion
    }
  }
}
