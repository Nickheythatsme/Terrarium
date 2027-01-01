import SceneKit
import Village

extension Landscape {
  func updateCoppice(_ world: World) {
    if coppiceScene.node.parent == nil { root.addChildNode(coppiceScene.node) }
    coppiceScene.update(world)
  }
}

final class CoppiceScene {
  let node = Node()
  private var logs = [Node]()
  private var trees = [(base: Node, shoots: Node, leaves: Node)]()
  private let palette = (0..<4).map { _ in SCNMaterial() }
  private var season: Season?

  init() {
    // Short billets face the pond so each withdrawal leaves a readable gap.
    // In the recess beside the grain loft, behind the meeting places.
    // The lane stays clear all the way to the grove's eastern stool.
    let rack = node.add(-7.91, Ground.height(-7.91, -1.096), -1.096)
    rack.eulerAngles.y = 0.16
    for z in [-0.22, 0.22] {
      rack.box(0, 0.051, z, 1.09, 0.15, 0.105, "654432")
      for x in [-0.454, 0.454] {
        rack.box(x, 0.34, z, 0.083, 0.8, 0.085, "825436")
        rack.box(x, 0.656, z, 0.099, 0.055, 0.099, "483C32")
      }
    }
    for i in 0..<12 {
      let phase = Double(i) * 2.37
      let length = 0.695 + 0.071 * sin(phase)
      let x = Double(i % 4) * 0.199 - 0.299
      let slot = rack.add(x, 0.225 + Double(i / 4) * 0.194, 0.033 * cos(phase))
      slot.eulerAngles.x = .pi / 2
      let log = slot.add(0, 0, 0)
      log.eulerAngles.y = 0.04 * sin(phase)
      let bark = ["744633", "603F32", "855635"][i % 3]
      log.pole(0.1, 0.096, length, bark)
      log.add(0, length / 2, 0).pole(0.082, 0.082, 0.004, "E9B479")
      log.add(0.012, length / 2 + 0.003, 0).pole(0.046, 0.046, 0.004, "C68A57")
      logs.append(slot)
    }
  }

  private func plant(_ index: Int) {
    let base = node.add(0, 0, 0)
    let seed = Double(index) * 1.79
    base.eulerAngles.y = seed
    base.add(0, 0.085, 0).pole(0.26, 0.191, 0.35, "5B3928")
    base.add(0, 0.26, 0).pole(0.16, 0.16, 0.008, "CF9159")
    base.add(0.02, 0.265, 0).pole(0.097, 0.097, 0.005, "B07547")
    let shoots = base.add(0, 0.236, 0)
    let leaves = shoots.add(0, 0, 0)
    var batches = palette.map { _ in PetalMesh() }
    for k in 0..<6 {
      let a = Double(k) * 2.4
      let foot = base.add(0, 0, 0)
      foot.eulerAngles.y = a
      foot.add(0.228, 0.062, 0).pole(0.053, 0.101, 0.324, "674331").eulerAngles.z = 0.86
      let h = 1.22 + 0.39 * cos(seed + a) + (k == 5 ? 0.73 : 0)
      let r = k == 5 ? 0.06 : 0.46 + 0.105 * sin(a + seed)
      let arm = shoots.add(0, 0, 0)
      arm.eulerAngles.y = a
      arm.add(r / 2, h / 2, 0).pole(0.071, 0.018, hypot(h, r), "684635").eulerAngles.z =
        -atan2(r, h)
      for side in [-1.0, 1] {
        let twig = arm.add(r * 0.72, h * 0.72, 0)
        twig.eulerAngles.x = side * 0.72
        twig.add(0, 0.186, 0).pole(0.024, 0.007, 0.381, "84563A")
      }
      let origin = SIMD3<Float>(Float(r * cos(a)), Float(h), Float(-r * sin(a)))
      for j in 0..<80 {
        let angle = Float(j) * 2.39996 + Float(a)
        let v = Float(j) / 40 - 1
        let spread = sqrt(1 - v * v) * (0.26 + 0.074 * sin(angle * 3.74))
        let offset = SIMD3<Float>(spread * cos(angle), v * 0.42, spread * sin(angle))
        let turn = simd_quatf(angle: -angle, axis: [0, 1, 0])
          * simd_quatf(angle: v * 0.77 - 0.22, axis: [0, 0, 1])
        let tone = min(3, (j + k) % 3 + (v > 0.25 ? 1 : 0))
        batches[tone].ellipsoid(origin + offset, [0.149, 0.022, 0.073], turn)
      }
    }
    for i in palette.indices { leaves.addChildNode(batches[i].node(palette[i])) }
    trees.append((base, shoots, leaves))
  }

