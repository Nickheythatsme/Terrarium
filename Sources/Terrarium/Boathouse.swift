import SceneKit
import Village

extension Node {
  func cargo(_ kind: String) {
    switch kind {
    case "sheaf": add(0, 0, 0).sheaf()
    case "flour": flourSack()
    case "honey": honeyJar()
    case "seeds":
      box(0, 0, 0, 0.185, 0.188, 0.104, "ECD39A")
      box(0, 0.076, 0, 0.196, 0.044, 0.113, "90A75A")
      ball(0, -0.014, 0.052, 0.045, 0.045, 0.018, "6F7CDD")
    case "apples": fruitBasket(6)
    case "blue hull planks":
      for j in 0...2 {
        box(0, Double(j) * 0.061 - 0.061, 0, 0.21, 0.057, 1.49, "386B89")
      }
      for z in [-0.46, 0.46] { box(0, 0, z, 0.22, 0.203, 0.039, "DBAD75") }
    case "timber": box(0, 0, 0, 0.16, 0.16, 1.6, "BC8557")
    case "lanterns":
      box(0, 0, 0, 0.127, 0.183, 0.127, "FFD487")
      for s in [-1.0, 1] {
        box(0, s * 0.102, 0, 0.166, 0.036, 0.166, "52352A")
        for k in [-1.0, 1] { box(s * 0.063, 0, k * 0.063, 0.014, 0.197, 0.014, "614432") }
      }
      add(0, 0.15, 0, SCNTorus(ringRadius: 0.046, pipeRadius: 0.009), "D09B53").eulerAngles.x =
        Double.pi / 2
    case "tea set":
      box(0, -0.069, 0, 0.33, 0.018, 0.213, "AC6939")
      ball(0, 0, 0, 0.076, 0.068, 0.076, "7AA6A2")
      ball(0, 0.069, 0, 0.047, 0.021, 0.047, "E5E5CC")
      for s in [-1.0, 1] {
        add(
          s * 0.114, -0.031, 0.05, SCNCone(topRadius: 0.039, bottomRadius: 0.025, height: 0.067),
          "F4E7D0")
      }
    case "rope":
      for j in 0...2 {
        add(0, Double(j) * 0.046, 0, SCNTorus(ringRadius: 0.15, pipeRadius: 0.032), "D7B480")
      }
    case "glass":
      box(0, 0, 0, 0.09, 0.45, 0.54, "A2DCDE")
      for sign in [-1.0, 1] { box(0, 0, 0.27 * sign, 0.1, 0.52, 0.05, "B98752") }
    case "shingles", "stone":
      let n = kind == "stone" ? 2 : 4
      for j in 0..<n {
        box(
          0, Double(j) * 0.24 / Double(n) - 0.05, 0, 0.28, 0.21 / Double(n), 0.47,
          n == 2 ? "B8AFA2" : "526780")
      }
    default:
      box(0, 0, 0, 0.28, 0.19, 0.46, "BB7845")
      for i in 0..<5 {
        ball(
          0, 0.12, Double(i) * 0.08 - 0.16, 0.1, 0.09, 0.08, kind == "flowers" ? "E48489" : "DDD8BE"
        )
      }
    }
  }

