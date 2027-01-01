import AppKit
import SceneKit
import Village

extension Node {
  /// Both batches use the same sill datum. The joiner leaves a dark reveal
  /// which the glazier fills on a later visit, including on a restored site.
  func entryDoor(_ plan: FrontPlan, glass: Bool) {
    let work = Node()
    let oak = "704330"
    let honey = "AB7546"
    let iron = "3E3432"
    let recess = "342322"
    let brass = "EAB75B"
    let pane = "FFD487"
    var finishes = [String: SCNMaterial]()
    func finish(_ item: Node, _ tint: String) {
      guard let geometry = item.geometry else { return }
      if let known = finishes[tint] {
        geometry.firstMaterial = known
        return
      }
      let m = SCNMaterial()
      m.lightingModel = .lambert
      m.diffuse.contents = color(tint)
      if tint == pane {
        m.hearthGlass()
        m.emission.contents = color("FFB256")
      } else {
        m.emission.contents = color(tint).blended(
          withFraction: tint == brass ? 0.37 : 0.67, of: .black)
        if tint != iron && tint != brass { m.grain() }
      }
      geometry.firstMaterial = m
      finishes[tint] = m
    }
    func board(
      _ x: Double, _ y: Double, _ z: Double,
      _ width: Double, _ height: Double, _ depth: Double,
      _ tint: String, _ roll: Double = 0
    ) {
      let block = work.box(x, y, z, width, height, depth, tint)
      block.eulerAngles.z = roll
      finish(block, tint)
    }
    func peg(_ x: Double, _ y: Double, _ z: Double, _ radius: Double) {
      finish(work.ball(x, y, z, radius, radius, radius * 0.61, brass), brass)
    }
    func arch(
      _ radius: Double, spring: Double, foot: Double, z: Double, depth: Double, tint: String
    ) {
      let path = NSBezierPath()
      path.move(to: NSPoint(x: -radius, y: foot))
      path.line(to: NSPoint(x: radius, y: foot))
      path.line(to: NSPoint(x: radius, y: spring))
      for i in 1...32 {
        let angle = Double(i) * .pi / 32
        path.line(to: NSPoint(x: radius * cos(angle), y: spring + radius * sin(angle)))
      }
      path.close()
      let shape = SCNShape(path: path, extrusionDepth: depth)
      shape.chamferRadius = 0.003
      finish(work.add(0, 0, z, shape, tint), tint)
    }

    if !glass {
      let round = plan.door == .round
      let split = plan.door == .stable
      let shoulder = round ? 1.108 : 1.413
      if round {
        arch(0.402, spring: shoulder, foot: 0.21, z: 0.023, depth: 0.039, tint: recess)
        // The shoulders of adjacent voussoirs overlap on the inner edge.
        for i in 0..<15 {
          let angle = Double(i - 7) * .pi / 15
          board(
            0.367 * sin(angle), shoulder + 0.367 * cos(angle), 0.055,
            0.084, 0.091, 0.101, i % 3 == 0 ? honey : oak, -angle)
          peg(0.373 * sin(angle), shoulder + 0.373 * cos(angle), 0.108, 0.009)
        }
      } else {
        board(0, 0.823, 0.023, 0.79, 1.223, 0.044, recess)
        board(0, 1.45, 0.057, 0.798, 0.091, 0.108, oak)
        board(0, 1.503, 0.068, 0.838, 0.036, 0.135, honey)
      }
      for side in [-1.0, 1] {
        let post = side * 0.367
        board(post, (shoulder + 0.21) / 2, 0.052, 0.088, shoulder - 0.21, 0.104, oak)
        board(
          post - side * 0.027, (shoulder + 0.21) / 2, 0.106, 0.017, shoulder - 0.21, 0.019, honey)
        board(post, 0.287, 0.059, 0.105, 0.153, 0.118, oak)
        board(post, 0.362, 0.064, 0.105, 0.028, 0.127, honey)
        peg(post, 0.276, 0.119, 0.012)
      }
      for j in -3...3 {
        let x = 0.09 * Double(j)
        let top = round ? shoulder + sqrt(0.325 * 0.325 - x * x) : 1.399
        let z = 0.063 + 0.0014 * cos(Double(j) * 3.4)
        let low = split ? 0.814 : 0.226
        board(x, (top + low) / 2, z, 0.086, top - low, 0.038, plan.paint)
        if split { board(x, 0.506, z, 0.086, 0.56, 0.038, plan.paint) }
      }
      let hinges = split ? [0.304, 0.721, 0.87, 1.328] : [0.318, 0.961]
      for y in hinges {
        board(-0.253, y, 0.099, 0.18, 0.031, 0.025, iron)
        board(-0.327, y, 0.116, 0.028, 0.075, 0.034, iron)
        board(-0.16, y, 0.10, 0.036, 0.036, 0.021, iron, .pi / 4)
        for x in [-0.267, -0.161] { peg(x, y, 0.114, 0.008) }
      }
      let latch = split ? 0.683 : 0.755
      board(0.225, latch, 0.098, 0.071, 0.119, 0.023, iron)
      board(0.225, latch, 0.12, 0.037, 0.037, 0.046, brass)
      peg(0.225, latch, 0.141, 0.036)
      peg(0.225, latch - 0.044, 0.111, 0.008)
    }

    switch plan.door {
    case .round:
      if glass {
        arch(0.241, spring: 1.111, foot: 1.065, z: 0.109, depth: 0.014, tint: pane)
        for i in -1...1 {
          let a = Double(i) * .pi / 4
          board(
            sin(a) * 0.118, 1.09 + cos(a) * 0.118, 0.129,
            0.015, 0.254, 0.021, oak, -a)
        }
        peg(0, 1.084, 0.138, 0.033)
      } else {
        arch(0.274, spring: 1.11, foot: 1.031, z: 0.093, depth: 0.023, tint: oak)
        board(0, 1.044, 0.114, 0.565, 0.04, 0.05, honey)
      }
    case .stable:
      if glass {
        for i in -1...1 {
          board(0.158 * Double(i), 1.105, 0.112, 0.139, 0.288, 0.02, pane)
        }
        board(0, 1.128, 0.126, 0.46, 0.017, 0.019, oak)
      } else {
        board(0, 1.105, 0.094, 0.51, 0.35, 0.026, oak)
        board(0, 0.788, 0.118, 0.638, 0.041, 0.098, honey)
        board(-0.032, 0.497, 0.092, 0.568, 0.064, 0.026, oak, 0.643)
        for side in [-1.0, 1] { board(0, 0.495 + side * 0.195, 0.092, 0.534, 0.044, 0.025, oak) }
      }
    case .panelled:
      for side in [-1.0, 1] {
        let x = 0.119 * side
        if glass {
          board(x, 1.159, 0.111, 0.178, 0.358, 0.021, pane)
          for sign in [-1.0, 1] {
            board(x, 1.159, 0.13, 0.014, 0.385, 0.017, oak, sign * 0.463)
          }
          peg(x, 1.159, 0.139, 0.021)
        } else {
          board(x, 1.159, 0.093, 0.224, 0.423, 0.027, oak)
          board(x, 0.53, 0.092, 0.218, 0.311, 0.026, oak)
          board(x, 0.53, 0.109, 0.17, 0.26, 0.028, plan.paint)
          board(x, 0.53, 0.129, 0.076, 0.076, 0.018, honey, .pi / 4)
        }
      }
    }
    addChildNode(work.flattenedClone())
  }
}
