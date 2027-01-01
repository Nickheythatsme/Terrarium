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
    for k in 0..<12 {
      let angle = Double(k % 6) * 2.36 + (k < 6 ? -0.13 : 0.24)
      let apple = fruits[index].ball(
        0.484 * cos(angle), 1.054 + Double(k % 6) * 0.076 + (k < 6 ? 0.04 : 0.131),
        -0.484 * sin(angle), 0.071, 0.078, 0.071,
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
    var fans = Array(repeating: PetalMesh(), count: 6)
    for branch in 0..<7 {
      let az = Double(branch) * 2.36
      let radius = branch == 6 ? 0 : 0.38
      let origin = SIMD3<Float>(
        Float(cos(az) * radius), Float(1.282 + Double(branch) * 0.076), Float(-sin(az) * radius))
      for j in 0..<115 {
        let u = Double(j) / 114
        let a = Double(j) * 2.39996 + Double(index + branch) * 0.42
        let v = 1 - 2 * u
        let r = sqrt(1 - v * v) * (0.187 + 0.091 * cos(a * 4.43))
        let offset = SIMD3<Float>(Float(r * cos(a)), Float(0.196 * v), Float(r * sin(a)))
        let leaf =
          simd_quatf(angle: Float(-a), axis: [0, 1, 0])
          * simd_quatf(angle: Float(0.52 * v - 0.22), axis: [0, 0, 1])
        fans[(j + branch) % 4].ellipsoid(origin + offset, [0.113, 0.021, 0.059], leaf)
        if phase == .spring && j % 14 == 0 {
          let centre = origin + offset * 1.12 + leaf.act([0.082, 0, 0])
          for k in 0..<5 {
            let face = simd_quatf(angle: Float(k) * 1.256637, axis: [0, 0, 1])
            fans[4].ellipsoid(centre + face.act([0.028, 0, 0]), [0.034, 0.022, 0.015], face)
          }
          fans[5].ellipsoid(
            centre + [0, 0, 0.019], [0.016, 0.016, 0.012], simd_quatf(angle: 0, axis: [0, 1, 0]))
        }
      }
    }
    for j in 0..<4 { crown.addChildNode(fans[j].node(m[j])) }
    if phase == .spring {
      for j in 4...5 {
        let mat = SCNMaterial()
        let tone = j == 5 ? "FFB54B" : tree.gifted || grafted ? "FFABC1" : "FFF0E2"
        mat.diffuse.contents = color(tone)
        mat.emission.contents = color(tone).blended(withFraction: 0.53, of: .black)
        let petals = fans[j].node(mat)
        petals.name = "blossom"
        crown.addChildNode(petals)
      }
    }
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
    if gathering.honey != nil { feast.add(0.254, top + 0.123, 0.086).honeyJar() }
    for i in 0..<5 {
      let x = Double(i - 2) * 0.48
      feast.box(x, top + 0.043, 0, 0.19, 0.014, 0.61, "F0D9A7")
      feast.add(x, top + 0.075, 0, SCNCylinder(radius: 0.169, height: 0.04), "FBE4BF")
      let pie = feast.ball(x, top + 0.113, 0, 0.15, 0.079, 0.15, "CB7235")
      pie.geometry?.firstMaterial?.emission.contents = color(
        gathering.honey == nil ? "9A471E" : "CE701F")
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
      if !fruits[index].isHidden {
        let count = world.meadow?.fruitCount(index, year: world.year) ?? 6
        for (i, apple) in fruits[index].childNodes.enumerated() { apple.isHidden = i >= count }
      }
      if world.season == .spring {
        for part in foliage[index].childNodes where part.name == "blossom" {
          part.isHidden = growth <= 0.54
        }
      }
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