  func boatHouse(_ project: Project, assembling: Bool = false) {
    let stage = project.pieces + (assembling ? 1 : 0)
    func includes(_ n: Int) -> Bool { assembling ? stage == n : stage >= n }
    let half = project.width / 2
    let oak = "77472F"
    let pine = "B97A48"
    let dark = "493128"
    let slope = atan(0.9 / half)
    if includes(2) {
      let brook = World.benchPoint
      add(brook.x - project.site.x, Ground.benchHeight, brook.z - project.site.z).overlook()
    }
    for sign in [-1.0, 1] {
      let x = sign * half
      if !assembling { box(x, 0.15, 1, 0.09, 0.35, 0.09, pine) }
      if includes(1) {
        for z in [0.0, 1, 2.4, 3.8] {
          add(x * 0.82, 0, z, SCNCylinder(radius: 0.098, height: 0.85), dark)
          add(x * 0.82, 0.427, z, SCNCylinder(radius: 0.101, height: 0.04), pine)
        }
      }
      if includes(2) {
        for i in 0..<14 {
          box(x * 0.82, 0.115, 1.18 + Double(i) * 0.204, 0.58, 0.13, 0.197, i % 3 == 0 ? oak : pine)
        }
      }
      guard stage >= 3 else { continue }
      for z in [-0.83, 1.04] {
        if includes(z > 0 ? 4 : 3) { box(x, 0.91, z, 0.156, 1.82, 0.156, oak) }
        if includes(5) {
          box(x - sign * 0.25, 1.52, z, 0.115, 0.7, 0.12, oak).eulerAngles.z = sign * Double.pi / 4
        }
      }
      if includes(5) { box(x, 1.76, 0, 0.18, 0.17, 2.56, dark) }
      if includes(6) {
        for z in [-0.92, 1.12] {
          box(x / 2, 2.2, z, hypot(half, 0.9) + 0.46, 0.16, 0.15, pine).eulerAngles.z =
            -sign * slope
        }
      }
      if includes(7) {
        for z in [-0.54, 0, 0.54] {
          box(x / 2, 2.2, z, hypot(half, 0.9) + 0.46, 0.11, 0.12, oak).eulerAngles.z = -sign * slope
        }
      }
      if includes(9) {
        for k in 0..<10 {
          box(x, 0.9, Double(k) * 0.18 - 0.8, 0.08, 1.62, 0.17, k % 3 == 0 ? oak : pine)
        }
      }
      if includes(10) {
        for i in 1...5 {
          let f = Double(i) / 5
          box(x * f, 2.68 - 0.9 * f, 0, 0.07, 0.09, 2.36, dark)
        }
      }
      if includes(sign < 0 ? 11 : 12) {
        let side = add(x / 2, 2.31, 0)
        side.eulerAngles.z = -sign * slope
        side.eulerAngles.y = 0
        let courses = side.add(0, 0, 0)
        courses.eulerAngles.y = sign * Double.pi / 2
        let length = hypot(half, 0.9) + 0.47
        courses.scale.z = length / 1.72
        courses.box(0, 0, 0, 2.6, 0.12, 1.72, project.roof)
        courses.tiles(width: 2.6, tint: project.roof, style: project.design?.roof, courses: assembling)
      }
      if includes(13) {
        for k in 0..<4 {
          box(x - sign * Double(k) * 0.119, 0.93, 1.16, 0.115, 1.58, 0.09, project.roof)
        }
        for y in [0.31, 1.48] { box(x - sign * 0.18, y, 1.22, 0.49, 0.07, 0.054, pine) }
      }
    }
    if includes(2) {
      // Shore end of the deck connects the two walkways to the lane.
      for i in 0..<4 {
        let z = 0.885 + Double(i) * 0.166
        if preview { precondition(z + 0.08 < 2.9 - 1.393) }
        let width = 1.64 * half - 0.585
        box(0, 0.09, z, width, 0.122, 0.16, i % 2 == 0 ? pine : oak)
        for sign in [-1.0, 1] {
          ball(sign * (width * 0.5 - 0.06), 0.152, z, 0.014, 0.006, 0.014, dark)
        }
      }
    }
    if includes(5) {
      for z in [-0.85, 1.08] { box(0, 1.77, z, half * 2 + 0.25, 0.16, 0.17, dark) }
    }
    if includes(6) { box(0, 2.63, 0, 0.17, 0.15, 2.55, oak) }
    if includes(8) {
      for k in 0...14 {
        let f = Double(k - 7) / 7
        let h = 0.9 * (1 - abs(f))
        box(f * half, 0.9 + h / 2, -0.87, half / 7, 1.8 + h, 0.12, oak)
        if h > 0 { box(f * half, 1.8 + h / 2, 1, half / 7, h, 0.08, pine) }
      }
    }
    if includes(14) {
      for z in [-0.76, 1.13] {
        let y = z < 0 ? 0.98 : 2.14
        let radius = z < 0 ? 0.4 : 0.217
        add(0, y, z, SCNCylinder(radius: radius, height: 0.066), "FFD487").eulerAngles.x =
          Double.pi / 2
        add(0, y, z + 0.04, SCNTorus(ringRadius: radius, pipeRadius: 0.037), dark).eulerAngles.x =
          Double.pi / 2
        box(0, y, z + 0.06, 0.04, 2 * radius, 0.04, oak)
        box(0, y, z + 0.06, 2 * radius, 0.04, 0.04, oak)
      }
    }
    if includes(12) { ridge(2.68, 2.83, project.roof, alongZ: true) }
    if includes(13), let sign = project.commission?.sign {
      let lintel = add(0, 1.755, 1.235)
      lintel.name = "Trout sign"
      lintel.box(0, 0, 0, 0.95, 0.239, 0.068, "986040")
      lintel.box(0, 0, 0.036, 0.91, 0.203, 0.021, "49291D")
      for x in [-0.42, 0.42] {
        lintel.ball(x, 0, 0.056, 0.019, 0.019, 0.013, "D6A454")
      }
      let carving = lintel.add(0.061, 0, 0.066)
      Tackle.model(carving, tail: Node(), pattern: sign.pattern)
      carving.scale = SCNVector3(0.63, 1.98, 2.37)
      carving.eulerAngles.y = .pi / 2
      carving.enumerateChildNodes { node, _ in
        for material in node.geometry?.materials ?? [] {
          if let tint = material.diffuse.contents as? NSColor {
            material.emission.contents = tint.blended(withFraction: 0.44, of: .black)
          }
        }
      }
    }
    if includes(15) {
      for i in 0...3 {
        add(
          -half * 0.82, 0.23 + Double(i) * 0.04, 3.8, SCNTorus(ringRadius: 0.14, pipeRadius: 0.03),
          "E6BB79")
      }
    }
    if includes(16) { launchSkiff(project) }
  }
}

