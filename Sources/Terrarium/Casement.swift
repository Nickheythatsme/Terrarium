import SceneKit
import Village

/// A matching pair arrives with the glass load. Exposure is computed from
/// weather and fixed building details so a reload doesn't reset the hinges.
final class Casement: SCNNode {
  private var leaves: [Node] = []
  private let exposure: Double
  private var glow: Node!
  private var closure = -1.0

  required init?(coder: NSCoder) { fatalError("Procedural geometry") }

  init(roof: String, craft: Design.Eaves?, side: Double) {
    let seed = Int(roof, radix: 16) ?? 0
    exposure = Double(seed % 9) * 0.016 + (side < 0 ? 0.08 : 0)
    super.init()
    name = "Side casement"
    let style = craft ?? [Design.Eaves.flowering, .carved, .lanterns][seed % 3]
    let paint: String
    switch style {
    case .flowering: paint = "637D65"
    case .carved: paint = "935B38"
    case .lanterns: paint = "496871"
    }
    let sash = Node()
    let oak = "68402B"
    let edge = "38251E"
    sash.box(0, 0, 0.027, 0.84, 0.89, 0.076, edge)
    sash.box(0, 0, 0.069, 0.75, 0.81, 0.062, oak)
    for s in [-1.0, 1] {
      for row in -1...1 {
        let pane = sash.box(0.165 * s, Double(row) * 0.233, 0.102, 0.288, 0.204, 0.023, "FFD487")
        pane.geometry?.firstMaterial?.emission.contents = color(row == -1 ? "DF813D" : "FFB256")
      }
      sash.box(0.32 * s, -0.505, 0.085, 0.076, 0.176, 0.128, oak).eulerAngles.x = 0.52
      let hinge = add(0.377 * s, 0, 0.155)
      let leaf = Node()
      for i in 0...2 {
        leaf.box(s * (0.064 + 0.122 * Double(i)), 0, 0, 0.119, 0.79, 0.049, paint)
      }
      for y in [-0.26, 0.26] {
        leaf.box(s * 0.187, y, 0.027, 0.365, 0.059, 0.033, oak)
        leaf.box(s * 0.09, y, 0.048, 0.214, 0.027, 0.015, edge)
        leaf.ball(s * 0.166, y, 0.059, 0.015, 0.015, 0.007, "D49449")
        leaf.box(s * 0.187, y, -0.029, 0.363, 0.036, 0.023, edge)
      }
      if style == .carved {
        leaf.box(s * 0.18, 0, 0.03, 0.115, 0.115, 0.029, "D5A465").eulerAngles.z = .pi / 4
      } else {
        leaf.box(s * 0.18, 0, 0.026, 0.042, 0.536, 0.026, oak).eulerAngles.z = -s * 0.44
      }
      for plank in leaf.childNodes {
        guard let finish = plank.geometry?.firstMaterial,
          let tint = finish.diffuse.contents as? NSColor else { continue }
        finish.emission.contents = tint.blended(withFraction: 0.48, of: .black)
      }
      hinge.addChildNode(leaf.flattenedClone())
      leaves.append(hinge)
    }
    sash.box(0, 0.445, 0.081, 0.96, 0.086, 0.159, oak)
    sash.box(0, -0.444, 0.113, 0.99, 0.081, 0.252, "956339")
    if style == .lanterns {
      sash.box(0, -0.585, 0.165, 0.026, 0.215, 0.026, edge)
      sash.box(0, -0.639, 0.165, 0.111, 0.158, 0.119, "FFD487")
      for y in [-0.722, -0.558] { sash.box(0, y, 0.165, 0.143, 0.032, 0.149, edge) }
    }
    addChildNode(sash.flattenedClone())
    glow = haze(0, 0, 0.234, 1.89, "FF982C", 0.21)
    respond(to: 0)
  }

  func verifyWeather(_ storm: Double) {
    let pose = leaves.map { $0.eulerAngles.y }
    respond(to: 1)
    precondition(glow.opacity == 0)
    for leaf in leaves {
      let tip = leaf.convertPosition(
        SCNVector3(leaf.position.x.sign == .minus ? -0.369 : 0.369, 0, 0), to: self)
      precondition(abs(tip.x) < 0.01 && abs(tip.z - 0.155) < 0.001)
    }
    respond(to: 0)
    precondition(glow.opacity > 0 && leaves.allSatisfy { abs($0.eulerAngles.y) < 0.31 })
    respond(to: storm)
    precondition(leaves.map { $0.eulerAngles.y } == pose)
  }

  func respond(to precipitation: Double) {
    let shut = Ground.fade((precipitation - 0.09 - exposure) / 0.25)
    guard shut != closure else { return }
    closure = shut
    for (i, hinge) in leaves.enumerated() {
      let side = i == 0 ? -1.0 : 1.0
      let travel = Ground.fade((shut - 0.16 * Double(i)) / 0.84)
      hinge.eulerAngles.y = -side * (0.084 + exposure + (Double.pi - 0.084 - exposure) * travel)
    }
    glow.opacity = 0.21 * (1 - shut)
  }
}

extension Node {
  func windowGarden(width: Double) {
    for side in [-1.0, 1] {
      let garden = Node()
      garden.box(0, 0, 0, 0.81, 0.156, 0.189, "865031")
      garden.box(0, 0.066, 0, 0.856, 0.043, 0.216, "B67747")
      for i in 0..<20 {
        let t = Double(i)
        let x = 0.375 * sin(t * 2.4)
        let y = 0.063 + 0.055 * sin(t * 4)
        garden.ball(x, y, 0.106, 0.058, 0.084, 0.054, i % 2 == 0 ? "859044" : "55733B")
          .eulerAngles.z = t * 1.39
        if i % 3 == 0 {
          garden.ball(x, y + 0.022, 0.157, 0.04, 0.038, 0.033, i % 2 == 0 ? "FFB798" : "C85464")
        }
      }
      let box = garden.flattenedClone()
      box.eulerAngles.y = side * .pi / 2
      box.position = SCNVector3(side * (width / 2 + 0.185), 0.445, 0)
      addChildNode(box)
    }
  }
}