  func update(_ world: World) {
    let grove = world.coppice ?? Coppice()
    for (i, log) in logs.enumerated() { log.isHidden = i >= grove.stock.count }
    if season != world.season {
      season = world.season
      let shades: [String]
      switch world.season {
      case .spring: shades = ["496D39", "739443", "98B454", "C4CA72"]
      case .autumn: shades = ["763C28", "AC5026", "CD772A", "E7AB43"]
      default: shades = ["304F39", "476F3B", "66883A", "96A947"]
      }
      for (m, tint) in zip(palette, shades) {
        m.lightingModel = .lambert
        m.diffuse.contents = color(tint)
        m.emission.contents = color(tint).blended(withFraction: 0.79, of: .black)
      }
    }
    while trees.count < grove.stools.count { plant(trees.count) }
    for (i, tree) in trees.enumerated() {
      tree.base.isHidden = i >= grove.stools.count
      guard i < grove.stools.count else { continue }
      let stool = grove.stools[i]
      let p = stool.point
      // Leave the cutting point open on the depot side of the stool.
      let x = p.x - 0.35
      tree.base.position = SCNVector3(x, Ground.height(x, p.z), p.z)
      let growth = stool.growth(at: world.time)
      let width = 0.19 + growth * 0.81
      tree.shoots.isHidden = growth < 0.002
      tree.shoots.scale = SCNVector3(width, max(0.01, growth), width)
      tree.shoots.eulerAngles.z = 0.019 * sin(1.22 * world.time + p.x)
      tree.leaves.isHidden = world.season == .winter || growth < 0.06
    }
  }
}

extension Node {
  @discardableResult fileprivate func pole(
    _ bottom: Double, _ top: Double, _ height: Double, _ tint: String
  ) -> Node {
    let shape = SCNCone(topRadius: top, bottomRadius: bottom, height: height)
    shape.radialSegmentCount = 9
    return add(0, 0, 0, shape, tint)
  }
}

extension Node {
  func hazelBundle() {
    for i in 0..<4 {
      let stick = add(i % 2 == 0 ? -0.052 : 0.052, i < 2 ? -0.052 : 0.052, 0)
      stick.eulerAngles.x = .pi / 2
      let length = 1.15 + 0.083 * Double((3 * i) % 4)
      stick.pole(0.055, 0.049, length, ["744633", "603F32", "855635", "774532"][i])
      for sign in [-1.0, 1.0] {
        stick.add(0, sign * length / 2, 0).pole(0.042, 0.042, 0.004, "E5B878")
      }
    }
    for z in [-0.38, 0.38] {
      for wrap in 0...2 {
        add(0, 0, z + Double(wrap) * 0.016, SCNTorus(ringRadius: 0.122, pipeRadius: 0.01),
          "C8A36D").eulerAngles.x = .pi / 2
      }
    }
  }
}

extension Node {
  func appleWood() {
    for i in 0..<7 {
      let angle = Double(i) * .pi / 3
      let r = i == 6 ? 0 : 0.051
      let twig = add(0.013 * sin(3.5 * angle), r * cos(angle), r * sin(angle))
      twig.eulerAngles.z = .pi / 2 + 0.043 * sin(angle)
      let length = 0.44 + 0.055 * sin(2.3 * angle)
      twig.pole(0.028, 0.021, length, ["875639", "653F2F", "A57049"][i % 3])
      for sign in [-1.0, 1] {
        twig.add(0, sign * length / 2, 0).pole(0.018, 0.018, 0.003, "EEBC74")
      }
    }
    for x in [-0.115, 0.115] {
      add(x, 0, 0, SCNTorus(ringRadius: 0.076, pipeRadius: 0.009), "CBA368").eulerAngles.z = .pi / 2
    }
  }
}