extension Node {
  func personalize(_ project: Project) {
    guard let design = project.design, project.pieces >= 13 else { return }
    let half = project.width / 2
    let trim = add(0, 1.64, 1.26)
    trim.name = design.eaves.rawValue
    switch design.eaves {
    case .carved:
      for sign in [-1.0, 1] {
        let base = trim.add(sign * (half - 0.08), 0, 0)
        base.box(0, -0.24, 0, 0.084, 0.67, 0.08, "8E5732")
        for i in 0...4 {
          let f = Double(i) / 4
          base.ball(-sign * f * 0.4, -0.44 * (1 - f) * (1 - f), 0, 0.078, 0.088, 0.05, "C88E52")
        }
        base.box(-sign * 0.16, -0.14, 0, 0.14, 0.14, 0.082, "D7AB62").eulerAngles.z = Double.pi / 4
      }
    case .flowering:
      for i in 0...35 {
        let x = (Double(i) / 35 * 2 - 1) * half
        let y = 0.08 * sin(x * 5)
        trim.ball(x, y, 0, 0.113, 0.10, 0.11, "597643")
        if i % 3 == 0 {
          trim.ball(x, y - 0.066, 0.08, 0.067, 0.075, 0.07, i % 2 == 0 ? "FFBCB0" : "CA6281")
        }
      }
    case .lanterns:
      for sign in [-1.0, 1] {
        let x = sign * (half - 0.25)
        trim.box(x, 0, 0, 0.037, 0.3, 0.04, "4C3527")
        trim.ball(x, -0.19, 0, 0.095, 0.153, 0.095, "FFD487")
        for h in [-0.34, -0.05] { trim.box(x, h, 0, 0.16, 0.04, 0.16, "694037") }
      }
    }
  }
}
